# Duplicate Execution: Double Submits, Retries, Replays, and Double-Charges

The single most expensive class of bug in this account: **the same operation runs twice**. A double-clicked "Pay", a retried request, a webhook delivered twice, a job redelivered after a timeout, a page refresh that resubmits a form — in a payments/billing context that means a double charge, double credit grant, double email, or two subscriptions. In every context it means corrupted state.

**Enforcement:** `test` / `review` / `ci`.

## The mental model

Every write path must answer: *"What happens if this request/event/job arrives twice (or concurrently)?"* The answer must be: **same end state, no duplicated side effects.**

Duplicate delivery is normal, not exceptional:

- Users double-click, hit Back + resubmit, refresh a POST result page, or retry on a spinner that never cleared.
- Networks retry; clients retry with backoff; proxies/load balancers retry idempotent-safe methods on connection reset.
- Queues are at-least-once (`jobs/README.md`); workers crash after doing work but before acking.
- Payment providers and webhooks (Paddle, Stripe, GitHub) deliver events more than once and out of order, and retry on timeouts — even if your handler succeeded but responded slowly.
- Serverless/mobile SDKs retry transparently.
- Multi-instance deployments race two requests into the same handler at the same time.

**The only reliable fix is server-side idempotency at the operation boundary** — client-side disabling of buttons is UX, never a guarantee.

## Where duplicates bite (and the fix for each)

| Surface | What goes wrong | Correct approach |
| --- | --- | --- |
| Form submit / button | two POSTs → two records / two charges | Disable button while in flight + **server idempotency** (below) |
| Checkout / payment | double charge, two subscriptions, double credit grant | Provider idempotency key + local `payments` table unique on `(user, idempotency_key)` + verified webhook as source of truth (`payments/README.md`) |
| Webhook handler | same event processed twice → double email, double credit, state regression | Verify signature, store processed `event_id` with unique constraint, short-circuit duplicates returning 200; process async; compare event timestamp to ignore older events |
| API create endpoint | retried request creates duplicate resource | Accept `Idempotency-Key` header (or client-generated key in body), store key → response (status + body) per user/route for 24h; replay returns stored response; concurrent same-key requests wait or return `409`/in-progress |
| Job/queue worker | crash after side effect, message redelivered → effect twice | Idempotent consumer keyed by job/message id; unique constraint or upsert on the effect; mark processed atomically with the effect where possible |
| Credit/usage ledger | double grant/consume | Append-only ledger entries with unique `(reason, reference_id)` (e.g. `charge_id`); balance derived from ledger or updated in the same transaction with a unique guard |
| Email/SMS send | duplicate notifications | Send keyed by event id + template in a `sent` table; provider idempotency where available; dedupe window |
| Coupon/referral/one-time code | redeemed twice concurrently | Atomic `UPDATE … WHERE redeemed_at IS NULL` and check affected rows; unique constraint on redemption; transaction |
| File import / upload processing | duplicate rows from a retried upload | Dedupe by file hash + user; idempotent import job keyed by upload id; don't re-run on timeout without checking state |
| "Create subscription" click | two active subscriptions for one user | Unique/partial constraint: one active subscription per user/plan; server-side state machine rejects create when active exists (and providers dedupe by customer) |
| Logout/password reset tokens | link used twice or by scanner | Single-use tokens with `used_at` atomic claim; scanners pre-fetch handled by confirming GET → POST (`web/README.md` §7) |
| Scheduled cron | overlapping runs on two instances | Leader lock or unique `(job, window)` row; idempotent by window key (`jobs/README.md`) |

## Idempotency keys — the pattern

1. **Client generates** a UUID per user intent (per click/session) and sends it as `Idempotency-Key: <uuid>` on POST/PUT/PATCH (or the server issues a form/request nonce bound to the session at page render).
2. **Server stores** the key scoped to `(user_id, route, key)` in a table with a unique constraint, along with the status (`in_progress`/`completed`/`failed`), a hash of the request body, the response status/body, and timestamps.
3. **First request:** insert key (`in_progress`), execute the operation inside a transaction, store the result, respond.
4. **Retry with same key and same body hash:** if `completed`, return the stored response (same status/body, no re-execution); if still `in_progress`, return `409 Conflict` with `Retry-After` (or wait briefly); if the body hash differs, return `422` ("idempotency key reused with different payload") — never execute.
5. **Failure:** transient failure → delete/fail the key so retry can re-run; validation failure → store the failure response too (same request → same outcome). Don't leave keys `in_progress` forever — expire after a timeout (e.g. 24h for response replay, 60s for in-progress lock).
6. **Scope:** key is per user/account and per endpoint. A key from one endpoint can't be replayed against another.
7. **Enforcement limit:** keys don't guard concurrent duplicate requests unless the insert is atomic (unique constraint) — "check then insert" races; rely on the DB constraint and handle the duplicate-key error.

```sql
-- per-user idempotency store
CREATE TABLE idempotency_keys (
  user_id uuid NOT NULL,
  route text NOT NULL,
  key text NOT NULL,
  request_hash text NOT NULL,
  status text NOT NULL CHECK (status IN ('in_progress','completed','failed')),
  response_status int,
  response_body jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL,
  PRIMARY KEY (user_id, route, key)
);
```

## Payments specifically (critical)

- **Use the payment provider's idempotency**: Paddle accepts an idempotency key per transaction/charge; Stripe accepts `Idempotency-Key` on all POST requests. Generate it once per user click and reuse it across automatic retries of that same click — never generate a new key per HTTP attempt.
- **Never create a charge on the client's word.** Server creates the transaction with a server-side price/plan and the idempotency key; the client gets a checkout link/transaction id. A retried "start checkout" returns the same pending transaction, not a second one.
- **Entitlements change only on verified provider events/status**, applied idempotently: a `transaction.completed`/`invoice.paid` event can be delivered twice or arrive after a newer `subscription.updated`. Apply effects via ledger/unique keys and check event timestamp/sequence so a stale event can't downgrade a newer state.
- **One active subscription per user/product**: enforce in DB (partial unique index) and in the state machine; if a duplicate arrives at the provider (two checkout clicks), cancel/refund or reconcile — never let both bill.
- **Credits/quotas**: grant keyed by transaction/invoice id; consume keyed by request id; reconcile periodically against the provider ledger (`payments/README.md`). A duplicate grant is a direct money loss.
- **Refunds**: idempotent per transaction (only one refund per charge unless partials are tracked); replaying a refund webhook must not double-refund.
- **Webhook ordering**: compare `event.created`/occurred-at or subscription `updated_at`; ignore events older than the last applied state; store the raw event id.
- **Reconciliation job**: periodically compare provider transactions/subscriptions vs your DB; alert on mismatches (two charges, missing entitlement, orphan subscription) instead of silently fixing.
- **Money-path tests are mandatory**: double-submit one request → one charge; duplicate webhook → one entitlement; two concurrent checkouts → one subscription; retry after timeout → same result; refund replay → single refund; out-of-order events → newest state wins.

## Concurrency, atomic claims, and check-then-act (TOCTOU)

- **Don't read-then-write.** `if (!user.usedCoupon) { markUsed(); }` races. Use an atomic conditional update: `UPDATE coupons SET used_at = now() WHERE code = $1 AND used_at IS NULL RETURNING *` and treat `0 rows` as "already used". Same for stock/seat limits, "first X users", vote/rate-once, one-active-record invariants.
- Use **unique constraints/partial indexes** as the real guard (`UNIQUE (user_id) WHERE status='active'`), catch the constraint violation and map it to a clean 409/409-style response.
- Use **transactions** for multi-step invariants; inside, take row locks (`SELECT … FOR UPDATE`) or rely on the constraint; keep transactions short (no network calls inside — `database/performance.md`).
- Use **optimistic concurrency** (`version` column, `WHERE version = $n`) for edits where two tabs can save the same record; return 409 and let the UI refresh.
- Provide **`Idempotency-Key`/nonce for form tokens**: render a hidden one-time nonce in the form and mark it used server-side on submit; a resubmitted stale form is rejected rather than repeated. (CSRF token also helps, but is not one-time by default.)
- **Searches/queries** don't need idempotency keys, only writes with side effects (create, charge, send, grant, redeem, transition).

## Retries on the client and server

- Client: disable control while in-flight; generate an idempotency key when the operation starts; retry with the **same key** and backoff+jitter; on success/network ambiguity, re-fetch state rather than re-submitting blindly.
- Client fetch races: abort/ignore stale responses (`AbortController` + sequence) so an older response can't overwrite newer UI state (`web/README.md` §1).
- Server: retry transient upstream failures (429/5xx/timeouts) only with the same idempotency key; never retry non-idempotent calls without a key; bound attempts and backoff (`jobs/README.md`).
- Reverse proxies/load balancers may retry `GET`/`PUT`/`DELETE` on connection reset; make those safe too (PUT/DELETE idempotent by definition; never put side effects on GET).

## Tests to write (treat as required for money paths)

- Double-submit (two concurrent identical requests) → exactly one record / one charge / one email; second response is the replayed result or `409`.
- Same `Idempotency-Key` with same body → same response, no second effect; with different body → `422`.
- Webhook delivered twice / three times → single effect; out-of-order older event ignored.
- Job redelivered after "crash" (simulate by running handler twice) → single effect.
- Coupon/code redeem twice concurrently → one success, one already-used error (atomic update tested under concurrency, not just sequentially).
- Retry after timeout (client retries while first still processing) → one effect; in-progress lock returned `409`/`Retry-After`.
- Refund/reversal replay → single refund.
- Test the constraint path: insert duplicate raises unique violation → mapped to 409, not 500.

## Anti-patterns

- Relying on the disabled button as the only protection.
- "It's practically impossible to double-click" — users, networks, and providers all retry.
- Generating a new idempotency key on each retry attempt (defeats the key).
- `SELECT` then `INSERT` for uniqueness instead of a unique constraint.
- Processing webhooks synchronously and returning non-2xx on internal error → provider retries while the first attempt's side effects already happened.
- Marking a job done before its side effect (lost work) or after with no idempotency (duplicate work).
- Catching the unique-violation and retrying the insert in a loop.
- Webhook handler that trusts event order or assumes at-most-once delivery.
- Testing only the sequential double call, not concurrent ones.

## Checklist

- [ ] Every mutating endpoint defines its duplicate behaviour; money paths accept/require an idempotency key.
- [ ] Idempotency store has a unique constraint, body-hash check, response replay, in-progress expiry; retries reuse the same key.
- [ ] Webhooks: signature + event-id dedupe + timestamp/order guard + async processing; duplicates acknowledged 200 without re-applying.
- [ ] Payment entitlement changes are idempotent, ledger-based, keyed by provider ids; one active subscription enforced by constraint.
- [ ] Credit/coupon/seat/one-time-token operations use atomic conditional updates or unique constraints (no read-then-write).
- [ ] Jobs/cron idempotent with dedupe keys; locks with TTL; overlapping runs safe.
- [ ] Emails/SMS sent once per event id.
- [ ] Client: in-flight disables, same key on retry, stale response cancellation; forms carry nonces where relevant.
- [ ] Tests cover duplicates, concurrent identical requests, replay, out-of-order events, retry-after-timeout, refund replay.
- [ ] Reconciliation job compares provider state vs local and alerts on drift.
