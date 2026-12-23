# Design-System Tokens and Component Contracts

Rules for the shared design tokens (colour, spacing, radius, type, motion, z-index) and the contracts components expose, so pages stay consistent and themable.

**Enforcement:** `review` / `test` / `ci` (token lint).

## Token layers and naming

Use three layers, never raw hex in components:

1. **Primitive tokens** — the raw palette/scale (`--color-ink-900`, `--color-teal-500`, `--space-4`, `--radius-md`, `--font-sans`). These are the only places hex/px values are defined.
2. **Semantic tokens** — what the value means in the UI (`--surface-canvas`, `--surface-raised`, `--text-primary`, `--text-muted`, `--border-subtle`, `--accent`, `--accent-contrast`, `--danger`, `--focus-ring`, `--page-accent`, `--page-muted`, `--page-line`). Components consume **only** these.
3. **Component tokens (optional)** — per-component overrides (`--button-height`, `--card-padding`) when a component needs knobs; kept minimal.

- **Naming:** purpose-first (`--surface-primary`, `--text-muted`, `--action-primary`), not appearance (`--purple-500`, `--light-gray-2`) — and never by page/section (`--home-bg`). Kebab-case, consistent prefix per category.
- Every token has a value in **both light and dark themes** (defined together in the same file/block so it's obvious when one is missing). If a theme switch exists, any token missing from a theme falls back to an undefined colour at runtime — a bug.
- New token checklist: does a semantic token already exist for this purpose? If yes, reuse. If it's genuinely new, add primitive + semantic + both theme values + doc comment.
- **No raw values in components:** no hex colours, no magic px spacing (use the spacing scale: 4/8 steps), no arbitrary `z-index: 9999`, no inline font-family. CI/oxlint style rules can flag `#` hex and raw `px` in component CSS.

## Contrast pairs

- Each semantic text/surface pair is tested for WCAG AA in both themes: `--text-primary` on `--surface-canvas`/`--surface-raised`, `--text-muted` on surfaces (≥ 4.5:1 or only used for large text), `--accent` on surfaces and `--accent-contrast` on `--accent` (button labels ≥ 4.5:1), `--danger` on surfaces, `--focus-ring` ≥ 3:1 against adjacent colours.
- Keep a token contrast test (script computing ratios from the token values) or documented table per theme; run in CI when tokens change.
- Semantic status colours (success/warning/danger/info) are distinct from the brand accent and don't rely on colour alone (pair with icon/text).

## Z-index layers

- Define a fixed z-index scale as tokens: e.g. `--z-base: 0`, `--z-sticky: 100`, `--z-dropdown: 200`, `--z-overlay: 300`, `--z-modal: 400`, `--z-toast: 500`, `--z-tooltip: 600`. Components use these names, never raw integers, never `999999`.
- New layers are added to the scale deliberately with a comment about ordering; don't create ad-hoc levels per page.
- Modals/drawers/popovers manage stacking inside their layer; portals render into the layer's container; ensure focus handling matches stacking (`accessibility/README.md`).

## Spacing, radius, type, motion tokens

- Spacing scale (4/8-based) as tokens (`--space-1`…`--space-12`); component padding/gaps from the scale.
- Radius scale (`--radius-sm/md/lg/full`); one family per project (e.g. mostly `md` and `full` for pills) — don't invent per-component radii.
- Type tokens: `--font-sans`, `--font-mono`, `--text-xs`…`--text-2xl`, `--leading-*`, `--weight-*` — see `design/README.md` for the scale rules. `tabular-nums` utility for numeric contexts.
- **No elevation/shadow tokens** — drop shadows are banned outright (`design/avoiding-ai-ui-slop.md` §0); elevation uses `--border-subtle` hairlines plus surface-tone steps only. Don't add `--shadow-*` tokens. Font tokens must never resolve to Inter, Geist, Space Grotesk, IBM Plex Mono, or JetBrains Mono.
- Motion tokens: `--duration-fast: 120ms`, `--duration-base: 220ms`, `--ease-out: cubic-bezier(0.16, 1, 0.3, 1)`; all animation uses these and the reduced-motion override.

## Component contracts

Each shared component documents (in a comment or its README/story) its contract:

- **Props/slots:** typed props with documented defaults; `children` where composition makes sense; `as`/`href` polymorphism handled cleanly (link vs button semantics — see `accessibility/`).
- **States:** default, hover, focus-visible, active, disabled, loading, error, selected; each has tokens/styles and tests where applicable.
- **Variants:** a small named set (`primary`, `secondary`, `ghost`, `danger`; sizes `sm`/`md`) — no ad-hoc styling from pages. Adding a variant is a design-system change.
- **Accessibility contract:** role/semantics, accessible name source, keyboard behaviour (Escape, arrows, Enter/Space), ARIA attributes passed through; focus management for overlays; `aria-hidden` on decorative icons.
- **Layout contract:** accepts `className` for layout positioning only; doesn't impose outer margins; renders a predictable DOM root (so consumers can style placement).
- **Overflow/copy limits:** define what happens with long text — `text-overflow: ellipsis` with `title`/tooltip where useful, wrap for body copy, `overflow-wrap: anywhere` for unbroken strings, min/max widths for buttons/badges. Test with 60-char German words, long emails, 1 and 1,000 items. **Never** let a label clip without a way to read it.
- **Keyboard trap rules:** modals/popovers trap Tab focus while open, close on Escape, restore focus to trigger on close, never leave the page unreachable by keyboard when a layer closes.
- **No hard-coded strings** inside shared components — accept labels/alt as props/i18n keys (`i18n/README.md`).

## Testing

- Token contrast computation in both themes (CI).
- Component tests: states (disabled/loading/error), keyboard behaviour, accessible names, long-copy/overflow rendering, focus trap/restore.
- Visual snapshots for component variants in light and dark themes (`testing/browser-e2e.md`).
- Lint/policy check: no raw hex colours or `z-index` literals in component styles (allow list for token file).

## Checklist

- [ ] Tokens layered (primitive → semantic → component), purpose-named, defined for light and dark.
- [ ] No raw hex/px/z-index in components; token file is the only source of values.
- [ ] Contrast pairs tested in both themes; status colours paired with text/icon.
- [ ] Z-index scale defined; overlays use it and manage focus properly.
- [ ] Shared components have documented props/slots, states, variants, a11y and layout contracts.
- [ ] Long-text/overflow behaviour defined and tested; no clipped labels without access.
- [ ] Keyboard trap rules implemented for modal/popover layers.
- [ ] Token lint + contrast test + component tests in CI/review.
