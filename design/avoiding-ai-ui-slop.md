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

### Establish real typography and hierarchy

Defaulting to plain Inter/Roboto at random sizes produces flat, unreadable walls of text.

- **Strict type scale:** 4–6 intentional sizes (page title, section header, card title, body, caption/label). Don't invent a new size for one component.
- **Control measure:** body copy 45–75 characters per line (`max-width: 65ch` or `max-w-prose`). Full-width paragraphs are exhausting to read.
- **Tabular numbers for data:** apply `font-variant-numeric: tabular-nums` to prices, metrics, timestamps, and table columns so digits align and don't jitter when values update.
- **Weight and tone before size:** establish hierarchy with subtle shifts in font weight (500 vs 400) and text tone, not by making every heading huge.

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

## 3. Content, copy, and data

### Eradicate AI buzzwords

Nothing damages credibility faster than generic LLM marketing copy. Hunt down and replace:

- "Elevate your workflow" / "Supercharge your productivity"
- "Unleash the power of…"
- "Seamless, next-gen, AI-powered ecosystem"
- "Delve into…" / "Transform the way you…"

Write concrete, verb-driven microcopy instead:

- Bad: "Supercharge your team's synergy with seamless collaboration."
- Good: "Share documents, leave inline comments, and ship edits in real time."
- Bad button: "Get Started Now 🚀"
- Good button: "Create free account" or "Start 14-day trial"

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

- [ ] **Visual restraint:** gradients, heavy shadows, and unnecessary cards removed.
- [ ] **Colour and contrast:** all text and interactive elements pass WCAG AA contrast in every theme.
- [ ] **Typography:** line length capped for readability; `tabular-nums` applied to numbers.
- [ ] **Iconography:** gratuitous ✨ removed; remaining icons share one style and stroke.
- [ ] **Copy:** every generic AI buzzword replaced with clear, specific language (and routed through `en_us.json` — see [`../i18n/README.md`](../i18n/README.md)).
- [ ] **Edge cases:** empty, loading, error, and text-overflow states designed and tested.
- [ ] **Accessibility:** the whole flow can be completed with keyboard only (Tab, Enter, Space, Esc) with visible focus states.
- [ ] **Motion:** animations subtle, fast (< 300ms), and respectful of `prefers-reduced-motion`.
- [ ] **No layout shift:** skeletons and reserved dimensions for async content and images.
- [ ] **Responsive:** verified at 320 / 768 / 1024 / 1440px, light and dark themes.
