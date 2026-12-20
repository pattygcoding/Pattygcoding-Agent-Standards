# Common Security Pitfalls and Correct Approaches

A catalogue of the mistakes that show up most often in AI-written and hand-written web code — beyond the dedicated deep dives ([`csrf.md`](csrf.md), [`xss.md`](xss.md), [`injection.md`](injection.md), [`double-execution.md`](double-execution.md), [`multi-tenancy.md`](multi-tenancy.md), [`file-uploads.md`](file-uploads.md), [`supply-chain.md`](supply-chain.md)). Each entry: the pitfall, why it's dangerous, and the correct approach.

**Enforcement:** `review` / `test` / `ci`.

## How to approach security work (the method)

1. **Identify trust boundaries** for the feature: browser ↔ API, API ↔ DB, API ↔ third-party, user A ↔ user B, user ↔ admin, server ↔ filesystem/cloud metadata.
2. **Default deny.** New endpoints require auth explicitly; new fields are not writable unless whitelisted; new origins/tags/paths are not allowed unless listed.
3. **Never trust the client.** Prices, plan ids, roles, tenant ids, user ids, redirect targets, file paths, quantities, "isVerified", hidden fields — all re-derived server-side.
4. **Authorise every object access** on the server, not just the route.
5. **Validate input at the boundary** against a strict schema (types, ranges, lengths, enums, unknown fields rejected); treat client validation as UX only.
6. **Encode output for its context** (SQL params, HTML escape, shell args, header CR/LF rejection, URL scheme checks).
7. **Assume retries/duplicates/concurrency** — see [`double-execution.md`](double-execution.md).
8. **Fail closed** with a generic error; log details server-side with a request id, never return them.
9. **Least privilege** for DB roles, API keys, cloud/service accounts, filesystem, browser cookies.
10. **Defence in depth:** headers/CSP/rate limits/audit logs/short token lifetimes even when the primary check exists.
11. **Write the abuse test** with the feature: unauthorised, cross-tenant, forged fields, replay, oversized, injection payload.
12. **Document deviations** (why a risky choice was made) in a comment or PR note.

## Authentication and sessions

| Pitfall | Correct approach |
| --- | --- |
| Rolling your own password hashing/crypto ("sha256(salt+password)") | Use the framework/provider (Argon2id/bcrypt/scrypt via a maintained lib) or delegate to Firebase/Auth0/Clerk; never custom crypto |
| Sessions never expire / never rotate | Short-lived sessions + idle/absolute timeout; rotate session id on login and privilege change (prevents session fixation); invalidate server-side on logout/password change |
| Logout only deletes the client token | Revoke/delete the server session or refresh token family; clear cookies (`Max-Age=0`); remove cached user data |
| Cookies missing flags | `HttpOnly; Secure; SameSite=Lax|Strict`; `__Host-` prefix where possible; scoped `Path`; never session tokens in `localStorage` if cookies are viable |
| JWT `alg: none` / algorithm confusion / `jwt.decode` instead of verify | Verify signature with the expected algorithm/key (allow-list `algorithms`), verify `iss`, `aud`, `exp`, `nbf`, reject `none`/unexpected alg; use the library's verification API, never decode-then-trust |
| JWT claims trusted from the client (role, userId, tenantId, plan) | Derive permissions from the DB/server state; JWT claims can be stale — re-check sensitive permissions server-side; short expiry + revocation (`jti` denylist) for logout/password change |
| Long-lived tokens with no revocation | Short access token (5–15 min) + rotating refresh token; revoke refresh family on reuse detection/logout |
| Password reset / email verification tokens guessable or reusable | CSPRNG token (≥128 bits), hashed at rest, single-use with atomic claim, short expiry, invalidate other sessions on reset; no "security question"; don't reveal whether the email exists |
| Password reset token leaked in Referer/logs | `Referrer-Policy`, no third-party assets on reset pages, don't log URLs with tokens, token in URL only once and consumed on POST after an interstitial (link scanners — `web/README.md` §7) |
| MFA bypass via "remember this device" cookie without expiry/binding or fallback endpoint skipping MFA | Bind remember-device token to user+device secret, expire, allow revoke; every login path (API, social, recovery) enforces MFA; recovery codes single-use hashed |
| Account enumeration on login/register/reset/check-email | Same generic response + similar timing for existing/non-existing accounts; reset always says "if that address exists…"; rate-limit; registration doesn't say "email taken" unless product requires |
| Timing attacks on token/password comparison | Constant-time compare (`crypto.timingSafeEqual`) for tokens/HMAC/signatures |
| OAuth pitfalls | Exact `redirect_uri` allow-list, `state` (CSRF) validated, PKCE for public clients, no implicit flow, validate `id_token` signature/iss/aud/nonce, don't accept tokens from URLs in back-channel |
| "Trusted proxy" headers trusted from any client | Only trust `X-Forwarded-For`/`X-Forwarded-Proto`/`Host` from configured proxies; otherwise clients spoof IP (rate limits, audit logs, links) |
| Login form allows unlimited attempts | Per-account + per-IP throttling, exponential backoff, lockout/notification; see [`api/rate-limiting.md`](../api/rate-limiting.md) |
| SSO/social login auto-links accounts by email | Only link verified emails; handle missing email; unverified email → not linked |
| Admin/debug endpoints protected only by obscurity or UI | Explicit server-side role/policy check, disabled in prod builds, separate auth for admin if possible, audit log |

## Authorisation and business logic

| Pitfall | Correct approach |
| --- | --- |
| IDOR: `GET /orders/:id` returns any user's order | Scope queries by owner/tenant: `WHERE id = $1 AND user_id = $2`; 404 on no match (`security/multi-tenancy.md`) |
| Client controls the price/amount/plan/discount | Server recomputes price from server-side catalog + plan ids; never trust posted amounts, `discount: 100`, `plan: "enterprise"` |
| Negative quantities, zero/negative prices, huge quantities | Validate ranges server-side (`qty > 0`, max caps); recompute totals; free items require explicit admin grant |
| Privilege escalation via mass assignment (`role`, `isAdmin`, `credits`, `verified`) | DTO whitelist; never spread request body into models; set sensitive fields only in dedicated server code |
| Role check done in UI only, API open | Server middleware/guard + per-object check; default deny |
| Guessable resource ids + check only "exists" | Use unguessable ids (UUID/ULID) for public handles; still authorise per object; enumeration resistance |
| "Only admins can see the admin link" | The route itself checks role server-side; the link is cosmetic |
| State machine transitions unchecked (`shipped → refunded` from client) | Server validates allowed transitions from current state atomically (`double-execution.md`) |
| Business limits (free tier credits/exports) enforced in the client | Server-side counters/quota checks on every gated action; race-safe increments |
| Trial/abuse: unlimited free trials per email/IP | Verified email, device/IP throttling, server-side trial records, provider-side checks; accept some risk rather than over-blocking |

## Input, validation, and output

| Pitfall | Correct approach |
| --- | --- |
| Validation only on the client | Validate schema server-side at the boundary; client validation is UX |
| Schema validation with `additionalProperties`/unknown fields allowed | Reject or strip unknown fields; DTO allow-list; explicit `strict()` |
| Type coercion surprises (`"0"`, `null`, `[]`, `true` as strings) | Strict types/schemas, explicit casts, reject wrong types; beware loose equality |
| Relying on `Content-Type` header from client | Parse the body according to the endpoint's expected format; don't accept `text/plain` on JSON endpoints if cookie-auth (CSRF) |
| Trusting hidden form fields / query params for authorization context | Re-derive from session |
| Validation regexes with catastrophic backtracking / unbounded length | Length caps before validation; safe regexes or library validators; ReDoS-aware patterns (`injection.md`) |
| Accepting arbitrary URLs (redirects, images, webhooks) | Allow-lists per sink (`xss.md` URL rules, `injection.md` SSRF rules, `web/README.md` §5 redirects) |
| HTML in text fields rendered raw later | Escape on output everywhere; sanitise only when HTML is a product requirement |
| Error messages echo user input unescaped | Escape/omit; generic messages (`xss.md`) |
| Stack traces, SQL errors, internal hostnames in production responses | Generic error envelope with `code` + `requestId`; detailed logs server-side only |
| Debug mode/`DEBUG=True`/source maps in production | Explicit prod config check; disable debug/verbose errors; upload source maps privately if needed |
| Directory listing / exposed `.git`, `.env`, backups, `/graphql` playground in prod | Disable listings; block dotfiles; keep backups outside webroot; disable introspection/playground in prod |
| Unvalidated `Origin` header for CORS | Allow-list exact origins; no `*` + credentials; no reflecting arbitrary origins; test preflight response |

## Browser and transport hardening

| Pitfall | Correct approach |
| --- | --- |
| Clickjacking possible (no frame protection) | `Content-Security-Policy: frame-ancestors 'none'` and `X-Frame-Options: DENY` |
| No CSP / `unsafe-inline` everywhere | CSP per `xss.md`; report-only first; nonce/hash for scripts |
| `X-Content-Type-Options` missing (MIME sniffing) | `nosniff` on all responses |
| `Referrer-Policy` missing (leaks tokens in URLs) | `strict-origin-when-cross-origin`; avoid tokens in query strings where possible |
| HSTS missing / HTTP allowed | HTTPS everywhere, HSTS on apex (with `includeSubDomains` when ready), redirect HTTP→HTTPS |
| Sensitive responses cached by browsers/proxies/CDN | `Cache-Control: private, no-store` for authenticated/personalised data; CDN bypass or vary by auth |
| Third-party scripts unconstrained | Minimise embeds; CSP-limited sources; `integrity` SRI where supported; no analytics/tags without consent (`privacy/README.md`) |
| `postMessage` without origin check / `*` target with sensitive data | Exact origin allow-list both sides, schema validation (`xss.md`) |
| `window.opener` exposure on `target=_blank` | `rel="noopener noreferrer"` |
| Autocomplete/`autocomplete="off"` on payment fields relied upon for security | Security comes from provider hosted fields/PCI scope, not autocomplete |
| Redirect after login to arbitrary `next` | Internal-path validation (`web/README.md` §5) |

## Secrets, data exposure, and privacy

| Pitfall | Correct approach |
| --- | --- |
| Secrets in client bundle (`VITE_*`/`NEXT_PUBLIC_*`) | Only public config in client env; server secrets stay server-side; audit the bundle before release |
| Secrets committed then deleted in a later commit | Rotate the secret; history is public; scan with gitleaks/trufflehog in CI (`supply-chain.md`) |
| Secrets in logs/error trackers/sentry payloads | Redaction allow-list, no request bodies/headers logged, scrub before sending |
| Secrets in URL query (API keys, tokens) | Headers/body; if unavoidable, short-lived + referrer policy + not logged |
| PII over-collected / kept forever | Data minimisation + retention TTLs + delete path (`privacy/README.md`) |
| Verbose error pages to users | Generic message + request id; details to logs |
| `.env.example` with real values / test fixtures with real keys | Placeholders only; never real creds in tests |
| Backups/exports publicly accessible or unencrypted | Private storage, access-controlled, encrypted, short-lived signed URLs (`security/multi-tenancy.md` storage rules) |
| Over-sharing API responses (full user object incl. `passwordHash`, internal flags, other users' emails) | Response serialisers/DTOs per endpoint; never return the whole entity; field-level whitelist |
| Unnecessary `401` vs `403` distinction reveals resource existence | 404 for "not yours / not found" where appropriate |
| API keys with broad scopes / no rotation / shared | Least-privilege scoped keys, per-integration, rotatable, hashed at rest, shown once, revocable |
| Audit logs missing for sensitive actions | Append-only audit records for money/admin/authz changes (`payments/README.md`, `observability/README.md`) |

## Availability and abuse

| Pitfall | Correct approach |
| --- | --- |
| No rate limits on auth/expensive endpoints | Dedicated strict limits (`api/rate-limiting.md`) |
| Unbounded request sizes / array lengths / regex / pagination | Body/field/array/page-size caps; streaming limits; statement timeouts |
| Expensive work in the request path (LLM, PDF, large import) | Queue + worker; timeouts; concurrency caps; budget per user (`jobs/README.md`, `api/rate-limiting.md`) |
| No upstream timeouts/retries policy | Explicit timeout + bounded retries with backoff + circuit breaker where relevant; never infinite retry |
| Unbounded concurrency from the client (spam clicking, parallel requests) | Server concurrency limits + client in-flight guard; per-user queue |
| Missing global caps (spend, exports, signups per IP) | Global circuit breaker for paid providers; signup throttling; alerting |
| Error/exception messages reveal internals to attackers | Generic errors; detailed logs |
| No monitoring/alerting on security events (auth failures, 403 spikes, rate-limit rejections, webhook failures) | Metrics/alerts (`observability/README.md`); incident playbook (`ops/README.md`) |

## Deployment, configuration, and third parties

| Pitfall | Correct approach |
| --- | --- |
| Default credentials / admin/debug flags on in prod | Explicit prod config checklist; no default passwords; admin tools separate; fail startup if required secrets/config are missing |
| Staging/preview indexed by search engines | `noindex` + auth/basic-auth on staging; robots disallow |
| Dangling DNS/CNAME to unclaimed service (subdomain takeover) | Audit DNS records on host removal (ops); pin provider verification |
| Wildcard CORS / permissive CORS on internal APIs | Explicit allow-lists per environment |
| `trust proxy` misconfigured (rate limit bypass via XFF, secure cookies not set) | Configure trusted proxy hops correctly; test rate-limit keying behind proxy |
| Feature flags/impersonation toggled from client | Server-side admin-only, audited (`ops/README.md`, `security/multi-tenancy.md`) |
| Dependencies unpinned / untrusted Actions | Pin versions/SHAs; lockfile; review (`supply-chain.md`) |
| Backups untested / restore impossible | Restore drills (`ops/README.md`) |
| No security contact / vulnerability disclosure | `security.txt` or `security@` contact; respond to reports |

## Security review prompts (use on every diff)

1. What new trust boundary does this touch? What can an attacker control (body, query, headers, path, cookies, files, webhooks)?
2. Is every new endpoint authenticated and authorised **per object**? What happens with another user's/tenant's id?
3. Can the client influence price, role, tenant, ownership, or any server-owned field?
4. Is every value from user input validated to a schema and encoded for its output context (SQL/shell/HTML/URL/header/path)?
5. If this triggers a side effect (charge, email, grant, send, job): what happens if it runs twice, concurrently, or is retried? (`double-execution.md`)
6. What's logged — any secrets, tokens, PII, or raw request bodies? What does an error response reveal?
7. Any new dependency/script/Action/secret — reviewed and pinned? Any secret moved into client env?
8. Any new file upload/fetch/redirect/template/deserialisation — the relevant deep-dive rules applied?
9. Rate limits / size caps / timeouts on anything expensive or auth-related?
10. What tests prove the malicious cases fail (unauthorized, cross-tenant, forged field, injection payload, replay)? If none, the feature isn't done.

## Checklist (summary)

- [ ] Auth: provider-based, sessions expire/rotate/revoke, cookies flagged, tokens verified with expected alg/claims, no enumeration, MFA not bypassable.
- [ ] Authz: per-object scoping, server-derived roles/tenant, default deny, no mass assignment, no client-trusted prices/quantities/plans.
- [ ] Input/output: schema validation on server, unknown fields rejected, output encoded per context (SQL/shell/HTML/URL/header/path/CSV).
- [ ] Duplicates: idempotency keys + unique constraints for every side-effecting write; webhooks dedupe/replay-safe.
- [ ] Secrets/PII: none in client bundle/logs/errors/URLs; redaction; least-privilege keys; rotation path.
- [ ] Browser: HTTPS/HSTS, CSP, nosniff, frame-ancestors, referrer policy, no-store on private data, CORS allow-list, postMessage origin checks.
- [ ] Abuse: rate limits, size caps, timeouts, concurrency caps, global spend caps, monitoring/alerts.
- [ ] Config/deploy: prod flags safe, no debug/admin exposure, staging noindex, DNS/hosts audited, backups restore-tested, security contact.
- [ ] Review prompts 1–10 answered in the PR; abuse tests written and passing.
