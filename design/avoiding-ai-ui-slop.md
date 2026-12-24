# Avoiding AI UI Slop

*A practical guide to intentional interface design — adapted for this repo from a Gemini guide, with tweaks for the stack used here. Companion to [`design/README.md`](README.md) and [`../accessibility/README.md`](../accessibility/README.md).*

"AI UI slop" is the recognizable, generic, and often dysfunctional aesthetic produced when interfaces are generated with minimal direction. Its tells: purple-to-cyan gradients, excessive glassmorphism, gratuitous sparkle icons (✨), bento grids, rows of identical rounded cards with heavy drop shadows, golden-ratio pastel washes, checkmark feature lists, fake terminal windows, meaningless KPI badges, and hollow marketing copy.

AI tools are extraordinary accelerators for frontend engineering, but unless explicitly constrained they default to the statistical average of Dribbble shots and generic SaaS templates. This guide is the constraint list: what to avoid, what to do instead, and how to prompt an agent so the output has craft, clarity, and usability.

## 0. Hard bans (no exceptions)

These are banned outright in this account's interfaces — not "use sparingly", not "unless it looks good":

- **[UI-01]** **No bento grids.** Not on landing pages, not on dashboards, not for feature sections. No asymmetric mosaic of mixed-size rounded tiles. Use a normal grid/list with consistent columns.
- **[UI-02]** **No Inter, Geist (Sans or Mono), Space Grotesk, IBM Plex Mono, or JetBrains Mono.** Not for UI, headings, labels, or mono. Use the project's font tokens (see Typography).
- **[UI-03]** **No Liquid Glass** (Apple's translucent refractive material or any imitation): no glass slabs/pills/floating translucent nav bars, no `backdrop-filter: blur()` "liquid" surfaces, no specular highlights, edge refraction, or morphing glass blobs.
- **[UI-04]** **No drop shadows.** Not on cards, modals, popovers, buttons, images, or sticky headers. Elevation uses a 1px hairline border and/or a surface-tone step. (A `:focus-visible` ring is not a drop shadow and is still required.)
- **[UI-05]** **No sparkle icons.** ✨/magic-wand/sparkles glyphs or SVGs anywhere, including AI-feature buttons, empty states, and marketing copy.
- **[UI-06]** **No basic pastel colours.** No default soft pastel palette — baby blue, lavender/lilac, mint, blush/pink, peach, butter yellow, seafoam — as backgrounds, card fills, badges, or buttons. Use neutral surfaces plus one real accent with adequate saturation/contrast; semantic status colours are the only light tints allowed, and still need 3:1/4.5:1 contrast.
- **[UI-07]** **No coloured left stripe.** No `border-left: 4px solid …` accent bars on cards, callouts, list items, alerts, or pull-quotes. Separate with spacing, surface step, or a full hairline border; use a small status icon/text for alerts.
- **[UI-08]** **No terminal windows.** No fake macOS/console window chrome — traffic-light dots, title bars reading "bash"/"~/project", monospace prompt boxes, blinking cursors, `$ ` command mock-ups — as decorative UI. Real code blocks in docs are fine (`docs/README.md`).
- **[UI-09]** **No loading spinners for content — use skeleton loaders.** Any area that loads data renders a skeleton that mirrors the final layout's geometry (same row/card/text blocks, reserved height) until real content arrives. No centred page spinner, no pulsing "Loading…" text, no spinner inside a card/table/panel. Skeleton blocks are neutral surface tones (no gradients on them), announced with `role="status"`/`aria-busy`.
- **[UI-10]** **No checkmark bullets.** No ✓/check-icon feature lists, pricing perk lists, or "what's included" check columns. Use ordinary bullets (or plain lines) and state the thing; use a check icon only where it represents an actual state/status beside text, never as a list marker.
- **[UI-11]** **Not every corner needs to be a pill.** Don't make everything capsule-shaped: no `rounded-full`/`border-radius: 9999px` on buttons, inputs, search fields, cards, panels, tabs, tags, alerts, or nav items as a default. Pick one radius family from the tokens (mostly `md`/`sm`, e.g. 6–8px) and use it consistently. A true pill is reserved for a round avatar/dot or a short status chip — not for every control on the page. Capsule buttons + capsule inputs + capsule cards together is a template look.
- **[UI-12]** **No unnecessary stat banners.** No strip/row of stat blocks or metric cards slapped onto a landing page or dashboard header ("10,000+ users · 99.9% uptime · 4.9★ · 50 states"), no four-number row to fill space, no "by the numbers" band, no KPI badges that don't drive a decision or aren't substantiated. If a number matters and is real, put it where it's used (pricing, limits, a labelled line of copy); otherwise delete it. Fake or placeholder stats are banned outright (see fake reviews above).
- **[UI-13]** **No tiny all-caps banners.** No small uppercase announcement strip/banner/eyebrow bar across the top of a page or section ("NEW · AI-POWERED TAKEOFFS", "NOW IN BETA", "LAUNCHING SOON") — especially not letterspaced caps inside a full-width bar, and not caps micro-banners above headings or in card corners. Uppercase is limited to short inline labels/table headers where the design genuinely needs it; one announcement line, if required, is sentence case plain text (no bar/pill/background) and placed in the content, not pinned above the hero.
- **[UI-14]** **Give it one thing worth looking at.** Every page and view needs a single clear focal point — the one thing the eye lands on first (the headline's idea, the estimate, the map, the primary action) — and everything else supports it. No twelve equal-weight cards, no competing badges, no decorative icons/illustrations/glow blobs surrounding a weak center. One primary action, one primary visual/idea, the rest quieter. If everything is emphasised, nothing is: cut elements until one thing clearly leads.
- **[UI-15]** **No fake reviews or social proof.** No invented testimonials, star ratings, review counts, customer logos, user counts, "trusted by 10,000 teams", case studies, awards, or press mentions — not even as a placeholder, demo, mock, or "example" in a shipped page, and not generated by an AI. This is both a UI-slop tell and a legal problem (FTC Rule on Consumer Reviews and Testimonials, 16 CFR Part 465; deceptive advertising). Only publish real quotes you can trace to a real person who actually uses the product, with their permission and name/role as they agreed; real numbers only if you can show the query/date. If there are no real reviews yet, the page has no reviews section — don't mock one up. Placeholder `Lorem ipsum`/"Acme"/"John Doe" testimonials are banned in production paths; preview/demo builds keep them behind an explicit non-production flag or drop them entirely. See [`../legal/README.md`](../legal/README.md#reviews-testimonials-and-social-proof).
- **[UI-16]** **Prefer generated or self-made images over real photos.** Default to AI-generated imagery (commercially licensed tool) or hand-built SVG/CSS illustrations, diagrams, and charts instead of stock/real photography — nothing third-party to license or get a demand letter over. Never prompt copyrighted characters, franchises, logos, named living artists' styles, or specific stock photos/real people; never present a generated face as a real customer, employee, or testimonial. Record tool + prompt + date in the asset credits (`../legal/ip-and-copyright-safety.md`).
- **[UI-17]** **No emojis.** See below.
- **[UI-18]** **No `it's not X, it's Y`** sentence structure (also "not just X — it's Y", "more than just X"). Say the thing directly.
- **[UI-19]** **No pills, badges, or kicker lines above headlines.** No rounded-full badge/chip/kicker pill (`New`, `AI-powered`, `v2.0`, `Beta`, an eyebrow inside a bordered or filled capsule) and no plain-text kicker/eyebrow line sitting above a page or section heading, on landing pages or in app headers. Headings start with the heading. Delete the kicker and any decorative lead-in line; never use slogan copy above an h1/h2.
- **[UI-35] No decorative short rule or kicker line above headings.** No short coloured horizontal bar, dash, or hairline (`w-6`/`w-7` accent strokes, 16-40px rules, `<hr>` lead-ins) paired with a monospace eyebrow/kicker above a hero or section title. A small line followed by "Takeoff to signed proposal" or any slogan is a common AI-template tell. Remove both the line and the kicker text; the `<h1>`/`<h2>` starts the section. This also bans the line as a standalone decoration above a title with no text.
- **[UI-36] No monospace on UI text, labels, or small type.** Monospace is for real code blocks, inline code, and terminal output — nowhere else. Do not set eyebrows, kickers, tags, metadata, dates, counts, captions, badges, buttons, nav items, table headers, form hints, or "small uppercase" labels in a mono face, and do not load a mono webfont just to style labels. That letterspaced-mono-caption look is one of the loudest AI-template tells. Use the UI sans for all of it (sentence case, no tracking); numbers that need to align use `font-variant-numeric: tabular-nums` on the sans.
- **[UI-25] No 01/02/03/04 numbering.** No zero-padded index numbers decorating features, steps, cards, or lists — "01", "02", "03", "04" eyebrows/kickers above a card or a number badge beside a title. Numbered steps belong only where order is the point (a real checkout/install/onboarding sequence), written as plain "Step 1" / an ordered `<ol>` in normal type — not tiny monospace `01` labels, not a numbered grid of equal-weight cards. Same for "01 — Import, 02 — Estimate…" feature rows; use plain headings without the index.
- **[UI-20]** **No Lucide icons** (`lucide-react`, `lucide`, Lucide-derived sets). **Tabler Icons is the preferred family** — use `@tabler/icons-react` (React) / `@tabler/icons` (vanilla) for all icons, including when replacing existing Lucide icons. If a repo already uses another non-Lucide family consistently, either keep it or migrate fully to Tabler — never mix families. One family per project, one stroke weight.

## 1. Visual design and aesthetic restraint

### Ditch the default AI palette

AI models heavily favour dark slate backgrounds (`#0f172a`) paired with neon indigo, violet, or cyan gradients. That combination immediately signals a generic template.

- **Colour ratio 60-30-10:** roughly 60% neutral canvas, 30% secondary surface and structure, 10% primary accent — the accent reserved for high-priority actions, links, and focus.
- **Semantic tokens, not raw hex:** define variables by purpose (`--surface-primary`, `--text-muted`, `--border-subtle`, `--action-primary`) rather than appearance (`--purple-500`). In this stack, reuse the existing CSS custom properties (`--page-accent`, `--page-muted`, `--page-line`, `--text-color`) before adding anything.
- **Real contrast:** never sacrifice legibility for aesthetics. Body text ≥ 4.5:1 (WCAG AA) and large text/UI boundaries ≥ 3:1. Avoid light-grey text on white or dark-grey text on black.
- **One accent, used sparingly.** A palette with two competing accent hues reads as decoration. Pick one accent (plus a semantic red/green/amber set for status) and let neutrals carry the layout.
- **Design the palette for the content, not the trend.** A portfolio, a dashboard, and a marketing page don't need the same mood. Derive surfaces from a single neutral family (warm grey, cool zinc, or an ink/slate) and pick the accent to suit the brand — not because it glows on a dark background.
- **No basic pastels.** The washed-out default palette (mint, lavender, baby blue, blush, peach, butter, seafoam) reads as a template default and fails contrast on white. Neutrals + one saturated, contrast-checked accent. If the brand itself is light (e.g. a pastel brand mark), let the *brand asset* carry it; UI surfaces stay neutral and text stays dark enough to pass.

### The gradient trap: no default AI gradients

The single most recognizable tell of AI-generated UI is the **blue→purple (or violet→cyan / indigo→pink) gradient** — the "tech startup" wash that appears on hero backgrounds, button fills, heading text, card borders, and glowing orbs. It is banned by default.

**What we don't do:**

- **No purple/blue/cyan/indigo "tech" gradients.** Not `linear-gradient(135deg, #667eea, #764ba2)`, not Tailwind's `from-indigo-500 via-purple-500 to-pink-500`, not `bg-gradient-to-r from-blue-500 to-purple-600`, not `#7c3aed → #06b6d4`, not "aurora" or "mesh" gradient blobs. If the colours are violet/indigo/blue/cyan flowing into each other, it is the default AI look — don't ship it.
- **No gradient text.** `background-clip: text` rainbow headings are an instant slop signal and are an accessibility hazard (contrast varies across the text and with the background). Headings use solid token colours.
- **No gradient buttons** with a glowing shadow or a shifting hue. A button is one flat accent colour (or an outlined variant); hover changes tone or adds a visible ring, not a second gradient.
- **No glassmorphism, neon glow, or blurred gradient blobs** behind content, and no "aurora"/"spotlight" hero wash built from large `filter: blur()` colour circles.
- **No Liquid Glass.** Apple's Liquid Glass material and every web imitation of it are banned: translucent refractive slabs, floating glass pills/toolbars/nav bars, `backdrop-filter: blur()` + `saturate()` panels, specular rim highlights, lensing/refraction edges, and morphing glass blobs. Header/nav surfaces are opaque tokens (or a solid surface matching the page), not frosted overlays.
- **No gradient overlays** on cards or panels just to add depth. Depth comes from a hairline border, a subtle surface step, or spacing.
- **No gradient borders/glows** on cards, inputs, or badges.

**What we do instead:**

- **Flat surfaces with intentional steps.** Build hierarchy from a small set of solid tokens: canvas, elevated surface, muted surface, hairline border, text, muted text, accent. If two surfaces need separation, shift luminance a few percent or add a 1px border.
- **Solid accent fills.** Primary actions use the accent token; secondary actions are outlined or text-only; destructive uses the semantic danger token. No decorative colour wherever a neutral would do.
- **Photography and brand assets carry mood** when a page needs visual interest — not CSS-generated colour washes. Use the site's existing imagery, with a flat scrim (solid or a single dark overlay, not a multi-stop rainbow) when text sits on top.
- **If a gradient is truly warranted** (e.g. matching an existing brand asset, or a deliberate photographic fade), it must be: monochrome/two near-tone stops in the same hue family (e.g. ink `#0b0f0e` → `#111a18`), low contrast, documented with a comment, and checked in both themes. A measured dark scrim over a photo is acceptable; a saturated multi-hue wash never is.
- **Theme parity.** Any background treatment must work in light and dark themes — test both. A gradient that only looks acceptable in dark mode is not acceptable.
- **Contrast still rules.** Text over any background (image, tint, surface) needs verified 4.5:1 on the worst-case region. If it only passes "on average", add a solid backing.

**Prompting constraint for degrees of freedom:** when asking an agent for UI, say plainly: *"No gradients of any kind, no glassmorphism, no glow shadows, no gradient text. Flat surfaces, 1px hairline borders, one solid accent colour from the design tokens."* Leave nothing to the model's defaults.

### No emojis in the interface

- **No emojis in UI copy** — headings, body text, buttons, labels, placeholders, toasts, error messages, empty states, tooltips, or page titles. No "Get Started Now 🚀", no "✨ AI-powered", no "🎉 Success!".
- **No emojis as icons.** Icons come from the project's single icon family — **Tabler Icons** (`@tabler/icons-react`, stroke 1.5–2) preferred, brand marks from a brand set like `react-icons/fa` — rendered as SVG so they inherit `currentColor`, size, and stroke. A pictograph character renders differently across platforms and can't be themed or aligned reliably.
- **No emojis in commit messages, PR titles, docs, or README headings** in this account's repos. Use words; use conventional commit types for signal.
- **No emojis in English locale values (`en.json` / `en_us.json`) or alt text.** If a design truly calls for a glyph (e.g. a checkmark in a status line), use the icon component or a plain typographic character (`✓`, `→`) consistently, and make sure it is `aria-hidden` when it duplicates nearby text.
- **Exceptions:** emojis are fine inside user-generated content the product displays verbatim, in code samples that demonstrate emoji handling, or when a specific integration requires them (e.g. a webhook message the user asked to include emoji). Even then, never in the app's own chrome.
- **Same rule for "sparkle" iconography:** ✨/✨-like AI sparkle icons are banned unless the control literally triggers an AI generation action and needs to be distinguished.

### Typography and font choices

Fonts are part of the design system. Pick deliberately, define tokens, and never let a model drop in a random Google Font.

**Font families**

- **One UI family, plus mono only for real code.** Use one UI/body sans (optionally a matching display cut of the same family) for everything a person reads: headings, body, labels, metadata, tags, counts, captions, table headers, buttons. Add a monospace family only when the product renders actual code, terminal output, or inline `<code>`; never for eyebrows, labels, tags, or "technical" metadata ([UI-36]). A third family requires a clear reason.
- **Default to what the product owns.** If the site already has a brand font or a system stack, use it. Don't introduce a new web font for one section or because it's trendy.
- **Banned fonts: Inter, Geist (Sans and Mono), Space Grotesk, IBM Plex Mono, JetBrains Mono** — do not add, install, link, or leave them in `font-family` stacks (not even as a fallback in the visible stack). IBM Plex Mono is banned as the secondary mono face; Patrick dislikes how it reads in labels and metadata. Replace existing uses with the project's token family; on pattygcoding.com sites IBM Plex Sans remains the UI/display sans, but IBM Plex Mono must not be used for code, labels, or metadata.
- **Recommended families:** **IBM Plex Sans** is the account default for UI/body/display and is not paired with IBM Plex Mono. Other acceptable sans: **Public Sans**, **Source Sans 3**, **Manrope**, **Satoshi** (where licensed), or the platform UI stack (`system-ui, -apple-system, "Segoe UI", Roboto, sans-serif`) when no web font is loaded. Acceptable mono (real code only): **Azeret Mono**, **Martian Mono**, **Fragment Mono**, or **ui-monospace, SFMono-Regular, Menlo, Consolas, monospace**. When in doubt on a pattygcoding site, use IBM Plex Sans with a non-IBM-Plex mono or the platform mono stack.
- **Match the project's existing stack.** If `en_us`/CSS tokens already set `font-family` for the shell, use those tokens rather than declaring new ones. This account's portfolio uses Geologica for all UI text (headings, body, labels, tags, metadata); a `--font-mono` token exists only for real code blocks.
- **Avoid:** script/handwriting fonts, decorative serifs in body copy, condensed fonts for long text, variable fonts with extreme weight ranges used as decoration, and anything that reads as "template default".
- **Font licensing matters.** Only use fonts we can legally ship (open licence or purchased with web rights); document the source in the repo when adding one.

**Weights and styles**

- Use **two weights** typically (regular 400 for body, medium 500 or semibold 600 for emphasis/headings). Don't use 9 weights because they were in the download; don't use weight 300 for body text (too thin at small sizes, fails rendering on non-retina).
- No faux bold/italic — load the real face or skip it. Never `font-synthesis` a style that doesn't exist.
- Uppercase only for short labels/eyebrows (with slight `letter-spacing`), never for sentences or headings.

**Scale, leading, and measure**

- Define a **type scale** of 4–6 sizes as tokens (`--text-xs/--text-sm/--text-base/--text-lg/--text-xl/--text-2xl`) with a consistent ratio; don't hand-pick sizes per component.
- Body ≥ 16px on the web; line-height 1.5–1.7 for body, 1.15–1.35 for headings.
- **Measure 45–75 characters** (`max-width: 65ch` or `max-w-prose`) on long copy.
- **Tabular numbers** (`font-variant-numeric: tabular-nums`) for prices, metrics, timestamps, table columns, and counters that update — aligned digits, no jitter.
- Sentence case for headings and buttons; consistent use of the project's title style.

**Rendering details**

- Set `font-display: swap` for web fonts and preload the primary font file to avoid invisible text (FOIT) and layout shift.
- Use `font-variant-ligatures` deliberately; don't disable kerning. Watch for fake small-caps.
- Define fallback stacks with a metrics-compatible fallback where available to limit CLS.
- Support dynamic content: long words wrap (`overflow-wrap: anywhere`/`break-word`), headings can shrink or wrap at 320px, no fixed heights on text containers.
- Respect OS settings: don't disable pinch-zoom, don't set `user-select: none` on text, keep `-webkit-font-smoothing` defaults.

### Hierarchy beyond font size

Font choice is covered above; hierarchy is how the eye finds the page title, the section, and the next action.

- **Weight and tone before size:** establish hierarchy with subtle shifts in font weight (500 vs 400) and text tone, not by making every heading enormous.
- **One primary action per view**; secondary actions are visually quieter (outline or text), destructive actions use the danger token.
- **Don't skip levels.** Heading order in the markup (`h1 → h2 → h3`) is the visual order too; style with tokens rather than inline sizes.
- **Flat, unstyled defaults are a failure mode.** If everything is 16px black text with no spacing rhythm, the page has no hierarchy even though no colour was "wrong" — apply the scale, spacing, and tone tokens.

### Stop putting everything in a card

The biggest tell of AI-generated UI is "card-itis": wrapping every element in `rounded-2xl border shadow-lg p-6`, often nested inside another card.

- **Group by proximity first.** Use whitespace and alignment to show relationships before reaching for borders or background fills.
- **No drop shadows — flatten elevation completely.** Not on cards, modals, popovers, dropdowns, buttons, badges, images, or sticky headers; not Tailwind `shadow-sm/md/lg/xl` or `box-shadow: 0 1px 2px …` "just for definition". Separate surfaces with a 1px hairline border (`rgba(0,0,0,0.08)` light, `rgba(255,255,255,0.08)` dark) and/or a small luminance step. Overlays/modals that must clearly float use a solid border plus the modal scrim behind them — the scrim is a flat translucent fill, not a shadow.
- **Match density to the task.** Consumer/marketing pages want generous whitespace; dashboards and tools want compact, scannable density.

### Eliminate decorative clutter

- **No sparkle icons at all.** No ✨ glyphs, no sparkles/star-burst/magic-wand SVGs or icon-pack sparkles — not on "AI" or "generate" buttons, not as decorative flourishes, not in empty states or marketing sections. An AI action gets a normal descriptive label ("Generate estimate") and, at most, a plain non-sparkle icon from the project's icon family; a text label alone is preferred.
- **No Lucide icons — prefer Tabler.** `lucide-react`, `lucide`, and Lucide-derived sets are banned. **Tabler Icons** (`@tabler/icons-react` / `@tabler/icons`) is the house standard and the first choice for every icon, including replacing existing Lucide icons (`IconSparkles` is still banned — no sparkles). If an existing project already uses a different non-Lucide family consistently (Phosphor, Heroicons, Feather via `react-icons/fi`), keep it or migrate fully to Tabler — don't mix the two. One family per project, stroke 1.5–2px, optical size matched; never mix filled, duotone, and thin-line icons from different sets.
- **No pills above headlines.** No rounded badge/chip/capsule and no kicker/eyebrow line above a heading (landing hero, section headers, app page titles, cards, plan headers). Headings start with the heading. If a small label is truly required above a title, delete it; see UI-19 and UI-35.
- **[UI-21] Don't center everything.** Centering is the exception, not the default. Left-align body copy, headings, lists, forms, inputs, tables, cards' content, feature sections, pricing, dashboards, and footers. No centered hero stacks (centered headline + centered paragraph + centered button row), no centered marketing sections or card grids, no `text-align: center` on paragraphs, and no justified text. Centered is acceptable only for a short, narrow block: an empty-state or success message, a modal/confirm dialog, or a small single-line CTA — and only the text itself on a constrained width (≤ ~48ch), never a full-width section. When in doubt, left-align on the page's content column.
- **No bento grids.** Not on landing pages, feature sections, dashboards, or pricing pages. No mosaic of mixed-size tiles, no 2×2 + 2×1 asymmetric feature blocks, no `grid-row`/`grid-col` bento spans. Use a regular grid with equal-height items (or a simple list) and consistent gaps.
- **No coloured left stripes.** No `border-left` accent bars on cards, callouts, blockquotes, list rows, alerts, or pricing highlights. Also no `::before` vertical accent bar. Alerts use a status icon + text + a full hairline border or tinted surface; quotes use a neutral full border or just italics/spacing.
- **No terminal windows.** Don't recreate a terminal/console as decoration: no traffic-light window dots, no fake title bars with `~/project` or `bash`, no monospace prompt box with `$ install …`, no blinking cursor, no faux git diffs/command output. Illustrate a feature with real UI or plain copy; real code samples belong in docs, not in product chrome.
- **No pills or kicker lines above headlines.** No capsule/chip/badge element (rounded-full, bordered or filled) and no plain-text eyebrow/kicker or decorative short rule above an `<h1>`/`<h2>`/section title — "New", "AI", "Beta", version tags, eyebrow pills, "Takeoff to signed proposal" kickers, or a short accent line. Headings start with the heading.
- **No checkmark bullets.** No ✓ check-lists for features, plans, or "included" lists. Write ordinary bullets (or short lines) stating the item. A check icon is allowed only as an actual status indicator next to text (e.g. "Verified"), never as a list bullet, and never in a coloured ✓/✗ comparison table without text labels.

## 2. Interaction design and component states

AI excels at generating the "happy path" — a pristine screen with perfectly sized mock data. Real software lives in the edge cases.

### Design all five UI states

Every data-driven component or view handles:

1. **Ideal state** — the normal populated view.
2. **Empty state** — what the user sees before they have data. Never a blank void: explain what will appear and give one primary action to start.
3. **Loading state** — **skeleton loaders only.** Every area that fetches data (page, card, table, list, chart, form section) renders a skeleton shaped like the final content — same rows/blocks/columns, same reserved heights — to avoid layout shift (CLS), then swaps in real content with no jump. No centred page spinners, no "Loading…" text, no spinner inside a card/table/panel, no `animate-spin` placeholder. Skeletons are flat neutral surface blocks (no shimmering gradients; a subtle opacity pulse is acceptable and must honour `prefers-reduced-motion`); wrap with `role="status"` + `aria-busy="true"` and an accessible label. Buttons submitting an action show a disabled/pending state with text, not a loading spinner replacing a data view. Reserve exact dimensions so first paint and loaded state match.
4. **Error state** — plain-language explanation of what went wrong plus a recovery action ("Retry", "Check connection").
5. **Partial / overflow state** — test with 1 item, 1,000 items, a 3-letter name, and a 60-character German compound word. Decide deliberately between truncation (`text-overflow: ellipsis`) and wrapping.

### Destructive actions: offer undo, not just a confirm dialog

- **[UI-22] Undo toast rule.** Deleting, archiving, moving, or bulk-editing user content shows a toast with an **Undo** action for ~8–10 seconds instead of a blocking "Are you sure?" modal (keep confirm dialogs only for irreversible or high-blast-radius actions: account deletion, cancelling a paid subscription, emptying a whole workspace). The toast is the safety net — the action must actually be reversible.
- **Reversible by construction:** soft-delete (`deleted_at`) or defer the hard delete until the toast expires; Undo restores the row and the UI state optimistically; no reload required. If the server action can't be undone, don't fake an undo toast.
- **Toast behaviour:** sentence-case message that names what happened and what was affected ("Estimate deleted", "3 files moved to Trash") + one crisp "Undo" action; `role="status"`/`aria-live="polite"` with a keyboard-reachable Undo button; pause the timer on hover/focus; dismissible; stack/queue multiple toasts sensibly; success/undo events are idempotent on the server (`../security/double-execution.md`).
- **Never** use a toast to hide a destructive action's consequence, and never make the primary way to undo "contact support".
- **Copy:** past-tense confirmation + verb Undo — "Project archived · Undo", "Deleted 5 items · Undo". No "Oops", no emojis, no celebration confetti.

### Purposeful motion over gimmicks

AI loves slapping `hover:scale-105`, `animate-pulse`, and `animate-bounce` on static elements.

- **Motion communicates state or spatial relationships:** where a drawer came from, that a toggle changed, that an accordion expanded.
- **Keep durations snappy:** micro-interactions (hover, active, focus) 100–150ms; layout transitions (modals, drawers) 200–300ms with an ease-out curve such as `cubic-bezier(0.16, 1, 0.3, 1)`.
- **Always honour `@media (prefers-reduced-motion: reduce)`.**

### Build usable forms

- **Never use placeholders as labels.** They disappear on input, destroying context and hurting accessibility. Always render a visible `<label>`.
- **Validate on blur or submit, not on every keystroke.** Flashing "Invalid email!" after the first letter is hostile.
- **Clear affordances.** Disabled buttons should look clearly inactive — and explain why they are disabled when it isn't obvious.
- **Preserve input on failure** and place error messages next to the field (plus a summary on submit).
- **Disable submit while in flight and make the server idempotent** — double-clicks must not double-create (`web/README.md` §1).

### Mobile and viewport quirks

- **Dynamic viewport units:** use `min-height: 100dvh`/`100svh`, not `100vh` — mobile browser chrome hides/shows and changes the viewport.
- **iOS input zoom:** inputs, selects, and textareas use `font-size: 16px` minimum on mobile (never disable pinch-zoom to work around it).
- **Safe-area insets:** pad fixed headers/footers/bottom nav with `env(safe-area-inset-*)` and `viewport-fit=cover`.
- **Virtual keyboard and sticky headers:** add `scroll-padding-top` (sticky header height) and `scroll-margin-top` so focused fields and anchors aren't hidden.
- **No hover-only actions** on touch: every control is reachable by tap; touch targets ≥ 44×44px.
- **Date-only values and timezones:** never shift a calendar date through a timezone (`new Date("2026-12-20")` is UTC midnight → Dec 19 in New York). Store date-only as `YYYY-MM-DD`; format instants with `Intl.DateTimeFormat` in the user's zone (`web/README.md` §2).

## 3. Content, copy, and data

### Eradicate AI buzzwords

Nothing damages credibility faster than generic LLM marketing copy. It follows the same statistical-average logic as the purple gradients: words that appear in every SaaS landing page because they appear in every model's training data. Hunt them down and replace them with concrete, verb-driven copy.

**The banned list (treat any of these as a bug):**

- *Hype verbs:* elevate, supercharge, unleash, empower, revolutionize, transform, unlock, streamline, turbocharge, skyrocket, amplify, ignite, harness, reimagine, redefine, accelerate, scale effortlessly.
- *Empty abstractions:* seamless, next-gen, cutting-edge, state-of-the-art, world-class, best-in-class, enterprise-grade, future-proof, robust (as a selling word), powerful, blazing-fast, game-changing, holistic, synergistic, bespoke, curated, immersive, frictionless, intuitive.
- *AI-ecosystem filler:* AI-powered, intelligent, smart (as a label), data-driven (when no data is named), one-stop shop, all-in-one platform, end-to-end solution, ecosystem, paradigm, journey (as in "your digital journey").
- *LLM tic phrases:* "delve into", "in today's fast-paced world", **"it's not X, it's Y"** (and "it's not just X, it's Y", "not just X — it's Y", "more than just a…"), "whether you're a … or a …", "let's dive in", "at the end of the day", "the possibilities are endless", "takes X to the next level", "designed with you in mind", "we believe that". The negation-then-reveal contrast is banned in UI copy, headings, docs, and PRs: state Y directly.
- *CTA clichés:* "Get Started Now 🚀", "Learn More", "Discover More", "Unlock Your Potential", "Join the Revolution", "Try it Free Today". A button says exactly what happens next: "Create account", "Start 14-day trial", "Send message", "Download PDF".
- *Hollow adjectives without a number:* "fast", "secure", "reliable", "affordable" — replace with the fact ("loads in under 200ms", "SOC 2", "99.9% uptime", "$12/month").
- *Emoji punctuation:* ✨, 🚀, 🔥, 💡, 🎯 tacked onto headings or bullets (see "No emojis" above).
- *Checkmark feature lists:* `✓ Unlimited projects`, `✔ Priority support` — no checkmark bullets or icon-only tick lists (see Hard bans).

**What to write instead:**

- **Say the concrete thing.** If a feature uploads files, say what it accepts and what happens next. If a process is faster, say how much faster or why.
- **Verb-first microcopy.** Buttons and headings start with a verb: "Add a project", "Invite a teammate", "View the receipt".
- **Specific nouns beat adjectives.** "Estimates in under two minutes" beats "powerful estimating platform". "Works offline" beats "seamless experience".
- **Match the voice already in the English locale file (`en.json` / `en_us.json`).** Plain sentences, sentence case, no exclamation marks, no rhetorical questions as headings.
- **Cut the throat-clearing.** Delete opening filler ("Welcome to…", "In a world where…") — start with the product or the user's task.
- **Read it aloud test.** If a sentence could appear unchanged on ten unrelated SaaS sites, it says nothing. Rewrite it or delete it.
- **Full wording guide:** [`../writing/README.md`](../writing/README.md) covers AI-writing tells, replacements, and wording for docs, commits, PRs, and errors.

**Before / after:**

| Slop | Intentional |
| --- | --- |
| "Elevate your workflow with a seamless, AI-powered ecosystem." | "Import a CSV, fill in the blanks, export a branded PDF proposal." |
| "Supercharge your team's synergy with seamless collaboration." | "Share documents, leave inline comments, and ship edits in real time." |
| "Unleash the power of data." | "Charts update as you type; export the table as CSV." |
| "Get Started Now 🚀" | "Create free account" |
| "Delve into your dashboard." | "Overview" |
| "It's not just a portfolio — it's a statement." | "Portfolio" |
| "Blazing-fast, enterprise-grade security." | "Sessions expire after 30 minutes; passwords are hashed with Argon2." |
| "We believe in the power of accessibility." | "Every page works with a keyboard and a screen reader." |
| "Transform the way you estimate." | "Turn a spreadsheet into a bid in three steps." |
| "Seamlessly connect your tools." | "Syncs with GitHub every 10 minutes." |
| "Learn More" | "Read the documentation" |
| "Discover More" | "See the project" |
| "Thank you for reaching out! We'll be in touch soon." | "Message sent. I usually reply within a day." |
| "No results found." (dead end) | "No projects match those filters. Clear filters or create a project." |
| "Success!" | "Changes saved." |

**Where it applies:** landing pages, hero copy, card descriptions, onboarding, empty states, errors, toasts, emails, page `<title>`/meta descriptions, `alt` text, READMEs, PR descriptions, and docs. Every one of them is read by a human; none of them is a place to let the model fill space.

**Audit method before shipping:**

1. Search the diff and the English locale file for the banned list (case-insensitive).
2. Read every new string outside the UI — titles, button labels, error text, empty states.
3. Ask of each sentence: *"Could this be said about any other product?"* If yes, it's filler — cut or make specific.
4. Check that headings are nouns/verbs describing the section, not slogans.
5. Check tone consistency between the new copy and the rest of the site's English strings.
6. Check spelling and locale conventions: US English ("color", "organize") unless the site specifies otherwise, consistent capitalization in labels.

### Stop generating fake dashboards

Asked for a dashboard, AI almost always produces four KPI cards with arbitrary green "+12.4%" badges and a meaningless wavy area chart.

- **Tie every metric to a decision.** If a user can't act on a number, remove it.
- **Choose the right visualisation:** bars for comparison, lines for trends over time, plain tables for exact values. No 3D charts, no 12-slice donut charts, no unlabelled axes.
- **Format for the user's locale** (`Intl.NumberFormat` / `Intl.DateTimeFormat`) — and use tabular figures so columns line up.

## 4. Accessibility and engineering fundamentals

Sloppy UIs sometimes look passable in a screenshot and break the moment they're used.

- **Semantic HTML:** actions that change state or submit data are `<button>`; navigation to a URL is `<a href>`. Never `<div onClick>` for interactive controls.
- **Keyboard and focus:** never write `outline: none` without a visible `:focus-visible` replacement. Modals and popovers trap focus while open, close on Escape, and return focus to the trigger.
- **Touch targets:** interactive elements have a minimum 44×44px hit area on touch devices.
- **Responsive by design:** adapt layouts thoughtfully — don't just slap `grid-cols-1 md:grid-cols-3` on everything and call it mobile-friendly. Check 320 / 768 / 1024 / 1440px.

## 5. How to prompt and collaborate with an AI without getting slop

The quality of AI-generated UI is proportional to the constraints you provide.

- **Establish the design system first.** Before generating pages, define `theme` / CSS variables (colours, radii, spacing scale, typography) and instruct the agent to use only those tokens.
- **State anti-patterns explicitly.** Example constraint: *"Do not use gradients, drop shadows, glassmorphism/Liquid Glass, bento grids, pills/badges above headlines, pills on every control, stat banners, tiny all-caps banners, centered everything, fake reviews/testimonials/ratings/logos, pastel colours, emojis, sparkle or Lucide icons, coloured left border stripes, terminal-window mockups, checkmark bullets, spinners (use skeleton loaders), or Inter/Geist/Space Grotesk/IBM Plex Mono/JetBrains Mono. Use a flat, high-contrast editorial layout with 1px hairline borders, a neutral palette with a single #0055FF accent, Tabler icons, IBM Plex Sans with a non-IBM-Plex mono or the platform mono stack, and strict 8px grid spacing."*
- **Separate structure from styling.** Ask for semantic HTML/JSX and state logic first; once information architecture and interactions are solid, iterate on visual polish.
- **Provide real domain data.** Give actual examples of users' data (long titles, messy tags, realistic numbers) so the design handles reality instead of two-word placeholders.
- **Reference real design systems (not banned looks).** Anchor the aesthetic to established systems — *"Follow the visual restraint and density of Linear or Stripe Dashboard"* — rather than "make it look modern and sleek". Do not cite Vercel/Geist as a reference: Geist fonts and the associated template look are banned here.
- **For this repo:** point the agent at the `design/`, `accessibility/`, and `frontend/` folders of `Pattygcoding-Agent-Standards` and ask it to list which rules it applied.

## 6. Anti-slop pre-ship checklist

Before shipping any AI-assisted interface:

- [ ] **Visual restraint:** gradients (especially blue→purple/violet→cyan), glow effects, and unnecessary cards removed; surfaces are flat with hairline borders; **no drop shadows anywhere**; **no Liquid Glass/glassmorphism**; **no bento grids**; **no coloured left stripes**; **no terminal-window mockups**.
- [ ] **No emojis:** none in UI copy, titles, buttons, labels, errors, icons, alt text, commit messages, or docs; **no sparkle icons**; **no checkmark bullets**.
- [ ] **Fonts:** at most two families (UI sans + mono) from the project's font tokens; **no Inter, Geist, Space Grotesk, IBM Plex Mono, or JetBrains Mono**; no random Google Fonts; two weights; no faux bold/italic; fallbacks defined.
- [ ] **Palette:** no basic pastels (mint/lavender/baby blue/blush/peach/butter); neutral surfaces + one contrast-checked accent.
- [ ] **No fake social proof:** every testimonial/rating/count/logo is real, traceable, permissioned, and current — or absent entirely; no placeholder reviews in shipped UI.
- [ ] **No numbering (UI-25):** no "01/02/03/04" index labels or number badges on features/cards/steps; real sequences use plain "Step 1" or an `<ol>` in normal type.
- [ ] **Radii:** one radius family from the tokens; no capsule (`rounded-full`) buttons/inputs/cards/tags by default — pills only for avatars/dots/short status chips.
- [ ] **No stat banners:** no row of "10,000+ / 99.9% / 4.9★" stats or "by the numbers" strips, no placeholder metrics; real numbers only where they're decision-relevant and substantiated.
- [ ] **No tiny all-caps banners:** no uppercase announcement strip/eyebrow bar above hero or sections; any announcement is sentence-case plain text, in flow.
- [ ] **One focal point:** the view has one thing worth looking at (one primary idea/visual/action) and everything else is visibly quieter; no wall of equal-weight cards or decorations.
- [ ] **Icons:** **Tabler preferred, no Lucide** — one family, one stroke; icon-only buttons named.
- [ ] **Loading:** every data area uses a skeleton loader matching final layout (no page/card spinners, no "Loading…" text), `role="status"`/`aria-busy`, no layout shift.
- [ ] **Headlines:** no pill/badge/chip and no kicker/eyebrow line or decorative short rule above any heading; headings start with the heading.
- [ ] **Alignment:** body copy, headings, lists, forms, cards, and sections are left-aligned; centering only in narrow short blocks (empty state, modal, single-line CTA) — no centered hero/marketing sections or grids.
- [ ] **Copy pattern:** no "it's not X, it's Y" / "not just X" construction.
- [ ] **Undo (UI-22):** destructive content actions are reversible and show an Undo toast (~8–10s, aria-live, keyboard-reachable, timer pauses on hover/focus); confirm dialogs only for irreversible/high-blast-radius actions.
- [ ] **Rule IDs cited:** the self-review names the UI-xx / checklist IDs applied and any that fail.
- [ ] **Colour and contrast:** all text and interactive elements pass WCAG AA contrast in every theme.
- [ ] **Typography:** type scale from tokens, line length capped (45–75ch) for readability, `tabular-nums` applied to numbers.
- [ ] **Iconography:** no sparkles, no Lucide; Tabler preferred; remaining icons share one family and stroke.
- [ ] **Copy:** every generic AI buzzword from the banned list replaced with clear, specific language (and routed through the English locale file — see [`../i18n/README.md`](../i18n/README.md)).
- [ ] **Edge cases:** empty, loading, error, and text-overflow states designed and tested.
- [ ] **Accessibility:** the whole flow can be completed with keyboard only (Tab, Enter, Space, Esc) with visible focus states.
- [ ] **Motion:** animations subtle, fast (< 300ms), and respectful of `prefers-reduced-motion`.
- [ ] **No layout shift:** skeletons and reserved dimensions for async content and images.
- [ ] **Responsive:** verified at 320 / 768 / 1024 / 1440px, light and dark themes.
