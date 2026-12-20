# API Contracts, Versioning, and Breaking Changes

Rules for changing an HTTP/JSON API, SDK, or RPC surface that other code (your own frontend, another repo, a third party) depends on.

**Enforcement:** `ci` / `review`.

## Contract first

- Keep a machine-readable contract in the repo: OpenAPI/Swagger for REST, GraphQL schema, protobuf `.proto`, or TS types shared with the client. Generate docs/clients from it; don't let docs drift from code.
- **Contract drift check in CI:** validate the checked-in spec against the implementation (validators, `openapi-diff`, schema tests, or typed route tests asserting request/response shapes).
- Request/response validation at runtime against the contract (same schema) — the contract is enforced, not decorative.
- Publish example requests/responses and error bodies; clients should be generated or typed from the spec.

## Backward compatibility rules

Additive changes are usually safe; the following are **breaking** for existing clients:

- Removing/renaming a field, endpoint, parameter, enum value, or error code.
- Changing a field's type or semantics (string→number, nullability tightening, unit change, timezone change).
- Making a required request field newly required; making an optional response field disappear; changing defaults.
- Tightening validation (new max length, new format, new required header) on existing inputs.
- Changing status codes for the same outcome, or the error-body shape.
- Changing pagination defaults/order such that pages overlap or skip.
- Auth scope/permission changes, rate limits made stricter without notice.

**SAFE patterns** for evolving: add optional fields (clients must ignore unknown fields), add new endpoints, add new enum values only if clients are tolerant (document that they must handle unknown values), deprecate old fields alongside new ones, version the endpoint.

- Design clients defensively: ignore unknown fields, tolerate missing optional ones, handle unknown enum values. Server: never break these promises.
- Never reuse a field name for a different meaning.

## Versioning and deprecation

- Version public APIs in the path (`/v1/...`) or via a header; internal-only APIs may rely on coordinated deploys but still follow the compatibility rules.
- **Deprecation lifecycle:** announce → mark responses with `Deprecation: true` (RFC 9745) and `Sunset: <HTTP-date>` (RFC 8594) + `Link: <docs>; rel="deprecation"` headers → docs updated with migration guide → monitor usage of the deprecated path → remove after the sunset window and after traffic stops.
- Sunset windows: long enough for real clients (weeks/months for public; days for first-party consumers with advance notice). Never remove something the same day you mark it deprecated.
- Track deprecation usage (metric per route/version, identified client where possible) so you know when it's safe to remove.
- Changelog for every public API change, with migration notes for breaking ones.

## Error envelope and status codes

- One standard error shape across the API: `{ "code": "SNAKE_CASE", "message": "human readable", "details": {...}, "requestId": "..." }` (see `api/README.md`).
- `code` values are part of the contract: don't rename/reuse them; add new ones for new conditions. Clients branch on `code`, never on message text.
- Validation errors list field paths and reasons in `details`; 404 vs 403 choice documented and consistent (prefer 404 to avoid existence leaks unless the product needs 403).
- Always set `Content-Type: application/json; charset=utf-8`, consistent date format (ISO 8601 UTC), consistent id types (string), consistent null vs omit policy.
- Status codes used accurately (`201`+`Location` on create, `202` for async with status URL, `204` no body, `429` with `Retry-After`).

## Pagination and collection contracts

- Cursor-based pagination with opaque cursors; document `limit` max and default; stable ordering; `nextCursor` null at end.
- Document whether filters/sort are part of the cursor (cursor encodes them) so changing page params mid-iteration behaves predictably.

## Internal consumers and events

- The same rules apply to event/webhook payloads (versioned schema, additive-only changes, unknown fields tolerated) and to shared TypeScript types published between repos.
- When frontend and backend are in one repo, still avoid silent breaking changes: typecheck + contract tests on both sides.

## Testing and CI

- Contract tests: every endpoint has schema validation tests for success and error shapes (response matches spec), run in CI.
- `openapi-diff` (or equivalent) against the last released spec → fails on breaking change unless the PR explicitly includes a major version bump + migration note.
- Tests for: unknown field tolerance in clients; unknown enum handling; missing optional fields; pagination stability; deprecation headers present.
- Runtime validation rejects requests that violate the contract with the standard error envelope.

## Checklist

- [ ] Spec/schema checked in and validated against implementation in CI.
- [ ] Change classified as additive vs breaking; breaking changes only via a new version.
- [ ] New optional fields added instead of changing existing ones; no field reuse/retyping.
- [ ] Deprecation uses `Deprecation`/`Sunset`/`Link` headers, docs, usage metric, and a real sunset window.
- [ ] Error envelope + `code` registry updated; no renaming existing codes; status codes consistent.
- [ ] Pagination contract documented (cursor opaque, stable order, limits).
- [ ] Event/webhook payloads versioned additively.
- [ ] Contract tests + `openapi-diff` gate in CI; changelog/migration notes for consumers.
