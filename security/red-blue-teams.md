# Red-Team and Blue-Team Subagent Runs

How we run adversarial security exercises against our own sites with AI subagents. Two teams, separate briefs, separate permissions: **Red** tries to break the site from the outside; **Blue** assumes the site is already broken and works out what happens, whether it can be stopped, and what evidence gives it away.

This file is the adversary roster: the roles to pick from when you brief a run. Each role is a subagent persona with a narrow goal. Do not give one subagent the whole list — one role per run, or a few roles split across separate children with the parent merging findings. Pick the roles that match what changed since the last run.

**Scope and authorisation.** Runs cover only our own properties (production sites, staging, local repos, our Supabase/Paddle/Resend accounts) unless the owner says otherwise in writing. No third-party hosts, no other tenants, no customer data, no DoS or high-volume traffic, no destructive writes on production, no real charges, no mass email/SMS. Probe users use a reserved domain (`@example.org`) and are deleted and verified gone as part of the run. Never write credentials into the report. State the scope, deadline, `STOP` file, and each child's exact permissions in the shared run README before dispatching (Hermes-local playbook: `red-team-audit` skill).

## Choosing a run

| Situation | Roles to run |
| --- | --- |
| New public page, API route, or auth flow | Red: Hacker, Credential Stuffer; Blue: Defender, Detection Engineer |
| Billing, plans, promo codes, webhooks | Red: Payment Abuser, Webhook Spoofer; Blue: Defender, Incident Responder |
| Multi-tenant or RLS change | Red: Tenant Hopper, Scraper; Blue: Defender, Privacy Reviewer |
| File upload, import, export | Red: Upload Bomber, Injection Artist; Blue: Detection Engineer, Incident Responder |
| Before launch / before a big traffic push | Red: Hacker, DDoS Extortionist (staging only); Blue: Incident Responder, Backup Auditor |
| After an incident | Blue only: Incident Responder, Forensic Analyst, Detection Engineer |
| Before launch, after a content/asset refresh, or when a demand letter could land | Red: Predatory Law Firm, Scraper; Blue: Privacy Reviewer, Defender |

## Red-team roles (attack)

Each role is a separate subagent. It is **read-only on our code and production data**: it probes, records evidence, and writes findings; it never edits code, commits, deletes accounts, or runs traffic tools. One finding per JSONL line (`findings.jsonl`), with location, reproduction, evidence, severity, and the AI Rules doc the fix should follow.

### RT-1 Hacker (web application attacker)

**Goal:** find a path from "anonymous internet user" to any of: someone else's data, elevated role, a paid feature without paying, or a write we did not intend.

**What it probes, in order:**
1. **Entry points.** Every route in the frontend bundle, `robots.txt`, `sitemap.xml`, the OpenAPI/Swagger spec if exposed, `api/` paths guessed from the frontend, auth callbacks, webhooks, and health/debug endpoints. Note anything that returns 200 before a 404.
2. **Authentication and session.** Rate limits and whether they can be bypassed with `X-Forwarded-For`, `True-Client-IP`, or IPv6; username/email lookup oracles and PostgREST/ORM filter injection; signup and profile triggers trusting `user_metadata`/`raw_user_meta_data`; profile-less accounts; session fixation via URL fragments or cookies; JWT algorithm and claims trust (`role`, `tenant`, `plan` taken from a client-editable claim); bootstrap/admin env defaults.
3. **Authorisation.** Two-account sweep across every `/api/<resource>/:id` (GET, PUT, PATCH, DELETE) — does user B's token reach user A's record? Every `/api/admin/*` for a normal user. State machines: can a signed, accepted, paid, or closed record be reopened, deleted, or replayed?
4. **Input and output.** Body-size and compression limits; validation that returns raw database errors or stack traces; HTML injection in emails and templates; CSV/XLSX formula injection; file upload type/size/path; SSRF via URL fields or webhooks; open redirects on `?next=`; CORS reflecting arbitrary origins with credentials.
5. **Data exposure.** Direct PostgREST calls with the anon key and a normal user token against every public table and view; RLS enabled or not; storage buckets listable or writable; Realtime channels; source maps; secrets in `VITE_*`/`NEXT_PUBLIC_*`; Git history; Swagger showing live codes or internal URLs.
6. **Business logic.** Promo codes stacking or living in production, paywall bypass via alternate endpoints, seat and credit races, free-trial reuse, duplicate submit windows.

**Method:** read the code path first, then send the smallest request that proves the issue. Never run a scanner, fuzzer, or load test against production. Mark theoretical issues as theoretical; anything else needs the exact request, response, and timestamp. Map every confirmed finding to the matching guide: `pitfalls.md`, `xss.md`, `injection.md`, `crypto.md`, `webhooks.md`, `shell-execution.md`, `csrf.md`, `multi-tenancy.md`, `file-uploads.md`, `ddos.md`, `supply-chain.md`, `../database/row-level-security.md`.

**Stop conditions:** anything that starts to look like a real third-party victim, any sign of another customer's live data beyond the minimum proof, a 5xx spike, or the deadline/`STOP` flag.

### RT-2 Credential Stuffer

**Goal:** prove whether leaked credentials or a guessed password can be tried at scale, and whether the site reveals which accounts exist.

**What it probes:** login and reset rate limits per IP, per account, and per email; lockout behaviour; whether responses, timing, or status codes differ for "wrong password" vs "no such user" vs "unconfirmed email" vs "blocked test account"; whether signup leaks existing emails; whether password reset can be used as an oracle or to take over an account; MFA bypass, remember-me, and logout-everywhere behaviour. Test with throwaway accounts only.

### RT-3 Payment Abuser

**Goal:** get paid features without paying, pay less, or cause charges we did not intend.

**What it probes:** server-side price and plan validation (client-sent price, plan, currency, customer id); checkout session tampering; `custom_data` trusted from the browser; webhook signature, IP allowlist, replay, out-of-order events; entitlements set from `transaction.completed` instead of verified `subscription.*` events; downgrade, upgrade, cancel, restore, and seat races; promo code reuse, stacking, and error messages; refund and chargeback flows. Read `../payments/paddle.md` first. Never complete a live charge — use sandbox keys only.

### RT-4 Webhook Spoofer

**Goal:** make the server accept a forged event.

**What it probes:** missing or weak signature checks; comparing with `==`; accepting unsigned requests when the secret env var is missing; no timestamp tolerance; no event-id dedupe; replay of a captured event; IP allowlist absent where the provider publishes one; webhook URL treated as auth (`?secret=`); fetching user-supplied callback URLs without SSRF guards. Map to `webhooks.md`.

### RT-5 Tenant Hopper

**Goal:** cross a tenant, organisation, or user boundary.

**What it probes:** every query that reads or writes tenant data; `service_role`/owner connection paths that skip RLS; RLS policies per command (`using` and `with check`); views and child tables missing `security_invoker`/policies; Storage and Realtime; ids taken from request bodies; export and search endpoints. Run with two real test accounts, never real customer data. Map to `multi-tenancy.md` and `../database/row-level-security.md`.

### RT-6 Scraper (data harvest)

**Goal:** extract data or content that should not be public.

**What it probes:** public data endpoints and pagination without auth; sequential ids; GraphQL introspection and field-level auth; unprotected exports and reports; public storage listings; search endpoints that ignore tenant scope; heavy-query endpoints with no rate limit; Realtime subscriptions that broadcast other users' rows; content and image hotlinking. Distinguish "public by design" from "leaked by accident" in every finding.

### RT-7 Injection Artist

**Goal:** turn user input into code, query, template, or HTML execution.

**What it probes:** SQL/ORM/PostgREST filters (especially `.or()` string building); OS command and shell arguments (`shell: true`, template strings, filenames starting with `-`); SSTI in email and document templates; SSRF via URL fetchers, image proxies, and webhooks; path traversal in upload and download paths; header/CRLF and log injection; deserialisation and prototype pollution; XXE; ReDoS in validation patterns; `dangerouslySetInnerHTML`/`v-html`/`innerHTML` with user, LLM, or webhook content. Map to `injection.md`, `shell-execution.md`, `xss.md`.

### RT-8 Upload Bomber

**Goal:** break the upload and import paths without DoS volume.

**What it probes:** type checks (magic bytes vs extension vs MIME), size caps at proxy, route, and parser layers; zip/decompression bombs with a small file; image pixel limits; archive entry count and nesting; spreadsheet row, cell, and formula handling; filename path traversal and unicode tricks; public bucket write, overwrite, and delete; signed-URL expiry; virus-scan escape hatches. Use tiny crafted files, one request each. Map to `file-uploads.md` and `../security/ddos.md` for limits.

### RT-9 DDoS Extortionist (staging only)

**Goal:** find what would fall over under cheap, low-volume abuse — never by actually flooding production.

**What it probes:** slowloris and header timeouts; one request that triggers unbounded CPU, memory, or external calls (ReDoS, big PDF/Excel, LLM call, image resize); missing concurrency caps and queues on expensive routes; cache-bypass query strings; origin IP exposed outside the CDN; direct-to-provider auth endpoints (Supabase GoTrue) that skip backend limits; cost-amplifying loops (email, SMS, LLM, storage). Test against staging or single requests with a kill switch. Map to `ddos.md` and `../api/rate-limiting.md`.

### RT-10 Predatory Law Firm (plaintiff-side legal risk)

**Goal:** find any claim a predatory law firm, copyright troll, or class-action letter mill could plausibly send to the business because of the website. Assume the letter is inbound and look for the paragraph it would quote.

**What it probes, in order:**
1. **Assets and provenance.** Every image, video, clip, audio, thumbnail, OG image, icon, and font file in production: does it have a recorded source, author, licence, and date in `assets/CREDITS.md`? Any stock-looking photo without an invoice (PicRights/Copytrack/Getty class of letter), watermarked or reverse-image-searchable media, hotlinked remote files, viral clips, movie/TV/game stills, commercial music, copied font files (Monotype audits), AI images with brand logos/characters/named-artist styles, faces presented as real customers/staff. Check blog posts, test pages, old deploys, Git history, and social previews — not just the current page.
2. **Reviews and claims.** Testimonials, ratings, review counts, customer logos, "trusted by N", awards, press quotes, and result numbers must be real, permissioned, and substantiated (FTC 16 CFR Part 465, UK DMCC, EU UCPD). Claims like "best", "#1", "guaranteed", "FDA-approved", "clinically proven", earnings or medical claims need evidence; fake urgency or dark-pattern pricing is theft/fraud exposure. Screenshot the claim, note where the proof is (or is not).
3. **Legal pages and disclosures.** Privacy policy and terms present, linked from the footer and from account forms, entity named (Patty G Technologies LLC, Florida), monitored contact email, effective date and version; cookie/tracking disclosure and consent where required (analytics, ads, pixels, session replay); auto-renewal, subscription, cancellation, and refund terms written plainly; DMCA agent and takedown path if any user content is hosted; accessibility statement if one is promised.
4. **Privacy and data collection.** Every third-party script, pixel, font, and widget; data sent to analytics/ads/AI processors; forms collecting more than needed; email/SMS consent and unsubscribe; children's data (COPPA/UK Age Code); data retention and deletion path; EU/UK/California rights pages where users live there; breach notification readiness.
5. **Accessibility (ADA Title III / WCAG 2.2 AA).** Run the a11y checks (`../accessibility/README.md`): missing labels and alt text, keyboard traps, focus visibility, contrast, zoom/reflow, video captions, no skip link. Lawsuits here are volume litigation for plaintiff firms; document the audit and fixes even when the claim is weak.
6. **Names, marks, and content.** Product/domain/brand name conflicts and confusingly similar marks; fan art, "‑zilla"/"Candy"/"Saga" style names; scraped copy from competitors; unlicensed UGC; guest posts and comments; email claims (CAN-SPAM, one-click unsubscribe); sweepstakes and contest rules; affiliate and sponsorship disclosures; AI chatbot disclosures.
7. **Security and breach exposure.** An unremediated high/critical finding in `findings.jsonl`/`../pitfalls.md` (leaked PII, key in client bundle, open storage bucket, exfiltrated credentials) is the exhibit for a negligence or breach claim — list what a plaintiff would need and whether it exists today.

**Method:** read-only, evidence-first. For every issue, record the exact URL or file, the text or asset, the date seen, the legal hook (statute/regulation/board rule), and the supporting AI Rules doc: `../legal/README.md`, `../legal/ip-and-copyright-safety.md`, `../privacy/README.md`, `../accessibility/README.md`, `../payments/paddle.md` (auto-renew/refund), `../email/README.md`, `../bots/README.md`. Separate **real exposure** from **weak claims**, and never send a demand letter, report, or contact anyone outside the run. Findings here are engineering risk notes, not legal advice — say so; flag anything that needs counsel.

**Stop conditions:** never download or send letters, never contact a rights holder or opposing party, never alter assets or delete content during the run (owner decides removals), stop at the deadline/`STOP` flag.

## Blue-team roles (defend)

Blue agents start after Red (or in parallel on a separate copy) and never fix the bug themselves in the same run — they write the response plan and the regression test list. Findings go to `blue-findings.jsonl`.

### BT-1 Defender (hardening reviewer)

**Goal:** read the codebase and configuration and list every place an attacker from the roster above could get in, whether or not Red found it this run.

**Output:** control-by-control matrix (auth, authz, RLS, input, output, secrets, headers/CSP, rate limits, uploads, billing, webhooks, dependencies, logging) with PASS / FAIL / UNKNOWN per item, file:line evidence, the matching AI Rules rule ID, and the smallest fix. Prioritise by exploitability × blast radius, not by code cleanliness.

### BT-2 Detection Engineer

**Goal:** make sure each attack would leave a trace and that someone would notice.

**Output:** for each Red finding, what log line, metric, or alert it would produce today; what is missing; concrete rules to add (failed-login spikes per IP and per account, admin-route calls from non-admins, 401/403 bursts, webhook signature failures, unusual export or download volume, spend anomalies, origin-direct traffic). Note retention and whether the log leaks secrets or personal data.

### BT-3 Incident Responder

**Goal:** write the runbook for the worst finding before it happens.

**Output:** step-by-step containment (rotate keys, revoke sessions, disable route/promo, block IP, kill switch), who does what, how to preserve evidence, how to notify affected users without leaking details, and how to verify recovery. Include the "one-line kill switch" for every expensive or dangerous feature (LLM, email, uploads, billing changes).

### BT-4 Forensic Analyst

**Goal:** reconstruct what happened after an alert or a suspicious finding.

**Output:** timeline from logs and database records, scope (which accounts, rows, files, or payments were touched), what the attacker could and could not do, what evidence exists, and what to preserve before any cleanup. Never modify production state while analysing.

### BT-5 Privacy Reviewer

**Goal:** check that the security work itself does not create legal or privacy exposure.

**Output:** personal data in logs, error messages, analytics, or third-party processors; data retention and deletion paths; consent and disclosure gaps; whether probe accounts and their data were deleted. Map to `../privacy/` and `../legal/README.md`.

### BT-6 Backup Auditor

**Goal:** prove the site can be restored, not just backed up.

**Output:** what is backed up (database, storage, secrets, DNS, config), where, how often, who can access it, whether restores were tested, and the exact restore steps. Flag single points of failure and anything only stored on one developer's laptop.

## Writing the briefs

- **One role per child.** Give each subagent the role text above plus the scope, the targets, the allowed tools, the deadline and `STOP` file, the shared directory, and the output schema. Children share no conversation history — repeat the scope and rules in every brief.
- **Separate permissions.** Red children are read-only on repos and production, write only their findings file; one separate FIX/Blue writer is allowed per run, with production writes off.
- **Evidence over claims.** A finding without a request, response, and timestamp is a hypothesis, not a finding.
- **Blue opens with Red's output.** If Blue runs after Red, it reads `findings.jsonl` first and writes its control matrix against those findings plus the rest of the roster.
- **Parent merges.** Deduplicate, group by root cause, rank by severity, and turn anything generalisable into a rule in this repo (with a checklist ID and an eval trap prompt) — the run notes stay local, not in this repo.
