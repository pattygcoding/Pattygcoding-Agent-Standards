# SEO, Metadata, and Social/OG Hygiene

Rules for search visibility, link previews, and per-route metadata in the web apps and portfolio sites.

**Enforcement:** `ci` / `review`.

## Per-route metadata

- Every route sets a unique `<title>` (`Page name - Site name`, ≤ ~60 chars) and `<meta name="description">` (~120–160 chars, unique per page, from English locale keys — `en.json` or `en_us.json`, not hardcoded, see `i18n/README.md`).
- Titles/descriptions are generated per prerendered route (this repo's `scripts/generate-og-pages.ts` pattern) — new pages must be added there so static HTML gets the right meta without JS.
- `<link rel="canonical" href="https://www.example.com/<route>">` on every prerendered page; canonical host consistent (www vs apex — pick one, redirect the other).
- `<html lang="en">` set statically, updated at runtime by the language provider; `hreflang` alternates only if the site is actually multilingual per URL.
- `robots` meta: `index,follow` for public pages; `noindex` for preview/staging, thank-you/private routes, and search-filtered duplicates if relevant.

## Open Graph and Twitter cards

- Every prerendered route includes:
  - `og:type`, `og:site_name`, `og:title`, `og:description`, `og:url` (absolute canonical URL), `og:image` (absolute URL, 1200×630 ideally, PNG/JPG, under ~1 MB) and `og:image:alt`.
  - `twitter:card` (`summary_large_image` for big images), `twitter:title`, `twitter:description`, `twitter:image`.
- OG image paths are absolute (`https://…`), not relative; a missing image or relative URL breaks most scrapers.
- Fallback: if a page has no specific OG image, fall back to the site default (`logo.png`), never leave the tag empty.
- Don't require JS to render OG tags — the static HTML served for the route must contain them (crawlers/scrapers don't execute JS).
- Validate with a preview debugger (opengraph.xyz / Facebook Sharing Debugger / LinkedIn Post Inspector) after adding a page.
- Title/description/alt text obey the copy standards (no emojis, no buzzwords, real sentences — see `design/avoiding-ai-ui-slop.md`).

## Indexing: robots, sitemap, structured data

- `robots.txt` allows crawling of content routes, disallows nothing that should be indexed, and points to the sitemap: `Sitemap: https://www.example.com/sitemap.xml`.
- `sitemap.xml` (generated at build/postbuild like the OG pages) lists every indexable canonical URL with `lastmod`; updated when routes are added. Don't list redirects, 404s, or `noindex` pages.
- `404.html`/SPA history fallback returns proper 404 status where the host allows; avoid soft-404s (200 for missing pages).
- Structured data: `Person`/`WebSite`/`Organization` JSON-LD on home/about where sensible, `BreadcrumbList` on nested pages if applicable — validate with Rich Results Test. Only mark up content that is actually visible on the page; never fake reviews/ratings.
- Redirects: permanent 301s for moved URLs (`scripts/generate-redirects.ts` pattern), no redirect chains, no redirect loops; internal links point to canonical URLs.

## SPA / client-route prerender checks

- Because Vite SPA routes are client-rendered, each public route must have a **prerendered HTML file** (or SSG) with its title/description/OG/canonical so crawlers and scrapers see content without JS; verify in CI that every route in the route table has a generated HTML file and that `<title>`/`og:title` are route-specific (not the default).
- Unknown routes (`*`) must serve the app with `noindex` or a proper 404 page, not a generic indexable duplicate of Home.
- Check the production build output (`dist/`/`build/`) in CI: assert presence of the prerendered pages, sitemap entries, robots.txt, CNAME/custom domain, and no `noindex` on public pages.

## Performance and mobile SEO (overlap)

- Core Web Vitals are part of ranking: follow `frontend/performance.md` budgets (LCP, INP, CLS).
- Mobile-friendly layout, readable font sizes, no horizontal scroll at 320px (see `accessibility/` and `design/`).
- HTTPS everywhere, no mixed content; single canonical host; trailing-slash conventions consistent.

## Checklist

- [ ] Every route has unique title, description, canonical, OG/Twitter tags in static HTML (added to the OG generator).
- [ ] `og:image`/`twitter:image` absolute, sized, with alt; site default fallback.
- [ ] `lang` set; `hreflang` only if genuinely multilingual by URL; `noindex` on staging/private/filtered pages.
- [ ] `robots.txt` + generated `sitemap.xml` include all indexable canonical URLs; updated with new routes.
- [ ] Structured data (if any) matches visible content and validates; redirects are 301, single-hop, no loops.
- [ ] CI checks prerendered HTML per route, sitemap/robots presence, and no default-title duplicates.
- [ ] Link preview checked in real scrapers for new pages.
- [ ] Copy follows standards (no emojis/buzzwords); performance budgets met.
