# Adapter: NestJS + Firebase Admin Backend (TesselMap backend)

For `tesselmapper-backend`: NestJS 11 + TypeScript, Firebase Admin (Firestore/Auth/Storage), Zod validation, LLM structured map generation (Anthropic Claude via OpenRouter), Paddle billing, Vitest unit tests + Playwright e2e, Infisical secrets. Baseline: `api/`, `security/`, `payments/`, `ai/llm-features.md`, `observability/`.

## Toolchain and commands

- Node 22 (per `@types/node`/engines), Nest CLI 11, TypeScript 5.8 strict. `npm run build` (`nest build` → `dist/`), `start:dev` (Infisical + watch), `start:prod` (`node dist/main.js`).
- Commands: `typecheck`, `test` (vitest), `test:e2e` (Infisical + Playwright config), seeds `seed:plans` / `seed:test-users` (dev/staging only, never prod blindly).
- Module aliases `#*` map to `dist/*.js` — imports use `#billing/...` style where configured; don't add competing path aliases.
- Secrets via Infisical in scripts; env validated at bootstrap (`@nestjs/config` + Zod schema — fail fast on missing required config).

## NestJS architecture conventions

- Feature module per domain (`billing`, `maps`, `auth`, `users`…): controller (HTTP only, thin) → service (business logic, injectable) → repository/provider (Firestore/Storage/LLM/Paddle adapters). No Firestore calls in controllers.
- DTOs validated with **Zod** (project uses `zod`, not class-validator) via a ZodValidationPipe/factory; return typed DTOs, never raw Firestore documents (they leak internal fields; map explicitly).
- Config via `ConfigService` with validated schema; no `process.env.X!` scattered in services. Feature flags/limits as config constants.
- **Guards** for auth (`FirebaseAuthGuard` verifying ID tokens with `firebase-admin` `verifyIdToken` — check revocation on sensitive ops), `RolesGuard` for admin; **default-deny**: global guard + `@Public()` decorator only on explicitly public routes. Never trust uid/role/plan from body — derive uid from the verified token; plan/entitlements from server DB.
- **Interceptors/middleware:** request-id + structured logging interceptor, error-mapping filter (AppExceptionFilter → standard error envelope; no stack traces to clients), timeout interceptor on LLM/HTTP calls, rate-limit guard (per-user/uid + per-IP fallback), idempotency for mutating billing routes.
- Pipes: Zod validation + `Parse*Pipe` for params; CORS configured with explicit origins from env (`app.enableCors`); Helmet; `app.setGlobalPrefix('api')` consistent with frontend client.
- Firestore: reads/writes scoped by uid/org with security rules as defence in depth; transactions/batches for multi-doc invariants; composite indexes documented/committed (`firestore.indexes.json`) — new queries need index entries; avoid unbounded queries (pagination + `limit`); `FieldValue.serverTimestamp()` for timestamps, UTC everywhere (`database/README.md`, `database/performance.md` applies, adapted).
- Storage: paths `users/{uid}/...` or `orgs/{id}/...`; download URLs signed server-side after ownership check; validate type/size on upload (`security/file-uploads.md`).

## Billing (Paddle) and idempotency

- Server is source of truth: `plans.catalog.json` (billing module) defines price/plan ids; client sends plan **id**, server resolves price; Paddle checkout/transaction created server-side with idempotency key.
- Webhooks: verify Paddle signature over raw body (raw-body parser/route config for the webhook path only), dedupe by event id (Firestore doc id = event id or unique key), compare event timestamp to ignore stale, process fast/asynchronously, grant credits/entitlements idempotently (`security/double-execution.md`, `payments/README.md`). Tests: duplicate delivery, out-of-order, replay, signature reject.
- Entitlements enforced server-side on every gated route (guard/service), one active subscription per user enforced server-side; reconciliation/seed scripts are dev-only and idempotent.

## LLM map generation

- Prompts/versions/eval fixtures in repo; structured JSON output validated by Zod schema, malformed output rejected/repaired explicitly (`ai/llm-features.md`).
- Deterministic code owns math/geometry/data transforms; the model returns structured map specs (regions/values/labels), validated and rendered by the frontend.
- Untrusted inputs (place names, user prompts, uploaded data) treated as data — delimited in prompt, injection-resistant instructions, output never executed/interpolated into HTML/SQL.
- Per-user quotas + concurrency caps + timeouts + provider spend cap; cache deterministic generations; log token cost per request without PII; OpenRouter model/version pinned and recorded in eval output.
- Confidence/validation failures route to a clear error or review state, not silent empty maps.

## Testing

- **Vitest** unit tests for services, Zod schemas, pricing/catalog, entitlement logic, LLM response validation (mock provider responses incl. malformed/truncated); controllers via Nest `Test.createTestingModule` + supertest.
- Firestore: in-memory/fake or emulator where possible; avoid tests that depend on live project; mock Firebase Auth (`verifyIdToken`) with test tokens; verify guard denial and default-deny.
- **Playwright e2e** (`test:e2e`) for end-to-end with the frontend against a seeded test env; payments in Paddle sandbox; never prod keys.
- Billing/webhook tests required: signature, dedupe, replay, entitlement idempotency, plan-tampering rejection.

## Top pitfalls for agents

1. Firestore query missing uid/tenant filter → cross-user data leak; returning raw Firestore docs in API responses.
2. Relying on frontend checks or client-supplied uid/plan; route not using the global auth guard.
3. Paddle webhook without raw-body signature verification or event-id dedupe → double credits/subscriptions.
4. Unvalidated `any`/untyped JSON from LLM or request body; bypassing Zod schema.
5. Unbounded Firestore queries / missing index definitions / N+1 per-document reads.
6. New LLM call without timeout/quota/concurrency cap/cost logging; prompt change without eval fixtures.
7. Using `npm run seed:*` against prod or leaving dev-only scripts with prod credentials.
8. Editing `dist/` (generated) or `plans.catalog.json` without updating the server-side enforcement and tests.
