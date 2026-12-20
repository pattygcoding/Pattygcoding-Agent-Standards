# Performance Budgets and Runtime Limits

Performance is a feature with a number attached. This covers budgets for the web apps (Core Web Vitals, bundles, images), runtime constraints (virtualisation, WASM/workers), and memory-leak checks.

**Enforcement:** `ci` / `review`.

## Budgets (enforce as numbers, not vibes)

Set a budget in the repo (a JSON/JS config or CI step) and fail the build when exceeded. Starting budgets for a typical marketing/portfolio site:

| Metric | Budget (mobile p75) |
| --- | --- |
| Largest Contentful Paint (LCP) | ≤ 2.5 s |
| Interaction to Next Paint (INP) | ≤ 200 ms |
| Cumulative Layout Shift (CLS) | ≤ 0.1 |
| Initial JS transferred (gzip/brotli) | ≤ 150–200 KB for the entry route |
| Total initial transfer | ≤ 500 KB–1 MB depending on page (images included) |
| Fonts | ≤ 2 families, ≤ 2 files, subset to latin (+ needed ranges), preloaded |
| Hero image | preloaded, modern format, ≤ ~200–300 KB |

For app/dashboard routes the JS budget can be higher (e.g. 250–350 KB initial) but must be explicit in the repo config. Every new route/dependency is measured against it.

- Measure in CI with Lighthouse CI or a bundle-size tool (`size-limit`, `vite-bundle-visualizer` + a check) on the **production build**; budgets apply to the entry route and critical routes.
- Record the numbers in the PR when they change (before/after) — a regression needs justification or lazy-loading.
- Real-user metrics (if RUM is available) override lab numbers when deciding priorities.

## Loading and rendering

- **Critical path:** only the CSS/JS needed for first paint in the initial bundle; lazy-load routes and heavy libraries (maps, editors, syntax highlighters, D3, charts, video players) with `React.lazy`/dynamic `import()` and a loading fallback.
- Preload the LCP image and primary font; `preconnect` to critical origins; avoid render-blocking third-party scripts (defer/async, load after interaction if possible).
- **Images:** dimensions/aspect-ratio set (no CLS), `loading="lazy"` except the LCP image, `srcset`/`sizes` for responsive, modern formats (AVIF/WebP) with fallback, compress before commit.
- **Fonts:** `font-display: swap`, preload, subset; metric-compatible fallbacks to reduce CLS.
- Avoid CLS from dynamic content: reserve space for async content, banners, toasts, ads, embeds.
- Third-party tag budgets: each script is a cost; review and remove unused tags/analytics.
- Service worker/caching: content-hash assets, long cache for hashed assets, `no-cache` for `index.html`/manifest (`web/README.md`).

## Interactive performance

- Keep input handlers fast (< 50 ms); debounce expensive handlers (search, resize, filters), use `requestIdleCallback`/idle work for non-urgent updates.
- Avoid layout thrash (read/write DOM in batches), use CSS transforms/opacity for animation; avoid animating layout properties.
- Memoise expensive computations and stable callbacks where they feed memoised children; don't over-memoise (measure first).
- Long lists (tables, logs, feeds): **virtualise when the list exceeds a threshold** (e.g. > 100 rows or > 2 screens) — use the repo's chosen library (TanStack Virtual, react-window) rather than rendering thousands of DOM nodes; keep pagination server-side where the dataset is large.
- Large JSON payloads: paginate/limit server-side; stream/NDJSON for logs; gzip/brotli responses.
- Avoid blocking the main thread on data parsing: do it in a Web Worker for large CSV/JSON/geospatial work; show progress for long tasks.

## WASM and Web Workers

- **WASM payload limits:** lazy-load WASM modules on the route that uses them (never in the entry bundle); compress (brotli) and keep the initial module ≤ ~1–2 MB compressed unless the feature justifies it; instantiate only when needed; free/recreate for heavy one-off jobs.
- **Workers:** adopt Web Workers for CPU-heavy work (parsing, image processing, D3/TopoJSON, simulations); transfer `ArrayBuffer`s (transferables) instead of copying; bound worker count to `navigator.hardwareConcurrency` (capped); terminate workers when the view unmounts.
- “as a Web Wasm” features (Alkalab/chemistry, Auto-Linter, Tiger): track WASM init time; show a loading state; reuse instance across operations; cap input sizes; don't leak memory on repeated transformations (recreate/shrink buffers, avoid growing arrays without bound).
- Memory-leak checks: repeated open/close of heavy views (canvas/WASM/maps) should not grow JS heap; check with DevTools heap snapshots or a Playwright memory loop test in CI/nightly where feasible. Revoke object URLs, remove event listeners and intervals in cleanups, dispose observers and WebGL contexts.
- Main-thread JS shouldn't block paint for >50 ms; break work into chunks/yield.

## CI verification

- Bundle-size check (`size-limit` or equivalent) fails when entry/chunks exceed budgets; report delta in PR.
- Lighthouse CI (performance/accessibility/SEO/best-practices) on key routes with thresholds; budgets from the config; compare against previous run.
- Image/font size check in CI (no committed asset over a size limit without notice).
- Optional nightly memory soak for heavy WASM/canvas routes (Playwright loop + heap check).

## Checklist

- [ ] Budgets defined in repo config/CI (Web Vitals, JS bytes, total transfer, fonts/images).
- [ ] Bundle-size + Lighthouse CI gates on key routes against the production build; PR shows before/after.
- [ ] LCP image preloaded + sized; fonts preloaded/subset/swapped; third-party scripts deferred and reviewed.
- [ ] Routes and heavy libraries lazy-loaded; images AVIF/WebP + `srcset` + lazy below fold.
- [ ] Lists virtualised past threshold; server pagination for large data; no layout thrash; workers for heavy parsing; WASM lazy-loaded with size/instance limits.
- [ ] Cleanup of listeners/timers/object URLs/observers; memory-leak check for heavy views.
- [ ] Long tasks chunked; input handlers < 50 ms; loading states for async work.
