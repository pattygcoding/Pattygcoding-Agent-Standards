# Frontend

Conventions for the React + TypeScript single-page apps (Vite, React Router) in this account.

> Budgets, bundle/runtime limits, WASM and memory checks: [`performance.md`](performance.md). Lazy loading, chunk splitting, image compression, minification, CDN, and API response caching: [`delivery.md`](delivery.md). Backend scaling (load balancer, server-side caching, pooling, indexes, N+1, pagination): [`../ops/scaling.md`](../ops/scaling.md). Metadata, OG cards, sitemap, prerender checks: [`seo.md`](seo.md).

## Components and structure

- Function components with typed props. No `any`; type event handlers and refs.
- Keep components focused: layout/composition separate from data fetching and business rules. Extract a hook or helper once logic is reused or when a component exceeds ~200 lines or mixes concerns.
- One component per file, named export default matching the filename; follow the repo's folder convention (`components/<name>/<Name>.tsx`, `pages/<name>/`).
- Route-level pages are lazy-loaded with `React.lazy` + `<Suspense>` when the repo already splits chunks.
- Props are immutable; don't mutate arrays/objects received from parents or state.

## State and data flow

- Local first: `useState`/`useReducer`. Lift only when shared. Use context for cross-cutting concerns (theme, language) and a store only when the repo already has one.
- Derive values during render instead of syncing state with `useEffect`. Effects are for external systems (fetch, timers, DOM, subscriptions).
- Every `useEffect` with subscriptions/timers/listeners cleans up on unmount.
- Fetching: handle loading, error, and empty states explicitly. Cancel or ignore stale responses (AbortController or a cancelled flag).
- No secrets or privileged logic in client code — everything shipped is public.

## UI states and resilience

- Design all states: **loading = skeleton loader** matching the final layout's geometry (`role="status"` / `aria-busy`; no page/card spinners or "Loading…" text — see `design/avoiding-ai-ui-slop.md`), empty (explain and offer a next action), error (message + retry), partial, success.
- Errors are shown to the user in plain language with a retry path; log details to the console only in development.
- Forms: disable submit while pending, prevent double submit, show field errors next to fields and a summary on submit, preserve user input on failure.
- Forms: never collect dates or counts as free text. Use an `input type="date"` with sensible `min`/`max` (dates before today blocked where applicable) and a `type="number"` with `min`/`step` (or a `select`) for quantities, so submissions parse consistently; still validate the same bounds on the server.
- Date fields always show a calendar icon on the right side of the field, the same on mobile and desktop. Strip the native iOS/WebKit appearance, left-align the value, set `min-width:0` on the field and its grid column so the native control cannot overflow the form, and overlay a calendar icon (an SVG inside the field, decorative `aria-hidden`) while keeping the whole right-hand 44px clickable.
- Boundary: an error boundary around route content so one broken page doesn't blank the app.
- Never let a failed non-critical request block the page (background fetches fail quietly with a retry).

## Styling and design system

- Reuse existing tokens and CSS variables (`--page-accent`, `--page-muted`, `--text-color`, `--page-line`, etc.); don't introduce new hex colours when a token exists.
- Mobile-first responsive layout; verify at 320px, 768px, 1024px, and 1440px widths. No horizontal scroll at 320px.
- Support both light and dark themes via the repo's theme mechanism; test both.
- Interactive targets ≥ 44×44px on touch, hover states on pointer, visible focus (see `accessibility/`).
- Prefer CSS over layout JS; respect `prefers-reduced-motion`; avoid layout shift (reserve image dimensions).
- No layout tables; no inline styles except dynamic computed values; co-locate CSS per component following existing naming (`atlas-menu__footer`, etc.).

## Performance

- Keep the initial bundle lean: lazy-load heavy routes and libraries (maps, editors, syntax highlighters, D3).
- `loading="lazy"` and width/height on below-the-fold images; modern formats where supported; preload the hero image.
- Memoise expensive computations (`useMemo`) and stable callbacks (`useCallback`) only where they measurably help or feed memoised children.
- No accidental O(n²) renders; virtualise long lists.
- Run a production build and check bundle sizes before adding a large dependency; consider dynamic import.

## Copy and i18n

- All user-facing copy goes through the repo's translation function; no hardcoded English strings in JSX. See `i18n/`.
- Dates, numbers, and currency formatted with `Intl` using the active locale.
- Don't concatenate translated fragments; use placeholder interpolation (`{count}`, `{items}`).

## Accessibility

- Follow `accessibility/` for every new component: semantics, keyboard, focus, names, contrast.
- Motion (animations, transitions, autoplay) has a reduced-motion path.

## Testing

- Component tests with Testing Library: query by role/label, test behaviour (click/keyboard), not implementation details.
- Add tests for forms, toggles, and any conditional rendering that changes behaviour.
- Keep snapshots rare; when used, keep them small.

## Checklist

- [ ] Typed props, no `any`, no unused imports/vars.
- [ ] All strings from the locale file; placeholders match.
- [ ] Loading/empty/error states implemented.
- [ ] Dates use `type="date"` and counts use `type="number"`/`select`, not free text.
- [ ] Light + dark theme verified; responsive at 320/768/1024/1440.
- [ ] Keyboard reachable, focus visible, accessible names present.
- [ ] Reduced-motion path present for animation.
- [ ] Bundle impact checked for any new dependency.
- [ ] Tests updated; `build`, `typecheck`, `lint`, `test` pass.