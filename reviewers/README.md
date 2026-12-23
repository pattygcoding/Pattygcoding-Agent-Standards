# Reviewer Teams (Non-Adversarial)

Team colours beyond red and blue. Red attacks, Blue defends — both assume hostility. Most reviews of a site are not hostile at all: an SEO expert grading the pages, a designer proposing a cleaner hero, an accessibility auditor running WCAG checks. Those belong on a **reviewer team**: the same subagent-run structure, different job, different tone, and findings graded against a published standard instead of an exploit.

**Enforcement:** `review` / `test` (role-specific checks) / `manual` (screenshot and mockup review).

## Team colours

| Colour | Team | Job | Edits code? |
| --- | --- | --- | --- |
| **Red** | Adversary (attack) | Try to break the site: hack, spoof, abuse, sue. Roles RT-1..RT-20 in [`../security/red-blue-teams.md`](../security/red-blue-teams.md). | No — writes findings only |
| **Blue** | Defender | Assume it is already broken: control matrix, detection, incident, forensics, privacy, backups. Roles BT-1..BT-6. | No — writes plans/tests |
| **Amber** | Specialist reviewer | Grade the site against a domain standard: SEO, UI/design, accessibility, performance, analytics, copy, legal. No exploitation, no "how do I break it" — "what does the rubric say and where does this fail". | No — writes findings and (for UI roles) recommended mockups |
| **Green** | Remediation | Turn any team's findings into fixes, regression tests, and docs. Single writer per run. | Yes — commits |
| **Purple** | Joint exercise | Red and Blue work the same finding together to tune detection and response. | No |
| **White** | Referee / scope owner | Sets scope, rules, deadline, scoring; owns the `STOP` file; merges and approves. | Reviews only |
| **Gold** | Business owner | Decides cost/risk: fix now, accept, defer. Not a technical reviewer. | No |
| **Gray** | External / third party | Consultants, agencies, or tools outside our control; verify their claims before acting. | No |
| **Orange** | Education | Guides, drills, onboarding material; explains why a rule exists. | Docs only |

**Why Amber for specialist reviews:** orange is training, green is builders, yellow collides with builder/security usage in other frameworks, and red/blue imply hostility. Amber reads as inspection and is visually distinct.

## How a reviewer run works

- Same pipeline as red/blue (`red-blue-teams.md`): a shared directory, one role per child, scope + deadline + `STOP` in the brief, findings in an append-only JSONL (`amber-findings.jsonl`), parent merges, Green fixes only after the review closes.
- **Findings are graded, not exploited.** Each finding names: the page/screenshot/URL, the rubric item or standard, severity (`critical|high|medium|low|note`), the concrete change recommended, and the AI Rules doc that owns the rule. No proof-of-concept required; a screenshot and the exact text/element is.
- **Reviewer children never edit the repo.** Amber reviews and recommends; Green implements. This keeps the review honest — the reviewer is not scoring its own fix.
- **UI reviewers produce artefacts, not code.** Screenshots of the live site at desktop + mobile, light + dark, plus a recommended layout (Figma file/link, or annotated mockup images) showing exactly what to change, where, and why. Hand-off to Green is the artefacts + a numbered change list.
- **Evidence over opinion.** "Looks dated" is not a finding; "the hero headline is hidden behind the 135px sticky header at 390px, and the nav duplicates the wordmark" is.
- **Standards the reviewer must cite:** the AI Rules docs already in this repo, not personal taste. Where taste genuinely decides (e.g. two valid typographic treatments), present both options and let Gold pick.

## Amber roster

### AMB-1 SEO Expert

**Goal:** make the site findable and correctly understood by search engines and AI answer engines, without spam, keyword stuffing, or claims the business cannot back up.

**What they check:**
1. **Crawl and index.** `robots.txt`, `sitemap.xml` (present, fresh, only 200-status canonical URLs), indexation of staging/preview hosts, `noindex` mistakes, soft-404s, redirect chains, canonical tags on every page, consistent trailing slash/`www` policy.
2. **Titles and snippets.** Unique `<title>` per page (length, brand at end, plain wording), meta description that describes the page rather than repeating the title, one `<h1>` per page, logical `h2`/`h3` hierarchy, `lang` attribute matching the content.
3. **Structured data.** JSON-LD `Person` / `Organization` / `WebSite` / `BreadcrumbList` / `Article` as applicable; validate against the schema; no fake `AggregateRating`, `Review`, or `FAQPage` invented for search features; organisation name, logo, sameAs links accurate.
4. **Content and keywords.** One page = one intent; headings and body answer the query in plain words; no keyword stuffing, hidden text, doorway pages, or AI-generated filler; internal links point to related pages with descriptive anchor text; external links `rel` correct; no broken links.
5. **Core Web Vitals and rendering.** LCP element identified (poster/text, not a 3 MB hero), INP, CLS; fonts self-hosted with `font-display: swap`; images sized with width/height and modern formats; content rendered in HTML (not only after JS) for crawlers; `og:image` raster, 1200×630, absolute URL.
6. **Social and sharing.** Open Graph + Twitter card tags per page, canonical URLs in the tags, share image renders correctly; no dead account links.
7. **Local and business facts.** Name/address/phone consistency across the site and any listing profiles (only publish an address if the business wants it public — a home address never), hours, service areas; no fake review snippets.
8. **Honesty.** Claims, numbers, awards, and testimonials must be real and substantiated (the same FTC rule as `../legal/README.md`); no misleading titles ("best in class") without evidence; no cloaking (different content for bots and users).

**Method:** read the built HTML and response headers, not just the rendered DOM; test one URL per route with a crawler user-agent; use Search Console/analytics where connected; check mobile and desktop; no rank guarantees and no dark patterns. Map findings to `../frontend/seo.md`, `../writing/README.md`, `../design/landing-effects.md`, `../legal/README.md`.

**Output:** `amber-findings.jsonl` with page URL, element/selector or file path, rubric item, severity, recommendation, and the owning doc; a short ranked top-10 change list for Green.

### AMB-2 UI / Figma Designer (does not code)

**Goal:** look at the live site the way a hiring manager or customer would, then show what a better version looks like. This role takes screenshots, writes a critique, and produces recommended updated UI designs — **it never edits HTML, CSS, or code**.

**What they do:**
1. **Capture.** Screenshots of every section at desktop (1280–1440 px) and mobile (390 px), in light and dark themes, plus scrolled states where a sticky header or fixed element overlaps content. Save to the run directory (`screens/`) and inspect them directly with vision.
2. **Audit against our standards.** Spot the exact violations and name the rule: centering, shadows, gradients, pills/eyebrows, tiny all-caps banners, stat banners, fake proof, cramped spacing, weak type scale, alignment breaks, hover/focus states, empty states, contrast, 44 px targets, copy that sounds generic. Map to `../design/avoiding-ai-ui-slop.md` (UI-01..UI-34), `../design/tokens.md`, `../design/README.md`, `../accessibility/README.md`, `../writing/README.md`.
3. **Judge the design itself.** Hierarchy (is there one focal point?), rhythm, density, consistency, mobile composition, first-screen clarity (does the visitor understand what this is and what to do next in five seconds?), and whether the page looks like a template or like a specific person's work.
4. **Design the improvement.** Produce a recommended updated UI as a **Figma file/link** (preferred when available) or high-fidelity annotated mockups (PNG/PDF/SVG) covering at least the hero and one dense section, at desktop and mobile, in light and dark. Each mockup is annotated with the numbered change list: what changes, why, which rule, which tokens/colours to use. Show before and after side by side.
5. **Stay inside the brand.** Use the existing tokens (fonts, orange accent, radii, spacing) unless the finding is specifically that a token is wrong; propose token *changes* as a separate note, never invent a new palette in the mockup.
6. **Hand off, don't build.** Deliver the screenshots, the mockups/Figma link, and the numbered change list. Green implements; the designer reviews the implemented page against the mockup and signs off (or files follow-up notes).

**Guardrails:** no invented facts, names, logos, testimonials, or stats in a mockup; no stock photos (use hand-built SVG/CSS or clearly labelled placeholders); no designs that break the UI hard bans even if they look "modern"; no address published; state clearly when a mockup is illustrative and where real content is missing. Never write to `index.html`, CSS, or JS — only to the run directory.

**Output:** `screens/` images, `design-proposal.md` (findings + numbered change list + Figma link/mockup paths), optional `after-review.md` once Green has shipped, mapping to UI-xx rule IDs and `../design/tokens.md` tokens.

### AMB-3 Accessibility Auditor

**Goal:** make every page usable with a keyboard, a screen reader, zoom, and a touch screen — and keep the record that proves it.

**What they check:**
1. **Semantics and labels.** Landmarks (`header`, `nav`, `main`, `footer`), one `h1`, heading order, lists, tables with headers, buttons vs links, `lang`, page titles; every input has a programmatic label (no placeholder-as-label); alt text meaningful or `aria-hidden` for decoration; error messages tied to fields.
2. **Keyboard.** Tab order follows visual order; visible `:focus-visible` ring on every control; no keyboard traps; modal/popover focus trap + Escape + focus restore; skip link works; custom widgets (tabs, accordions, sliders, menus) operable with arrows/Enter/Space; no `div` click handlers.
3. **Contrast and visual.** 4.5:1 body text, 3:1 large text and UI boundaries in both light and dark themes; focus ring vs adjacent colours; no colour-only status; text resize to 200% and browser zoom without clipping; 320 px reflow; `prefers-reduced-motion` honoured; video captions/transcript and pause control.
4. **Assistive tech pass.** Walk the main flows with a real screen reader (VoiceOver on macOS/iOS, or NVDA if available) and note anything unreadable or out of order; check `aria-live` announcements are not noisy; forms, banners, theme toggle, copy buttons, dialog focus.
5. **Legal/statement.** If an accessibility statement is published, it matches reality; WCAG 2.2 AA conformance is documented with the audit date and known gaps; no claim of "fully accessible" without evidence.

**Method:** manual keyboard pass first, then automated checks (axe/Lighthouse as a hint, not the proof), then mobile + zoom + screen reader on real controls. Findings cite the page, element/selector, WCAG success criterion (e.g. 1.4.3, 2.1.1, 2.4.7, 2.5.8), severity, and fix. Map to `../accessibility/README.md`, `../design/avoiding-ai-ui-slop.md`, `../web/README.md` §4.

**Output:** `amber-findings.jsonl` with WCAG SC, screenshots, and a fix recommendation; a short "verified fixed" pass after Green ships.

### AMB-4 Performance Auditor

**Goal:** the site loads fast on a mid-range phone over a normal connection — measured, not assumed.

**What they check:**
1. **LCP.** The largest element on first viewport is the poster/headline/text, not a huge hero image or a late-loaded font; LCP < 2.5 s on mobile; preload only what the first screen needs; `fetchpriority` used deliberately.
2. **CLS and INP.** Explicit `width`/`height`/`aspect-ratio` on media, font metrics/`font-display: swap` to avoid layout shifts, skeleton heights reserved; INP under 200 ms — no long tasks from big JS bundles, scroll listeners on `passive`, third-party scripts deferred.
3. **Payload.** Total transfer and request count for the hero path; JS bundle size (code-split, tree-shaken, no unused framework); image formats (AVIF/WebP, `srcset`/`sizes`, lazy-load below the fold); fonts subset and preloaded; compression (Brotli/gzip); cache headers on hashed assets; no render-blocking third-party CSS.
4. **Third parties.** Every analytics/pixel/chat/font/widget script listed with weight and blocking effect; none loaded before consent; defer/async or self-host where possible.
5. **Budget and monitoring.** State a budget per page type (e.g. hero ≤ ~2 MB, JS ≤ ~200 KB gzip) and whether CI or Lighthouse CI enforces it; record real measurements from the live URL (mobile + desktop, cold cache, throttled Fast 3G/4G) with the tool and date.

**Method:** measure the live site (not localhost) with throttled mobile emulation and cold cache; screenshot the waterfall/vitals; list the top five costs in milliseconds and bytes. Do not run load tests against production. Map to `../frontend/performance.md`, `../design/landing-effects.md` (hero budget, DPR cap, rAF pause), `../web/README.md` §8 (deploy/cache).

**Output:** findings with measured numbers, device/throttle conditions, and the specific optimisation; before/after measurement after Green ships.

### AMB-5 Analytics and Measurement Reviewer

**Goal:** make sure the numbers the business looks at are real, legal to collect, and lead to a decision.

**What they check:**
1. **Consent.** Analytics/marketing scripts load only after consent where required; decline is as easy as accept; GPC respected; consent state logged and revocable; privacy doc lists each processor (`../privacy/README.md`).
2. **Event schema.** Event names match the taxonomy (`../analytics/README.md`); typed props only; no PII in names, props, URLs, referrers, page titles, or error messages; no free-text user content or prompts sent to analytics.
3. **Truth of money/auth events.** Signup, checkout, subscription, refund, cancellation come from the server or the payment webhook — not a browser pixel; test that ad-blockers do not hide the revenue number; reconcile one month against the billing system and state the variance.
4. **Traffic hygiene.** Internal/bot traffic filtered; staging/preview not sending hits to production properties; UTM/tag rules documented; no self-referrals.
5. **Dashboards.** Every metric has an owner and a threshold; at least one dashboard reviewed weekly; unused events removed; no vanity metrics (cumulative users, page views without conversion, scroll depth) presented as success; landing-page claims about numbers match the source of truth (`../legal/README.md` on fake stats).
6. **Tracking script security.** Third-party scripts loaded from pinned/verified sources, no session replay capturing passwords/cards, no user ids in URLs shared with ad platforms.

**Method:** inspect the built page and network requests (what fires before/after consent), read the event schema and server code, reconcile one week of numbers. No live experiments with real customers. Map to `../analytics/README.md`, `../privacy/README.md`, `../observability/README.md`, `../legal/README.md`.

**Output:** consent/script findings, event schema mismatches, data-quality issues, and a one-page "metrics that matter" review with owners.

### AMB-6 Copy and Content Editor

**Goal:** every word on the site earns its place and sounds like the product, not like a template.

**What they check:**
1. **Clarity in five seconds.** Hero headline says what it is and who it is for; the subhead adds one concrete detail; one primary CTA with a verb that says what happens next; no slogan, no "it's not X, it's Y", no "why choose us" filler.
2. **Voice standard.** Plain, specific, active, US English, sentence case, short sentences; no emojis or exclamation marks; restrained em dashes; banned buzzwords and AI patterns from `../writing/README.md`; no "revolutionary", "seamless", "leverage", "empower", "unlock", "elevate".
3. **Honesty.** No invented testimonials, reviews, logos, awards, customer counts, or "trusted by N"; every number has a source and a date; no guarantees ("risk-free", "approved", "clinically proven") without substructure; placeholder copy is labelled and never shipped.
4. **Microcopy and states.** Buttons describe the action and the pending state; empty, loading, error, and partial states explain what happened and what to do next; error messages name the next step; form labels and helper text; 404 and no-results copy; confirmation and destructive-action copy (undo vs confirm); legal-page summaries in plain language.
5. **Accessible language.** Link text makes sense out of context (no "click here"), headings describe sections, alt text describes the image's purpose, no text baked into images, jargon defined once.
6. **Consistency.** One name for each feature/plan/button across nav, hero, pricing, emails, and docs; British vs US spelling consistent; date/number formats consistent with the locale.

**Method:** read the live page top to bottom, then read it aloud; mark every sentence that could be cut or made concrete; check mobile line lengths and button truncation. Quote the exact text and the replacement. Map to `../writing/README.md`, `../design/avoiding-ai-ui-slop.md`, `../i18n/README.md`.

**Output:** a copy table (location, current text, replacement text, rule/reason) plus a short list of structural copy issues (missing states, unclear CTA).

### AMB-7 Privacy and Legal Reviewer

**Goal:** the site says what it actually does with data, and does what it says — before a regulator, a user, or a plaintiff checks.

**What they check:**
1. **Policy vs reality.** Privacy policy matches live data flows (forms, analytics, cookies, error tracking, LLM processors, email, payments); processors listed with purpose/region/retention; effective date and version current; the entity is named; a monitored contact email is inside the policy.
2. **Consistency with other legal pages.** Terms, refunds/cancellation, acceptable use, cookie policy, accessibility statement, security/disclosure policy (`security/vulnerability-disclosure.md`) do not contradict each other or the product; footer and signup links resolve to real pages (`../legal/README.md`).
3. **Consent and cookies.** Banner/tracking agree: nothing non-essential loads before consent, preferences can be changed later, no pre-checked boxes, no "reject" dead end; children's data handled (`COPPA`); email/SMS marketing uses double opt-in or clear consent with working unsubscribe (`../email/README.md`).
4. **Consumer rights.** Access/export/delete/correct path is documented and works; the delete flow explains what happens; deletion is tested (request → processed → verified); retention TTLs actually run; backups deletion caveat stated.
5. **Consumer claims.** Reviews/testing claims, fake stats, dark patterns, auto-renew disclosures, price-change and cancellation terms match the law and the checkout flow (`../payments/paddle.md`); testimonials have permission.
6. **Reviewer-friendly record.** Keep a dated checklist of what was reviewed, what changed, and whom to call for legal decisions. This is engineering risk review, not legal advice — say so and flag items for counsel.

**Method:** read-only review of pages, code paths, and network requests; no penetration testing (that is Red/Blue). Map to `../legal/README.md`, `../legal/ip-and-copyright-safety.md`, `../privacy/README.md`, `../email/README.md`, `../payments/paddle.md`, `../accessibility/README.md`, `../security/vulnerability-disclosure.md`.

**Output:** findings by page/document with the exact claim or data flow, the rule or statute it touches, severity, and fix; a list of items needing counsel or a business decision.

## Checklist

- [ ] Team colour chosen from the table; Amber for specialist reviews (SEO, UI, accessibility, performance, analytics, copy, legal).
- [ ] One role per child; brief contains scope, targets, rubric docs, deadline, `STOP`, output paths, and explicit "do not edit the repo" for reviewers.
- [ ] Findings cite page/screenshot + standard/rule ID + concrete recommendation + owning doc; no taste-only complaints.
- [ ] UI findings include light + dark, desktop + mobile screenshots and recommended mockups/Figma artefacts; no invented content or stock media.
- [ ] Green implements after the review closes; designer reviews the shipped page against the mockup; parent records lessons back into this repo or the checklist.
