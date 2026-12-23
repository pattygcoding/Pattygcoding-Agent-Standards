# Classic Website Weak Spots

Recurring front-end/back-end seams where web apps break in practice. Each is a known failure class with a rule and a test. Cross-referenced: `frontend/`, `security/`, `email/`, `database/`, `git-and-ci/`.

Domain/DNS/TLS/email-authentication layer (registrar lock, DNS change hygiene, dangling CNAMEs, SPF/DKIM/DMARC, CAA, HSTS, cert renewal, cache deploy checks): [`domains-and-dns.md`](domains-and-dns.md).

**Enforcement:** `test` / `review` / `ci`.

## 1. Concurrency, double submits, and race conditions

**Problem:** users double-click Submit; slow networks cause duplicate POSTs; out-of-order responses overwrite newer UI state.

**Rules:**
- Disable the submit button while a request is in flight and show a pending state; re-enable only on completion. Do this in a shared form/hook pattern, not per form by memory.
- **Server-side idempotency** is the real protection: accept an idempotency key (or unique constraint) on creates/checkouts/payments and return the original result for duplicates (`api/README.md`, `payments/README.md`). Client-side disabling is UX, not a guarantee.
- For fetch races on the client, cancel or ignore stale responses: `AbortController` on unmount/re-query, or compare a request sequence id and only apply the latest result. Never let an earlier slow response overwrite a newer one (search-as-you-type, filters, route param changes).
- Optimistic updates reconcile with the server response; on error, roll back the UI state and show the error.
- State transitions on the server are guarded atomically (`UPDATE … WHERE status = 'pending'`), not read-then-write (`database/README.md`).

**Tests:** double-click test triggers one request/one record; idempotency key replay returns same result; stale response ignored (simulate slow first request); no duplicate webhooks/emails on retry.

## 2. Timezones, DST, and locale blind spots

**Problem:** "2026-12-20" becomes the 19th in New York; times shift twice a year; numbers/currencies formatted by concatenation; locale decimal commas break parsing.

**Rules:**
- **Store and transmit timestamps in UTC** (ISO 8601 with `Z`/offset) and convert only for display in the user's timezone (`Intl.DateTimeFormat`, `Intl.RelativeTimeFormat`). The server's timezone must never affect stored values.
- **Date-only values** (birthdays, due dates, "Dec 20", invoice dates, calendar days) are not instants — keep them as plain `YYYY-MM-DD` strings, parse to a local date object without timezone conversion, and never pass them through `new Date("2026-12-20")` (which parses as UTC midnight and shifts in negative offsets). Use a date-only type (`LocalDate`/`Temporal.PlainDate`/`Temporal` polyfill/`date-fns` `parse` with format).
- **DST:** "midnight + 24h" is not always 24h; recurring events and reminders store the local time + IANA timezone (`America/New_York`), not a UTC offset. When adding durations across DST, use calendar-aware APIs. Handle nonexistent/ambiguous local times explicitly.
- Server default timezone is UTC in containers/tests; tests set a fixed TZ (`TZ=America/New_York` and `Asia/Tokyo` runs for date-sensitive jobs).
- **Formatting:** numbers, currency, percentages, dates, and relative times via `Intl.*` with the active locale (`i18n/README.md`); never `"$" + (x/100).toFixed(2)` with scattered locale assumptions. Parse user-entered numbers per locale (see `parsers/README.md`).
- Weeks start on different days by locale; calendar UIs follow the locale's `firstDayOfWeek` if the product cares.
- Relative timestamps ("2 hours ago") derive from UTC instants and refresh; tests freeze the clock.

**Tests:** date-only value parsed and rendered identically under `TZ=America/Los_Angeles` and `TZ=Asia/Tokyo`; DST spring-forward/fall-back event times correct; formatter tests for at least en-US and de-DE.

## 3. Non-happy-path UI states (empty, loading, partial, error)

**Problem:** the app only looks finished with seeded data at a perfect network.

**Rules:**
- Every data view implements: **empty** (explanation + next action, never a blank void), **loading** (skeleton loader matching the final layout's geometry, never a spinner over content — buttons show a pending label; `role="status"`/`aria-busy`), **error** (plain-language message + retry), **partial** (some items failed to load/deleted → show what exists and what failed), and **overflow** (very long text/names/URLs).
- Long/unbroken strings must not break layout: `overflow-wrap: anywhere` / `word-break`, truncation with access to the full value (`title`/detail), no fixed heights on text containers. Test with a 60-character German compound word, a long email, and a URL with no spaces.
- Zero results from filters is distinct from "no data yet" — offer "Clear filters".
- Slow connection: keep existing content visible while refreshing where possible (stale-while-revalidate), avoid blanking the page.
- Network offline/reconnect: retry or show connection error, don't fail silently (`ai/pitfalls.md` silent fallback).
- Errors never show raw stack traces/status codes to users; log details, show friendly message with request id where support needs it.

**Tests:** component tests for each state; long-string overflow snapshot at 320px; error state renders retry and works.

## 4. Mobile viewport, keyboard, and safe-area quirks

**Problem:** `100vh` jumps when mobile browser chrome hides/shows; iOS zooms into inputs under 16px; notches/home bars cover content; the virtual keyboard hides the field being typed in; sticky headers cover anchors/focused fields.

**Rules:**
- Use `min-height: 100dvh`/`100svh` (dynamic/small viewport units) instead of `100vh` for full-height layouts; test in a real mobile browser or emulation with toolbar shown/hidden.
- **iOS input auto-zoom:** inputs/selects/textareas use `font-size: 16px` minimum on mobile (or the layout `maximum-scale` trap is banned — never disable zoom for accessibility).
- **Safe-area insets:** pad fixed/sticky headers, footers, bottom nav, and floating buttons with `env(safe-area-inset-bottom/top/left/right)` and `viewport-fit=cover` in the meta.
- **Virtual keyboard:** don't lock the page height; scroll the focused field into view (`scroll-margin-top` / `scroll-padding-top` for sticky header height on `scrollIntoView` and anchor links).
- Sticky headers: add `scroll-padding-top` to the scroll container so anchored/focused elements aren't hidden underneath (`accessibility/` focus visibility).
- Hover-only affordances don't exist on touch: every action is reachable by tap; no reliance on `:hover` for showing essential controls.
- Touch targets ≥ 44×44px; swipe gestures have button alternatives.
- Test on the smallest supported width (320px) and in landscape; no horizontal scroll.

**Tests:** Playwright mobile viewport smoke: no horizontal overflow, inputs aren't zoomed (font-size ≥16px), drawer opens/closes, anchored target not covered by sticky header.

## 5. Auth, session, and CSRF edge cases

**Problem:** session expires mid-form and wipes user input; redirect params allow open redirects; cookies misconfigured.

**Rules:**
- **Expired session mid-form:** detect 401/expired session, preserve the user's input (draft in memory/sessionStorage keyed by form), prompt re-auth in place (modal or redirect with return URL) and restore the form after login — never silently drop their work or bounce them to Home.
- Session expiry is handled globally (HTTP interceptor/fetch wrapper): one place to catch 401, refresh if refresh token available, else re-auth flow.
- **Open redirect:** any `?next=`/`?redirect=`/`returnTo` parameter is validated against an allow-list of internal paths (must start with `/` and not `//`, no scheme, resolved within the app origin); reject or ignore external URLs. Test `https://evil.com`, `//evil.com`, `/\evil.com`, `javascript:`.
- Cookies: session cookies `HttpOnly; Secure; SameSite=Lax` (`__Host-` prefix where possible); CSRF protection on cookie-auth writes (`security/csrf.md`); logout clears cookie + server session and rotates; login rotates session id.
- Auth state in UI derived from a single source of truth (context/query) that refreshes on 401/logout in another tab (`storage` event or revalidation); no stale "logged in" chrome after logout.
- Protected routes: guard both client (redirect with return path) and server (API 401); never rely on hidden nav links.

**Tests:** 401 during form submit preserves draft and restores after re-auth; open-redirect vectors rejected; cookie flags asserted in integration test; logout invalidates session server-side.

## 6. Browser history, deep links, and state persistence

**Problem:** filters/tabs/modals only exist in memory, so Back exits the app, refresh resets everything, and shared links land on the wrong view.

**Rules:**
- Keep navigational state in the **URL** where it changes what the user sees: filters, search query, page/cursor, active tab, sort, selected item, and modals/drawers opened by route (or a query param for ephemeral overlays).
- Use router navigation (`replace` for typing/search, `push` for meaningful transitions) — don't `history.pushState` manually alongside the router.
- Back/Forward restores the previous view (filters, tab, page); **reload** restores the same view; shared URLs reproduce it.
- Scrolling: long lists restore position on back (or reset deliberately) — document which.
- Forms: warn before navigating away with unsaved changes ("dirty form" guard), and don't persist sensitive draft data in `localStorage`; sessionStorage for short-lived drafts if needed.
- Deep links into authenticated areas redirect to login with `returnTo`, validated against open-redirect rules above.
- 404: unknown client route shows the app's not-found view (noindex, proper status where host supports).
- Modal/overlay state: closing via Back should work; Escape/close button update history consistently.

**Tests:** filter → reload keeps filters; open modal → Back closes; deep link opens right view; unknown route → 404 view; dirty form guard prompts.

## 7. Email deliverability and transactional edge cases

**Problem:** email lands in spam; bounce/complaint webhooks ignored; one-time tokens in links get consumed by mail scanners.

**Rules:**
- Authenticate the sending domain: **SPF, DKIM, DMARC** (start `p=none`, move to `quarantine`/`reject`), aligned From domain, custom tracking/return path if used. Verify with a DNS check after adding the domain.
- Transactional vs marketing separated (different subdomain/streams where relevant — `email/README.md`), suppression and unsubscribe for marketing only.
- Handle provider webhooks: **bounces** (hard → suppress immediately), **complaints** (suppress), delivery failures, unsubscribe — process idempotently (`payments/README.md` webhook rules). Alert on bounce/complaint rate spikes.
- **Never let link scanners consume one-time tokens:** password reset, magic login, email verification, invite links that mail security scanners pre-fetch. Make GET on the link a safe interstitial ("Click to continue") that does not consume the token; consume the token only on the subsequent POST/click by the human, and allow idempotent re-use within the expiry window (first *use* not first *fetch* invalidates). Tokens are single-use-per-session, short-lived, hashed at rest, invalidated on password change.
- Don't put sensitive tokens in URLs that get logged (`Referrer-Policy: strict-origin-when-cross-origin` and avoid third-party assets on those pages so the URL isn't leaked in referrers/logs).
- Check the footer requirements for promotional mail (`email/README.md`).
- Deliverability tests: send to seed addresses (or provider test mode); verify links land on the right route; verify reset flow end-to-end in E2E with a fake mail inbox.

## 8. Cache invalidation and stale assets after deploy

**Problem:** after deploy users get old HTML referencing deleted hashed chunks → white screen; or stale JS keeps running with new API; CDNs serve old assets.

**Rules:**
- **Content-hashed filenames** for JS/CSS/images (Vite default), long-lived immutable cache (`Cache-Control: public, max-age=31536000, immutable`) for `/assets/*`.
- **`index.html` and manifests (`manifest.json`, service worker, JSON config) are never long-cached:** `Cache-Control: no-cache` (or very short) so new asset hashes are picked up. Verify on the host (GitHub Pages caches ~10 min by default; document expected propagation and verify live).
- **Chunk-load errors after deploy:** catch `vite:preloadError` / dynamic import failures and chunks missing (404) → prompt a soft reload once ("New version available — reload"), with a loop guard so it doesn't reload forever; don't let stale HTML + missing chunk show a blank page.
- Service workers: version caches and activate new SW immediately (`skipWaiting` + `clients.claim` thoughtfully); purge old caches on activate; never cache `index.html` cross-version.
- API + client compatibility during rolling deploys: new client with old API or reverse must not break — additive changes only, tolerate missing/unknown fields (`api/versioning.md`).
- Post-deploy verification: confirm the new index references the new hashes on the live URL (poll past CDN cache); old asset URLs can 404 once clients have updated.
- No-cache for authenticated/personalized responses (`api/README.md`).

**Tests/checks:** production build asset hashes + `index.html` no-cache header check; E2E scenario: navigate with app loaded, deploy (or simulate missing chunk), trigger route change → shows reload prompt not white screen.

## Checklist (across all eight)

- [ ] Submit buttons disabled in flight + server idempotency on creates/checkouts; stale fetches aborted/ignored.
- [ ] Timestamps UTC; date-only values not shifted by timezones; TZ tests run in multiple zones.
- [ ] Empty/loading/error/partial/overflow states implemented and tested; long strings handled.
- [ ] 100dvh used; inputs ≥16px on mobile; safe-area insets; sticky header scroll-padding; no hover-only actions.
- [ ] 401 mid-form preserves input and restores after re-auth; `?next=` validated; cookie flags verified.
- [ ] Filters/tabs/pages/modals live in the URL; Back/refresh/deep link behave; dirty-form guard.
- [ ] SPF/DKIM/DMARC verified; bounce/complaint webhooks handled; one-time tokens not consumed by link scanners.
- [ ] Hashed assets immutable-cached; index.html no-cache; chunk-load error triggers soft reload; post-deploy live verification.
