# Security

Applies to every web app, API, and bot in the account. When a framework offers a safer default, use it; when you must deviate, leave a comment explaining the threat you considered.

## Secrets and configuration

- Never commit secrets: API keys, tokens, private keys, webhook URLs, `.env` files, credentials in test fixtures.
- Keep `.env` in `.gitignore`; commit an `.env.example` listing names only.
- Use the repo's secret store: GitHub Actions secrets, Infisical, or the host's secret manager. Read them from the environment at runtime.
- Rotate anything that has ever been pushed. Removing the commit is not enough.
- Client-side bundles are public — never put server secrets, admin keys, or privileged tokens in `VITE_*` / `NEXT_PUBLIC_*` variables.

## Authentication

- Use the platform's auth provider correctly (Firebase Auth, OAuth 2.1 + PKCE, session cookies). Don't roll custom password crypto.
- Passwords: never store, log, or email them; delegate to the provider's SDK. Enforce a sensible minimum (length over composition rules) and breach checks where available.
- Sessions: httpOnly, Secure, SameSite cookies; short-lived access tokens and rotating refresh tokens where applicable.
- MFA/passkeys supported where the product allows; never bypass them with a "remember this device" that weakens the flow.
- Logout invalidates the server session and clears client state.
- Rate-limit and lock out repeated failed logins; return generic failure messages to avoid account enumeration.

## Authorisation

- Enforce authorisation on the server for every request. UI hiding is UX, not security.
- Check ownership/tenant boundaries on every object access (IDOR protection) — never trust a client-supplied `userId`, `orgId`, or role. Full multi-tenancy guide: [`multi-tenancy.md`](multi-tenancy.md).
- Centralise permission checks (middleware/guard/policy) instead of scattering `if (user.role === …)` throughout controllers.
- Default deny: new endpoints require an explicit auth requirement.
- Admin routes and debug tooling are disabled in production builds.
- Validate redirect targets (`?next=`, `?returnTo=`) against an internal-path allow-list — open redirects on login flows are a classic (`web/README.md` §5).

## CSRF

> Full guide with threat model, framework notes, a working Express example, tests, and checklist: [`csrf.md`](csrf.md).

- For cookie-based sessions, protect state-changing requests (POST/PUT/PATCH/DELETE) with an anti-CSRF token (synchronizer token, double-submit cookie, or a framework's built-in CSRF middleware) and verify `Origin`/`Referer`.
- Set session cookies `SameSite=Lax` or `Strict`; `SameSite=None` requires `Secure` and a deliberate reason.
- Token-authenticated APIs (`Authorization: Bearer`) are not CSRF-vulnerable as long as the token is not stored in a cookie and not auto-attached by the browser.
- Don't accept `GET` for state changes. Never disable CSRF middleware to make a form work.
- For SPAs with a separate API origin, configure CORS with an explicit allow-list — never `*` with credentials.
- Webhooks: verify the provider's signature (HMAC) over the raw body and reject stale timestamps.

## XSS and output safety

- Escape by default (React does this). `dangerouslySetInnerHTML` / `v-html` / `innerHTML` require sanitised input (e.g. DOMPurify) and a code comment.
- Never build HTML by string concatenation from user input. Don't put user data in `href`/`src` without protocol checks (`javascript:` URLs).
- Validate and sanitise server-side; treat client validation as UX only.
- Markdown/rich-text renderers must disable raw HTML or sanitise it.

## Injection and input handling

- Parameterised queries / ORM bindings only — no string-built SQL. Same for shell commands (`execFile` with arg arrays, never `exec` with interpolation) and path handling (`path.resolve` + containment check).
- Validate request payloads against a schema (Zod, class-validator, Joi, Pydantic) at the boundary; reject unknown fields where the framework allows.
- Enforce size limits on bodies, file uploads, and array lengths. Validate file type by content, not just extension. See [`file-uploads.md`](file-uploads.md) for the full upload/export rules (magic bytes, archive bombs, formula injection, stored-file access).
- Never deserialise untrusted input (no `eval`, no pickle/yaml.unsafe_load on external data).

## HTTP and browser hardening

- HTTPS everywhere; HSTS on the apex domain.
- Security headers per site: `Content-Security-Policy` (no `unsafe-inline` where avoidable), `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `frame-ancestors 'none'` / `X-Frame-Options: DENY`, `Permissions-Policy` for unused features.
- Don't leak stack traces, SQL errors, or internal hostnames in production error responses.
- Caching: authenticated responses are `Cache-Control: private, no-store`.
- Third-party scripts are a supply-chain risk — load only what is needed, from pinned versions where possible.

## Dependencies and supply chain

> Full policy (new-dependency justification, licence allow-list, CVE triage, lockfile integrity, Actions pinning, SBOM): [`supply-chain.md`](supply-chain.md).

- Don't add a dependency for something the standard library or an existing dependency covers. Justify new dependencies in the PR.
- Pin GitHub Actions to a full commit SHA (with the version in a comment) for third-party actions; use `permissions:` blocks scoped to the minimum in every workflow (default `contents: read`).
- Don't run pull_request workflows from forks with repository secrets (`pull_request_target` is a red flag).
- Keep lockfiles committed; run `npm audit`/`pip audit` periodically and fix high/critical promptly.
- Review install scripts (`npm ci --ignore-scripts` in CI where the repo does that).

## Data handling and privacy

- Log no PII, tokens, passwords, full card numbers, or request bodies containing them. Redact in error tracking.
- Collect the minimum data needed; don't send PII to third parties without a reason.
- Payments: never handle raw card data — use the provider's hosted fields/checkout (e.g. Paddle, Stripe Elements).
- Encrypt secrets at rest and in transit; use the provider's key management for application-level encryption.
- Provide a delete path for user data that actually removes it.

## Bot and abuse resistance

- Rate limit auth, signup, password reset, email-sending, and expensive AI/LLM endpoints first.
- Cap per-user and per-IP usage; use provider-side quotas for paid APIs; queue and debounce work that can be abused.
- Return generic responses on login/reset to avoid enumeration; add delays/backoff on failures.

## Review checklist

- [ ] No secrets or `.env` in the diff; new config documented in `.env.example`.
- [ ] New endpoint: authenticated? authorised per object? validated input? rate limited?
- [ ] New form/state change: CSRF protected (if cookie-auth), validated server-side.
- [ ] Any raw HTML/URL/shell/SQL from user input is escaped or parameterised.
- [ ] Error responses don't leak internals; logs don't include PII or tokens.
- [ ] New workflow has minimal `permissions:` and pinned actions.
- [ ] New dependency justified, lockfile updated.
