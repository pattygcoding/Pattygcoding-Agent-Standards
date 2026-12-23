# Payload Delivery: Lazy Loading, Chunk Splitting, Image Compression, Minification, CDN, API Caching

The six delivery levers that decide how fast the site feels on a phone that is not yours. Budgets are in [`performance.md`](performance.md); cache-invalidation rules are in [`../web/README.md`](../web/README.md) §8; edge/abuse setup is in [`../security/ddos.md`](../security/ddos.md). This file is the build-and-ship checklist.

**Enforcement:** `ci` (bundle-size, image-size, build-output checks) / `review` (route chunking, cache headers) / `test` (Cache-Control/ETag behaviour, lazy-load below fold).

## 1. Lazy loading

- **Images:** `loading="lazy"` on everything below the fold; **never** on the LCP image (that one gets `fetchpriority="high"` + preload); explicit `width`/`height` or `aspect-ratio` so nothing shifts (CLS 0); `decoding="async"`.
- **Iframes/video:** `loading="lazy"` on iframes; `preload="metadata"` or `preload="none"` on `<video>` unless it is the hero demo; posters sized; autoplay only muted/inline/reduced-motion-safe (UI-34).
- **JavaScript:** route-level `import()` / `React.lazy` / dynamic import for heavy widgets (maps, editors, charts, data grids, syntax highlighters, PDF/video players, WASM). Load on interaction or when the section scrolls into view (`IntersectionObserver`), show a skeleton that matches the final geometry, and catch import failure with a retry + fallback (blocked chunk = broken page otherwise).
- **Fonts:** `font-display: swap`, preload only the first-screen weights, lazy-apply display faces below the fold if it saves bytes.
- **Below-fold sections:** mount/parse heavy lists or maps only when in view; virtualise long lists past ~100 rows (`performance.md`).
- **Don't lazy-load** what the first screen needs — deferring the LCP image, hero font, or entry CSS makes the metric worse. Test with throttled mobile + cold cache.

## 2. Split chunks

- **One entry + route-level chunks + vendor chunks.** Entry bundle holds the shell, router, first-route critical JS/CSS; each route/feature a dynamic chunk; stable vendors (React, chart libs, editor) in a long-cached `vendor` chunk so app deploys don't invalidate them.
- Configure the bundler explicitly (`build.rollupOptions.output.manualChunks` in Vite, `splitChunks` in webpack, Next.js automatic chunks) — don't rely on defaults for a big app; verify the output in the bundle visualizer.
- **Do not over-split:** hundreds of tiny chunks add request overhead and waterfall delays; group by route/feature. Keep initial JS within the [`performance.md`](performance.md) budget (≈150–200 KB gzip entry for content sites; explicit higher budget for dashboards).
- **Shared modules** used by two routes go into a shared chunk, not duplicated per route; avoid barrel files that pull whole libraries into the entry.
- **Preload only what the first navigation needs**; `<link rel="modulepreload">` for the entry's critical chunks, not the whole graph. Prefetch the likely next route on idle/hover only if it is small.
- **Cache-busting:** content-hashed filenames (`app.4f9a1c.js`), long-lived immutable headers for `/assets/*`; `index.html` / manifest short-cached so new chunk names are picked up immediately (`web/README.md` §8).
- **CI gate:** `size-limit`, `vite-bundle-visualizer` + check, or Rollup/Vite plugin fails the build when entry or any route chunk exceeds its budget; PR shows the delta and which chunk changed.

## 3. Compress images

- **Format:** AVIF or WebP as the primary source with a JPEG/PNG fallback via `<picture>`; SVG for icons and hand-built diagrams (minify it, strip metadata/editor cruft). No BMP/TIFF, no animated GIF for video-like content.
- **Resize to the rendered size:** generate responsive widths (e.g. 320/640/960/1280/1920) with `srcset`/`sizes`; don't ship a 4000 px photo into a 400 px slot. Cap DPR variants at 2× — 3× files are not worth the bytes.
- **Quality targets:** AVIF/WebP q≈50–65 is usually visually lossless at display size; JPEG q≈75–80; strip EXIF/GPS (also a privacy win — remove camera/location metadata before publishing). Test the actual images visually after compression, especially gradients and text.
- **Build/pipeline:** run `sharp`/`squoosh`/`cwebp`/`avifenc` in a script or build step; commit the optimised outputs, not originals (keep originals outside the repo or in an `assets/src` folder excluded from the build). For static sites, a one-off `scripts/optimize-images.mjs` that is idempotent and documented in the README beats hand-optimising once.
- **Budgets:** hero/LCP image ≤ ~200–300 KB; any single content image ≤ ~300 KB unless justified; total page images within the page budget (`performance.md`). CI: fail or warn on committed image files over the cap.
- **Markup:** `alt` text meaningful (empty `alt=""` with `aria-hidden` for decoration), explicit dimensions, `loading="lazy"` below fold, `fetchpriority="high"` only on LCP; never serve hero images via CSS `background-image` (not lazy-able, not discoverable).
- **Credits:** every image still gets provenance/licence (`../legal/ip-and-copyright-safety.md`).

## 4. Minify JS and CSS

- Production builds run the bundler's minifier by default (esbuild/Terser for JS, cssnano/lightningcss for CSS) — **verify the deployed output**, don't assume: check `dist/` for comments, whitespace, dev-only branches and `console.log`.
- Strip dev-only code from production: `NODE_ENV=production`, dead-code elimination, no `console.log`/debuggers (lint rule), no dev error overlays, no source maps served publicly unless you accept exposing source (if you ship maps, keep secrets out of source and note it).
- **CSS:** remove unused styles (purge/Tailwind JIT, per-route critical CSS for content sites), avoid unused UI kits; keep custom properties (they compress well). Inline tiny critical CSS for the first paint only when measured to help; don't inline the entire stylesheet into HTML.
- **HTML:** minify whitespace for static sites when it saves real bytes; keep readable source in the repo. Don't strip `alt`/labels in the name of minification.
- **Compression on the wire:** serve Brotli (preferred) with gzip fallback for text assets; ensure the CDN/host compresses JS/CSS/HTML/SVG/JSON and does not re-compress already-compressed images/video/WASM (or does so only for WASM, which benefits). Check `Content-Encoding` on the live URL.
- **CI:** build must run the production config; grep `dist/` for `console.log`, sourceMappingURL, and `localhost`; size budget applies to minified+gzipped bytes.

## 5. Add a CDN

- **When:** any public site the moment it has real users outside one region, or static assets that repeat across visits. GitHub Pages/Vercel/Netlify already put a CDN in front of static files — check what the host provides before adding another layer; for the droplet-hosted API and apps, put Cloudflare (or equivalent) in front (`../security/ddos.md`).
- **What to put behind it:** static assets (JS/CSS/images/fonts/video segments) first; then HTML with a short TTL/revalidation; API responses only where cache rules are explicit (below). Webhooks, authenticated JSON, admin routes, and anything user-specific stay **uncached / bypass** — never let a shared cache store one user's response for another.
- **Headers the CDN must respect:** `Cache-Control` (`public` + `max-age`/`s-maxage`, `private`, `no-store`), `Vary` (e.g. `Accept-Encoding`, `Origin` if CORS varies, `Cookie` if relevant), `ETag`/`Last-Modified`. If a response sets cookies or `Authorization`, do not cache it publicly unless you have deliberately configured a private cache key.
- **Cache keys:** include the query params that change the response (and only those); normalise case/trailing slash; strip marketing params (`utm_*`, `fbclid`) from the key so they don't fragment the cache or blow it up (cache-busting via random query strings is also a cost/DoS vector — origin should ignore unknown params).
- **Origin protection:** firewall the origin to CDN ranges + trusted admin paths, set real client IP from the CDN header (`CF-Connecting-IP`) not `X-Forwarded-For` (RT-001 pattern), and keep TLS between CDN and origin.
- **Purge and verify:** changing a CSS file means purging or, better, using a new hashed filename; after deploy check the live URL returns the new hash and the CDN reports a MISS then HIT. Document the cache TTLs and purge procedure in the repo runbook.
- **Cost/abuse:** cache static assets aggressively to keep origin egress low; watch bandwidth and requests in the CDN dashboard; block hotlinking of large media where it matters.

## 6. Cache API responses

Pick the cache layer deliberately for every endpoint and write it down (table in `api/README.md` or the route file):

| Endpoint kind | Browser/HTTP cache | Server/CDN cache |
| --- | --- | --- |
| Public, rarely changes (plans, pricing catalog, marketing JSON) | `public, max-age=300, stale-while-revalidate=60` + `ETag` | CDN edge cache with `s-maxage`, purge on change |
| Public, changes often (feed, availability) | `public, max-age=30`, `ETag`/`If-None-Match` → 304 | Short edge TTL or none |
| Per-user data (account, dashboard) | `private, no-store` (or `private, max-age=0, must-revalidate`) | None |
| Auth/session/token responses | `no-store` | None |
| Mutations (POST/PUT/PATCH/DELETE) | `no-store` | Never cached |
| Health/status | `no-store` or `max-age=0` | No |

- **Validate with ETag/Last-Modified:** return `ETag` for GET resources, handle `If-None-Match` with `304` (no body), and make sure the ETag changes when the data changes (content hash or updated_at+version, not a weak random value). Versioned catalog responses (`pricingCatalog` pattern) are ideal: change the version, cache everything under it.
- **Server-side cache for expensive reads:** cache computed results (pricing catalog, parsed/imported data, search facets, LLM responses via prompt hash) in memory/Redis/DB with a TTL + explicit invalidation on write; cache-aside with a stampede guard (single-flight/lock) so ten concurrent misses don't hit the DB ten times.
- **Invalidation on write:** when a mutation changes cached data, invalidate by key/prefix or bump a version token; never rely on TTL alone for data the user just changed (they expect to see their save immediately).
- **Headers to include:** `Cache-Control`, `ETag`, `Vary`, `Age` (from CDN), `Date`; for CORS responses `Vary: Origin` when the origin is echoed, or use a fixed allowlist.
- **Don't cache** error responses (5xx) at the CDN for long; if you must cache 404s, keep TTL short. Don't cache `Set-Cookie` responses publicly. Don't let a cache serve one tenant's data to another — include tenant/user in the key only for private caches, never shared ones.
- **Tests:** `curl -i` each endpoint class asserting `Cache-Control`, `ETag`/304 round-trip, `Vary`; a test that a user-specific endpoint is never `public`; a test that invalidation on write makes the next read fresh; CDN config in the repo/docs with the cache rules listed.

## Checklist

- [ ] Below-fold images/iframes/video lazy; LCP image preloaded with `fetchpriority="high"`; dimensions/aspect-ratio everywhere; route/heavy-widget JS loaded with dynamic import + skeleton + retry fallback.
- [ ] Bundler configured for route + stable vendor chunks; entry within JS budget; no barrel-file bloat; content-hashed assets with `immutable` cache; `index.html` short-cached.
- [ ] Images in AVIF/WebP + fallback, responsive `srcset`/`sizes`, resized to rendered size, EXIF stripped, under the hero/content budgets; optimiser script committed; CI size check.
- [ ] Production build verified minified (no `console.log`, no dev branches, no public source maps carrying secrets); Brotli/gzip confirmed via `Content-Encoding`.
- [ ] CDN in front of static assets (or confirmed host-provided); origin firewalled to CDN + admin; cache key ignores `utm_*`; real client IP from CDN header; purge/deploy verification in runbook.
- [ ] API cache table per endpoint: public TTL + ETag/304, `private, no-store` for per-user/auth, `no-store` for mutations; server-side cache with TTL + invalidation + stampede guard; tests assert headers and invalidation.
