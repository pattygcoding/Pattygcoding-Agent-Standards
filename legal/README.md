# Legal Pages and Disclosures

What legal pages a site or app should ship, what each must contain, and how to wire them in. Takeoff Engine is the reference implementation for a paid web app (`.tsx` pages under `src/core/components/legal/`), but the set below is broader — use it as the checklist and extend Takeoff's set where a product needs more.

> **Copyright trolls and IP protection:** [`ip-and-copyright-safety.md`](ip-and-copyright-safety.md) — demand-letter players (PicRights/Copytrack/Getty, Strike 3, Higbee, ViralHog/Jukin, Nintendo/Disney/Toho/King, Monotype/Oracle), asset/image/font/code sourcing rules that prevent claims, the demand-letter/DMCA playbook, credits/provenance and CI checks.

> **This guide is engineering/checklist guidance, not legal advice.** Drafts and policy changes should be reviewed by counsel before launch, especially for paid products, EU/UK users, or domain-specific liability (construction estimating, financial, health). Don't invent legal facts or make compliance claims ("SOC 2 compliant") you can't substantiate.

**Enforcement:** `review` / `manual` (plus `test` for footer link availability and route rendering).

## Which pages a product needs

| Page | Marketing site | Paid SaaS / app | Store / e-commerce | API / B2B | Notes |
| --- | :---: | :---: | :---: | :---: | --- |
| Privacy Policy | ✓ | ✓ | ✓ | ✓ | Required whenever personal data is collected (nearly always) |
| Terms of Service | ✓ (short) | ✓ | ✓ | ✓ | Contract for using the service/site |
| Acceptable Use Policy | — | ✓ | ✓ | ✓ | What users may/may not do |
| Refund & Cancellation Policy | — | ✓ | ✓ | ✓ | When money changes hands |
| Billing / auto-renewal disclosures | — | ✓ | ✓ | ✓ | At checkout + pricing page, not only in ToS |
| Cookie Policy + consent | ✓ | ✓ | ✓ | ✓ | Whenever non-essential cookies/trackers exist |
| Legal Disclaimer / liability notice | ✓ | ✓ | ✓ | ✓ | Especially domain-specific outputs |
| Accessibility Statement | ✓ | ✓ | ✓ | ✓ | Public commitment + feedback channel |
| DPA + subprocessor list | — | ✓ (EU/B2B) | — | ✓ | When processing personal data on behalf of customers |
| DMCA / copyright takedown notice | ✓ | ✓ | ✓ | — | If user content can be posted |
| Security page (optional) | — | ✓ | — | ✓ | Practices, disclosure contact |
| Company / contact info | ✓ | ✓ | ✓ | ✓ | Legal entity, address, email |

## What each page must include

### Privacy Policy

- **Who we are** (legal entity: Patty G Technologies LLC, contact email, address where required) and effective/last-updated date + version.
- **What we collect** by category: account data, content/uploaded files, usage/analytics, device/log data, cookies/identifiers, payment data (handled by the payment provider — say so), communications; how it's collected (you provide it, automatic, third parties).
- **Why we use it / lawful basis** (contract, consent, legitimate interest, legal obligation) and what happens if consent is withdrawn.
- **Sharing:** subprocessors/third parties by name or category and what they receive (hosting/CDN, database/auth provider, email, payments/Paddle, analytics, error tracking, LLM/PDF providers, map/geocoding), legal disclosures.
- **Cookies & tracking** summary + link to Cookie Policy / settings.
- **Retention** per category (or "as described in our retention policy" with specifics).
- **International transfers** and safeguards if data leaves the user's region.
- **User rights:** access, correct, delete, export, object, portability, withdraw consent, lodge a complaint with a supervisory authority; how to exercise them (contact / in-app delete/export, `privacy/README.md` DSAR hooks) and expected response time.
- **California (CCPA/CPRA) and other state addenda** where users live there: categories collected/sold/shared (usually "we do not sell"), opt-out rights, non-discrimination.
- **Children's data:** minimum age (typically 13/16), no knowing collection from minors.
- **Security** summary (don't overclaim), breach notification reference.
- **Changes** process and how users are notified; contact details; DPO/EU representative if applicable.

### Terms of Service

- Acceptance (by creating an account / using the service), eligibility & age, account responsibility (credentials, accurate info).
- License to use the service, restrictions, **Acceptable Use** (by reference), third-party services and links.
- **Fees, subscriptions, auto-renewal, taxes** — how billing works, renewal terms, how to cancel, price-change notice; link to Refund & Cancellation Policy and the checkout disclosures.
- **Your content / uploaded data:** ownership stays with the user; the licence you need to host/process it to provide the service; how it's deleted on account deletion.
- **Our IP:** the service, software, output formats/templates ownership; feedback licence; trademarks.
- **Outputs & reliance:** AI/automated calculations are tools — user is responsible for verifying deliverables (estimating outputs, generated proposals) before professional use; cross-reference the Legal Disclaimer.
- **Disclaimers** ("as is", no warranty of fitness), **limitation of liability** (cap), **indemnification** (user indemnifies for misuse), exclusions consumer rights can't override (EU/UK/AU statutory rights).
- **Termination** (by user, by us for breach) and effects (data export window, deletion).
- **Dispute resolution, governing law, venue** (e.g. State of Florida, USA), class-action waiver only where enforceable, small-claims carve-out.
- Changes to Terms (notice period), severability, assignment, entire agreement, contact.

### Acceptable Use Policy

- Prohibited conduct: illegal activity, infringement, malware, abuse of the service (scraping beyond limits, credential stuffing, denial of service, reverse engineering the service where prohibited, circumventing rate limits), uploading unlawful/unlicensed content, using outputs to violate law or misrepresent credentials, generating content that harms.
- **AI/LLM-specific:** don't submit data you aren't authorised to process; review outputs before professional reliance; no using the service to make automated decisions about people in prohibited ways.
- Enforcement: suspension/termination, reporting, cooperation with authorities; appeal/contact.
- Keep it separate from ToS but referenced from it (Takeoff's `UsagePolicyPage` = Acceptable Use Policy & Platform Terms).

### Refund & Cancellation Policy

- Plans, billing intervals, trial terms (length, what happens at trial end, automatic conversion to paid).
- **How to cancel** (in-app path, no dark patterns; takes effect at period end or immediately), access after cancellation.
- **Refund eligibility:** window (e.g. 14/30 days for first purchase), exceptions (used usage credits, consumed exports, custom work), how to request (email/contact), processing time and method.
- **Prorations** for plan changes/upgrades/downgrades; credits; failed payments/dunning; chargeback instructions ("contact us first").
- **Statutory rights:** EU/UK 14-day withdrawal right and its digital-service/consent exception, Australian consumer guarantees — state that these override nothing.
- **Payment provider:** if Paddle/Stripe acts as Merchant of Record, note who to contact and how refunds are processed through them, consistent with the provider's buyer terms.
- Auto-renewal notice: clear statement of recurring charge, amount, and how to stop it (FTC "click-to-cancel"/ROSCA-style requirements) — mirrored at checkout.

### Legal Disclaimer (domain-specific liability)

- Statement that outputs are estimates/tools, not professional advice (engineering, construction, takeoff quantities, legal, financial); no guarantee of accuracy; user must verify quantities, codes, loads, prices against source drawings/specs and licensed professional judgement.
- Limitation on reliance; third-party data (imported spreadsheets, vendor formats) may be wrong; AI-assisted extraction is probabilistic and reviewed by the user.
- Who bears responsibility for bids/proposals built from the output.
- Takeoff Engine's `LegalDisclaimerPage.tsx` ("Legal Disclaimer & Estimating Liability") is the model for a domain tool; adapt the subject matter.

### Accessibility Statement

- Target standard (WCAG 2.2 AA), conformance status (e.g. "largely conformant" with honest known limitations), what's been tested and how (automated + manual keyboard/screen-reader, browsers tested).
- Known limitations with alternative access/workaround; feedback mechanism (email, response time); date of last assessment; responsible party.
- Links to the accessibility page/contact; don't claim "fully accessible" without evidence.

### Cookie Policy and consent (if tracking exists)

- Categories (strictly necessary, preferences, analytics, marketing), examples/tools used, purposes, retention, third parties.
- How to manage/withdraw consent (preference centre/footer link), and how consent is gated (`privacy/README.md`).
- Keep it in sync with the Privacy Policy's cookies section and the actual cookie consent config.

### Data Processing Agreement + subprocessors (B2B / EU)

- DPA addendum for customers whose data you process (controller/processor roles, security measures, subprocessor authorisation, data-deletion on termination, audit).
- Public **subprocessor list** with purpose and region, versioned; notify on changes; link from the Privacy Policy.
- Retention/support access descriptions.

### DMCA / copyright

- Takedown agent contact/name/address, what a notice must include, counter-notice process, repeat-infringer policy — only needed if users can upload/post content shown publicly; for private processing it's optional.

### Company / contact block

- Legal entity name (Patty G Technologies LLC), business address (registered agent/mailbox if you don't want to publish a home address; must be real and monitored — same rule as `email/README.md`), support email, response expectations; link from the footer and legal pages.

## Reviews, testimonials, and social proof

**Never fabricate social proof.** This is both a product-quality rule and a legal exposure, and it applies to landing pages, pricing tables, app dashboards, emails, and docs.

- **Banned outright:** invented testimonials (even "example" ones in shipped UI), AI-generated quotes presented as customers, fake star ratings or review counts, made-up "trusted by 2,000+ teams" / user / download / project numbers, customer logos you don't actually have as customers, fake awards/badges/press quotes, fake case studies or before/after results, placeholder names ("John Doe", "Acme Corp") left in a live page, `aggregateRating`/review schema in structured data that isn't from real reviews.
- **Legal basis (US):** the FTC's **Rule on the Use of Consumer Reviews and Testimonials** (16 CFR Part 465, effective October 2024) bans fake or AI-written reviews and testimonials, review hijacking, buying reviews, company insiders writing reviews without disclosure, and misrepresenting review status; the FTC Act §5 also covers deceptive claims more broadly. Other jurisdictions (UK DMCC/CPRs, EU UCPD/Omnibus Directive) have similar prohibitions and require verification of reviews. Don't invent facts, and don't claim "verified reviews" unless you actually verify them.
- **What is allowed:** real quotes from real named customers/users with their permission (written or email is fine; keep the record), attributed as they agreed (name, role/company; initials/anonymous only if that's what they consented to); real aggregate numbers you can compute and date ("18,204 takeoffs imported since Jan 2026" — keep the query/report); real logos of real customers where you have permission to use their mark; real third-party ratings shown with source and date.
- **If there are no reviews yet:** no reviews section. Don't fill the space with generic praise, invented badges, or "coming soon" fake quotes. Real scarcity/unlaunched status is fine.
- **Demo/preview builds:** mock testimonials are allowed only behind an explicit non-production flag/env (like mock billing) and must never render on the public site or in emails; ideally delete them once the component is built.
- **Reviews feature in the product:** if users can leave reviews, don't suppress negative reviews, don't edit meaning, disclose incentives, don't post as the business, and keep a moderation/abuse path (`privacy/README.md`, `security/README.md`). Don't add review rich-snippet schema until you have genuine reviews and a policy for them (`frontend/seo.md`).
- **Substantiation:** any performance/stat claim ("saves 4 hours per bid", "99.9% uptime", "SOC 2") needs a real, current basis; marketing copy answers to the same bar (`writing/README.md`).

## Wiring it into the app

- **Routes & canonical URLs:** use one canonical route per document (`/privacy`, `/terms`, `/refund`, `/acceptable-use`, `/disclaimer`, `/accessibility`, `/cookies`). Alias routes (`/privacy-policy`, `/terms-of-service`, `/refund-policy`, `/legal-disclaimer`) are fine for discovery/compat — either **301** them to the canonical or give each its own canonical tag pointing at the canonical URL. Don't leave duplicates indexable with no canonical. Takeoff Engine prerenders both sets today; the standard is canonical-to-primary (or redirects).
- **Footer links on every page** (app shell + marketing + legal pages) with clear labels; also link at signup/checkout ("By creating an account, you agree to the Terms of Service and acknowledge the Privacy Policy") and in promotional email footers where relevant.
- **Prerender + SEO:** legal pages are public routes → add them to the prerender `ROUTES` table (`content: true`), `robots.txt` allow list, `sitemap.xml`, and `SeoHead` metadata (`frontend/seo.md`). Takeoff Engine does this in `scripts/prerender-public.mjs`.
- **Copy lives in the English locale file** if the app is i18n-aware (Takeoff uses `t('core.privacyPolicy.title')` etc. and renders React components, not markdown files); long legal copy can stay as components but headings/title/meta should go through i18n. Keep legal pages readable: semantic headings, plain language, mobile-friendly, accessible (`accessibility/README.md`).
- **Versioning and acceptance:** show "Last updated: <date>" and a version; keep an archive of prior versions (URL-stable, e.g. `docs/legal/archive/privacy-2026-xx-xx.md` or `/legal/privacy/v1`) and record acceptance at signup/checkout (user id, terms version, timestamp) if the contract needs enforceability. Update the version whenever data practices/processors change.
- **Single source of truth:** the implemented behaviour must match the document — new tracker, new subprocessor (LLM, analytics, error tracking), new data field, or new retention job → update Privacy Policy/Cookie Policy/subprocessor list and bump the date in the same change (`privacy/README.md`).
- **Consistency:** terms/refunds/pricing page/checkout must agree on trial length, price, cancellation path, and refund window. Grep for contradictions when changing one.

## Takeoff Engine coverage vs recommended additions

Takeoff has: Privacy Policy, Terms of Service, Refund & Cancellation Policy, Acceptable Use Policy & Platform Terms, Legal Disclaimer & Estimating Liability, Accessibility Statement — and wires them through prerender/robots/sitemap/`SeoHead`.

Recommended gaps to consider for Takeoff and other paid apps:
- Public **Cookie Policy / cookie settings** if any analytics/tracking is loaded (and confirm consent gating).
- **Subprocessor list** and **DPA** if serving EU/UK or business customers.
- Explicit **California/EU rights sections** and an easy **DSAR/delete** path linked from the Privacy Policy.
- **Canonical/redirect handling** for the `/privacy-policy` ↔ `/privacy` style duplicates.
- **Version archive + acceptance record** at signup/checkout.
- **DMCA/takedown** only if user-uploaded content is shown to other users.
- **Security/disclosure contact** page (nice-to-have).

## Anti-patterns

- Unlicensed/random web images or stock photos: prefer generating your own (AI tool with commercial terms) or building SVG/diagram assets over sourcing real photos (`ip-and-copyright-safety.md`).
- Fake or placeholder testimonials/reviews/logos/counts ("trusted by 10,000", "★★★★★ from real users") — banned in shipped UI and emails; remove the section instead.
- "SOC 2 compliant", "GDPR compliant", "bank-level encryption" without the report/implementation behind it.

- No legal pages until "after launch".
- A Privacy Policy that lists fewer data types/processors than the app actually uses (contradicts the PII inventory).
- Refund window in the policy ≠ what the checkout/FAQ says; no cancellation path described.
- No governing law/liability limits, or copied-in clauses that contradict local consumer rights.
- Fake/poisoned company address or unreachable contact email (also hurts email compliance).
- Legal pages excluded from prerender/robots/sitemap or hidden from the footer.
- Updating policy text without bumping the effective date/version, or breaking old version URLs.
- Claiming compliance certifications not obtained; "fully WCAG AA compliant" with no audit.

## Tests and checks

- E2E/component: every page renders footer links to all required legal routes; each legal route renders with the right `<title>` and an `<h1>`.
- Prerender output contains each legal route's HTML with canonical/OG metadata; `robots.txt` allows them; `sitemap.xml` lists them.
- Links inside legal pages resolve (no 404/anchors to removed sections).
- Axe check passes on legal pages; tables/lists readable at 320px.
- Terms/refund/pricing consistency: a test or checklist item greps for trial length/refund days across pages (manual is fine for now).
- Signup/checkout acceptance text links to current Terms version.

## Checklist

- [ ] Privacy Policy (with data categories, purposes, processors, retention, rights, contact) published, dated, versioned.
- [ ] Terms of Service (acceptance, billing/auto-renewal, content licence, IP, disclaimers, liability, termination, governing law).
- [ ] Acceptable Use Policy linked from Terms.
- [ ] Refund & Cancellation Policy matches pricing/checkout (trial, cancellation path, refund window, statutory rights, payment provider note).
- [ ] Billing disclosures at checkout/pricing (recurring charge, amount, how to cancel).
- [ ] Cookie Policy + consent/preference link if tracking exists; matches actual cookies.
- [ ] Legal disclaimer for domain outputs (estimating/AI) — user verification responsibility stated.
- [ ] Accessibility Statement with target, status, known limitations, feedback contact, date.
- [ ] DPA + published subprocessor list if EU/B2B; DMCA if public user content.
- [ ] Company entity + real monitored address + contact email in footer/legal pages.
- [ ] Canonical route per document; aliases redirect or point canonical; duplicates not unmanaged.
- [ ] Legal routes in footer on every page, prerendered, in robots/sitemap, with SeoHead metadata; i18n headings/meta.
- [ ] Effective/last-updated dates + version archive + acceptance record at signup/checkout.
- [ ] Behaviour changes (new tracker/processor/field/retention) update the policy in the same change.
- [ ] Counsel review before launch/material change; no unsupported compliance claims.
