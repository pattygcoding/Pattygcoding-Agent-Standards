# API Design and Protection

For HTTP/JSON APIs (NestJS, Express, Spring Boot, Firebase functions) and anything that talks to them.

## Contract first

> Full guide (backward compatibility, deprecation with `Sunset`/`Deprecation` headers, OpenAPI drift CI, error-code registry): [`versioning.md`](versioning.md).

- Validate every request against a schema (DTO + `class-validator`, Zod, Pydantic). Reject unknown fields or strip them deliberately.
- Keep request/response shapes typed and shared with the client where practical; don't hand-write types in two places.
- Use consistent JSON casing and envelope shape across endpoints in a project.
- Version public APIs (`/v1/...`) or make additive-only changes; breaking changes need a new version.

## Status codes and errors

- Use the right code: `201` on create, `204` on empty success, `400` malformed, `401` unauthenticated, `403` unauthorised, `404` absent, `409` conflict, `422` semantic validation, `429` throttled, `5xx` only for server faults.
- Error body is structured and stable: `{ "code": "RATE_LIMITED", "message": "…", "details": {…} }`. Clients should branch on `code`, not message text.
- Don't leak stack traces, SQL errors, or upstream responses in production errors.
- Validation errors list field-level details.

## Rate limiting

> Full guide with algorithms, keying, headers, per-stack implementation, LLM budgets, tests, and checklist: [`rate-limiting.md`](rate-limiting.md).

- Rate-limit every public endpoint, and be stricter on expensive or sensitive ones: auth, registration, password reset, email/SMS sending, file upload, AI/LLM calls, search.
- Key limits per authenticated user (or API key) first, with IP as a secondary layer. Use a shared store (Redis) when running multiple instances.
- Return `429` with `Retry-After` and `RateLimit-*` headers; document the limits.
- Combine algorithms: fixed-window or token bucket for general traffic, plus concurrency caps for long-running jobs.
- Add request size limits and pagination caps in addition to rate limits — they stop a single request from being expensive.
- For LLM endpoints: enforce per-user quotas and token budgets, cache deterministic results, and timeout upstream calls.

## Pagination, filtering, sorting

- Never return unbounded lists. Default page size with a hard maximum; cursor pagination for large or live datasets, offset only for small admin tables.
- Validate sort/filter fields against an allow-list (no arbitrary column names).
- Return stable ordering (tie-break by id) so pagination does not skip or repeat records.

## Idempotency and concurrency

- Mutating endpoints that charge, send, or create should accept an idempotency key and store its result for repeat calls.
- State transitions are guarded server-side (e.g. only `pending → paid`), not inferred from the client.
- Use database constraints/transactions for invariants rather than read-then-write races.
- Optimistic concurrency (`version`/`updatedAt` check) for edits prone to clash.

## CORS, caching, transport

- CORS: explicit origin allow-list, explicit methods/headers, `credentials` only when needed. Never reflect arbitrary origins.
- `Cache-Control` set deliberately per endpoint; personalized data is `private, no-store`. Endpoint cache table, ETag/304, CDN edge rules, server-side cache invalidation and stampede guards: [`../frontend/delivery.md`](../frontend/delivery.md) §6; scaling/caching/compression: [`../ops/scaling.md`](../ops/scaling.md).
- Gzip/Brotli responses; cap response sizes.
- HTTPS only; reject mixed content.

## Webhooks and integrations

- Verify signatures on inbound webhooks; use the raw body for HMAC checks.
- Make webhook handlers idempotent — providers deliver at least once and retry.
- Acknowledge quickly, process asynchronously; retry outbound calls with exponential backoff and jitter, and set timeouts on every HTTP client call.
- Never call external APIs without a timeout and a bounded retry policy.

## Observability

- Structured logs with request id, user id (not PII), route, status, duration; redact secrets.
- Health/readiness endpoints for services.
- Metrics for error rate, latency, and rate-limit rejections on user-facing services.

## Checklist for a new endpoint

- [ ] Schema validation on params/query/body, size limits in place.
- [ ] Auth + per-object authorisation enforced (see `security/`).
- [ ] Rate limit chosen and applied.
- [ ] Correct status codes and structured error body.
- [ ] Pagination bound / result size capped.
- [ ] Idempotent if it mutates money, sends messages, or creates resources.
- [ ] Timeouts, retries, and error mapping on any upstream call.
- [ ] Tests: happy path, validation failure, unauthorised, not-found, rate-limit behaviour.
