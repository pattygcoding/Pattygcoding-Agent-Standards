# UI Design

Visual and interaction standards for websites and apps in this account. The goal is interfaces that look deliberate, feel fast, and work for everyone.

> See also: [`avoiding-ai-ui-slop.md`](avoiding-ai-ui-slop.md) — the specific tells of AI-generated UI and its **hard bans** (no bento grids, drop shadows, Liquid Glass, sparkles, pastel palettes, coloured left stripes, terminal-window mockups, checkmark bullets, emojis, Lucide icons, spinners-for-loading, Inter/Geist/Space Grotesk/IBM Plex Mono/JetBrains Mono, "it's not X, it's Y" copy) plus five states and how to prompt against them. [`tokens.md`](tokens.md) — token layers/naming, contrast pairs, z-index scale, component contracts, keyboard traps. [`ux-principles.md`](ux-principles.md) — ten interaction/UX rules: pulse to confirm, expand the same element, crossfade icons with blur, rubber band past the edge, pause gracefully, stage the focus, Fitts's law, Hick's law, Doherty threshold (~400 ms), motion with purpose. [`landing-effects.md`](landing-effects.md) — front-page signature effects to consider (exploded-video scroll assembly, drag before/after hero, liquid distortion transition) with reduced-motion fallbacks, keyboard/aria, no scroll-jacking, performance budgets and tests.

## Layout and hierarchy

- Mobile-first; design for 320px first, then 768px, 1024px, 1440px+. Nothing should overflow or require horizontal scrolling at 320px.
- Generous whitespace; align to a consistent spacing scale (4/8px steps or the repo's existing tokens). Don't invent one-off margins.
- Clear visual hierarchy per view: one primary action, one `<h1>`, secondary actions visually subordinate.
- Use a consistent page shell for content pages (eyebrow/kicker → h1 → description → content), matching the portfolio's existing pattern.
- Grid/flex for layout, never floats or absolute positioning for structure.

## Typography

- One UI sans for all readable text (headings, body, labels, tags, metadata); add monospace only for real code blocks or terminal output, never for small/eyebrow labels (UI-36).
- Body text at least 16px, line-height ~1.5–1.7; measure (line length) 50–75 characters.
- Sentence case; comfortable weights; don't use ALL CAPS for long text.
- Avoid faux bold/italic and more than 2 weights per family.

## Colour, gradients, and theming

- Use the existing CSS custom properties/tokens for colour, spacing, and radius. If a new token is needed, add it to the theme definition — not a hardcoded hex in a component.
- Define both light and dark themes when the app has a theme switcher; test both. Every surface: background, card, border, text, muted text, accent, focus ring, state colours.
- Accent colour used sparingly for primary actions, links, focus, and key highlights — not for body text. One accent per project plus semantic status colours.
- Meet contrast requirements (see `accessibility/`): text 4.5:1, large text/icons/UI boundaries 3:1.
- Background imagery gets a scrim/gradient so text stays readable on the brightest and darkest areas.
- **No default AI gradients.** The blue/purple/indigo/cyan "tech startup" gradient — on backgrounds, buttons, text, borders, or as blurred blobs — is banned. No gradient text (`background-clip: text`), no glassmorphism or **Liquid Glass** (translucent/refractive glass panels, blurred glass nav bars, specular highlights), no neon glow, no gradient card overlays. Flat surfaces, 1px hairline borders, solid accent fills. A gradient is allowed only as a same-hue tonal step or flat photo scrim, documented in a comment and verified in both themes. See [`avoiding-ai-ui-slop.md`](avoiding-ai-ui-slop.md#the-gradient-trap-no-default-ai-gradients).
- **No drop shadows.** No `box-shadow` drop shadows (Tailwind `shadow-*`) on cards, modals, popovers, buttons, images, or sticky headers. Elevation is a 1px hairline border and/or a surface-tone step; overlays use a flat scrim, not a shadow. (`:focus-visible` rings are required and are not drop shadows.)
- **No basic pastel colours** (mint, lavender, baby blue, blush, peach, butter, seafoam) as surfaces, card fills, badges, or buttons. Neutrals + one saturated, contrast-checked accent; light tints only for semantic status and still at AA contrast.
- **Not every corner needs to be a pill.** Pick one radius family from the tokens (mostly `sm`/`md` — 6–8px) and use it consistently; don't make buttons, inputs, search bars, cards, panels, tabs, or tags all `rounded-full`/capsule-shaped. Pills are for avatars/dots and short status chips only.
- **No unnecessary stat banners.** No "10,000+ users · 99.9% uptime · 4.9★" rows, "by the numbers" bands, or filler metric strips on landing pages or dashboard headers. Real numbers only where they inform a decision and can be substantiated; otherwise remove.
- **No tiny all-caps banners.** No letterspaced uppercase announcement strip/banner/eyebrow bar above the hero or sections ("NEW · AI-POWERED", "NOW IN BETA"). Uppercase only for short inline labels; an announcement, if needed, is sentence-case plain text in the content flow.
- **Give it one thing worth looking at.** Each page/view has one clear focal point — one primary idea, visual, or action — and everything else is quieter. No wall of equal-weight cards, competing badges, or decoration crowding a weak center; if everything is emphasised, nothing is.
- **Landing pages: demo video first.** Lead with a real product demo video at or near the top — directly under the headline + one primary CTA, above the fold, not at the bottom — before considering any scroll effect. Short (10–25 s), muted, looping, poster frame, ≤ ~2–4 MB, captions if speech, visible pause control, no autoplay under `prefers-reduced-motion` (poster + play). See [`landing-effects.md`](landing-effects.md).
- **No 01/02/03/04 numbering.** No zero-padded index labels (`01`, `02`, `03`) or number chips decorating features, steps, or cards. Where order genuinely matters (checkout, setup, onboarding), use plain "Step 1" text or an ordered `<ol>` — not tiny monospace numerals above every tile.
- **De-emphasize centering.** Default to left-aligned on the content column: body text, headings, lists, forms, inputs, tables, cards, feature sections, pricing, dashboards, footers. No centered hero stack (headline + paragraph + buttons), no centered marketing sections or card grids, no centered paragraphs, no justified text. Centering is reserved for a short narrow block — empty-state/success message, modal confirm, single-line CTA — at ≤ ~48ch; never a full-width section.
- **No pills or kicker lines above headlines.** No rounded badge/chip/capsule and no plain-text kicker/eyebrow or decorative short rule above an h1/h2/section or card title ("New", "AI", "Beta", version tags, eyebrow pills, slogan kickers). Headings start with the heading (UI-19, UI-35).
- **No bento grids.** No mosaic of mixed-size tiles on landing pages, dashboards, or feature sections — use a regular grid/list with equal items.
- **No coloured left stripes** (`border-left` accent bars) on cards, callouts, alerts, list rows, or quotes.

## Typography and font choices

- **One UI family, plus mono only for real code:** one UI/body sans (optionally a matching display cut) for headings, body, labels, metadata, tags, and tabular data; monospace only for actual code blocks/terminal output, never labels or eyebrows (UI-36).
- **Use the project's font tokens.** Never introduce a random Google Font in a component; adding a family is a design-system change and needs a reason.
- **Banned fonts: Inter, Geist (Sans/Mono), Space Grotesk, IBM Plex Mono, JetBrains Mono** — never add, link, or leave them in `font-family` stacks. pattygcoding.com sites use **IBM Plex Sans** for UI; never IBM Plex Mono for labels, code, or metadata. Replace banned families with an allowed family.
- Acceptable sans: IBM Plex Sans (default), Public Sans, Source Sans 3, Manrope, Satoshi (if licensed), or the platform UI stack. Acceptable mono: Azeret Mono, Martian Mono, Fragment Mono, Spline Sans Mono, or `ui-monospace`. IBM Plex Mono is banned. Avoid script/handwriting, decorative serifs in body copy, condensed fonts for long text.
- **Two weights** (400 body, 500/600 emphasis). No weight 300 for body, no faux bold/italic, uppercase only for short labels with letter-spacing.
- **Type scale:** 4–6 token sizes, body ≥ 16px, line-height 1.5–1.7 body / 1.15–1.35 headings.
- **Measure:** long copy capped at 45–75 characters (65ch). **Tabular numbers** for prices, metrics, timestamps, and tables.
- Web fonts: `font-display: swap`, preload the primary file, define metric-compatible fallbacks. Long words wrap (`overflow-wrap: anywhere`); no fixed-height text containers.

## Components and states

- Reuse existing primitives (buttons, links, inputs, cards, tabs, modals). Don't restyle a button per page.
- Buttons: clear labels (verb + object), one primary style per view, visible hover/active/disabled/focus states. Min height 44px on touch targets.
- Inputs: visible labels, consistent heights and radii, error text under the field, helper text where format matters.
- Cards: consistent padding, radius, and 1px hairline border token; **no drop shadows**; whole-card links only when there is one destination.
- **Loading: skeleton loaders only.** Every data-loading area (page, card, table, list, chart) shows a skeleton matching the final layout's geometry and reserved height until content arrives — no page spinner, no card/table spinner, no "Loading…" text. Skeletons are flat neutral blocks (opacity pulse allowed, no gradient shimmer, respects `prefers-reduced-motion`), announced with `role="status"`/`aria-busy`. Submit buttons show a disabled pending label, not a spinner over the data view.
- **No terminal-window mockups** (fake window dots/title bars/prompt boxes) as decorative UI.
- **No checkmark bullets** — feature/perk lists use plain bullets or lines, not ✓ tick columns; check icons only as real status indicators beside text.
- Empty states: explain what would appear and give a next action.
- Errors: human-readable message plus retry; never raw error codes.
- Success/feedback: toast or inline confirmation that does not steal focus and is announced to assistive tech.
- Modals/drawers: clear title, close button, Escape to close, focus trapped, backdrop click closes unless destructive.

## Destructive actions and undo

- **Undo toast rule:** deleting/archiving/moving content is reversible (soft delete or deferred hard delete) and shows a toast with an **Undo** action for ~8–10 seconds — instead of a blocking "Are you sure?" dialog. Confirm modals only for irreversible or high-blast-radius actions (account deletion, cancelling a paid subscription). Toast copy is past tense + "Undo" ("Estimate deleted · Undo"), `role="status"`/`aria-live="polite"`, keyboard-reachable button, timer pauses on hover/focus, server undo idempotent. No fake undo if the action can't be reversed. (Rule `UI-22` in [`avoiding-ai-ui-slop.md`](avoiding-ai-ui-slop.md#destructive-actions-offer-undo-not-just-a-confirm-dialog).)

## Motion

- Motion is functional: show cause/effect (expand, load, transition), not decoration for its own sake.
- 150–300ms for micro-interactions with ease-out; avoid bounce/flashy effects in product UI.
- Always respect `prefers-reduced-motion` (disable or shorten). No autoplaying video with sound; no scroll-jacking.
- Animate `transform`/`opacity` rather than layout properties where possible.

## Iconography and imagery

- **Prefer Tabler icons; no Lucide.** **Tabler Icons** (`@tabler/icons-react`) is the house standard for every icon, including replacements for existing Lucide ones. `lucide-react`/`lucide` and Lucide-derived sets are banned. If a repo already uses another non-Lucide family consistently, keep it or migrate fully to Tabler (brand marks from `react-icons/fa` are fine) — never mix families. One family per project, one stroke weight. Decorative icons `aria-hidden="true"`; icon-only buttons get accessible names.
- **No sparkle icons** (✨, sparkles/magic-wand glyphs or SVGs) — not even on AI-generation controls; use a plain verb label and a normal icon from the family if needed.
- **No fake reviews or social proof** — no invented testimonials, ratings, review counts, customer logos, "trusted by N" numbers, awards, or press quotes, even as placeholders/demo content in shipped UI. Real, permissioned, traceable quotes and numbers only; otherwise omit the section (`../legal/README.md#reviews-testimonials-and-social-proof`).
- **No emojis anywhere in the interface** — copy, headings, buttons, labels, toasts, errors, alt text, empty states, docs, commit messages. Use the icon set, not pictographs. (See [`avoiding-ai-ui-slop.md`](avoiding-ai-ui-slop.md#no-emojis-in-the-interface).)
- Use SVG for logos/icons where possible; `alt` text is meaningful or empty for decorative images. Compress photos; use modern formats; set dimensions to avoid layout shift.
- **Prefer generated or self-made images.** Default to AI-generated images (commercially licensed tool) or hand-built SVG/CSS/diagrams/charts over sourcing real photos — zero third-party copyright to clear and it avoids stock-crawler and viral-clip claims. Prompt rules: no copyrighted characters/franchises/logos, no named living artists' styles, no imitation of specific stock photos or real people, and never present a generated face as a real customer/employee/testimonial. Keep the tool + prompt + date in the provenance entry.
- **Every image needs provenance:** generated/self-made (preferred), commissioned, CC0/public-domain, or paid-licensed assets — never from Google Images/Pinterest/social posts/other sites, no watermarked stock, no viral clips or movie/game stills. Record source + licence in `assets/CREDITS.md` and keep the credits page current (`../legal/ip-and-copyright-safety.md`). No hotlinked remote images or unlicensed fonts.
- Consistent icon size and stroke relative to text.

## Content design

- Direct, concrete copy: verbs on buttons, no filler, no exclamation marketing tone (see `i18n/` for voice).
- Numbers formatted per locale (`Intl.NumberFormat`), dates relative or localised.
- Error copy explains what happened and what to do next, in plain language, no blame.
- Truncate with ellipsis only where the full value is available (tooltip/title or detail view).

## Accessibility baked in

- Keyboard reachable, visible focus, semantics, labels, contrast, reduced motion — see `accessibility/README.md`. Design reviews include keyboard and zoom checks.

## Performance perception

- Fast first paint: preload hero image/font, keep above-the-fold JS small.
- Reserve space for images/embeds (aspect-ratio, width/height) to avoid CLS.
- Instant feedback on interaction (pressed state, optimistic update) within 100ms.

## Checklist for a UI change

- [ ] Uses design tokens and existing components; no new hardcoded colours/spacing.
- [ ] No blue/purple/violet/cyan AI gradients, gradient text, glassmorphism/Liquid Glass, glow effects, **drop shadows, bento grids, pills above headlines, coloured left stripes, terminal-window mockups, or basic pastel palettes**.
- [ ] Layout is left-aligned by default; no centered hero/sections/grids/paragraphs (centering only in short narrow empty-state/modal blocks).
- [ ] One radius family; no capsule pills on buttons/inputs/cards/tags; no stat banners or filler metrics; no tiny all-caps banners; no 01/02/03/04 numbering; one clear focal point per view.
- [ ] No emojis, **sparkle icons, checkmark bullets, or Lucide icons** in copy, headings, buttons, labels, errors, alt text, docs, or components — **Tabler icons preferred**, one family only.
- [ ] Landing page leads with a real demo video at/near the top (short, muted, poster, pause control, reduced-motion safe), not a decorative scroll effect.
- [ ] No fake reviews/testimonials/ratings/logos/customer counts; every piece of social proof is real, permissioned, traceable, and current.
- [ ] Images are generated/self-made where possible (AI with commercial licence or hand-built SVG/charts); real photos only when properly licensed/CC0 and recorded in credits; no AI faces presented as real customers/staff.
- [ ] Fonts come from the project's font tokens (max two families, two weights); **no Inter, Geist, Space Grotesk, IBM Plex Mono, or JetBrains Mono**; no random web font added.
- [ ] Every loading area uses a **skeleton loader** matching the final layout — no spinners over data views, no "Loading…" text.
- [ ] Copy has no "it's not X, it's Y" / "not just X" constructions.
- [ ] Responsive at 320/768/1024/1440; no overflow; touch targets ≥ 44px.
- [ ] Light and dark themes verified.
- [ ] Loading, empty, error, and success states designed.
- [ ] Destructive actions are reversible with an Undo toast (or a confirm dialog only when truly irreversible).
- [ ] Hover/focus/active/disabled states present.
- [ ] Motion respects reduced-motion preference.
- [ ] Copy goes through i18n keys; matches voice and contains no banned buzzwords.
- [ ] Contrast checked (text 4.5:1, UI/icons 3:1).
