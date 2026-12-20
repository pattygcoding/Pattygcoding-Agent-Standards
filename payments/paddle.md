# Paddle Billing (Merchant of Record) Standards

Paddle-specific rules for subscriptions, one-time payments, seats, credits, receipts, and webhooks — modelled on how **Takeoff Engine** integrates Paddle Billing (`@paddle/paddle-node-sdk` server, `@paddle/paddle-js` client, `takeoff-engine-backend/src/core/routes/billing.routes.ts`, `webhooks.routes.ts`, `services/pricingCatalog.service.ts`, `services/seatBilling.service.ts`, `config/paddle.ts`, frontend `core/lib/billing/paddle.ts`). General money rules: [`../payments/README.md`](../payments/README.md), duplicates: [`../security/double-execution.md`](../security/double-execution.md).

**Enforcement:** `test` / `review`.

## Paddle as Merchant of Record — what that means

- Paddle is the **Merchant of Record**: it handles payment methods, sales tax/VAT, invoicing, fraud/chargebacks, and buyer-side support. You set prices in Paddle, sell through Paddle, and Paddle pays out.
- You still own: the product/pricing catalog mapping, entitlement/credit logic, your refund policy + `legal/README.md` pages, the customer portal entry point, receipts email, and reconciling your DB with Paddle.
- **Never compute tax, store card data, or build your own invoicing** — Paddle's hosted checkout/invoices are the source. Show Paddle's prices from its API, not hardcoded amounts.
- Digital goods: Paddle handles checkout inside the app/web; mobile apps still use StoreKit/Play Billing for in-app digital goods (`../mobile/ios.md`, `../mobile/android.md`).

## Configuration and environments

- **Server SDK:** `@paddle/paddle-node-sdk` `new Paddle(apiKey, { environment: Environment.production | Environment.sandbox })`, chosen from an explicit `PADDLE_ENVIRONMENT` (default `sandbox`; production only when explicitly set — a misconfigured staging must never hit live). Tests inject a fake via a `getPaddleClient()`/`setPaddleClientForTesting` seam; never instantiate the real client inside route logic.
- **Secrets:** server `PADDLE_API_KEY`, `PADDLE_WEBHOOK_SECRET` (webhook signature verification), checkout signing secret for `custom_data` signatures — all from env/Infisical/secret manager, never in client env, never logged. The client only gets the **public** `VITE_PADDLE_CLIENT_TOKEN` (or Paddle.js token) and the environment name.
- **Price IDs in config:** map semantic plan keys to Paddle price IDs via env (`PADDLE_PRICE_ID_STARTER_MONTHLY`, `…_ANNUALLY`, `PRO_*`, `ENTERPRISE_*`, `PADDLE_PRICE_ID_EXTRA_SEAT_MONTHLY`, `…_ANNUALLY`) with documented legacy fallbacks (`PADDLE_PRICE_ID_STARTER` etc.). Code references keys, not raw `pri_…` strings; missing price IDs should make checkout respond with a clear `400`/`503`, not a silent wrong price.
- **Environment parity:** the environment name returned by `/billing/config` drives the client environment; prod client token ↔ prod server key. Never mix sandbox token with production API key.
- Validate configuration at startup or first use: missing API key/webhook secret/client token produce explicit errors (`billing service unavailable`), not crashes deep in a request.

## Pricing catalog (server-owned, cached)

Takeoff Engine serves a validated catalog instead of letting the client read Paddle:

- **Fetch prices from Paddle** (`paddle.prices.get(priceId)`) for every plan/interval/seat price at request time on cache miss; validate each price: `status === 'active'`, `billingCycle.interval`/`frequency` matches the plan's expected interval (month/year), a supported currency, and quantity min/max (e.g. seats) as expected. Reject/503 if a price ID is invalid or inactive.
- **Cache with TTL** (~5 min) + a **serving margin** (~10 s) before `expiresAt`, so a snapshot doesn't expire in flight between the server and the browser's clock (the client validates `expiresAt`); single-flight the refresh (`pending` promise) and back off on failure (~30 s) instead of hammering the API; request timeout (~8 s).
- **Expose** `{ currencyCode, prices: Record<string, number>, fetchedAt, expiresAt }` where amounts are in **major units** computed from Paddle's minor-unit strings via a currency-aware helper (`minorUnitsToAmount(raw, currency)` — handles zero-decimal currencies like JPY). Never `amount / 100` blindly.
- **Frontend:** fetch the catalog from the API, render localized price/period from it, re-fetch on expiry, show a clear "pricing unavailable — retry" state on 503. Never hardcode plan prices or currency in components, docs, or the prerendered HTML (prerendered pricing pages can inline the build-time catalog as `window.__PRERENDER_PRICING__` and seed the client from it, `../frontend/seo.md`).
- Display **monthly vs annual** per billing interval from the catalog; annual price is the per-year price; show equivalent savings only if calculated from catalog data.
- When adding a plan/seat/interval: add env price IDs, catalog field, validation expectation, tests (`paddleCatalogFixture.ts`), and UI.

## Checkout flow (server creates, client opens overlay)

1. **Server `POST /billing/create-checkout`** (auth required, billing-mutation guard/duplicate-submit protection):
   - Resolve the requested plan id + billing interval + additional seats **server-side**; reject non-billable combos (`assertBillableCheckout`), negative/huge seat counts.
   - **Block a second checkout when the user already has a live subscription** — a second Paddle checkout would open a parallel subscription and bill twice; tell the user to change plan instead (`change-plan`) or use the portal.
   - Build items from config price IDs (`buildCheckoutItems` → `[{ priceId, quantity }]`, extra seats as their own price item with `quantity = additionalSeats`), plus a `priceId` for single-item fallback.
   - Attach `custom_data`: internal `userId` **plus a server-signed `checkoutSignature`** (`signCheckoutUser(user.id, checkoutSigningSecret)` — HMAC over the user id). This is the only way the webhook can trust the user link from checkout: Paddle.js `custom_data` is editable in the browser, so an unsigned user id is untrusted input.
   - Return `{ priceId, items, customData, environment }` — never the API key, never a server-computed entitlement.
2. **Client** (`@paddle/paddle-js`):
   - `initializePaddle({ environment, token: clientToken, pwCustomer: { id: 'ctm_…' } , eventCallback })` once (singleton); the customer id is only pushed if it starts with `ctm_` (never send internal user id/email); update via `paddle.Update({ pwCustomer })` after subscribing rather than re-initializing (`Paddle Retain` needs it for cancellation flows).
   - `paddle.Checkout.open({ items, customer: { email }, customData, settings: { displayMode: 'overlay', theme, successUrl } })`; `custom_data` values must be strings (serialize booleans/numbers, drop null/undefined); `customer.email` only when it looks valid.
   - **Event names vary by Paddle.js version:** treat `checkout.completed`, `checkout.payment.successful`, `transaction.completed` as success; `checkout.closed` as close; log `checkout.error`/`checkout.warning`. On success, **refresh entitlement from your server** (subscription may still be `trialing`/pending) — don't switch UI to "Pro" from the client event alone.
   - Show price, interval, trial terms, renewal terms, and links to Terms/Privacy/Refund policy before or within checkout; `/billing/config` loads the client token/environment; when the token is missing, fail with a clear UI message, not a silent mock in production.
3. **No mock checkout in production:** a `mock-activate`/`mock-webhook` path exists only for dev/tests and must be `requireAuth` + `requireAdmin` with an explicit non-production guard. Never expose admin/mock billing routes to normal users.

## Webhooks — signature, IP allowlist, dispatch, state

`POST /api/webhooks/paddle` (Takeoff Engine pattern):

1. **Raw body only:** route uses `express.raw({ type: 'application/json' })` (not the JSON parser) so the signature is computed over the exact bytes; parse JSON only after verification. Don't mount global JSON parsing on this path.
2. **IP allowlist first (defence in depth):** Paddle publishes webhook source ranges at `GET https://api.paddle.com/ips` (`data.ipv4_cidrs`/`data.ipv6_cidrs`). Fetch, cache, and refresh the list on expiry — **never hardcode** ranges; normalize IPv4/IPv6 (brackets, zone id, IPv4-mapped IPv6), check range membership with inclusive bigint bounds; reject non-allowlisted deliveries before signature verify; if the list is unavailable, decide fail-closed vs log-and-continue explicitly and audit it. Run behind a trusted proxy config so `req.ip` is the real peer.
3. **Signature verification:** call the SDK's `paddle.webhooks.unmarshal(rawBody, webhookSecret, signatureHeader)` (`Paddle-Signature` header), await it, catch synchronous + async failures; reject missing/invalid with `400` and no state change. Never hand-roll HMAC parsing.
4. **Dispatch by `event_type`** (`eventType`/`event_type` camel/snake variants both appear):
   - Subscription lifecycle: `subscription.created`, `subscription.activated`, `subscription.updated`, `subscription.trialing`, `subscription.resumed`, `subscription.canceled`, `subscription.past_due`, `subscription.paused` → apply subscription state.
   - `transaction.completed` → send receipt email only. **Entitlements come from `subscription.*` events**, because transactions can be partial/proration charges and `subscription.*` events carry the full item state.
   - Other events: log and acknowledge `200 { received: true }` — no crash, no retry loop. Don't 500 on unsupported types.
5. **Resolve the target user safely:** first match by `paddle_subscription_id` already linked on the user (subscription link wins); otherwise accept `custom_data.userId` **only if `checkoutSignature` verifies** against the signing secret. No verifiable link → log warning, ignore (200), never guess by email.
6. **Apply idempotent, order-safe state:** statuses limited to `active | trialing | past_due | paused | canceled` (unknown status → warn + ignore). Build updates from items (tier + additional seats via price IDs), `renewsAt` (`next_billed_at`), `customerId`, `subscriptionId`, `cancelsAtPeriodEnd` (`scheduled_change.action === 'cancel'`), event timestamp (`updated_at`/`occurred_at`). `applyPaddleSubscriptionState` must reject **stale events** (older than current state) and **conflicts with a newer live subscription** — log and ignore without regressing. This is the duplicate/out-of-order protection: Paddle retries and events can arrive out of order.
7. **Acknowledge fast; fail loudly on real failure:** respond `2xx` once processed; return `5xx` on transient DB failures so Paddle retries (never silently drop a billing change); process heavy side effects (emails) asynchronously and catch/log their errors without failing the webhook. Keep handlers idempotent end-to-end.
8. **Seat sync:** after a state update that changes `seat_limit`, sync the organization's owner max seats (`OrganizationModel.syncOwnerMaxSeats`) in the same handler; otherwise seats/entitlements drift from billing.
9. **Scheduled downgrade deferral:** when a downgrade was scheduled client/server-side (recorded as `scheduled_tier` + `scheduled_change_effective_at`), an `active`/`trialing` `subscription.updated` for the old paid tier must **not** apply the scheduled lower tier early — `shouldDeferScheduledDowngrade(...)` checks the recorded schedule and billing period start; while deferred, keep the current paid tier and its base seats. Without this, users lose paid features the moment they schedule a downgrade.

## Plan changes, seats, cancel/restore, portal

- **Upgrades:** `paddle.subscriptions.update(subscriptionId, { items, prorationBillingMode: 'prorated_immediately', onPaymentFailure: 'prevent_change' })` — immediate effect, Paddle charges the prorated difference; if Paddle fails, revert local state and surface the error (don't leave the DB claiming the new tier).
- **Downgrades:** record the schedule locally **before** calling Paddle (`scheduleDowngrade({ targetPlan, additionalSeats, effectiveAt })` with `effectiveAt = nextBilledAt || currentBillingPeriod.endsAt || subscription_renews_at`), then update Paddle with `prorationBillingMode: 'do_not_bill'` so it takes effect at next renewal with no charge/credit now. If the Paddle call fails, restore the previous scheduled fields and return the error. Tell the user the effective date and that they keep the current plan until then (and send the scheduled-downgrade email).
- **Upgrade while a downgrade is scheduled:** first restore the paid-for plan in Paddle, then apply the upgrade so proration is computed from what the customer actually paid this period.
- **Downgrade preview:** `POST /billing/downgrade-preview` shows what changes (tier limits/seats) at period end without mutating anything.
- **Seats:** extra seats are a separate price item with quantity; base seats per tier from `TierLimits`; `POST /billing/update-seats` validates the requested seat count against policy (`billingSeatPolicy`, org capacity), updates Paddle items, and syncs the org seat limit; keep the same tier while adjusting seats; handle failures atomically (local + Paddle agree).
- **Cancel:** `POST /billing/cancel-subscription` cancels at **period end** by default (Paddle scheduled cancel; keep access until period end, set `cancels_at_period_end`); support immediate cancel only when the product/policy requires it (refund policy); send cancellation email; never silently downgrade mid-period without telling the user.
- **Restore/resume:** `POST /billing/restore-subscription` clears a pending cancel (`subscription.resumed`/update without scheduled change), sends restored email; verify against Paddle state before confirming.
- **Customer portal:** `GET /billing/customer-portal` loads the live subscription from Paddle and returns Paddle's hosted management/update-payment URL (`managementUrls.updatePaymentMethod`/portal URL); never construct portal URLs client-side or cache them; error clearly when there's no active subscription.
- **Codes/promos:** `POST /billing/redeem-code` uses `preventDuplicateSubmits()` and validates/records redemption atomically; promos in Paddle (discounts) are configured there, not implemented in app code.

## Credits, usage, and receipts

- Tier limits live server-side (`TierLimitsModel`); free/trial export credits (`FREE_EXPORT_CREDITS`, `trial_uses_remaining`) are separate from paid subscription entitlements; entitlements/credits change only from verified subscription state or atomic server actions (`security/double-execution.md`), never from client events or `transaction.completed`.
- Low-credit alert email when a user crosses the threshold (idempotent: send once per threshold/period, not on every decrement).
- Subscription lifecycle emails: receipt (`transaction.completed`), cancellation scheduled, subscription restored, low credit — rendered from templates, with Paddle's invoice number/PDF/receipt URL, amounts from `totals.total` minor units via `minorUnitsToAmount(raw, currency)`, and sent best-effort without breaking the webhook.
- Plan/login/name in emails resolved from the server user record and tier from price-ID mapping; no PII/secrets in logs.

## Refunds, disputes, and reconciliation

- Refunds are issued in Paddle (dashboard/API) per the Refund & Cancellation Policy (`../legal/README.md`); if refund/chargeback events are handled, treat them like a subscription state change (idempotent, order-safe) and revoke/adjust entitlements accordingly.
- Reconciliation: verify local subscription/tier/seat state matches Paddle for a sample of accounts (`scripts/core/verify-paddle-live.ts` exists for live checks); alert on drift, webhook failures, or signature/allowlist rejections; keep `PADDLE_ENVIRONMENT`/price-ID config checked at deploy.
- Health: distinguish "Paddle API down" (catalog 503, checkout 503, change-plan error with user message) from app errors; surface a retryable UI state (`web/README.md` non-happy states).

## Testing (required for Paddle changes)

- **Webhook unit tests** (`paddleWebhook.test.ts`, `webhooks.routes.test.ts`): missing signature → 400; invalid signature → 400; valid signature → dispatch; raw body used (not parsed JSON); unknown event type → 200 ignored; DB failure → 500 (retryable); duplicate delivery applies once; stale event older than current state ignored; conflicting newer live subscription ignored; scheduled-downgrade deferral keeps paid tier.
- **IP allowlist tests** (`paddleIpAllowlist.test.ts`): IPv4/IPv6 ranges, brackets/zone ids, IPv4-mapped IPv6, not-allowlisted rejected, list-unavailable behaviour, caching/refresh.
- **Signature helper tests**: checkout-signature verify (valid/invalid/tampered user id), custom_data user id ignored without valid signature; linked subscription id takes precedence.
- **Catalog tests** (`billing.pricing.routes.test.ts`, `catalogPricing.vitest.tsx`, `paddleCatalogFixture.ts`): cache hit/expiry, serving margin, single-flight, inactive/wrong-interval price rejected, zero-decimal currency conversion, 503 on unavailable with no hardcoded fallback prices.
- **Billing route tests**: create-checkout blocks when a live subscription exists; items/price IDs built server-side; no client-supplied price/plan trusted; change-plan upgrade `prorated_immediately` vs downgrade `do_not_bill` + schedule recorded before Paddle call + rollback on failure; upgrade-after-scheduled-downgrade restores paid plan first; update-seats validation/policy; cancel at period end; restore; portal URL from subscription; redeem-code duplicate guard; mock routes admin-only and non-production.
- **Integration/manual:** Paddle **sandbox** with test cards and dashboard webhook simulator; verify receipt email on `transaction.completed`; test trial → active, past_due, paused, canceled, resumed; test plan change proration; never use live keys in tests or CI.

## Paddle-specific pitfalls

- Trusting `custom_data.userId` from the browser without verifying `checkoutSignature` — anyone can edit it and attach another user's subscription.
- Treating `transaction.completed` as the entitlement grant (partial proration charges, renewals, etc.) instead of `subscription.*` state.
- Hardcoding prices or `amount / 100` (zero-decimal currencies; Paddle sends minor-unit **strings**).
- Not blocking a second checkout while a live subscription exists → two Paddle subscriptions billing the customer.
- Ignoring event ordering/staleness or duplicate retries; not returning 5xx on DB failure (dropped billing changes).
- Applying a scheduled downgrade immediately when `subscription.updated` legitimately reports the lowered tier — or forgetting to defer, or not restoring the paid plan before upgrading from a pending downgrade.
- Missing raw-body parser on the webhook route, hardcoding Paddle IP ranges, or mounting global JSON middleware on it.
- Forgetting `onPaymentFailure: 'prevent_change'` on immediate upgrades, or leaving local state changed when Paddle rejects the update.
- Not syncing organization seats after `seat_limit` changes; seat counts added as quantity on the wrong price item.
- Using server `PADDLE_API_KEY` in the browser or a sandbox client token against production; mock/admin routes reachable in prod.
- Building portal URLs client-side or ignoring Paddle's `managementUrls`.
- Not handling `past_due`/`paused`/`canceled` states in entitlements (user keeps Pro after cancellation or loses it while `past_due` grace applies).
- No Paddle Retain (`pwCustomer` `ctm_…`) wiring → cancellation flows/retention offers never trigger.

## Checklist

- [ ] Server SDK configured per `PADDLE_ENVIRONMENT`; secrets only server-side; client uses public token + environment from `/billing/config`; price IDs from env keys.
- [ ] Catalog fetched from Paddle, validated (status/interval/currency/quantity), cached with TTL + serving margin + single-flight + timeout, amounts converted currency-aware; UI renders from catalog, 503/retry state, no hardcoded prices.
- [ ] Checkout created server-side (auth + duplicate guard + block existing live subscription + items/price IDs server-built + signed `custom_data`); client overlay with `pwCustomer`, string custom_data, success events refresh entitlement from server.
- [ ] Webhook: raw body, IP allowlist from `/ips` (cached, normalized), SDK signature verify, user resolved by subscription link or verified signature, statuses validated, event timestamp staleness + live-subscription conflict guard, scheduled-downgrade deferral, seat sync, 2xx/5xx semantics, unhandled types ack'd.
- [ ] `transaction.completed` sends receipt only; entitlements/credits from verified subscription state; emails best-effort; low-credit alert idempotent.
- [ ] Plan change: upgrade `prorated_immediately` + `prevent_change` + local rollback on failure; downgrade schedule recorded first + `do_not_bill` + rollback; restore paid plan before upgrade from pending downgrade; preview endpoint mutation-free.
- [ ] Seats via separate price quantity + policy + org sync; cancel at period end + email; restore + email; portal URL from Paddle `managementUrls`.
- [ ] Refunds handled per policy via Paddle; reconciliation script/alerting for state drift; webhook failures/alerts monitored.
- [ ] Tests cover signature/IP allowlist/catalog/checkout guards/plan change/seat/cancel/restore/duplicate/stale/conflict/mock-route guards; sandbox manual pass done.
