# Payments, Billing, and Webhooks

Rules for code that takes money or grants paid entitlements — subscriptions, one-time purchases, credits, usage-based billing, and the webhook flows behind them (Paddle, Stripe, etc.).

> Paddle Billing (Merchant of Record) specifics, modelled on Takeoff Engine: [`paddle.md`](paddle.md) — catalog validation/caching, server-created checkout + signed `custom_data`, webhook signature + Paddle IP allowlist, subscription state/ordering/staleness, deferred downgrades, seats, portal, receipts, tests, pitfalls.

**Enforcement:** `test` / `review`.

## Money representation and rounding

- Store amounts as **integer minor units** (cents) or exact decimals — never floating point. Carry the currency code with every amount; never sum mixed currencies.
- **Tax** is calculated by the payment provider's tax engine or a documented tax service — not by ad-hoc client math. Store the breakdown from the provider.
- Rounding rules (half-even vs half-up) are explicit and tested; round at the boundary where the provider requires it, not on intermediate values.
- Display formatting via `Intl.NumberFormat` with currency and locale; zero-decimal currencies (JPY, KRW) handled correctly (minor unit = 1, not 100).
- Trial/proration/credit calculations are deterministic functions with tests covering boundary days, plan changes mid-cycle, downgrades, and annual/monthly switches.

## Webhook verification and idempotency

- **Verify the provider signature** on every webhook over the **raw request body** before parsing JSON, using the provider's SDK/library, with constant-time comparison. Reject invalid/missing signatures with `401`.
- **Reject stale timestamps** (e.g. older than 5 minutes) to prevent replay; also record processed event IDs for dedupe.
- **Idempotency:** every webhook handler and every payment-mutating endpoint must be safe to call multiple times with the same event/request. Store `processed_event_id` (unique constraint) and short-circuit duplicates with `200`.
- **Acknowledge fast, process asynchronously** (queue); the provider retries on non-2xx. Never do slow work before responding.
- **Out-of-order delivery:** subscription events can arrive out of order. Compare event/subscription timestamps (or `previous_attributes`) and never let an older event overwrite newer state. Store the raw event payload (for audit/replay) with an expiry/retention policy.
- **At-least-once means duplicates** — every downstream effect (email, credit grant, invoice record) is keyed by event id or idempotency key.
- Test with the provider's CLI/test mode: valid signature, invalid signature, duplicate delivery, out-of-order events, stale timestamp, unknown event type (log and acknowledge, don't crash).

## Subscription and credit state machines

- Model subscription/entitlement state explicitly (`trialing → active → past_due → canceled → expired`, plus `paused`), with allowed transitions enforced in code — not inferred from booleans scattered across rows.
- Single source of truth is the provider's subscription object synced by webhook into your DB; never trust a client-supplied plan, price, or entitlement claim.
- **Entitlement checks on the server** for every gated feature; UI reflects state but is not the control.
- Credits/usage: ledger-based (append-only entries with reason and reference) rather than a mutable balance where practical; every grant/consume is idempotent (keyed by charge id / request id) and reconciled against the provider periodically.
- **Grace periods and dunning:** define behaviour for `past_due` (keep access? notify?), failed payments, card expiry, and final expired state; user-visible messaging and emails handled (see `email/README.md` for receipts — those are transactional).
- Plan changes (upgrade/downgrade/cancel-at-period-end) computed deterministically; proration matches the provider's; don't double-charge or double-grant on webhook retries.

## Checkout and client-side

- Use the provider's hosted checkout / overlay / Elements — **never handle raw card data** (PCI scope stays with the provider).
- Prices/plan IDs come from the server (or provider config) — never from hidden inputs or query params the user can edit.
- Return/confirmation URLs are not proof of payment; the entitlement is granted only from a verified webhook or a server-side status lookup with the provider.
- Payment-conditional UI refreshes from the server state; optimistic "paid" state is fine only if it reconciles.
- Idempotency key on client-initiated charge creation to absorb double-clicks (and disable the button while in flight).

## Refunds, disputes, and reconciliation

- Refunds/disputes/chargebacks handled via webhook events and recorded in the ledger; access revoked or adjusted per policy.
- A scheduled **reconciliation job** compares your DB against the provider's API (subscriptions, invoices, credit balances) and reports drift; drift must be alerted, not silently auto-fixed in risky ways.
- Every financial mutation is audit-logged (who/what/when, amounts before/after, event id) — append-only, never edited.
- PII and card data never logged; store only provider IDs (`customer_id`, `subscription_id`, `invoice_id`).

## Testing

- Signature verification accept/reject; stale timestamp reject; unknown event acknowledged.
- Duplicate webhook delivery applies effect once; out-of-order events don't regress state.
- Credit grant/consume idempotent; ledger sums reconcile.
- Rounding/currency/tax/proration boundary tests; zero-decimal currencies.
- Subscription transitions: each allowed/denied transition; `past_due` grace behaviour; cancel-at-period-end.
- Entitlement server checks: forged client plan rejected; expired/cancelled subscription gated.
- Checkout returns/confirmation can't grant entitlement without verified webhook.

## Checklist

- [ ] Amounts in minor units/decimal with currency; Intl display; zero-decimal currencies handled.
- [ ] Tax from provider; rounding explicit + tested; no client-side price/plan authority.
- [ ] Webhooks: raw-body signature verify, timestamp check, event-id dedupe, async processing, out-of-order safe, raw events stored.
- [ ] Subscription state machine explicit with allowed transitions; provider-synced source of truth.
- [ ] Credits ledger-based, idempotent grants/consumes, periodic reconciliation + alerting.
- [ ] Refunds/disputes handled; audit log append-only; no PII/card data in logs.
- [ ] Tests cover duplicates, ordering, signatures, states, rounding, entitlements.
