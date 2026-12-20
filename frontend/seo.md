# SEO, Metadata, and Social/OG Hygiene

Rules for search visibility, link previews, and per-route metadata in the web apps. The reference implementation for a client-rendered SPA is **Takeoff Engine** — route metadata owned by a `SeoHead` component, baked into static per-route HTML by a build-time prerender script, with the client hydrating the same markup. PG-Website's `scripts/generate-og-pages.ts` + `generate-redirects.ts` is the lighter variant for static routes.

**Enforcement:** `ci` / `review` / `test`.

## How SPA routes get crawlable HTML (the Takeoff Engine pattern)

A Vite/React SPA ships an empty `#root`; Google renders JS, but social scrapers (Facebook, LinkedIn, X, Slack, iMessage) mostly do not. The fix is a **build-time prerender step** that runs after `vite build` and writes a static HTML file per public route into `dist/`:

1. **Single source of truth for head tags** — a shared `SeoHead` component (Takeoff Engine: `src/core/components/shared/SeoHead.tsx`, using `react-helmet-async`) renders title, description, keywords, canonical, `hreflang` alternates, OpenGraph, Twitter card, and JSON-LD. Every public page renders `<SeoHead …>` with its own values; nothing is hardcoded in `index.html` except a default `<title>`.
2. **Routes table in the prerender script** — `scripts/prerender-public.mjs` lists every public route with its output path and whether it ships content:
   - `{ path: '/pricing', out: 'pricing/index.html', content: true }` — the script captures the rendered DOM and marks `<html data-prerendered>`; React takes over the same container on load (`src/core/lib/shared/prerender.ts` `isPrerenderedDocument()`), so there is no visible change or splash.
   - `{ path: '/guide', out: 'guide/index.html' }` — **head-only** for routes whose body is populated by runtime fetches (markdown guide, auth forms); the `<head>` is complete, `#root` is left empty for the client.
   - Auth-gated (`/:username/*`, `/settings`, `/admin`, `/dashboard`, `/edit`, `/results`, `/upload`) and dynamic routes (`/p/:token`) are **excluded** from prerendering and from indexing.
   - **`/` is prerendered last** because it overwrites `dist/index.html`, which is the SPA fallback every other route is served from while prerendering. Order matters.
3. **Hermetic rendering** — the script runs `vite preview` and visits each route in headless Chromium (Playwright). Every `/api/**` call is **stubbed** (`stubApi`) and auth resolves to 401 so rendering never depends on the live backend (a sleeping free-tier host previously aborted deploys); pricing comes from `PRERENDER_PRICING_FILE` or `PRERENDER_API_URL`/`VITE_API_URL`, inlined as `window.__PRERENDER_PRICING__` so the first client render matches the captured markup and prices don't flash. The captured markup is therefore deterministic.
4. **Wait for the head, not a timer** — wait for `link[rel="canonical"]` to attach and (for content routes) for `#root h1`; then write the file. **A half-rendered route (no title/canonical) is never written** — report the failure and fail the build:
   ```
   npm run build                        # infisical run --env=prod -- vite build (or build:local)
   node scripts/prerender-public.mjs    # requires Playwright Chromium
   gh-pages -d dist                     # deploy
   ```
   In Takeoff Engine `predeploy = npm run build && infisical run --env=prod -- node scripts/prerender-public.mjs`, and `deploy = gh-pages -d dist`. A prerender failure must abort the deploy (the script collects failures and exits non-zero).
5. **Rewrite preview origin** — Vite injects modulepreloads with the preview origin (`http://localhost:4187`); rewrite them to root-relative before writing so deployed files never reference localhost.
6. **Head dedupe on client takeover** — `src/core/lib/shared/headMetadata.ts` prunes stale SEO tags that the shipped/prerendered HTML carried after a client-side navigation, while **never** removing React-hoisted nodes (React 19 removes those itself on unmount; detaching them throws `removeChild` of null in commit phase and freezes the app). Meta rules: `description`/`robots`/`keywords`/`twitter:*` by name; `og:*` by property (repeatable keys `og:image`, `og:image:alt`, `og:locale:alternate` keyed by content); `link` by `rel` (`canonical`, `alternate:hreflang`); template tags (charset, viewport, icons, scripts, styles, preloads) never touched. Covered by `tests/core/shared/headMetadata.vitest.ts` + `headMetadataReactOwnership.vitest.tsx`.
7. **Theme-neutral capture** — strip a persisted `dark` class before capture and let the inline theme script in `index.html` restore it on load, so prerendered markup isn't tied to one theme.

New public page checklist for this pattern: add the route to the prerender `ROUTES` table (with `content: true` if it has no runtime-fetched body), add `<SeoHead>` to the page with unique title/description/canonical, add it to `robots.txt` allow list and `sitemap.xml`, run the full `build + prerender` and verify the generated HTML contains the route's `<title>`, canonical, OG tags and (if content) an `<h1>`.

## Per-route metadata

- Every public route has a unique `<title>` (`Page name — ...`, ≤ ~60 chars) and `<meta name="description">` (~120–160 chars, unique, from the English locale file not hardcoded if i18n-aware).
- `<link rel="canonical" href="https://host/<route>">` absolute, with the active language attached when language lives in the query (`?lang=`), plus `hreflang` alternates for every supported language and `x-default` (Takeoff Engine supports en/es/fr/pt → `<link rel="alternate" hreflang="es" href="https://takeoffengine.com/pricing?lang=es">` etc.). Canonical host consistent (www vs apex — pick one, redirect the other).
- `<html lang="en">` in static HTML; updated at runtime by the language provider.
- `index.html` holds a **default `<title>` and charset/viewport/font preloads only** — no per-route tags; the default title is what non-JS crawlers see on non-prerendered routes and before hydration.
- No `noindex` on public pages; `noindex` on staging/preview builds and private/filtered routes.
- Route metadata (title/description/keywords) mirrors the visible page content — metadata is not a separate marketing surface.

## Open Graph and Twitter cards

Every prerendered route ships (via `SeoHead`):

- `og:type`, `og:site_name`, `og:title`, `og:description`, `og:url` (absolute canonical), `og:image` (absolute raster URL), `og:image:type` (`image/png`), `og:image:width` `1200`, `og:image:height` `630`, `og:image:alt`, `og:locale` (`en_US` etc.) and `og:locale:alternate` for other locales.
- `twitter:card` (`summary_large_image`), `twitter:title`, `twitter:description`, `twitter:image`, `twitter:image:alt`.
- **OG images must be raster** — social scrapers do not render SVG. Maintain one source SVG (`public/og-preview.svg`) and generate the PNG with a script (`npm run og:image` → `scripts/generate-og-image.mjs` renders the SVG in Chromium at 1200×630 and writes `public/og-preview.png`). Commit both; regenerate after editing the SVG; per-page custom images follow the same rule.
- Images/URLs are absolute (`https://…`), never relative or localhost; default fallback exists (`DEFAULT_OG_IMAGE` in `SeoHead`), never an empty tag.
- Tags must exist in the **static HTML** (prerendered), not only after JS runs.
- Validate a new/changed page in a real scraper (opengraph.xyz, LinkedIn Post Inspector, Facebook Sharing Debugger, X card validator) after deploy.
- OG/Twitter text follows the copy standards (no emojis, no buzzwords — `design/avoiding-ai-ui-slop.md`).

## Structured data (JSON-LD)

- `SeoHead` renders a JSON-LD `<script type="application/ld+json">` — default `SoftwareApplication` for product pages with `name`, `applicationCategory`, `operatingSystem`, `url`, `description`, `offers`; per-page `schemaData` overrides where appropriate (e.g. `Organization`, `Article`, `BreadcrumbList`).
- JSON-LD must describe what is actually visible on the page; no fake ratings/reviews/offers. Validate with Google Rich Results Test / Schema.org validator.
- Because tags are in prerendered HTML, JSON-LD is also present for non-JS crawlers.

## Indexing: robots, sitemap, 404s, redirects

- **`public/robots.txt`**: `User-agent: *`; explicit `Allow:` lines for public routes (Takeoff Engine lists `/home`, `/login`, `/guide`, `/terms`, `/disclaimer`, `/pricing`, `/p/`); `Disallow:` for private/app paths (`/admin`, `/settings`, `/upload`, `/edit`, `/results`, `/dashboard`, `/api/`); ends with `Sitemap: https://host/sitemap.xml`. Keep it in sync with the public route list — adding a public route means adding it to robots and sitemap.
- **`public/sitemap.xml`**: every indexable canonical URL with `<lastmod>`, `<changefreq>`, `<priority>`, and `<xhtml:link rel="alternate" hreflang="…" href="…">` for each supported language plus `x-default` (matching the `hreflang` links in `SeoHead`). No redirects, 404s, auth-gated or `noindex` pages. Update when routes or `lastmod` change.
- **SPA routing on static hosts (GitHub Pages):** ship a SPA fallback so deep links load the app: `public/404.html` carries the "Single Page Apps for GitHub Pages" redirect script that rewrites the path into `?/…` and the inline script in `index.html` restores it via `history.replaceState`. Prerendered per-route directories (`pricing/index.html`) are served directly by the host and take precedence. Don't break this pair when editing `index.html` or `404.html`.
- **Redirects:** permanent 301s for moved URLs where the host supports it (PG-Website: `scripts/generate-redirects.ts`), no chains/loops; internal links point at canonical URLs.
- **Custom domain:** `public/CNAME` committed with the domain; HTTPS enforced; apex/www chosen once.
- **Unknown routes:** render the app's not-found view (with `noindex` or a real 404 status where the host allows); never serve an indexable duplicate of Home.

## Performance and mobile SEO (overlap)

- Core Web Vitals are part of ranking: follow `frontend/performance.md` budgets (LCP, INP, CLS). Prerendered content + preloaded fonts make LCP fast; avoid CLS from late-arriving data (skeletons/reserved space).
- Mobile-friendly layout, 16px+ inputs, no horizontal scroll at 320px (`accessibility/`, `design/`).
- HTTPS everywhere, no mixed content, single canonical host, consistent trailing slashes.

## Verification and CI

- **Prerender is a build gate**: the deploy script runs it and fails if any route errors; don't deploy if prerender failed. Run the full build+prerender locally before pushing/deploying and confirm `dist/` contains the per-route HTML files.
- Post-deploy smoke: `curl -s https://host/<route> | grep -o '<title>[^<]*</title>'` (and canonical/`og:title`) for a couple of public routes; confirm the new asset hashes/metadata are live.
- Unit tests for the head utilities: `headMetadata` dedupe rules, repeatable `og:*`, React-hoisted nodes never removed, canonical/hreflang keys (`tests/core/shared/headMetadata*.test.*`).
- E2E: after client-side navigation the `<head>` has exactly one title/description/canonical for the new route (no stale prerendered duplicates).
- Static checks (script or CI): every route in the prerender table has a generated HTML file in `dist/` with a non-default `<title>`, canonical link, `og:title`/`og:image`; every public route appears in `robots.txt` (Allow) and `sitemap.xml`; `robots.txt` includes the Sitemap line; `404.html` exists with the SPA redirect script; `CNAME` present; no `noindex` on public pages.
- Images: OG PNG ≤ ~1 MB at 1200×630 and committed alongside its SVG source.

## Checklist

- [ ] New/changed public route has `<SeoHead>` with unique title/description/canonical/OG/Twitter + JSON-LD.
- [ ] Route added to the prerender `ROUTES` table (`content: true` if static body) and generated HTML verified in `dist/`.
- [ ] Prerender script stubs API/auth, is deterministic, writes no half-rendered file, rewrites preview origin; runs in `predeploy` and fails the deploy on error.
- [ ] `headMetadata` dedupe handles the new tags; tests pass; client takeover leaves no duplicate head tags and no React `removeChild` errors.
- [ ] `robots.txt` Allow/Disallow and `sitemap.xml` (with `hreflang` alternates + `lastmod`) updated for the route.
- [ ] `og:image` is a committed PNG generated from SVG (`npm run og:image`), absolute URL, 1200×630, with alt; fallback default exists.
- [ ] `lang` set; `hreflang`/canonical include the active language query; `noindex` only on staging/private routes.
- [ ] `404.html` SPA fallback + `index.html` restore script intact; `CNAME` present; redirects 301/single-hop.
- [ ] Verified live after deploy (curl title/canonical/og) and in a real link-preview debugger.
- [ ] Prerender + head-dedupe + E2E tests added/updated; copy follows standards; performance budgets met.
