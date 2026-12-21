# Webhooks: Sending and Receiving Without Getting Spoofed

A webhook endpoint is a **public, unauthenticated URL** — anyone who learns it can POST to it. If it grants credits, marks a payment paid, syncs state, or triggers work, an attacker can fake the provider's message, replay a real one, or send junk to burn your CPU. Never trust the body, the headers, or the URL until you've cryptographically verified the sender.

**Enforcement:** `test` / `review` / `ci` (grep: webhook route without verify).

## Receiving webhooks (inbound)

Minimum every inbound webhook must do, in this order:

1. **Raw body, no JSON parser touching it first.** The signature is computed over the exact bytes; mount `express.raw({ type: 'application/json' })` (or the framework equivalent) on the webhook path only, verify, then `JSON.parse`. A global `express.json()` before the webhook breaks verification or tempts a "parse and re-stringify" hack that is bypassable.
2. **Verify the signature yourself** — using the provider's SDK where one exists (`paddle.webhooks.unmarshal(rawBody, secret, signature)`), or HMAC-SHA-256 over `timestamp + "." + rawBody` per provider spec. **Constant-time compare** (`crypto.timingSafeEqual`, `hmac.compare_digest`), check **timestamp tolerance** (e.g. ±5 min) to stop replay, and **per-endpoint secrets** from env/secret manager — never a query-string token, never "secret in URL", never hardcoded.
3. **Optionally IP-allowlist first** where the provider publishes ranges (Paddle `GET https://api.paddle.com/ips`, Stripe, GitHub's `hooks` list from the meta API): fetch, cache, refresh — never hardcode; normalize IPv4/IPv6; run behind a trusted proxy so `req.ip` is real (`payments/paddle.md`). An allowlist is defence in depth, not a replacement for signatures; an attacker can spoof X-Forwarded-For if your proxy chain is misconfigured.
4. **Reject fast on failure**: missing/invalid signature, stale timestamp, wrong content-type, oversized body → `400`/`401`/`413`, no DB writes, no work. No "log and continue", no processing before verification.
5. **Resolve the target safely** — map the event to a user/account via a stored provider id (subscription/customer id) or a **signed** identifier in payload metadata; never trust an unsigned `user_id`/`email`/`org_id` field from the body (email guesses, enumeration). If you must accept a user id from checkout metadata, it comes with a server-generated signature that you verify (`payments/paddle.md`).
6. **Dedupe + order-safety:** event id (or `(provider, type, resource id, updated_at)`) stored uniquely; duplicate delivery applies once (`security/double-execution.md`); ignore stale/out-of-order events by timestamp/sequence; ignored events still ack. **Idempotent handlers** — the provider will retry on timeouts even when you already processed it.
7. **Ack semantics:** `2xx` once accepted/processed; `5xx` on transient failure so the provider retries; never silently `200` a failed DB write (the event is lost). Do heavy work async/queued but record the event id and outcome before acking; keep the handler fast (most providers time out in seconds).
8. **Resource guards:** body-size cap (usually 1–2 MB is plenty), parse limits, rate/burst limits looser than user APIs but present (a flood of fake signatures must not OOM you — `security/ddos.md`). Don't rate-limit legitimate provider retries into failures.
9. **No sensitive echo:** responses are tiny (`{"received": true}`) — no stack traces, no user data, no "signature was X" hints; logs record event id/type/outcome, not full payloads with PII, and never the signing secret.
10. **Unknown event types** are logged at info and acknowledged `200` — a provider adding an event type must not page you at 3am. Unhandled-but-valid types must not crash the route.
11. **Harden the route itself:** HTTPS only, HSTS; method restricted (`POST` only); content-type check; no CSRF token needed (not browser-originated — `security/csrf.md` exempts signed webhooks) but do not accept browser-origin sessions as auth; don't expose the endpoint in client bundles; if the platform lets you, restrict the route at the edge (WAF rule path-only-from-provider-ASNs).

**Providers in this account:** Paddle — use `payments/paddle.md` (raw body, `/ips` allowlist, SDK `webhooks.unmarshal`, subscription-only entitlements, `transaction.completed` receipt only, scheduled-downgrade deferral, 2xx/5xx semantics, seat sync). GitHub — `X-Hub-Signature-256` HMAC-SHA-256 with the webhook secret, compare over raw body, check `X-GitHub-Delivery` id for dedupe, fail closed when secret missing in prod. Supabase — database webhooks are not signed by default; run them via an edge function/DB trigger you control or send to your own endpoint with a secret header you issue yourself and verify.

**"Publicly accessible and spoofable" patterns that are banned:**

- Webhook URL as the only auth (`https://app.example.com/hooks/abc123` — URLs leak via logs, referrers, screenshots, browser history, third-party dashboards, and are brute-forceable if short).
- A shared static string in the body (`"secret":"..."`) or a `?key=` query param used as the check.
- HMAC over the parsed-and-reserialized JSON (key order/whitespace changes → verification breaks or is bypassed) or over only part of the body while the rest is trusted.
- Signature checked **after** side effects (grant credits → verify → on fail "roll back" — often not rollback-able).
- Trusting `amount`, `plan`, `user_id`, `email`, or `status` from the payload without matching it against server state/DB catalog (`payments/paddle.md`, `security/pitfalls.md`).
- `if (signature) verify();` — missing signature = skip verification. Missing signature must be a reject.
- A debugging `?test=1`/`skip_verify` flag or a NODE_ENV/dev bypass reachable in production.
- No timestamp check → replay of an old captured valid request forever; no event dedupe → same captured request applied twice (credits doubled).
- Handling only `subscription.created` and ignoring `canceled/past_due/paused` — an attacker can't spoof it, but a paused user keeps entitlements (same class of billing bug).

## Sending webhooks (outbound) — if you let users register webhook URLs

- **Sign every delivery:** header `X-Signature: t=<unix>,v1=<hex HMAC-SHA-256(secret, t + "." + rawBody)>` (Stripe-style) — timestamp inside the signed material, ≥ 32-byte per-endpoint secret shown once, **rotation** with a grace window (two signatures). Document the verification recipe for receivers (constant-time compare + 5-min tolerance + raw body).
- **Retries:** exponential backoff with jitter, capped attempts (e.g. 5 over ~24h), idempotency header/event id so receivers can dedupe; timeouts on each delivery (don't hold a worker); auto-disable endpoint after sustained failures with an email/alert; log delivery attempts without payload secrets.
- **SSRF + egress safety for user-supplied URLs:** HTTPS only; resolve DNS and block private/loopback/link-local/metadata ranges (`127.0.0.0/8`, `10/8`, `172.16/12`, `192.168/16`, `169.254.169.254`, `::1`, `fc00::/7`, `fe80::/10`) — re-check after redirects; cap redirects; no arbitrary headers; dedicated egress proxy/DNS pinning where feasible (`security/injection.md`).
- **Payload hygiene:** send only what the receiver needs (ids, status, timestamps) — no internal tokens, no PII beyond necessity, no full user objects; version the event schema (`api/versioning.md`); `id`, `type`, `created_at`, `data` envelope.
- **Don't trust delivery success as business truth:** outbound webhook failure doesn't change your state; receiver polls/your API is the source of truth.

## Tests (required)

- **Signature verification tests per endpoint:** valid signature → processed; missing → 401; wrong secret → 401; tampered body with original signature → 401; signature over different bytes (re-serialized JSON) → 401; old timestamp → 401; future timestamp beyond skew → 401; `alg`/prefix variants rejected.
- **Replay/duplicate:** same event delivered twice → applied once (credits/subscription state unchanged second time); identical payload with new event id → per handler semantics; out-of-order old event → ignored (does not regress newer state).
- **Fail-closed:** unset/missing webhook secret in production config → app refuses to start or endpoint 500s closed (never "accept when no secret configured").
- **Raw body:** a test that sends a body with non-canonical whitespace/key order and valid signature over the raw bytes → accepted (proves you verify raw bytes, not parsed JSON).
- **Provider-allowlist tests** (if used): IPs in/out of ranges, IPv6 forms, list-unavailable behaviour, X-Forwarded-For spoofing ignored behind untrusted proxy.
- **Abuse:** 1000 bad-signature POSTs from one IP → all 401 quickly, no DB writes, CPU/memory stable; oversized body → 413 before parse.
- **Route review test/grep:** every webhook path appears in a list with its verification method; a webhook route without `verify` in the same file fails a lint/check (`configs/ci-policy-check.sh` style) — same pattern for outbound signature headers.
- **Paddle specifics:** covered in `payments/paddle.md` (signature, IP allowlist, duplicate/stale/conflict, scheduled-downgrade deferral, 5xx on DB failure).

## Pitfalls

- Treating the unguessable URL as authentication; `?secret=` in query (logged by proxies); one global secret for all endpoints/customers.
- `webhooks.unmarshal` result ignored; verifying after granting; `try { verify } catch { continue }`.
- Parsing with `express.json()` then computing HMAC over `JSON.stringify(req.body)` (key order/whitespace differ → either always fails or you "fix" it by skipping verification).
- Accepting unsigned payloads in development and forgetting a prod guard: `if (process.env.NODE_ENV !== 'production') skipVerify` shipped with prod unset/staged wrong.
- No timestamp tolerance → indefinite replay; successful replay grants credits twice.
- Trusting payload `plan`/`amount`/`user_id`; no matching to server catalog/DB.
- 200 on DB error → provider stops retrying and the event is lost; or 500 on permanently-invalid event types → retry storm.
- Logging full webhook bodies (PII/secrets) or signing secrets in error messages.
- Outbound webhook URLs pointing at internal services (SSRF) or `http://`; no retry cap → infinite retries to dead endpoints.
- Provider IP allowlist hardcoded and stale, or trusting `X-Forwarded-For` without a trusted proxy config.

## Checklist

- [ ] Every inbound webhook: raw-body parser, provider SDK/spec signature verify over raw bytes, constant-time compare, timestamp tolerance, per-endpoint secret from env, reject missing/invalid → 4xx before any side effect.
- [ ] IP allowlist from provider's published ranges where available (cached, normalized, spoof-resistant); never hardcoded.
- [ ] User/account resolved via stored provider id or signed metadata only; payload amounts/plans/status matched against server state.
- [ ] Event id dedupe + stale/out-of-order guard + idempotent handler; duplicate and replay apply once; unknown types ack 200.
- [ ] 2xx only after durable processing/record; 5xx on transient failure so provider retries; fast handler, heavy work async; body size cap + burst limit; logs have event id/type not payloads/secrets.
- [ ] No URL-as-auth, no query-string secrets, no `skipVerify`/dev bypass reachable in prod, no `if (signature)` optional checks; config fails closed when secret missing.
- [ ] Outbound webhooks: timestamped HMAC-SHA-256 signature per endpoint with rotation, event id + idempotency, backoff+jitter+capped retries, per-delivery timeout, auto-disable on failures, HTTPS-only + SSRF-blocked URLs, minimal versioned payload.
- [ ] Tests: valid/missing/wrong/tampered/old-signature, re-serialized-body rejection, replay/duplicate/out-of-order, fail-closed config, bad-signature flood, oversized body; every webhook route has verification in the same file (lint/grep).
