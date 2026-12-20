# Adapter: Express + Supabase/Postgres Backend (Takeoff Engine backend)

For `takeoff-engine-backend`: Express 4 on Node 22/TS (native TS execution via `node src/server.ts`), Postgres via Supabase (`pg` + `@supabase/supabase-js`), JWT + bcrypt auth, Paddle billing, `node --test` tests, PGlite for DB tests, Infisical for secrets. Baseline: `api/`, `security/`, `payments/`, `database/`, `parsers/`, `observability/`.

## Toolchain and commands

- Node `>=22.18 <25` (from `package.json` `engines`), TS run directly by Node (`node src/server.ts`, nodemon in dev) and `tsc --noEmit` for typecheck. No build step for dev; typecheck in CI.
- Scripts (use these, don't invent): `dev`/`dev:local` (Infisical / env), `start`, `typecheck`, `lint` (oxlint), `test` (node --test `tests/**/*.test.ts`), `test:routes`, `test:ai`, `test:integration` (DB), `db:init`, `verify:paddle-live`.
- Secrets via Infisical (`infisical run --env=…`) in dev/prod scripts; CI uses repo secrets; never in code or `.env` committed (`security/README.md`).
- Tests run against **PGlite** (`@electric-sql/pglite`) for SQL-parity/integration; schema changes need `test-schema-parity`-style checks and `db:init` verified.

## Code layout and conventions

- Entry `src/server.ts` → `src/app.ts` wires middleware in order. **Middleware order matters and is security-relevant:** helmet → cors → body parsers (size-limited) → cookie parser → request id/logging → auth → rate limit → csrf (cookie-auth routes) → input validation → route handlers → error handler. Don't reorder without understanding (`security/csrf.md`).
- Existing middleware to reuse (don't reinvent): `middleware/auth.ts`, `roleAuth.ts`, `csrf.ts`, `duplicateSubmitGuard.ts`, `concurrencyLimit.ts`, `rateLimit.ts`, `inputValidation.ts`, `errorHandler.ts`. New routes must opt into the right chain.
- Controllers in `src/core/controllers/*` per domain; config in `src/core/config/*` (env, db, paddle, supabase, swagger) with startup validation — missing required env should fail fast, not default to insecure values.
- Constants/limits in `src/core/constants/*` (`inputLimits.ts` for size caps — reuse, don't hardcode new numbers).
- All DB access via the `pg` pool helpers/config; parameterised queries only; helpers return typed rows; no raw SQL string building. Supabase client only for Supabase-specific features (auth/storage) if used — keep one access pattern per concern.
- Zod/validators at the boundary (`inputValidation.ts`); plan/entitlement logic server-side (Paddle catalog + server state); price from server catalog, never client.
- Error handling: throw/next to `errorHandler` → standard error envelope with code + request id; no stack/SQL in responses (`api/README.md`, `observability/README.md`).
- Swagger (`swagger.ts`) docs are generated; keep route annotations accurate (`api/versioning.md`).

## Security specifics

- **Auth:** JWT verification with the expected algorithm/issuer/secret from env (never `decode`), `auth` middleware on all protected routes; `roleAuth` for admin/role checks; per-object ownership (`user_id`) in every query — IDOR tests (`security/multi-tenancy.md`, `security/pitfalls.md`).
- **CSRF:** existing `csrf.ts` applies to cookie-based routes; API token routes don't need it — never disable globally. CORS allow-list from env (`cors` config), credentials only for allowed origins.
- **Duplicates/idempotency:** `duplicateSubmitGuard.ts` + Paddle idempotency/verified webhooks + unique constraints for entitlements/credits. Webhook handler verifies Paddle signature over the raw body, dedupes event ids, processes async or fast-acks, and is replay-safe (`security/double-execution.md`, `payments/README.md`). Never double-grant credits on retried webhooks.
- **Rate/concurrency limits:** `rateLimit.ts` + `concurrencyLimit.ts` on auth, email, import, AI, export routes; caps per user first, IP secondary (`api/rate-limiting.md`).
- **Uploads/imports:** validate extension + magic bytes + size before `papaparse`/`xlsx` parse; per-file limits from `inputLimits.ts`; parser fixtures + invariants (`parsers/README.md`, `security/file-uploads.md`). Formula-injection neutralisation on exports.
- **Headers:** helmet enabled; HSTS/CSP/noSniff in prod; `Cache-Control: private, no-store` for authenticated responses.
- **Secrets/client:** service-role Supabase key and DB credentials stay server-side; only anon/public keys ever reach the frontend build.

## Data and jobs

- Postgres migrations/init via `scripts/core/init-db.ts` and SQL files — schema changes are expand/contract, parity-tested, with `database/performance.md` lock/timeout rules.
- Transactions for multi-step writes (credits, subscriptions, import batches); atomic conditional updates for one-time claims; statement/lock timeouts set on the pool.
- Long work (LLM parsing, PDF/docx generation, email sends) runs in background/queue-ish paths with timeouts and idempotency keys; progress polling endpoint for long imports.

## Testing

- `node --test` with `tsx`/native strip-types: unit tests for validators, pricing/catalog, auth helpers, parsers; route tests with supertest-style HTTP against `app` with mocked auth/external calls; DB integration tests on PGlite for SQL/constraints/migrations.
- Money paths: webhook signature accept/reject, duplicate delivery, out-of-order, idempotency replay, one active subscription constraint.
- AI/import: fixture evals (`scripts/product/run-ai-fixture-eval.ts`, `tests/product/ai/**`) — deterministic math off-model (`ai/llm-features.md`).
- `test:integration` requires DB env; CI runs typecheck/lint/unit; run integration + `verify:paddle-live`/sandbox when touching billing.

## Top pitfalls for agents

1. Adding a route without `auth`/`roleAuth` or skipping ownership checks in the SQL `WHERE`.
2. Reordering middleware in `app.ts` (csrf/helmet/cors/body limits) or bypassing `duplicateSubmitGuard`.
3. Trusting Paddle webhook body without raw-body signature verification; granting credits/entitlements without event-id dedupe.
4. String-built SQL or interpolated identifiers/sort params.
5. New `/api/**` call to a paid provider without timeout/budget/rate limit.
6. Hardcoding limits/prices instead of using `constants/inputLimits.ts` and the server catalog.
7. Editing generated Swagger/dist artifacts or schema without `db:init`/parity tests.
8. Putting a secret into client-visible config or logging request bodies with tokens.
