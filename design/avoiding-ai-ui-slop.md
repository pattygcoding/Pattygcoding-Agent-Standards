# Avoiding AI UI Slop

*A practical guide to intentional interface design — adapted for this repo from a Gemini guide, with tweaks for the stack used here. Companion to [`design/README.md`](README.md) and [`../accessibility/README.md`](../accessibility/README.md).*

"AI UI slop" is the recognizable, generic, and often dysfunctional aesthetic produced when interfaces are generated with minimal direction. Its tells: purple-to-cyan gradients, excessive glassmorphism, gratuitous sparkle icons (✨), rows of identical rounded cards with heavy drop shadows, meaningless KPI badges, and hollow marketing copy.

AI tools are extraordinary accelerators for frontend engineering, but unless explicitly constrained they default to the statistical average of Dribbble shots and generic SaaS templates. This guide is the constraint list: what to avoid, what to do instead, and how to prompt an agent so the output has craft, clarity, and usability.

## 1. Visual design and aesthetic restraint

### Ditch the default AI palette

AI models heavily favour dark slate backgrounds (`#0f172a`) paired with neon indigo, violet, or cyan gradients. That combination immediately signals a generic template.

- **Colour ratio 60-30-10:** roughly 60% neutral canvas, 30% secondary surface and structure, 10% primary accent — the accent reserved for high-priority actions, links, and focus.
- **Semantic tokens, not raw hex:** define variables by purpose (`--surface-primary`, `--text-muted`, `--border-subtle`, `--action-primary`) rather than appearance (`--purple-500`). In this stack, reuse the existing CSS custom properties (`--page-accent`, `--page-muted`, `--page-line`, `--text-color`) before adding anything.
- **Real contrast:** never sacrifice legibility for aesthetics. Body text ≥ 4.5:1 (WCAG AA) and large text/UI boundaries ≥ 3:1. Avoid light-grey text on white or dark-grey text on black.
- **One accent, used sparingly.** A palette with two competing accent hues reads as decoration. Pick one accent (plus a semantic red/green/amber set for status) and let neutrals carry the layout.
- **Design the palette for the content, not the trend.** A portfolio, a dashboard, and a marketing page don't need the same mood. Derive surfaces from a single neutral family (warm grey, cool zinc, or an ink/slate) and pick the accent to suit the brand — not because it glows on a dark background.

### The gradient trap: no default AI gradients

The single most recognizable tell of AI-generated UI is the **blue→purple (or violet→cyan / indigo→pink) gradient** — the "tech startup" wash that appears on hero backgrounds, button fills, heading text, card borders, and glowing orbs. It is banned by default.

**What we don't do:**

- **No purple/blue/cyan/indigo "tech" gradients.** Not `linear-gradient(135deg, #667eea, #764ba2)`, not Tailwind's `from-indigo-500 via-purple-500 to-pink-500`, not `bg-gradient-to-r from-blue-500 to-purple-600`, not `#7c3aed → #06b6d4`, not "aurora" or "mesh" gradient blobs. If the colours are violet/indigo/blue/cyan flowing into each other, it is the default AI look — don't ship it.
- **No gradient text.** `background-clip: text` rainbow headings are an instant slop signal and are an accessibility hazard (contrast varies across the text and with the background). Headings use solid token colours.
- **No gradient buttons** with a glowing shadow or a shifting hue. A button is one flat accent colour (or an outlined variant); hover changes tone or adds a visible ring, not a second gradient.
- **No glassmorphism, neon glow, or blurred gradient blobs** behind content, and no "aurora"/"spotlight" hero wash built from large `filter: blur()` colour circles.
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
- **No emojis as icons.** Icons come from the project's single icon family (`react-icons/fi`, brand icons from `react-icons/fa`) rendered as SVG so they inherit `currentColor`, size, and stroke. A pictograph character renders differently across platforms and can't be themed or aligned reliably.
- **No emojis in commit messages, PR titles, docs, or README headings** in this account's repos. Use words; use conventional commit types for signal.
- **No emojis in English locale values (`en.json` / `en_us.json`) or alt text.** If a design truly calls for a glyph (e.g. a checkmark in a status line), use the icon component or a plain typographic character (`✓`, `→`) consistently, and make sure it is `aria-hidden` when it duplicates nearby text.
- **Exceptions:** emojis are fine inside user-generated content the product displays verbatim, in code samples that demonstrate emoji handling, or when a specific integration requires them (e.g. a webhook message the user asked to include emoji). Even then, never in the app's own chrome.
- **Same rule for "sparkle" iconography:** ✨/✨-like AI sparkle icons are banned unless the control literally triggers an AI generation action and needs to be distinguished.

### Typography and font choices

Fonts are part of the design system. Pick deliberately, define tokens, and never let a model drop in a random Google Font.

**Font families**

- **Limit to two families per project:** one UI/body sans (optionally a matching display cut of the same family) and one monospace for code, eyebrows/labels, IDs, and tabular data. A third family requires a clear reason.
- **Default to what the product owns.** If the site already has a brand font or a system stack, use it. Don't introduce a new web font for one section or because it's trendy.
- **Prefer a well-crafted, open-licensed family or a real system stack** over the AI defaults (plain Inter/Roboto at random sizes is the tell). Good sans options: **Geist Sans**, **Satoshi** (where licensed), **IBM Plex Sans**, **Public Sans**, **Source Sans 3**, **Manrope**, or the platform UI stack (`system-ui, -apple-system, "Segoe UI", Roboto, sans-serif`) where no web font is loaded. Good mono options: **Geist Mono**, **JetBrains Mono**, **IBM Plex Mono**, **ui-monospace, SFMono-Regular, Menlo, Consolas, monospace**.
- **Match the project's existing stack.** If `en_us`/CSS tokens already set `font-family` for the shell, use those tokens rather than declaring new ones. This account's portfolio uses a geometric/neo-grotesque sans for body and a monospace for technical eyebrow/ID labels — stay consistent with it.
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
- **Flatten elevation.** Prefer a 1px hairline border (`rgba(0,0,0,0.08)` light, `rgba(255,255,255,0.08)` dark) or a slight luminance shift over heavy, muddy drop shadows.
- **Match density to the task.** Consumer/marketing pages want generous whitespace; dashboards and tools want compact, scannable density.

### Eliminate decorative clutter

- **Ban gratuitous sparkles (✨).** Only keep one where a feature is literally an AI-generation action that must be distinguished from standard actions.
- **One icon family, one stroke.** Pick a single family with consistent stroke width (1.5–2px) and optical size (this account uses Feather `react-icons/fi`, brand icons from `react-icons/fa`). Don't mix filled, duotone, and thin-line icons at random.
- **No "bento grids" without a reason.** Asymmetric bento grids work for showcasing 4–6 distinct product features on a landing page; they are bad for functional application layouts where users need predictable scanning positions.

## 2. Interaction design and component states

AI excels at generating the "happy path" — a pristine screen with perfectly sized mock data. Real software lives in the edge cases.

### Design all five UI states

Every data-driven component or view handles:

1. **Ideal state** — the normal populated view.
2. **Empty state** — what the user sees before they have data. Never a blank void: explain what will appear and give one primary action to start.
3. **Loading state** — skeletons that match the geometry of the incoming content to avoid layout shift (CLS). Avoid a generic centred spinner for full-page loads; use inline spinners for partial updates.
4. **Error state** — plain-language explanation of what went wrong plus a recovery action ("Retry", "Check connection").
5. **Partial / overflow state** — test with 1 item, 1,000 items, a 3-letter name, and a 60-character German compound word. Decide deliberately between truncation (`text-overflow: ellipsis`) and wrapping.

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
- *LLM tic phrases:* "delve into", "in today's fast-paced world", "it's not just X, it's Y", "more than just a…", "whether you're a … or a …", "let's dive in", "at the end of the day", "the possibilities are endless", "takes X to the next level", "designed with you in mind", "we believe that".
- *CTA clichés:* "Get Started Now 🚀", "Learn More", "Discover More", "Unlock Your Potential", "Join the Revolution", "Try it Free Today". A button says exactly what happens next: "Create account", "Start 14-day trial", "Send message", "Download PDF".
- *Hollow adjectives without a number:* "fast", "secure", "reliable", "affordable" — replace with the fact ("loads in under 200ms", "SOC 2", "99.9% uptime", "$12/month").
- *Emoji punctuation:* ✨, 🚀, 🔥, 💡, 🎯 tacked onto headings or bullets (see "No emojis" above).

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
- **State anti-patterns explicitly.** Example constraint: *"Do not use gradients, drop shadows, or glassmorphism. Use a flat, high-contrast editorial layout with 1px hairline borders, a monochrome palette with a single #0055FF accent, and strict 8px grid spacing."*
- **Separate structure from styling.** Ask for semantic HTML/JSX and state logic first; once information architecture and interactions are solid, iterate on visual polish.
- **Provide real domain data.** Give actual examples of users' data (long titles, messy tags, realistic numbers) so the design handles reality instead of two-word placeholders.
- **Reference real design systems.** Anchor the aesthetic to established systems — *"Follow the visual restraint and density of Linear, Stripe Dashboard, or Vercel's Geist design system"* — rather than "make it look modern and sleek".
- **For this repo:** point the agent at the `design/`, `accessibility/`, and `frontend/` folders of `Pattygcoding-Agent-Standards` and ask it to list which rules it applied.

## 6. Anti-slop pre-ship checklist

Before shipping any AI-assisted interface:

- [ ] **Visual restraint:** gradients (especially blue→purple/violet→cyan), heavy shadows, glow effects, and unnecessary cards removed; surfaces are flat with hairline borders.
- [ ] **No emojis:** none in UI copy, titles, buttons, labels, errors, icons, alt text, commit messages, or docs.
- [ ] **Fonts:** at most two families (UI sans + mono) from the project's font tokens; no random Google Fonts; two weights; no faux bold/italic; fallbacks defined.
- [ ] **Colour and contrast:** all text and interactive elements pass WCAG AA contrast in every theme.
- [ ] **Typography:** type scale from tokens, line length capped (45–75ch) for readability, `tabular-nums` applied to numbers.
- [ ] **Iconography:** gratuitous ✨ removed; remaining icons share one family and stroke.
- [ ] **Copy:** every generic AI buzzword from the banned list replaced with clear, specific language (and routed through the English locale file — see [`../i18n/README.md`](../i18n/README.md)).
- [ ] **Edge cases:** empty, loading, error, and text-overflow states designed and tested.
- [ ] **Accessibility:** the whole flow can be completed with keyboard only (Tab, Enter, Space, Esc) with visible focus states.
- [ ] **Motion:** animations subtle, fast (< 300ms), and respectful of `prefers-reduced-motion`.
- [ ] **No layout shift:** skeletons and reserved dimensions for async content and images.
- [ ] **Responsive:** verified at 320 / 768 / 1024 / 1440px, light and dark themes.
