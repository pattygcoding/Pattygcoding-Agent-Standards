# Pattygcoding Agent Standards

A working guide for AI coding agents (Hermes, Claude Code, Codex, Copilot, …) contributing to Patrick Goodwin's projects under the `pattygcoding` GitHub account.

These are the defaults an agent should follow unless a repository's own README or config says otherwise. Every rule here exists because it prevents a real, recurring class of defect — not to add ceremony.

## How to use this guide

1. Read this file first, then open the category folder that matches the change you are about to make.
2. Treat each rule as a checklist item for your own diff before you open a pull request or push to `main`.
3. When a repo contradicts this guide (older code, different framework, explicit exception), the repo wins — but say so in the PR description.
4. If you learn a new lesson on a project, open a PR adding it here so the next agent starts smarter.
5. Drop the templates in [`configs/`](configs/README.md) into a repo (AGENTS.md, PR template, `.editorconfig`, lint snippet, CI policy script) so enforcement is automated instead of prose-only.

## Enforcement tags

Each rule in the detailed guides carries one of these, and the folder index notes which apply:

- **`ci`** — a workflow fails when the rule is broken (lint, test, policy check, size budget).
- **`test`** — a unit/integration/E2E test proves the rule.
- **`review`** — a human or reviewing agent checks it in the diff.
- **`manual`** — verified by a runbook/checklist step (rare; convert to an automated gate over time).

If a rule has no automated enforcement in a repo, say so in the PR instead of implying it's gated.

## Start here: task routing

| If your task is… | Read first |
| --- | --- |
| Any UI, page, component, style | `design/README.md`, `design/avoiding-ai-ui-slop.md`, `design/tokens.md`, `design/ux-principles.md`, `accessibility/README.md`, `frontend/README.md` |
| Micro-interactions, button feedback, open/close motion, touch targets, decision load, perceived speed | `design/ux-principles.md`, `frontend/performance.md`, `accessibility/README.md` |
| Landing page / hero / demo video / front-page "signature moment" (scroll effects, before/after) | `design/landing-effects.md`, `design/avoiding-ai-ui-slop.md`, `frontend/performance.md`, `accessibility/README.md` |
| Adding/changing user-facing copy or a locale | `i18n/README.md` |
| New endpoint, API change, validation, rate limits | `api/README.md`, `api/rate-limiting.md`, `api/versioning.md`, `security/README.md` |
| Auth, sessions, login, permissions, multi-user data | `security/README.md`, `security/pitfalls.md`, `security/login-and-signup.md`, `security/multi-tenancy.md`, `security/csrf.md` |
| Signup bot abuse, Google vs Apple sign-in, password reset limits, keys in client app, delete-account flow | `security/login-and-signup.md`, `api/rate-limiting.md`, `privacy/README.md`, `mobile/ios.md` |
| Auth/security bug or hardening pass | `security/pitfalls.md`, `security/xss.md`, `security/injection.md`, `security/double-execution.md` |
| Pre-launch audit of a quickly built / vibecoded app, or an app where the DB is reachable with the public key | `security/vibecoded-app-doors.md`, `security/README.md`, `database/row-level-security.md`, `security/file-uploads.md`, `security/login-and-signup.md` |
| Running an external program/CLI/script with any user or LLM input | `security/shell-execution.md`, `security/injection.md` |
| Passwords, tokens, hashing, encryption, randomness, JWT | `security/crypto.md` |
| Receiving or sending webhooks (signature, spoofing, replay) | `security/webhooks.md`, `security/double-execution.md`, `payments/paddle.md` |
| Size limits (uploads, bodies, archives, images, quotes) / rendering raw HTML | `security/file-uploads.md`, `security/xss.md` |
| DDoS / abuse / traffic spike resistance, staying up under flood, cost attacks | `security/ddos.md`, `api/rate-limiting.md`, `ops/README.md` |
| Red-team / blue-team subagent runs, picking attacker/defender roles, security exercise scope | `security/red-blue-teams.md`, `security/README.md` |
| SEO review, UX/UI design review, non-hostile specialist review runs | `reviewers/README.md`, `frontend/seo.md`, `design/README.md`, `writing/README.md` |
| LLM prompt injection / AI cost abuse / model tool misuse test | `security/red-blue-teams.md` (RT-11), `ai/llm-features.md`, `ai/pitfalls.md`, `security/ddos.md` |
| Account takeover paths: reset poisoning, email/phone change, OTP, OAuth, sessions | `security/red-blue-teams.md` (RT-12), `security/pitfalls.md`, `security/crypto.md`, `security/csrf.md` |
| Dependency/build/CI supply-chain review, public PR risk | `security/red-blue-teams.md` (RT-13), `security/supply-chain.md`, `git-and-ci/README.md` |
| Email spoofing, DMARC/SPF/DKIM, brand phishing, transactional mail abuse | `security/red-blue-teams.md` (RT-14), `email/README.md`, `security/webhooks.md` |
| Staff offboarding, admin audit trail, bulk export limits | `security/red-blue-teams.md` (RT-15), `security/multi-tenancy.md`, `database/row-level-security.md` |
| Chargebacks, card testing, trial/credit abuse, refund policy | `security/red-blue-teams.md` (RT-16), `payments/paddle.md`, `security/double-execution.md` |
| Public footprint review: leaked keys, subdomains, DNS, documents | `security/red-blue-teams.md` (RT-17), `security/pitfalls.md`, `web/README.md` |
| Domain/subdomain takeover, defacement, SEO hijack, DNS monitoring | `security/red-blue-teams.md` (RT-18), `web/README.md`, `git-and-ci/README.md` |
| Regulator/AI disclosure/cookie/auto-renew compliance pass | `security/red-blue-teams.md` (RT-19), `legal/README.md`, `privacy/README.md`, `payments/paddle.md` |
| Debug leftovers, environment drift, stale keys, open ports | `security/red-blue-teams.md` (RT-20), `ops/README.md`, `security/ddos.md`, `database/README.md` |
| Analytics, events, conversion tracking, dashboards | `analytics/README.md`, `privacy/README.md`, `observability/README.md` |
| Registrar, DNS, TLS, SPF/DKIM/DMARC, subdomain takeover, cert renewal | `web/domains-and-dns.md`, `email/README.md`, `security/accounts-and-access.md` |
| Business accounts, 2FA/passkeys, GitHub org, key rotation, offboarding | `security/accounts-and-access.md`, `ops/README.md`, `security/pitfalls.md` |
| Vulnerability disclosure, security.txt, safe harbour | `security/vulnerability-disclosure.md`, `legal/README.md` |
| LLM spend, model choice, caps, fallbacks, provider failover | `ai/costs-and-routing.md`, `ai/llm-features.md`, `api/rate-limiting.md` |
| Demand-letter / predatory-law-firm exposure check on the website (assets, FTC claims, privacy, accessibility) | `security/red-blue-teams.md` (RT-10), `legal/ip-and-copyright-safety.md`, `legal/README.md`, `privacy/README.md`, `accessibility/README.md` |
| Images, fonts, videos, music, product names, copyright/DMCA risk | `legal/ip-and-copyright-safety.md`, `legal/README.md` |
| Anything that charges money, grants credits, handles webhooks | `payments/README.md`, `payments/paddle.md`, `security/double-execution.md` |
| A write/action that could happen twice (submit, retry, webhook, job) | `security/double-execution.md` |
| File upload, CSV/XLSX import/export, parsing | `security/file-uploads.md`, `parsers/README.md`, `ai/llm-features.md` |
| LLM/AI feature or prompt change | `ai/llm-features.md`, `ai/agent-loops.md`, `ai/pitfalls.md` |
| Row Level Security (Postgres/Supabase), protecting tables/Storage/Realtime | `database/row-level-security.md`, `security/multi-tenancy.md` |
| Database schema, migration, slow query | `database/README.md`, `database/performance.md` |
| Background job, queue, cache, cron | `jobs/README.md`, `observability/README.md` |
| Email sending, newsletters, email footers | `email/README.md`, `web/README.md` §7 |
| SEO, OG cards, sitemap, prerender | `frontend/seo.md` |
| Performance, bundle size, WASM/worker limits | `frontend/performance.md`, `frontend/delivery.md` |
| Lazy loading, code-splitting chunks, image compression, minifying JS/CSS, CDN, caching API responses | `frontend/delivery.md`, `frontend/performance.md`, `web/README.md` §8 |
| Slow backend: load balancer, DB indexes, N+1, connection pooling, server-side cache, pagination, compress API payloads | `ops/scaling.md`, `database/performance.md`, `api/README.md` |
| Tests, E2E, visual regression, CI gates | `testing/README.md`, `testing/browser-e2e.md` |
| Commits, PRs, CI, deploy, rollback, repo settings | `git-and-ci/README.md`, `release/README.md`, `ops/README.md` |
| Logging, metrics, alerts, error tracking | `observability/README.md` |
| Privacy/consent/retention or legal pages | `privacy/README.md`, `legal/README.md` |
| Discord bot, webhook receiver, integration | `bots/README.md`, `security/double-execution.md` |
| README, docs, changelog, ADR | `docs/README.md` |
| A production incident | `ops/README.md` |
| A different stack (Rust/WASM, .NET/Blazor, Angular+Django, Kotlin Minecraft, Express+Supabase, NestJS+Firebase) | `adapters/<stack>.md` |
| iOS app (Swift/SwiftUI), Android app (Kotlin/Compose), or wrapping the web app (Capacitor/React Native) | `mobile/README.md` + `mobile/ios.md` / `mobile/android.md` / `mobile/cross-platform.md` |
| Writing copy, docs, README, PR/commit message, error text, emails | `writing/README.md` (+ `design/avoiding-ai-ui-slop.md` for UI copy) |
| Using AI to implement a change properly (not vibe coding) / reviewing AI output | `ai/proper-practice.md`, `ai/pitfalls.md`, `ai/agent-loops.md` |
| Prompting an agent well (meta-prompting, self-review, red-team, rule conflicts, turning failures into rules) | `ai/meta-prompting.md`, `checklists/*.json`, `evals/README.md` |
| Setting up a repo to use these rules | `configs/README.md` (`AGENTS.md`, PR template, CI policy script) |

## Categories

### Core web and app standards

| Folder | What it covers |
| --- | --- |
| [`accessibility/`](accessibility/README.md) | WCAG 2.2 AA, semantics, keyboard and focus behaviour, ARIA, motion and contrast |
| [`security/`](security/README.md) | CSRF, XSS, injection/SSRF, authn/authz, headers and CSP, secrets, input validation, duplicate execution/idempotency, common pitfalls — deep dives below |
| [`api/`](api/README.md) | Rate limiting, status codes, validation, pagination, idempotency, versioning |
| [`frontend/`](frontend/README.md) | React + TypeScript conventions, state, styling, error states, performance budgets, SEO |
| [`design/`](design/README.md) | UI layout, typography, fonts, colour and theming, tokens, components, motion, copy |
| [`i18n/`](i18n/README.md) | The English locale file (`en.json` or `en_us.json`, per repo) as the source of truth, placeholders, key naming, locale hygiene |
| [`testing/`](testing/README.md) | What to test, how to test it, E2E/visual regression, CI gates |
| [`database/`](database/README.md) | Schema changes, migrations, query safety, money and time data, performance and locking |
| [`reviewers/`](reviewers/README.md) | Non-adversarial reviewer teams: Amber specialist reviewers (SEO expert, UI/Figma designer who only screenshots + recommends mockups, accessibility auditor, performance auditor, analytics reviewer, copy editor, privacy/legal reviewer), team colours (amber/green/purple/white/gold/gray/orange), reviewer run rules |
| [`web/`](web/README.md) | Classic website weak spots: double-submits, timezones, non-happy states, mobile quirks, auth edges, history/deep links, email deliverability, cache invalidation; plus [`domains-and-dns.md`](web/domains-and-dns.md) (registrar, DNS, TLS, SPF/DKIM/DMARC, CAA, monitoring) |
| [`git-and-ci/`](git-and-ci/README.md) | Commits, branches, PRs, CI workflows, red-CI discipline, repo hardening, deploys |
| [`release/`](release/README.md) | Versioning, changelogs, tags/GitHub Releases, release checklist, staged rollouts, deprecation/sunsetting |
| [`docs/`](docs/README.md) | README rules, comments/docstrings, changelog format, architecture decision records (ADRs) |
| [`writing/`](writing/README.md) | Writing voice that doesn't sound AI-generated: banned phrases, replacements, UI/docs/commit/PR/error/email wording, rewrites, audit checks |
| [`mobile/`](mobile/README.md) | iOS (Swift/SwiftUI) first, Android (Kotlin/Compose), cross-platform (Capacitor/React Native/Flutter): HIG/Material, accessibility, Keychain/Keystore, StoreKit/Play Billing, APNs/FCM, privacy manifests/Data Safety, store review, tests/CI |
| [`bots/`](bots/README.md) | Discord bots, webhook receivers, integrations: tokens/intents, idempotent events, rate limits, permission checks, mention safety |

### AI, agents, and automation

| Folder | What it covers |
| --- | --- |
| [`ai/`](ai/README.md) | Agent harness and LLM features: [agent loops and stop conditions](ai/agent-loops.md), [prompts/parsers/confidence gating](ai/llm-features.md), [AI cost and model routing](ai/costs-and-routing.md), [common AI pitfalls](ai/pitfalls.md) |
| [`analytics/`](analytics/README.md) | Measurement and events: event taxonomy, no PII in analytics/URLs, consent-gated tracking, server-side money/auth events, dashboards with owners, no vanity/fake metrics |
| [`observability/`](observability/README.md) | Structured logs, correlation ids, PII redaction, metrics/SLOs, alerts, error budgets |
| [`ops/`](ops/README.md) | Incident response, rollback vs forward-fix, feature-flag kill switches, postmortems, runbooks |

### Product domain

| Folder | What it covers |
| --- | --- |
| [`parsers/`](parsers/README.md) | CSV/XLSX/PDF ingestion invariants: locale numbers, subtotal dedupe, addenda, sign preservation, deterministic math, fixtures |
| [`payments/`](payments/README.md) | Billing and webhook reconciliation: idempotency, signatures, minor units, subscription/credit state machines, Paddle/Stripe |
| [`jobs/`](jobs/README.md) | Caching, queues, background jobs: at-least-once, DLQ, backoff/jitter, locks, graceful shutdown |
| [`email/`](email/README.md) | Email compliance: physical postal address (CAN-SPAM), opt-out, GDPR/CASL, deliverability edge cases |
| [`privacy/`](privacy/README.md) | Consent gating, DSAR export/delete, retention TTLs, processor disclosures |
| [`legal/`](legal/README.md) | Legal pages and disclosures: privacy policy, terms, acceptable use, refunds/cancellation, cookie policy, disclaimers, accessibility statement, DPA/subprocessors, wiring + versioning |

### Adapters and machine-readable configs

| Folder | What it covers |
| --- | --- |
| [`adapters/`](adapters/README.md) | Stack overrides: [Rust→WASM](adapters/rust-wasm.md), [.NET/Blazor](adapters/dotnet-blazor.md), [Angular+Django](adapters/angular-django.md), [Kotlin Minecraft](adapters/kotlin-minecraft.md), [Express+Supabase](adapters/express-supabase.md) (Takeoff backend), [NestJS+Firebase](adapters/nestjs-firebase.md) (TesselMap backend) |
| [`configs/`](configs/README.md) | Copy-paste `.editorconfig`, PR template, AGENTS.md template, SECURITY.md, dependabot.yml, lint rules, CI policy check script |

## Deeper guides

- [`design/avoiding-ai-ui-slop.md`](design/avoiding-ai-ui-slop.md) — anti-slop UI guidance: restrained visual design, no AI gradients, no emojis, typography/font choices, the five UI states, writing copy without buzzwords, and a pre-ship checklist.
- [`security/csrf.md`](security/csrf.md) — CSRF protections in depth: threat model, synchronizer vs double-submit tokens, framework notes, Express example, webhooks, tests, checklist.
- [`security/pitfalls.md`](security/pitfalls.md) — common security pitfalls and correct approaches: auth/session/JWT/OAuth/reset/MFA, authz/business logic (IDOR, price tampering, mass assignment), validation/output, browser hardening (CSP/headers/CORS), secrets/PII, abuse, deploy/config, plus 10 review prompts.
- [`security/double-execution.md`](security/double-execution.md) — things happening twice: double submits, retries, replays, idempotency keys + store schema, duplicate/out-of-order payment webhooks, double charges/credits, atomic claims and TOCTOU races, concurrency tests.
- [`security/xss.md`](security/xss.md) — stored/reflected/DOM/mXSS XSS, per-context escaping table, React/Vite specifics, CSP + Trusted Types, DOMPurify allow-listing, payload corpus and tests.
- [`security/injection.md`](security/injection.md) — SQL/NoSQL/ORM, OS command, SSTI, SSRF, path traversal, header/CRLF/log injection, deserialisation/prototype pollution, XXE, ReDoS, open redirect — pitfalls, correct approach, tests.
- [`legal/ip-and-copyright-safety.md`](legal/ip-and-copyright-safety.md) — copyright-troll defenses: the demand-letter players (PicRights/Copytrack/Getty, Strike 3/Higbee, ViralHog/Jukin, Nintendo/Disney/Toho/King, Monotype/Oracle), image/video/audio/font/code/name sourcing rules, AI-asset rules, UGC DMCA safe harbor, what to do when a letter/DMCA arrives, credits/provenance and CI asset checks, checklist.
- [`payments/paddle.md`](payments/paddle.md) — Paddle Billing standards from Takeoff Engine: MoR model, env/keys/price IDs, validated cached price catalog (minor units), server-created checkout with signed `custom_data`, client Paddle.js overlay + `pwCustomer`, webhook raw-body signature + `/ips` allowlist + event dispatch, order-safe subscription state + deferred scheduled downgrades, upgrade/downgrade proration, seats, cancel/restore/portal, receipts/credits, Paddle-specific pitfalls, required tests.
- [`security/multi-tenancy.md`](security/multi-tenancy.md) — tenant isolation: tenant id from session, RLS/scoped data layer, cross-tenant IDOR tests, service-role boundaries.
- [`security/file-uploads.md`](security/file-uploads.md) — untrusted uploads and exports: magic bytes, archive bombs, storage access, CSV/XLSX formula injection.
- [`database/row-level-security.md`](database/row-level-security.md) — Postgres/Supabase RLS: what RLS does/doesn't cover (`service_role`/owner bypass, views, security-definer functions), default-deny setup + grants, policies per command with `using`/`with check`, `auth.uid()`/`app_metadata` claims (never `user_metadata`), Supabase specifics (client SDK, Storage, Realtime, Edge Functions/RPC, migrations, service-key leaks), RLS tests (user A/B/anon/missing-claim/upsert/views), pitfalls, checklist.
- [`security/crypto.md`](security/crypto.md) — cryptography rules: banned MD5/SHA-1/DES/RC4/ECB/unsalted fast hashes/`Math.random()` secrets/`alg:none`/disabled TLS verify, password hashing (Argon2id/scrypt/bcrypt + rehash on login), CSPRNG token entropy/expiry/single-use, AEAD encryption + nonce/AAD rules, constant-time compare, JWT verification, Supabase/Paddle notes, tests, pitfalls, checklist.
- [`security/webhooks.md`](security/webhooks.md) — public webhooks without spoofing: raw-body signature verification (SDK/HMAC-SHA-256, constant-time, timestamp tolerance, per-endpoint secret), provider IP allowlist, safe target resolution, dedupe/stale/out-of-order, 2xx/5xx semantics, unknown-type ack, banned URL-as-auth/`?secret=`/dev-bypass patterns, outbound signing + retries + SSRF guards, required tests, checklist.
- [`security/shell-execution.md`](security/shell-execution.md) — user input → shell: never build command strings; Node `execFile`/`spawn` argv arrays + no `shell:true`/`exec`, Python/Go equivalents, allowlisted commands/flags, leading-`-`/`--`/control-char guards, path confinement + realpath, minimal env/cwd/timeout/maxBuffer, LLM tool-call + CI `run:` equivalents, grep/SAST + hostile-payload tests, pitfalls, checklist.
- [`security/ddos.md`](security/ddos.md) — DDoS and abuse resistance: threat model (volumetric, L7 floods, slowloris, cache-bypass, app-amplification, credential stuffing, scrapers, webhook spam, cost attacks), Cloudflare/CDN/WAF + origin hiding + firewall, server timeouts/body caps/bounded concurrency, per-route buckets and concurrency/cost guards (Express + NestJS specifics), monitoring/alerts, incident runbook (confirm → edge → protect origin → shed load → protect spend → review), load/abuse tests, checklist.
- [`security/red-blue-teams.md`](security/red-blue-teams.md) — adversary roster for red-team/blue-team subagent runs: red roles (Hacker, Credential Stuffer, Payment Abuser, Webhook Spoofer, Tenant Hopper, Scraper, Injection Artist, Upload Bomber, DDoS Extortionist, Predatory Law Firm, AI/LLM Abuser, Account Takeover Specialist, Supply Chain Attacker, Email/Brand Spoofer, Insider/Malicious Dashboard User, Fraudster/Rogue Customer, OSINT/Recon Attacker, Site Defacer/SEO Hijacker, Regulator/Compliance Auditor, Chaos/Misconfiguration Tester) and blue roles (Defender, Detection Engineer, Incident Responder, Forensic Analyst, Privacy Reviewer, Backup Auditor), with goals, probes, evidence rules, stop conditions, run-picker table and brief checklist.
- [`security/accounts-and-access.md`](security/accounts-and-access.md) — business account security: password manager, passkeys/TOTP, GitHub org hardening + branch protection, registrar/DNS/mail admins, secret inventory and rotation runbook, least-privilege staff roles, offboarding and quarterly access review.
- [`security/vulnerability-disclosure.md`](security/vulnerability-disclosure.md) — `/.well-known/security.txt`, disclosure policy scope, safe harbour, reporter rules, response times, routing reports into the findings pipeline.
- [`security/supply-chain.md`](security/supply-chain.md) — dependency/licence/CVE policy, lockfile integrity, pinned Actions, SBOM.
- [`api/rate-limiting.md`](api/rate-limiting.md) — API rate limiting in depth: algorithms (token bucket, sliding window, concurrency), keying, 429 headers, per-stack implementations, LLM cost budgets, metrics, tests, checklist.
- [`api/versioning.md`](api/versioning.md) — API contracts, backward compatibility, deprecation (`Sunset`/`Deprecation` headers), OpenAPI drift checks, error-envelope codes.
- [`database/performance.md`](database/performance.md) — index-backed queries, statement/lock timeouts, zero-downtime expand/contract migrations, replica lag.
- [`testing/browser-e2e.md`](testing/browser-e2e.md) — E2E/visual regression: when to add, deterministic seeds, axe checks, CI policy, flake quarantine.
- [`frontend/performance.md`](frontend/performance.md) — Core Web Vitals and bundle budgets, virtualisation thresholds, WASM/worker limits, memory-leak checks.
- [`frontend/delivery.md`](frontend/delivery.md) — payload delivery: lazy loading, chunk splitting, image compression, minify JS/CSS, CDN, API response caching.
- [`ops/scaling.md`](ops/scaling.md) — scaling and backend speed: load balancer + stateless app, DB indexes, killing N+1s, connection pooling, server-side caching of expensive queries, pagination, compressing API payloads, plus a coverage table for the classic optimisation list.
- [`frontend/seo.md`](frontend/seo.md) — SPA prerender pattern (Takeoff Engine: `SeoHead` + `scripts/prerender-public.mjs` → static per-route HTML, head dedupe), OG/Twitter cards with raster `og-preview.png`, JSON-LD, robots/sitemap with `hreflang`, 404 SPA fallback, CI checks.
- [`design/tokens.md`](design/tokens.md) — token layers/naming, light/dark contrast pairs, z-index scale, component contracts, overflow/copy limits, keyboard traps.
- [`design/ux-principles.md`](design/ux-principles.md) — UX/interaction rules: pulse to confirm (≤ ~160 ms local feedback), expand the same element (spatial continuity, focus return), crossfade icons with blur (accessible name update), rubber-band past the edge (with spring back, reduced motion), pause with gradual deceleration, stage the focus (one high-contrast primary action), Fitts's law (44 px targets, destructive actions separated), Hick's law (5–7 choices, defaults, progressive disclosure), Doherty threshold (≤ 100 ms ack, ≤ 400 ms response, skeletons/optimistic UI, debounced search), motion with purpose (120–300 ms, transform/opacity only, reduced motion), plus checklist.
- [`email/README.md`](email/README.md) — Email compliance: the US CAN-SPAM physical postal address requirement for promotional email, ad labelling, one-click unsubscribe, suppression lists, and EU/UK/CA rules.
- [`ai/agent-loops.md`](ai/agent-loops.md) — autonomous loop caps and stop conditions, frozen fixtures, diffed failure buckets, one hypothesis per attempt.
- [`ai/llm-features.md`](ai/llm-features.md) — prompts as code, eval fixtures, confidence gating/human review, deterministic math/signs, prompt injection, cost guards.
- [`ai/pitfalls.md`](ai/pitfalls.md) — reward hacking/test weakening, silent fallbacks, hallucinated packages ("slopsquatting"), duplicate helpers, scope creep, over-engineering.
- [`legal/README.md`](legal/README.md) — legal page playbook (Takeoff Engine as reference): which pages a product needs (privacy policy, terms, acceptable use, refunds/cancellation, cookie policy, legal disclaimer, accessibility statement, DPA/subprocessors, DMCA), required content per page, route/footer/prerender wiring, versioning/acceptance, and gaps in Takeoff's current set.
- [`release/README.md`](release/README.md) — versioning schemes, changelog/release notes, release checklist, tags + GitHub Releases, staged rollouts/canary, deprecation and sunsetting.
- [`bots/README.md`](bots/README.md) — Discord bot and integration standards: least-privilege tokens/intents, idempotent events, 429/retry handling, permission checks, mention safety, webhook signature verification, scheduled automation.
- [`docs/README.md`](docs/README.md) — README quick-start rules, comment/docstring policy, changelog entries, ADR template, generated docs.
- [`writing/README.md`](writing/README.md) — writing voice that doesn't sound like AI: banned words/phrases and sentence patterns, replacement table, UI/docs/README/commit/PR/error/email examples, before→after rewrites, quick audit checks.
- [`design/landing-effects.md`](design/landing-effects.md) — **landing pages: demo video first** (real product demo at/near the top under headline + CTA: 10–25 s muted loop, poster, pause control, captions, ≤~2–4 MB, reduced-motion poster+play, real product only) — then optional front-page design ideas: **exploded video** (scroll-scrubbed video/frame sequence + HTML labels, sticky pin, no wheel hijack, reassembles), **before/after hero** (draggable clip-path divider with `role="slider"`, arrow keys/Home/End, 44 px handle, touch-action scoped), **liquid distortion** (scroll-driven WebGL/shader displacement with static/MP4/reduced-motion fallbacks + LCP budget), **venom button** (tendrils + pointer reaction, never blocking/moving the CTA), **spiral gallery** (projects orbit the headline; real links, focus pauses, grid fallback), **image accordion** (hover/focus/tap stretches a photo while others compress; no CLS, contrast-safe labels), **3D parallax hero** (layered flat photo with pointer depth; text fixed, small amplitude), **dither explosion** (dithered image bursts into streaks on scroll; static poster, in-flow); sources of 3D/motion templates incl. MotionSites.ai templates (licence check, adapt not paste); when to use/none, shared rules (static first frame, one effect per page, reduced-motion fallback, kill switch, data budget, honest content, licensed assets), tests, anti-patterns, checklist.
- [`checklists/`](checklists/README.md) — machine-readable rule checklists (`design.json` UI-01…UI-24 + security/database/legal/payments/ai/writing/frontend/accessibility/mobile/testing/git-and-ci JSON) with stable IDs, severity, enforcement and how-to-check; agents cite IDs ("applied UI-04, SEC-02") and self-review PASS/FAIL per entry. `python3 scripts/audit-ai-rules.py` validates links, schema, IDs, evals and inline tags.
- [`evals/`](evals/README.md) — rule evals (9 trap fixtures in `trap-prompts.json`): realistic prompts + `must`/`should` checks keyed by rule IDs, graded in a fresh session to test whether the rules actually land; record results in `evals/results/`.
- [`ai/meta-prompting.md`](ai/meta-prompting.md) — meta-prompting the agent and the AI Rules themselves: what's already covered vs missing, rule precedence (user > repo AGENTS/adapter > AI Rules folder > defaults) and conflict handling, the seven-step loop (frame → plan → generate small → self-critique → red-team → verify → capture), copy-paste templates (task brief, self-review with `file:line` FAIL items, fix, red-team, rule-extraction, rules-maintenance), prompting practices (cite rules, bans+replacements, evidence not assurance, fresh-eyes review), when not to meta-prompt, anti-patterns, checklist.
- [`ai/proper-practice.md`](ai/proper-practice.md) — proper AI-assisted engineering vs vibe coding: understand-before-generate, context/constraints, small verified steps, verification gates by change type, AI red flags checklist, good prompts, definition of done.
- [`mobile/README.md`](mobile/README.md) — mobile standards: [iOS/SwiftUI](mobile/ios.md), [Android/Kotlin Compose](mobile/android.md), [cross-platform/Capacitor](mobile/cross-platform.md) — HIG/Material 3, VoiceOver/TalkBack/Dynamic Type, Keychain/Keystore, ATS/network security config, StoreKit 2/Play Billing server verification, APNs/FCM, privacy manifest/Data Safety, App Store/Play review, testing + CI.
- [`adapters/express-supabase.md`](adapters/express-supabase.md) — Takeoff Engine backend: Express 4 + Postgres/Supabase + Paddle, middleware order, existing guards (csrf/duplicate-submit/rate-limit/concurrency), idempotent webhooks, PGlite tests.
- [`adapters/nestjs-firebase.md`](adapters/nestjs-firebase.md) — TesselMap backend: NestJS 11 + Firebase Admin + Zod + LLM map generation, global auth guard/default-deny, Firestore scoping/indexes, Paddle webhook dedupe, LLM validation/quotas, Vitest + Playwright e2e.

## The rules that matter most

1. **Never commit secrets.** No keys, tokens, passwords, private URLs, or `.env` files. Use the repo's secret store (e.g. Infisical, GitHub Actions secrets).
2. **Validate everything that crosses a trust boundary** — request bodies, query params, headers, webhooks, file uploads, spreadsheets. Validate on the server even when the client already validates.
3. **Authorise on the server, per request, per object.** Hiding a button is not access control; scope every read/write/export to the authenticated user/tenant.
4. **Accessibility is a requirement, not a polish pass.** Keyboard reachable, visible focus, correct semantics, labelled controls, 4.5:1 text contrast.
5. **The English locale file is the only place English copy lives** — `en_us.json` or `en.json`, whichever the repo uses. Never hardcode user-facing strings in components. Every new string gets a key there; other locales are left for the owner to update.
6. **Every state has a design.** Loading, empty, partial, error, overflow, offline, and success states are part of the feature — not an afterthought.
7. **Tests prove behaviour, not implementation — and never weaken them.** Add tests for every bug fix and rule-bearing function. Never skip, delete, or loosen assertions to get green.
8. **Fail loudly; never fake data.** No silent `catch` returning empty arrays, zeros, or mock data on failure. Structured errors and review queues instead.
9. **Small, reversible changes.** One concern per commit/PR; no drive-by refactors mixed with a feature; stop when the caps in `ai/agent-loops.md` are hit.
10. **Verify before claiming done.** Run the build, typecheck, lint, and tests. If you could not run something, say so plainly. Verify the live result after a deploy.
11. **Fix the root cause.** Don't paper over a failing check with a suppression, `any`, or `!` unless the exception is deliberate and commented.
12. **Stop when CI is red.** Don't stack new commits on a broken base branch — bisect or revert first (`git-and-ci/README.md`).
13. **No vibe coding.** Understand the code before you change it, read every line you keep, verify APIs against the installed version, and prove it works with tests and a real run — see `ai/proper-practice.md`. Write plainly: no AI buzzwords or generic wording (`writing/README.md`).

## Repo conventions at a glance

- **Package manager:** follow the lockfile in the repo (`yarn.lock` → Yarn, `package-lock.json` → npm). Don't mix.
- **TypeScript:** `strict` on. Avoid `any`; when it is genuinely needed (dynamic i18n access, third-party gaps), keep it to one documented line with an eslint-disable explaining why.
- **Lint:** run the repo's own linter (`oxlint`, eslint) with zero new warnings; CI policy checks in `configs/ci-policy-check.sh` as a baseline.
- **Tests:** Vitest/Jest for units and components, `node:test` where used; Playwright for E2E. Keep tests deterministic — seed randomness, fake timers, no live network.
- **Format:** match the surrounding file (tabs vs spaces, quote style). Don't reformat files you didn't otherwise change.
- **Docs:** if behaviour, setup, or a public contract changes, update the README/docs in the same change.
- **One library per concern:** search the repo for existing helpers/components/dependencies before adding new ones (`ai/pitfalls.md`).

## Agent workflow checklist

Before you start:
- [ ] Pull the latest default branch and confirm working tree is clean and **CI is green** (if red, stop — bisect/revert first).
- [ ] Read the repo README, `package.json` scripts, CI workflows, and any `AGENTS.md`/adapter.
- [ ] Note the project's existing patterns; follow them over personal preference.
- [ ] If the task involves an autonomous loop, define caps and stop conditions up front (`ai/agent-loops.md`).

Before you finish:
- [ ] Build, typecheck, lint, and tests pass locally (or the blocker is clearly reported).
- [ ] No secrets, debug logs, `console.log`, `debugger`, or commented-out code left behind.
- [ ] No test assertions skipped/weakened; any test/snapshot change explained.
- [ ] No silent fallback/mock data masking errors.
- [ ] Accessibility and i18n rules applied to new UI.
- [ ] Security rules applied to new endpoints, forms, uploads, or data flows (tenant scope, CSRF/CORS, validation).
- [ ] Commit messages follow the repo's style; PR description explains what changed and why.
- [ ] If the repo deploys from CI or a deploy script, confirm the pipeline is green and verify the live result — don't assume.

## Exceptions

A rule may be waived when the cost clearly outweighs the risk (a throwaway spike, a one-off script, a third-party constraint). When waiving one: state the reason in a code comment or PR note, keep the waiver as narrow as possible, and open a follow-up issue if it should be fixed later.

- [`web/domains-and-dns.md`](web/domains-and-dns.md) — registrar lock/auto-renew, DNS change hygiene, dangling CNAME/subdomain takeover, CAA/DNSSEC, TLS/HSTS/cert renewal, SPF/DKIM/DMARC, cache and deploy verification, monitoring checklist.
- [`analytics/README.md`](analytics/README.md) — measurement and events: event taxonomy, no PII in analytics, consent gating, server-side money/auth events, dashboards with owners, no vanity or fake metrics.
- [`ai/costs-and-routing.md`](ai/costs-and-routing.md) — AI cost and model routing: cheapest capable model with live-verified pricing, per-request/per-user/global caps and kill switch, cost logging, caching/batching, deterministic fallbacks, failover, monthly review.

- [`reviewers/README.md`](reviewers/README.md) — reviewer teams beyond red/blue: team colours (Amber specialist review, Green remediation, Purple joint, White referee, Gold owner, Gray external, Orange education), Amber roles AMB-1 SEO Expert, AMB-2 UI/Figma Designer (screenshots + recommended mockups, never edits code), AMB-3 Accessibility Auditor, AMB-4 Performance Auditor, AMB-5 Analytics and Measurement Reviewer, AMB-6 Copy and Content Editor, AMB-7 Privacy and Legal Reviewer; run rules and checklist.

- [`security/login-and-signup.md`](security/login-and-signup.md) — five signup/login failures that cause app rejections or takeovers: bot signups (verification, adaptive CAPTCHA/Turnstile, signup limits, disposable-email blocking), Google-but-no-Apple (Guideline 4.8 parity, Apple token verification, relay emails, account linking), unlimited password reset (per-email/IP/global limits, single-use short tokens, session revocation), secret keys in client/mobile bundles (only public keys, release scans, rotate first), no in-app account deletion (real workflow, cascading cleanup, subscription cancel, store review notes).
