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

## Checklist

- [ ] Team colour chosen from the table; Amber for specialist reviews (SEO, UI, accessibility, performance, analytics, copy, legal).
- [ ] One role per child; brief contains scope, targets, rubric docs, deadline, `STOP`, output paths, and explicit "do not edit the repo" for reviewers.
- [ ] Findings cite page/screenshot + standard/rule ID + concrete recommendation + owning doc; no taste-only complaints.
- [ ] UI findings include light + dark, desktop + mobile screenshots and recommended mockups/Figma artefacts; no invented content or stock media.
- [ ] Green implements after the review closes; designer reviews the shipped page against the mockup; parent records lessons back into this repo or the checklist.
