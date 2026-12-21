# Front-Page Signature Effects (Consider These, Don't Default to Them)

Things the AI should consider when a front page/landing hero needs a signature moment — the one thing worth looking at (UI-14). These are **scroll- and interaction-driven visual effects**: an exploded-video assembly, a drag before/after hero, a liquid distortion transition. They are options for marketing/portfolio front pages, not defaults for every page, and never a substitute for a clear headline, a real product screenshot, and one primary action.

**Enforcement:** `review` / `test` (reduced-motion + keyboard paths) / `manual` (perf on a mid-range phone).

## First: should this page have an effect at all?

- **Only if the story needs motion** — showing how a takeoff becomes a priced proposal, a map assembling from tiles, a photo/design changing state. If the effect is decoration around a weak hero, fix the content/hierarchy first (`design/README.md`, UI-14).
- **One signature moment per page.** A hero with an exploded video *and* a typewriter heading *and* floating cards is noise. Choose one effect; everything around it stays quiet (no stat banners, no pill eyebrow, no gradients, no 01/02/03 numbering — all UI hard bans still apply).
- **Never on app pages.** Dashboards, tables, forms, settings: no scroll-jacking, no scroll-scrubbed video. This doc is for public front pages and portfolio/case-study heroes.
- **The static first frame must be a good hero by itself** (Screenshot 1 at 0% scroll shows the product/idea). If the effect fails to load or JS is disabled, the page still reads and converts.
- **Mobile is the default view.** Test on a mid-range phone and 4G; if the effect can't hold 60 fps or blows the data budget, ship the static/animated-fallback version on mobile and the effect only on capable devices (or simplify it).
- **Never fake the product** with the effect: the "component" labels, before/after states, or melted visuals must correspond to real UI/real photos — no invented metrics, testimonials, or logos overlaid (`legal/README.md`).

## Candidate effects

### 1. Exploded-video scroll assembly ("exploded video")

**What it is:** a pinned hero region where video frames (or a frame-sequence canvas) show the product breaking apart into labelled pieces as you scroll — "import", "price", "proposal" — and scrolling further brings the pieces back together into the finished product. The labels attach to the pieces; the motion *is* the explanation.

**When it works:** the product has 3–5 genuinely distinct parts/steps; you have or can record a clean render/screen capture of the real UI; the story is "how it fits together".

**How to build (preferred → acceptable):**
- **Video scrubbed by scroll:** `video.currentTime = progress * duration` driven by `IntersectionObserver`/scroll progress, with `preload="auto"` and a small all-keyframes MP4/WebM (or frame sequence decoded to `<canvas>` for frame-accurate control; `requestVideoFrameCallback` where supported). Keep the pinned section height = scroll distance; release the pin after the reassembly frame.
- **Labels:** HTML/SVG overlays positioned in percentages relative to the media box, not baked into the video (so they stay crisp, are selectable, translatable in the locale file, and can fade in at specific progress ranges). Keep labels short (2–3 words), sentence case, one line each.
- **Performance:** encode short (3–6 s), ≤ 720p, muted, no audio track, all-keyframe or frame-sequence; poster image = first frame; don't autoplay a long video; pause/decoding off-screen; cap DPR for canvas (≤ 2); one effect per page; measure with `PerformanceObserver`/frame time; degrade to `<img>` sequence or a static poster when `navigator.connection.saveData` or reduced motion.
- **No scroll-jacking:** use normal document scroll (CSS `position: sticky` pinning or scroll-driven animation), never `wheel` listeners that `preventDefault()` the page. Keyboard/PgDn/space/touch scroll must advance and reverse the effect naturally; scrolling past the pin must never trap the user.
- **Reduced motion / fallback:** `prefers-reduced-motion: reduce` → show the assembled final frame + the labelled parts as a simple static list/cards; no scrub, no pin. Same for JS failure. Provide a visible "pause/skip effect" affordance if the segment runs longer than ~2 viewports.

### 2. Before/after hero (drag divider)

**What it is:** a hero comparing two states of the same thing — raw takeoff vs priced proposal, before/after photo, messy spreadsheet vs finished estimate — with a draggable vertical divider (clip-path or a wide-<img> pair) that reveals the "after" image as you drag. Grab handle on the divider line; works with pointer, touch, and keyboard.

**When it works:** a genuine, honest before/after exists and the difference is the selling point. It's the most direct, cheapest signature effect and it doubles as explanation.

**How to build:**
- Two same-dimension images (or one image + one canvas/HTML overlay) in a positioned container; reveal via `clip-path: inset(0 0 0 X%)` or `width` on the top layer; the handle is a real `<div role="slider">` with `aria-valuemin=0 aria-valuemax=100 aria-valuenow`, `aria-label="Reveal after"`, tabindex=0, arrow keys ±5 (Shift ±10), Home/End; `touch-action: none` on the handle only so page scroll still works elsewhere; pointer capture for drag.
- Label the two states ("Raw takeoff" / "Priced proposal") in a corner, not above the headline; respect the no-pill/no-stats rules. Don't auto-animate the divider back and forth forever — a one-time subtle hint (≥ 3 s after in-view) or a visible "Drag" affordance on the handle is enough; must respect reduced motion.
- Images: self-hosted, licensed or generated (`legal/ip-and-copyright-safety.md`); explicit `width`/`height` or aspect-ratio to avoid CLS; `loading="eager"` + `fetchpriority="high"` only for the hero pair; `<picture>`/AVIF/WebP with a poster fallback; alt text describes each state.
- On narrow screens the divider must still work with touch (handle hit area ≥ 44 px) and not fight vertical scroll.

### 3. Liquid distortion section transition (scroll-driven ripple/melt)

**What it is:** as you scroll, the hero/photo ripples and melts (like heat haze/water) into the next section — a shader-driven distortion (WebGL/Three.js with a displacement map or noise field driven by scroll progress) rather than a plain cross-fade.

**When it works:** visual/brand-led front pages (portfolio, creative product, a photo-led hero) where the effect reinforces the brand's feel. Use sparingly: it's the most technically expensive and the easiest to make feel gimmicky.

**How to build:**
- **WebGL path:** a full-bleed `<canvas>` with a single textured plane and a fragment shader; scroll progress → uniform (`uProgress` 0..1) driven by `requestAnimationFrame` + IntersectionObserver (only run rAF while in view; stop on `document.hidden`); scroll drives the shader, never wheel-hijack.
- **Fallbacks are mandatory:** `prefers-reduced-motion` or no WebGL → static hero image with a normal fade; save-data / low-end device → static or a pre-rendered short MP4 of the effect (baked, lazily loaded) instead of live WebGL; always draw the final frame as a poster so there's no flash of empty canvas.
- **Performance budget:** one WebGL canvas per page, no post-processing chains, texture ≤ 2× viewport (cap DPR 1.5–2), shader simple (no per-pixel noise loops over high-res), pause off-screen, don't block first paint (defer until hero image is loaded / idle), dispose on unmount, no memory leaks across route changes. The effect must not push LCP past ~2.5 s on mobile — measure; if it does, drop it on mobile.
- **Accessibility:** canvas is decorative (`aria-hidden="true"`), the real hero content stays in DOM/HTML above/below it, no content only inside the shader, no flashing (respect three-flash rule), reduced-motion shows a static image, and the transition never makes text unreadable mid-scroll (text sits on solid surface or fades before the distortion starts).
- **CSS-only approximations** (e.g. `filter: url(#turbulence)`/SVG displacement, animated `feDisplacementMap`) are acceptable when they stay cheap and degrade cleanly, but test Safari/Firefox — shader filters are unevenly accelerated; check frame time on device, not just desktop Chrome.

## Shared engineering rules for any scroll effect

- **Use scroll-driven CSS/native scroll (`position: sticky`, `scroll-timeline` where supported) before JS wheel handlers.** Never `preventDefault()` on wheel/touchmove to "drive" an effect; no scroll speed hijacking, no scroll snap trapping users inside a pinned section, no layout shift while pinning.
- **Entrance and exit are clean:** the effect starts when its section enters (IntersectionObserver threshold), stops rAF when out of view, reverses naturally scrolling up, and never leaves the page scrollable past a frozen state.
- **Respect `prefers-reduced-motion` — with a real fallback**, not just disabling a class of animation: static final frame/hero, content reachable, labels visible. Test it in DevTools emulation and with OS setting.
- **Have a kill switch** (`?noFX=1` or a feature flag/env) to disable heavy effects without a deploy, and fail closed to the static hero if WebGL/video decode fails (try/catch + `onerror` → poster image).
- **Data budget:** hero total transfer (video/images/shader) target ≤ ~1.5–2 MB on mobile; lazy-load everything except the first frame; `saveData`/2G → static path. No 4K hero videos, no uncompressed PNGs, no base64 blobs.
- **No third-party hero video from a CDN you don't control / unlicensed stock footage** — record or generate it (`legal/ip-and-copyright-safety.md`); record provenance in `assets/CREDITS.md`.
- **Copy is still the hero:** headline, subhead, one primary CTA, and real product truth (no fake stats/testimonials — UI-15, UI-12). The effect supports the message; if the message is weak, the effect is lipstick.
- **Motion principles:** one continuous story (break apart → explain → reassemble), real-state-to-real-state comparisons, no random float loops, no cursor-follower gimmicks, no parallax on everything. Motion uses the token durations/eases where it's UI; timeline-driven where it's scroll narrative (`design/tokens.md`).

## Testing (required)

- **Reduced motion:** with `prefers-reduced-motion: reduce`, the static fallback renders, no scroll pin/scrub runs, all labels/content visible, no rAF loop (assert canvas/video not playing).
- **Keyboard/touch:** divider reachable by Tab, arrow keys move it ±5%, Home/End jump, `aria-valuenow` updates; touch drag works with `touch-action` not blocking page scroll elsewhere; the effect section is scrollable with keyboard PageDown/space and never traps focus or scroll.
- **No scroll hijack:** synthetic wheel/touch scroll passes through; scrolling up reverses; leaving the pinned range restores normal document flow; no `wheel` handler with `preventDefault` on window (grep).
- **Failure fallbacks:** WebGL unavailable / video `error` / JS disabled → poster/static hero shows the message and CTA; effect cleanup on route change (no lingering rAF/WebGL context).
- **Performance:** Lighthouse on mobile preset + filmstrip; LCP < 2.5 s, CLS ≈ 0, no long tasks from the effect on load; rAF stops when off-screen/hidden; memory stable after navigating away/back; video size within budget; test on a throttled CPU/4G profile, not just desktop.
- **Content honesty:** labels/screenshots are real product states; before/after images are genuine and licensed; no fake numbers/logos in the overlay.
- **Mobile layout:** effect doesn't overlap/crop the CTA or headline at 320 px; labels don't collide with the header; safe-area insets respected.

## Anti-patterns

- Scroll-jacking (preventDefault wheel, scroll speed hijacking, snap-trap) — the #1 way these effects make people bounce.
- Hero video that autoplays with sound, is > 10 MB, blocks LCP, or shows a blank canvas before load.
- Labels baked into the video (untranslatable, blurry), or labels/marketing stats that are invented.
- Divider that only works with mouse; no keyboard/aria; auto-drifting forever; images that shift layout.
- WebGL shader running page-wide at full DPR, rAF never stopped, context leak on route change, effect with no reduced-motion fallback and no static frame.
- Using three effects on one page, or an effect on a dashboard/app screen.
- Stock/viral footage or unlicensed music in the hero — copyright troll bait (`legal/ip-and-copyright-safety.md`).
- Thinking the effect fixes a weak value prop or a missing CTA.
- Adding the effect behind a heavy animation library and forgetting to test Safari/iOS (the mobile default) and low-end Android.

## Checklist

- [ ] Page has one focal story/CTA first; effect supports it; only one signature effect on the page; app pages untouched.
- [ ] Effect choice matches the story: exploded-video assembly (parts → product), before/after divider (honest comparison), liquid distortion (brand/photo-led), or none.
- [ ] Static first-frame hero is complete and converts with JS off / effect failed; poster image set; kill switch exists.
- [ ] Reduced-motion path renders static final state with all content/labels visible and no rAF/video scrub; verified with OS/DevTools emulation.
- [ ] Divider: `role="slider"` + aria-valuenow/min/max/label, keyboard arrows/Home/End, ≥44 px handle, pointer capture, `touch-action` scoped to handle; no infinite auto-demo.
- [ ] Exploded video: short muted no-audio encode/frame sequence, HTML label overlays (locale file), sticky pin = scroll distance (no wheel hijack), reverses cleanly, pauses off-screen.
- [ ] Liquid distortion: single canvas, scroll-driven uniform via rAF only in view, race-to-observe on route change, disposal on unmount, mobile static/pre-rendered path, LCP budget met on mobile preset.
- [ ] Performance: mobile filmstrip LCP < 2.5 s, CLS ≈ 0, no long tasks from effect, hero transfer ≤ ~2 MB, DPR capped, `saveData`/low-end fallback; rAF paused off-screen/hidden.
- [ ] Content honesty: real product states/labels; before/after images genuine and licensed/credited; no fake stats/testimonials/logos; copy from the locale file.
- [ ] Tests: reduced-motion static, keyboard/aria slider, no-scroll-jack, WebGL/video failure fallback, cleanup on route change, 320 px layout + touch.
