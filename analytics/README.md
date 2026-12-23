# Analytics and Measurement

How we measure whether the product works without collecting data we do not need, without lying to ourselves, and without shipping a tracker that gets us sued.

**Enforcement:** `review` / `ci` (event-name lint, PII-pattern check on event props) / `test` (consent gating, no-tracker-without-consent) / `manual` (dashboard review).

## Principles

- **Measure a decision, not a mood.** Every event exists because someone will look at it and do something differently. If no decision names the metric, do not collect the event.
- **Deploy is not the finish line.** A feature is finished when it is live, usable, and someone is watching the one number that would tell us it broke (signup conversion, import success rate, checkout completion, error rate). Wire that metric before shipping the feature.
- **First-party over third-party.** Prefer server-side events in our own database or a first-party endpoint; add a third-party analytics tool only when the privacy doc lists it as a processor and the purpose justifies it.
- **No PII in analytics, ever.** No emails, names, phone numbers, street addresses, IP-derived precise location, free-text user content, file names, prompt text, or tokens in event names, props, URLs, or page paths. User identity is an opaque internal id (`user_id`) or a hashed id, scoped to the tool.
- **Consent gates tracking, not core product events.** Product events needed to run the service (account created, subscription started, invoice paid) are server-side and lawful as contract/legitimate interest; marketing/analytics cookies, pixels, and session replay load only after consent where consent is required, and respect Global Privacy Control (`../privacy/README.md`).
- **One source of truth per number.** Pick where a metric is computed (database query or one analytics tool) and do not quote a second, different figure for the same thing in a deck, a landing page, or a review.

## Event taxonomy

- **Naming:** `object_action` in snake_case, past tense for things that happened (`proposal_signed`, `import_completed`, `checkout_started`), present-tense noun for state (`plan_active`). One naming convention for the whole company; no spaces, no camelCase, no per-feature prefixes invented ad hoc.
- **Required properties:** `event`, `occurred_at` (UTC ISO 8601), `user_id` or `anonymous_id` (opaque), `app` / `surface`, `release` or version, and for web events `path` (route pattern, not full URL with query).
- **Optional properties:** a small typed allowlist per event (plan, feature flag, step number, result enum). New property = a reviewed change to the schema, not a free-text dump.
- **Banned properties:** anything matching the PII patterns (email, phone, address, IP, token, `prompt`, `message`, `content`, `filename`, `search_query` with free text unless scrubbed).
- **Document it:** keep the event schema in the repo (`docs/analytics-events.md` or a validated TypeScript/JSON schema) so the event is defined once and the lint/validation can read it.
- **Server-first for money and auth:** signup, login, subscription, refund, cancellation, seat changes, and payment failures are recorded server-side from the trusted system (Paddle webhook, database row), not from a browser pixel that ad-blockers drop and users can fake.

## What to track by product type

- **Landing page:** page view (consent-gated if cookie-based), CTA click (named by destination), demo-video play / pause / watch-through, pricing view, signup start. Do not track scroll depth as a "success" metric; it is noise.
- **Signup and activation:** `signup_started`, `signup_completed`, `email_verified`, first meaningful action (`first_import_completed`, `first_proposal_created`), time-to-first-value. Activation = the user got the outcome, not that they clicked around.
- **Paid features:** `checkout_started`, `checkout_completed` (from the Paddle webhook), `subscription_canceled`, `refund_issued`, `promo_redeemed`; reconcile analytics against the billing system weekly — the billing system wins.
- **Core workflow:** start, step completion, success/failure with an error code enum (not a raw message), retry, abandonment step.
- **Errors:** count by route and status class in the server logs/metrics (`../observability/README.md`); do not duplicate stack traces into analytics.

## Dashboards and reviews

- **One page per audience:** owner/operator dashboard (revenue, active paid accounts, signup→paid conversion, churn, failed payments, error rate, uptime); product dashboard (activation, core workflow completion, feature adoption). No 40-tile wall of graphs.
- **Every alert and metric has an owner and a threshold.** A number nobody looks at is deleted after a month.
- **Weekly 15-minute review:** what moved, why (one hypothesis), what to change next. Write the note down — a metric review without a written decision is entertainment.
- **No vanity metrics** on the website or in reviews: registered users without activation, page views without conversion, "impressions", cumulative totals that only go up. Report rates and cohorts, not totals.
- **No fake or placeholder numbers** anywhere — not in demo screenshots, not in decks, not in the CI fixture, not in a seed script that lands in production.

## Implementation checklist

- [ ] Event schema file in the repo with typed properties; lint rejects unknown event names and banned property keys.
- [ ] Analytics provider (if any) listed in the privacy doc with data sent, region, retention, DPA, and consent category.
- [ ] Consent banner (where required) blocks analytics/marketing scripts until accepted; declining is as easy as accepting; GPC honoured.
- [ ] No PII in URLs, event names, props, referrers, page titles, or error messages sent to analytics.
- [ ] Server-side events for auth, billing, and core outcomes; browser events only for UI intent.
- [ ] Bots and internal traffic filtered (server-side user-agent/known IP ranges or a signed `internal` flag, not by client-supplied query param alone).
- [ ] One owner dashboard, reviewed weekly, with written decisions; unused events removed.
- [ ] Tests: consent blocks scripts before opt-in; event prop validation rejects email/phone/token-shaped values; server events fire once per action (idempotent with `../security/double-execution.md`).

## Anti-patterns

- Loading Google Analytics/GTM/Meta Pixel/Hotjar "temporarily" before a privacy policy exists or before consent — a launch-blocker, not a shortcut.
- Copy-pasting an entire user object, form payload, or LLM prompt into an event "so we can look later".
- Calling an API route as an analytics event from the browser without auth — it is an unauthenticated write endpoint and a spam target.
- Session replay recording passwords, card fields, or messages; replay tools must mask inputs by default and be consent-gated.
- Reporting a different conversion number in the pitch deck than in the billing system.
