# DDoS and Abuse-Resistance Standards

How to keep a small-team app up and cheap when someone (or a bot) floods it. Covers volumetric/transport attacks, HTTP floods, slowloris, API/AI cost-draining abuse, and the layered defenses that fit this account's stacks — static sites on GitHub Pages, Express + Postgres/Supabase on a small droplet (`takeoff-engine-backend`), NestJS + Firestore (`tesselmapper-backend`), Paddle webhooks, Discord bots.

**Enforcement:** `review` / `manual` (infra) + `test` (rate-limit/abuse behavior).

## Threat model — what actually hits you

- **Volumetric L3/L4 floods** (UDP/ICMP/SYN floods, DNS/NTP reflection) — saturate the pipe upstream. You cannot absorb these on a 1–2 GB droplet; only the edge provider/CDN can.
- **HTTP request floods (L7)** — thousands of requests/second to `/`, `/api/*`, login, search, expensive GETs. Plain botnets, residential proxies, or "scrapers" you didn't ask for.
- **Slowloris / slow-POST** — many connections held open with partial headers/bodies, exhausting connection workers or DB pools with tiny bandwidth.
- **Cache-bypass floods** — overwhelming origin by adding random query strings (`?x=123`), cookies, headers, or hitting uncached routes (search, OG image generation, API).
- **Application-amplification** — one cheap request triggering expensive work: LLM calls, PDF/docx generation, image processing, CSV/XLSX parsing, password hashing (bcrypt/Argon2), fuzzy search, DB scans without index/limit, email/SMS sends, webhook fan-out. **This is the real danger for a small app** — an attacker can burn your AI spend and CPU with a handful of requests.
- **Credential stuffing / account spray** — login/register/reset endpoints hammered with username/password lists; also SMS/email bombing using your reset form as the sender.
- **Scraper/crawler abuse** — bulk scraping pricing/content, pulling every public route, or AI scrapers ignoring `robots.txt`.
- **Webhook spam** — fake filler to your Paddle/webhook endpoint to make you verify signatures + write logs/DB; or replaying real events you already processed (`security/double-execution.md`).
- **Cost attacks** — burning provider quotas (email, SMS, LLM, storage egress, Paddle API) via unthrottled endpoints; GitHub Pages/Cloudflare free tier abuse is usually their problem, Supabase/Firebase/LLM bills are yours.
- **DDoS as distraction** — flood the front while probing auth/admin/upload bugs or racing payments. Keep security monitoring separate from uptime monitoring.

## Layer 0 — put the edge in front (the only thing that stops a real flood)

- **Never expose the origin IP directly for public web traffic.** Put Cloudflare (or an equivalent CDN/WAF: Fastly, Cloudflare free plan is sufficient to start) in front: DNS proxied (`orange cloud`), TLS terminated at the edge, origin firewall only allows the provider's egress ranges. If the origin IP leaks (email headers, historical DNS, subdomains, CI logs), rotate it.
- **Firewall the droplet:** `ufw`/iptables default-deny inbound except 80/443 (ideally only from Cloudflare's published ranges) and SSH from trusted IPs/keys; admin panels not publicly exposed; disable unused services; keep the OS patched. On DO, enable Cloud Firewall/DO firewall in front of the droplet as a second boundary.
- **Cloudflare features that matter:** Bot Fight Mode / Super Bot Fight Mode, WAF managed rules, a **rate-limiting rule** at the edge (per IP/route, e.g. `/api/*` 60 req/min, `/login` 10 req/min burst 5), "Under Attack Mode" for emergencies, caching for static/`GET` assets, Always Use HTTPS + HSTS, Security Level, challenge on suspicious ASNs, block countries/ASNs if your users don't come from there (careful with false positives).
- **Static frontends** (GitHub Pages/Cloudflare Pages/Netlify): you don't run the origin, so the platform absorbs volumes — keep them static/SSG where possible; no unauthenticated server-side render or API on a narrow pipe. Don't put the Express API behind a static site host except via a proxied API domain.
- **Hide infrastructure details:** no version headers (`X-Powered-By`, detailed `Server`), no debug stacks, no public status showing origin IP, error pages generic. Minimise public subdomains that point at the same origin (they bypass per-hostname rules and leak the IP).
- **DDoS protection must be active before the attack** — you cannot turn on a proxy during an outage on a small droplet without downtime.

## Layer 1 — server hardening (cheap, essential)

- **Timeouts everywhere:** Node `server.headersTimeout`/`requestTimeout`/`keepAliveTimeout` (Express behind proxy: set above the proxy's idle timeout, not huge), reverse proxy `client_body_timeout`/`client_header_timeout`/`send_timeout`; request body size caps (`express.json({ limit: '…' })`, multer limits); upstream fetch/LLM timeouts (`AbortController`) and abort on client disconnect.
- **Connection/worker limits:** bounded HTTP agent; don't hold a DB connection per request longer than needed; small connection pools with acquire timeouts; concurrency caps on expensive routes (`concurrencyLimit` middleware) and per-user job queues; cap concurrent LLM/import jobs globally and per user.
- **Cheap before expensive:** reject invalid payloads (400/413/422) before auth hashing/DB/LLM; validate size/type/magic bytes before parsing files; cache computed responses (ETag/Cache-Control) and never generate on GET if it can be cached; don't run scrypt/bcrypt on unauthenticated requests with unbounded rate.
- **Fail closed on overload:** circuit-breaker/`503` + `Retry-After` for downstream (Supabase/Paddle/LLM) when error rate or latency spikes; queue with bounded backlog and shed load rather than time out everything; disable non-essential features (OG generation, exports, AI) under load.
- **Database resilience:** statement/lock timeouts, `idle_in_transaction_session_timeout`, pagination + `LIMIT` enforced, no unindexed full-table scans on public routes, Postgres connection pool capped below max_connections; Supabase: enable connection pooling (pgbouncer needed for serverless), RLS as defence; Firestore: quotas + `limit()` on queries, avoid fan-out reads per request.
- **Logging under attack:** don't log every request body/headers; sample access logs; cap log size/rotation; rate-limit/aggregate error logs so a flood doesn't fill the disk or blow log costs; keep security events (auth failures, webhook rejects, admin actions) at full fidelity.
- **Health/readiness split:** `/healthz` cheap and uncached; don't put expensive DB queries behind a probe that the provider hits every 5s; separate `/status` for humans.
- **Dependency/resource safety:** limit file upload size and archive expansion, cap CSV row counts and XLSX cells (`parsers/README.md`), cap image dimensions and PDF page counts; kill runaway regexes (ReDoS, `security/injection.md`); cap AI prompt/output tokens and per-user spend (`ai/llm-features.md`).

## Layer 2 — per-route abuse controls (Express/NestJS)

Order matters — cheap checks before expensive work:

1. **Edge rate limit** (Cloudflare/WAF) — first line, stops most floods before they reach Node.
2. **Request ID + logging** — before handlers; sample under load.
3. **Body-size / content-type / parser limits** — reject huge or wrong-shaped requests early (`413`/`415`).
4. **Auth** (`auth`/guards) — derive user; global guard default-deny (Nest) or `requireAuth` per route (Express).
5. **Rate limit per identity:** authenticated → per `user_id` (and org/seat); unauthenticated → per IP + route (behind Cloudflare use the real client IP from trusted `CF-Connecting-IP`, never trust lone `X-Forwarded-For` from clients). Use sliding-window/token-bucket with a shared store (Redis/Postgres/Cloudflare KV); if using in-memory, remember it resets on restart and isn't shared across instances — acceptable only single-instance as a coarse guard, never the only limit.
6. **Route budgets:** separate buckets per class — auth/login/register/reset (tight, e.g. 5–10/min/IP + lockout/backoff + CAPTCHA after failures), email/SMS send (per user + per IP + daily caps), imports/exports (per user concurrency + daily), AI (per user tokens/day + global spend cap), search (per user, cache), webhooks (IP allowlist + signature + idempotency; never rate-limit to the point of dropping provider retries — `payments/paddle.md`, `security/double-execution.md`).
7. **Concurrency/queue caps:** per-user and global in-flight limits for expensive work; reject with `429`/`503` + `Retry-After` instead of queueing unboundedly; idempotency keys/dedupe on mutations (`security/double-execution.md`).
8. **Response:** `429 Too Many Requests` with `Retry-After` and `RateLimit-Limit/Remaining/Reset` headers (RFC 9457-style error body, `api/README.md`), no stack/identifier leakage. Queue/backoff rather than instant lockout on login (account-lockout DoS is a risk: don't let an attacker lock a victim's account by failing logins — use per-IP+per-account progressive delays/CAPTCHAs).
9. **Cost guards:** per-user daily quotas, per-provider budget alerts/hard caps (LLM, email, SMS, Supabase/Firebase usage), kill-switch env flag to disable expensive features; monitor spend velocity, not just monthly totals.
10. **WAF rules for known junk:** block requests with absurd/invalid `Content-Length`, missing `Host`, wrong HTTP methods on static paths, scanner paths (`/.env`, `/wp-admin`, `/phpmyadmin`, `*.php`), bad user-agents (empty/known-scanner), and optionally non-browser UA on HTML routes; return `403` quickly.

Implementation notes for this stack:

- `takeoff-engine-backend` already has `rateLimit.ts`, `concurrencyLimit.ts`, `duplicateSubmitGuard.ts`, `inputLimits.ts` — extend those rather than adding a second limiter library; route-level limits live alongside the route (like the webhook allowlist/signature chain) and are covered by route tests.
- `tesselmapper-backend`: a global `RateLimitGuard` (per uid from verified token, per IP fallback) + Nest `ThrottlerModule`/custom store; LLM generation endpoints need a dedicated per-user/day quota + global concurrency cap + spend counter; Firestore-based counters need atomic increments/transactions (not read-then-write).
- Discord bots (`bots/README.md`): Discord rate-limits you and will ban abusive bots — handle `429`/`Retry-After`, per-guild/per-channel queues, cap message volume per event, don't ack/retry storms.
- Static forms (no backend): rely on the form provider's captcha/limits; don't post directly to an SMTP/API key from the browser.

## Layer 3 — detection, response, and recovery

**Monitor what an attack looks like before you need it:** requests/sec + bytes/sec (edge + origin), p95/p99 latency, 5xx rate, 429 rate, active connections, CPU/mem/swap, DB connections/query time, provider spend/usage, queue depth, auth failure rate. Alerts on deviation (p95 latency spike, 5xx > baseline, edge requests/sec × N, LLM/email spend velocity). A tiny droplet also dies from memory pressure — watch swap/oom.

**Incident runbook (in order):**

1. **Confirm** — edge dashboard (is it edge-blocked or origin?), origin logs/metrics, which routes/ASNs/countries/UA; distinguish real traffic spike from attack.
2. **Engage the edge** — raise WAF/rate-limit strictness temporarily, enable Under Attack Mode / managed challenge, block top offending ASNs/countries/UA, block routes under attack (e.g. disable AI/search for 30 min with a feature flag), enable extra caching.
3. **Protect the origin** — if origin IP is hit directly, firewall to provider ranges, rotate the IP if leaked; scale up/out only briefly (do not out-spend an attacker; you're billed hourly on a droplet), or move behind the proxy if not already.
4. **Shed load gracefully** — feature flags off for expensive paths, queue effectively closed with `503`+`Retry-After`, static maintenance page at the edge while auth/billing stay up if possible; never let the DB pool get exhausted by retries.
5. **Protect money** — check Paddle/LLM/email usage, pause non-essential spend, verify webhooks still processed in order/idempotently (attacker traffic doesn't bypass signature/allowlist — `payments/paddle.md`). Confirm no duplicate grant/charge.
6. **Communicate** — a short status note if the outage affects users; no public technical details during an active attack (don't tell the attacker what worked).
7. **Recover & review** — after: root-cause timeline (traffic pattern, what blocked it), tune rules, add missing limits/timeouts, load-test the fix, check bills, confirm no data/entitlement corruption from retries, update this checklist.

**Abuse is not only fire-and-forget:** scrapers crawl for weeks, credential stuffers return; keep rules in place, review 429/403 logs weekly during suspicious periods, and block by ASN/behavior rather than chasing individual IPs.

## Testing and verification (don't wait for the attack)

- **Unit/integration tests for limits:** a route test that fires `N+1` requests and expects `429` + `Retry-After` + `RateLimit-*`; per-user vs per-IP buckets (verified uid taken from token, forged `X-Forwarded-For` ignored); expensive routes reject before work starts; per-user concurrency cap returns `429`/`503` instead of processing; body over limit → `413`; slow/cut client doesn't leave work running (abort handling); quota counters atomic under parallel requests (no over-grant); webhook path still accepts valid provider retries when under the general rate limit.
- **Edge config as code where possible:** Cloudflare rules/Terraform in the repo (or documented in `ops/README.md`) so a new deploy doesn't drop them; confirmed enabled in the dashboard.
- **Load test a preview/staging origin, never production:** ramp concurrent connections and RPS until you find the knee (CPU, DB pool, p95 latency), with and without cache; a small k6/autocannon/vegeta script + expected ceiling documented in `ops/README.md`. Test slowloris (curl with tiny header chunks) and large bodies. Test under load with `prefers` normal users unaffected — auth/billing still work when AI is disabled.
- **Abuse drills:** wrong signature flood on webhook → 400 fast, no DB writes beyond none; login spray → 429/progressive delay and no account-lockout storm; public search → cached; huge CSV upload → rejected early and origin not OOM; check logs didn't fill disk/leak stack traces; monitor cost dashboards after the drill.
- **After every incident: add the specific test.**

## Privacy and legality notes

- Don't keep raw IPs/logs longer than needed for security; hash or truncate where possible, document in the privacy policy (`privacy/README.md`). IP-based blocking/geo controls can affect real users — keep an appeals/error-report path, and don't bake discriminatory blocks (e.g. whole countries as a default for a global product) into app code without a deliberate decision.
- Captchas/challenges must be accessible and not break keyboard users (`accessibility/README.md`); don't put Turnstile only in JS-only flows without fallback.
- Terms/AUP should prohibit abusive automated access; don't rely on them as a technical control.

## Checklist

- [ ] Origin IP hidden; Cloudflare/CDN proxied in front with TLS, HSTS, WAF managed rules, Bot Fight/managed challenge, and edge rate-limiting rules live before launch; firewall allows only proxy + trusted admin.
- [ ] Origin `ufw`/DO firewall default-deny; no admin/debug ports public; OS/deps patched; `X-Powered-By` off; error pages generic; OS/database limits/timeouts set.
- [ ] Server timeouts (`headersTimeout`, `requestTimeout`, `keepAliveTimeout`, proxy timeouts), body-size limits, and bounded concurrency set; slowloris and huge-body requests rejected.
- [ ] Per-route buckets: auth (tight + progressive delay + captcha, no victim lockout), email/SMS (user+IP+daily), imports/exports (concurrency+daily), AI (per-user tokens/day + global spend cap + kill switch), search (cache), webhooks (IP allowlist + signature + idempotency, not silently rate-limited).
- [ ] Limits keyed by verified user id where authenticated, real client IP behind proxy otherwise; shared store (not just in-memory) if more than one instance; `429` + `Retry-After` + `RateLimit-*` headers + standard error body.
- [ ] DB: pool capped, acquire/statement/lock timeouts, indexed + `LIMIT`-ed public queries, Postgres idle-in-transaction timeout / Supabase pooling, atomic counters for quotas.
- [ ] Logging sampled/capped/rotated; security events kept; resource caps on uploads/parsers/images/PDF/AI prompt+output; provider budget caps and alerts.
- [ ] Monitoring+alerts on RPS/bytes/p95/5xx/429/connections/CPU/mem/swap/DB/pool/spend/queue; health endpoints cheap; status/runbook documented and rehearsed.
- [ ] Failure modes graceful: feature flags to disable AI/exports/search, circuit breaker/`503`+`Retry-After`, bounded queues, static maintenance page option.
- [ ] Tests: 429 behavior, forged-IP resistance, pre-work rejection, concurrency caps, atomic quotas, webhook retry compatibility, load test + slowloris/large-body drill run on staging; edge rules documented/as-code.
- [ ] Incident runbook followed when hit: confirm → edge rules/Under Attack → protect origin/rotate IP → shed load → protect spend/payments → communicate → review, tune, add test.
- [ ] PR checklist item: "Does this new route/feature have rate limits, timeouts, size caps, and a cost ceiling?"
