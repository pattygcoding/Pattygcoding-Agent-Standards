# Landing Pages: Demo Video First, Then Optional Design Ideas

## The default: a real demo video at or near the top

**Before any fancy effect, the most important thing on a landing page is showing the product working.** In most cases the hero should lead with the **demo video at or near the top** — directly under (or beside) the headline and one primary CTA, above the fold, not buried under features/pricing/FAQ. A visitor should see the product in motion within the first screen: 10–25 seconds, silent, looping, showing the actual product doing the thing (import → price → proposal, map → tiles → estimate), in the user's language, with a play/pause control and a still poster frame.

- **Placement:** headline → one-line value prop → primary CTA → **demo video** (full-width or split hero, within the first viewport or immediately after it). Never "scroll to see", never behind a carousel, never a video only in the footer; if there's a hero image AND a demo video, the video wins the top slot.
- **Format:** short muted loop (MP4/WebM, H.264 + VP9/AV1 fallback), ≤ 720p–1080p, ≤ ~2–4 MB for the hero clip (or range-served if longer), no audio track (or muted by default; if narration matters, captions + a visible unmute), `poster` = a representative frame, `playsinline`, `preload="metadata"`, lazy-load offscreen posters; autoplay only when muted+inline+respects reduced-motion.
- **Pause control:** `prefers-reduced-motion: reduce` → do **not** autoplay; show poster + a play button (user-initiated playback is fine). Always give a visible pause/play toggle for autoplaying video (WCAG 2.2.2), keyboard-focusable; don't trap focus; don't start audio on hover.
- **Accessibility:** captions/transcript if there is speech or on-screen text carrying meaning; the poster carries alt/description; controls labelled; no flashing >3/s; the headline/CTA stay legible beside/over the video (solid surface or scrim with contrast); no content only reachable inside the video.
- **Performance:** the poster image is the LCP candidate if it's in the first viewport — `fetchpriority="high"` + explicit dimensions (CLS 0); don't load the video itself before first paint; `preload="none"`/metadata and start on in-view; serve modern formats; total hero budget ≤ ~2–4 MB on mobile (show a shorter 480–720p cut or poster+play on `saveData`/slow connections).
- **Content:** record the real product (screen capture of the actual UI, real data or clearly-labelled sample data) — no stock footage, no fake dashboard mock-ups with invented numbers, no licensed music lifted from a video (`../legal/ip-and-copyright-safety.md`); no fake captions/testimonials. Keep the UI in the video consistent with the current product.
- **What a demo video replaces:** the stat banner, the pill eyebrow, half the feature-card grid. One good 15-second product demo is worth more than any scroll effect — **do this first**, and only add an effect below if the page still needs one.

**Enforcement:** `review` / `test` (reduced-motion, captions, poster, pause control) / `manual` (LCP on mobile).

## Optional design ideas (pick at most one, only if they serve the story)

The rest of this doc is a **menu of design ideas**, not requirements: scroll/interaction effects for when a front page wants one signature moment beyond the demo video (UI-14 — one thing worth looking at). They are options for marketing/portfolio front pages — not defaults, not on app pages, and never a substitute for the demo video, a clear headline, and one primary action. If a demo video at the top already tells the story, stop there.

## First: should a page have one of these effects at all?

- **Only if the story needs motion** — showing how a takeoff becomes a priced proposal, a map assembling from tiles, a photo/design changing state. If the effect is decoration around a weak hero, fix the content/hierarchy first (`design/README.md`, UI-14).
- **One signature moment per page.** A hero with an exploded video *and* a typewriter heading *and* floating cards is noise. Choose one effect; everything around it stays quiet (no stat banners, no pill eyebrow, no gradients, no 01/02/03 numbering — all UI hard bans still apply).
- **Ideas at a glance:** [exploded-video scroll assembly](#1-exploded-video-scroll-assembly-%22exploded-video%22) · [drag before/after hero](#2-beforeafter-hero-drag-divider) · [liquid distortion transition](#3-liquid-distortion-section-transition-scroll-driven-ripplemelt) · [venom button](#4-venom-button-tendrils-grow-page-reacts-to-pointer) · [spiral gallery](#5-spiral-gallery-projects-orbit-around-the-headline) · [image accordion](#6-image-accordion-hover-one-photo-it-stretches-others-compress) · [3D parallax hero](#7-3d-parallax-hero-turn-a-flat-photo-into-depth-that-moves-with-the-mouse) · [dither explosion](#8-dither-explosion-dithered-image-bursts-into-streaks-on-scroll).
- **Never on app pages.** Dashboards, tables, forms, settings: no scroll-jacking, no scroll-scrubbed video. This doc is for public front pages and portfolio/case-study heroes.
- **The static first frame must be a good hero by itself** (Screenshot 1 at 0% scroll shows the product/idea). If the effect fails to load or JS is disabled, the page still reads and converts.
- **Mobile is the default view.** Test on a mid-range phone and 4G; if the effect can't hold 60 fps or blows the data budget, ship the static/animated-fallback version on mobile and the effect only on capable devices (or simplify it).
- **Never fake the product** with the effect: the "component" labels, before/after states, or melted visuals must correspond to real UI/real photos — no invented metrics, testimonials, or logos overlaid (`legal/README.md`).

## The design ideas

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

### 4. Venom button (tendrils grow, page reacts to pointer)

**What it is:** the primary CTA sprouts organic tendrils/ribbons as you hover or move near it — SVG/canvas goo-like strands growing from the button — and moving the pointer makes nearby elements react slightly (labels lean, background grain shifts, a subtle ripple in adjacent cards). It's a "living" interaction moment around the one action you want people to take.

**When it works:** playful/creative brands and portfolio CTAs where the button *is* the experiment; not for a billing/settings/destructive action and not for the only CTA on a serious B2B hero.

**How to build:**
- Tendrils as an **SVG path layer** (2–6 paths with animated control points or a small canvas + metaball/gooey SVG filter `feGaussianBlur + feColorMatrix`), drawn in a fixed overlay box around the button; progress driven by pointer distance/proximity in rAF (throttle to ~60 fps, pointermove passive), damped spring so it grows and retracts smoothly.
- Page reaction: restrained — transform/parallax on 1–3 nearby layers (max ~4–8 px), no text reflow, no moving the button target itself, no layout shift; CSS custom properties (`--mx`, `--my`) updated in one rAF and consumed by `transform` on decorative layers only, never on content the user reads or clicks.
- **Touch/keyboard:** pointer-only effect; on touch there is no hover — button is still a plain, obvious CTA with its normal hover/focus states; keyboard focus gets the standard `:focus-visible` ring, the tendril layer never blocks clicks (pointer-events: none) and is `aria-hidden`.
- **Reduced motion / fallback:** `prefers-reduced-motion` → static button, no tendril animation, no pointer parallax; the effect never changes layout or delays the click (hit target stable, click registered on the button, tendril canvas doesn't intercept).
- Performance: transform/opacity only, SVG/canvas small and masked, pause rAF when pointer leaves/document hidden, no per-frame layout reads; cap particle/path count; cheap enough for the hero on a phone.

### 5. Spiral gallery (projects orbit around the headline)

**What it is:** the headline sits in the center of the hero and project thumbnails orbit around it — a spiral/ring that slowly rotates, with scroll or pointer motion pulling items outward/inward and tilting the ring in 3D perspective. Clicking/focusing a project brings it forward.

**When it works:** portfolios and studio/gallery front pages with 5–10 strong thumbnails and a short headline; it's a navigational hero, not decoration.

**How to build:**
- Items are **real links** (`<a href>`), positioned via CSS transforms (`translate3d` + rotate on a ring, or a 2D spiral layout calculated in JS from index/angle/radius); the container uses `perspective` and a rotating inner plane; scroll progress tilts/eases the ring, pointer adds a small parallax (≤ ~6°). All transforms only (no `top/left` animation), `will-change` on the ring only.
- **Accessibility:** DOM order = logical order; every item keyboard-focusable with visible focus ring; focusing an item pauses rotation and brings it to the front (scale/z-index); don't rely on 3D position for reading order; a plain list/grid fallback (`<ul>` rendered under the ring or swapped in via CSS for reduced-motion/no-JS) gives the same links; each item has accessible name + alt text/thumbnail description.
- **Motion:** slow, continuous rotation is acceptable only if it can be paused (hover/focus pauses it) and stops under `prefers-reduced-motion` (static arc/grid arrangement, no auto-rotate); no spinning fast enough to be distracting; don't auto-rotate the links under the user's cursor — pause on hover/focus within the ring.
- **Mobile:** ring collapses to a horizontal scroll/swipe carousel or static grid at narrow widths (orbit layouts crowd/overlap at 320 px); no tiny overlapping targets (≥44 px), no content cropped by overflow; test text overlap with the headline at each breakpoint.
- Fallback: no JS/WebGL → the same project links in a simple grid; images licensed/generated with credits (`legal/ip-and-copyright-safety.md`); limit total thumbnail bytes (lazy-load offscreen ring items, AVIF/WebP, small variants).

### 6. Image accordion (hover one photo, it stretches; others compress)

**What it is:** a full-width row of 4–6 tall photo panels; hovering/focusing one expands it (flex-grow/width transition) while the others compress into narrow strips, each with a label (vertical or bottom). Click opens/targets that project.

**When it works:** portfolio/case-study galleries, service or location showcases, team pages — a high-impact way to show several real images at once with minimal chrome. It's simpler and more robust than the orbit gallery.

**How to build:**
- Flexbox row (`display: flex`) with each panel `flex: 1` and the active one `flex: 4` (transition on `flex-grow`/`flex-basis` or width with a CSS transition), or CSS Grid with `grid-template-columns` animated; image `object-fit: cover` inside each panel; label sits on a gradient scrim **or** a solid surface block — never rely on text over an arbitrary photo for contrast (4.5:1 required; test with the real images).
- **Not hover-only:** hover expands on desktop; **focus** (`:focus-within`/`:focus-visible` on the link) and **click/tap** expand on touch and keyboard — a tap toggles/opens; make each panel a real link/button with the full image as the click target; arrow keys optionally move between panels in a `role="list"`/roving tabindex pattern; no information exists only in the expanded state.
- **Reduced motion:** expand happens instantly (no sliding transition) or the row renders as a normal equal grid; no auto-cycling regardless.
- **Performance/layout:** fixed section height with `aspect-ratio`/height so expanding doesn't shift the page (CLS); images sized variants with `sizes`/`srcset`, lazy-load offscreen; don't animate `width` on large images without testing paint cost (prefer `flex-grow` + transform-free, or a transform-scale crop inside a fixed-width panel); at mobile widths collapse to a vertical stack or 2-column grid with no hover dependency; images real, licensed/self-hosted, credited, no stock watermarks (`legal/ip-and-copyright-safety.md`).

### 7. 3D parallax hero (turn a flat photo into depth that moves with the mouse)

**What it is:** a flat photo/illustration is given depth — either by layering (foreground/midground/background cutouts) or a depth map + displacement/WebGL — so moving the pointer (or device orientation/scroll) shifts the layers for a 3D parallax effect, like looking into a diorama.

**When it works:** a strong single hero image (product shot, scene, illustration) that benefits from depth; portfolio/landing heroes. It should feel like looking into the scene, not a gimmick on every card.

**How to build:**
- **Layered approach (preferred, cheap):** 2–3 image layers (background + subject cutout, optional foreground dust/leaves) absolutely stacked, each translating a few px × depth factor from pointer position (`--mx`, `--my` set in one rAF, `transform: translate3d(...)`, `pointer-events: none` on decorations), container `perspective` + slight rotate; layers scaled ~1.05 so edges never reveal on movement; on mobile use scroll progress or gentle device-orientation (with permission) or a slow auto-drift — **no pointer**.
- **Depth-map/WebGL approach:** a single image + generated depth map displaced in a shader (or three.js plane with depth texture) — same WebGL rules as the liquid distortion above: one canvas, DPR capped, pause off-screen, static frame poster, disposal on unmount, reduced-motion/no-WebGL → plain flat image.
- **Accessibility:** the image is content — keep a real `<img>`/`<picture>` with meaningful alt (the canvas/layers are decorative or expose the same alt via a visually hidden description); no text baked into the moving layers (text stays in DOM on a stable surface so it's readable while the photo shifts; never move body copy with parallax); effect never moves clickable targets or causes motion sickness — keep amplitude small (≤ ~10 px / ≤ 3–4°), respect `prefers-reduced-motion` (static composed image, no drift), no auto-oscillation loops.
- **Performance:** transform-only (composited layers), at most a handful of layers, no layout thrash, pointer handler passive + rAF-coalesced, pause when out of view or tab hidden; preload only the background/subject hero variants (AVIF/WebP, `fetchpriority="high"`), lazy-load foreground accents; total hero ≤ ~2 MB; `prefers-reduced-motion` / `saveData` → static hero.
- **Honesty/licensing:** the depth is applied to a real product photo or a licensed/generated image — not a stolen stock/celebrity/landmark photo; record provenance (`legal/ip-and-copyright-safety.md`).

### 8. Dither explosion (dithered image bursts into streaks on scroll)

**What it is:** the hero image is rendered as an ordered-dither dot pattern (Bayer/blue-noise, 1-bit/duotone aesthetic); as you scroll it dissolves — the dots scatter and stretch into directional streaks/particles before resolving into the next section (or reassembling). Retro print-meets-digital look, very "designed" when done on a real photo/product visual.

**When it works:** bold, art-directed front pages/portfolios where the dithered look is part of the brand; pairs well with one strong image. Not for product screenshots that must stay legible — the effect destroys detail by nature.

**How to build:**
- **Canvas 2D + ordered dithering:** downsample the image (e.g. to a grid of 2–4 px cells, or render at reduced resolution and scale with `image-rendering: pixelated`), apply a Bayer matrix or blue-noise threshold per pixel to a 1-bit/dot pattern in the brand ink colour on the canvas — cheap and controllable; on scroll, give each cell/dot a velocity along a flow field (noise/curl or radial from a point) and draw short streaks as progress increases; interpolate to the next section's colour/white. Prefer precomputing dot positions once; per-frame work is just transform/draw of ≤ a few thousand dots.
- **Shader path:** fragment shader with Bayer/blue-noise dither + displacement along a noise field driven by `uProgress`; same WebGL constraints (single canvas, DPR ≤ 2, pause off-screen, static poster, dispose on unmount).
- **Fallbacks are mandatory:** `prefers-reduced-motion` → static dithered image (the art direction without the burst); no-canvas/JS → the plain source image (`<img>`); always render the initial dithered frame as an image/poster so there's no blank canvas; if the scroll effect fails, the page still continues normally (no pin required — the burst can run in-flow over a normal-height section).
- **Accessibility:** the canvas decorative (`aria-hidden`) with the real image as `<img>`/alt behind/above it or a hidden description; text/CTA sits on a solid surface outside the dot field and never overlaps the streak area mid-burst; no flashing/strobing above 3 flashes/sec; dots contrast enough for the ink-on-paper look (don't make a black-on-black illegible hero); reduced-motion/static keeps legibility.
- **Performance:** limit dots (e.g. ≤ ~4–8k cells at desktop, fewer at mobile; cap DPR 1–2 on the canvas), cap texture size (source photo downsampled before dithering), rAF only in view, throttle to scroll progress (not per-wheel-event), cleanup on route change, hero ≤ ~2 MB, mobile path can be static or a shorter/lower-density burst; measure frame time on a mid-range phone.
- **Content honesty:** dither a real product photo or licensed/generated image; no watermarked stock (legal/ip-and-copyright-safety.md); no text content rendered only as dots.

## Sources of 3D / motion templates and inspiration

- **[MotionSites.ai — Templates](https://motionsites.ai/templates)** — an "AI-ready" library of premium web-design templates and prompts (3D/scroll/motion heroes, portfolios, agency and product pages), made for AI builders like Lovable, Bolt, and GitHub workflows: background galleries, 3D/parallax heros, glowing/particle sections, portfolio and SaaS landers. **Use it as the source of 3D templates/inspiration and prompt starters** when a front page needs a hero concept: pick one template's structure/motion idea, read its prompt, and adapt it to the product's real content.
  - **License/terms check first:** templates and prompts are the vendor's IP — some are free with attribution, many are paid/unlimited plans. Check the template's licence before using its code/assets/prompt; don't copy a paid template's assets or verbatim markup without the plan that allows it; record source + licence + date in `assets/CREDITS.md`/the project notes (`../legal/ip-and-copyright-safety.md`).
  - **Adapt, don't paste blindly:** their demos use stock/demo images and copy (often gradients/glows/pastels/stat banners) — the UI hard bans in [`avoiding-ai-ui-slop.md`](avoiding-ai-ui-slop.md) §0 still apply: no purple-blue gradients, no glassmorphism, no pastel washes, no fake reviews/stats, fonts from our tokens (IBM Plex), Tabler icons, real product visuals with provenance. Use the template's **motion/interaction structure** with our palette, typography, copy, and licensed/generated assets.
  - **Vet the output like any generated code:** the template prompt produces code — read it, remove unused 3D libraries/scroll scripts, keep only the effect actually chosen (one per page), verify reduced-motion/keyboard/LCP/mobile budgets from this doc, and check no hotlinked demo CDN images/fonts (`../configs/ci-policy-check.sh` check #9).
  - Pair it with this doc's effect guardrails (static first frame, no scroll-jacking, reduced-motion static fallback, kill switch, ≤2 MB hero, one focal point).
- **Other good sources:** Codrops (demo/tutorial code, check licence per demo), Three.js/React Three Fiber examples and `drei` helpers (MIT, for structure), Aceternity UI / Magic UI component snippets (MIT — check per component; their demos lean on the slop palette, keep only the interaction), Rive/Lottie for vector motion (licensed assets), shadertoy patterns (port as inspiration, rewrite shader), and `design/README.md`'s reference systems for the non-motion layout.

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

- [ ] Demo video at/near the top (under the headline + CTA, in/immediately below the first viewport): real product screen capture, 10–25 s, muted, looping, `playsinline`, poster frame, ≤ ~2–4 MB hero budget, explicit dimensions (CLS 0), `fetchpriority` on poster, captions/transcript when there's speech/meaningful on-screen text, visible keyboard pause/play.
- [ ] Reduced motion: demo video does not autoplay (poster + play button); always-available pause control for autoplaying media (WCAG 2.2.2); no audio on hover/autoplay; poster alt/description present; no content only inside the video; no flashing >3/s; headline/CTA contrast over/beside video maintained.
- [ ] Video content is the real product (or clearly labelled sample data), no stock footage/fake dashboards/invented numbers/licensed music; provenance recorded; `saveData`/slow-connection fallback to shorter cut or poster+play.
- [ ] Template/source choice recorded (e.g. MotionSites.ai template URL, licence/plan, date) in `assets/CREDITS.md`/project notes; no paid-template assets or verbatim markup used without the matching licence; demo stock images/copy/fonts not shipped; hotlinked demo media stripped; slop palette/patterns from the demo removed.

- [ ] Page has one focal story/CTA first; effect supports it; only one signature effect on the page; app pages untouched.
- [ ] Effect choice matches the story: exploded-video assembly (parts → product), before/after divider (honest comparison), liquid distortion (brand/photo-led), or none.
- [ ] Static first-frame hero is complete and converts with JS off / effect failed; poster image set; kill switch exists.
- [ ] Reduced-motion path renders static final state with all content/labels visible and no rAF/video scrub; verified with OS/DevTools emulation.
- [ ] Divider: `role="slider"` + aria-valuenow/min/max/label, keyboard arrows/Home/End, ≥44 px handle, pointer capture, `touch-action` scoped to handle; no infinite auto-demo.
- [ ] Exploded video: short muted no-audio encode/frame sequence, HTML label overlays (locale file), sticky pin = scroll distance (no wheel hijack), reverses cleanly, pauses off-screen.
- [ ] Liquid distortion: single canvas, scroll-driven uniform via rAF only in view, race-to-observe on route change, disposal on unmount, mobile static/pre-rendered path, LCP budget met on mobile preset.
- [ ] Performance: mobile filmstrip LCP < 2.5 s, CLS ≈ 0, no long tasks from effect, hero transfer ≤ ~2 MB, DPR capped, `saveData`/low-end fallback; rAF paused off-screen/hidden.
- [ ] Content honesty: real product states/labels; before/after images genuine and licensed/credited; no fake stats/testimonials/logos; copy from the locale file.
- [ ] Venom button: tendrils/pointer reaction are decorative (`aria-hidden`, `pointer-events:none`), never move the button/hit target or block clicks; touch has a plain CTA; keyboard focus ring normal; reduced-motion static; rAF paused off-screen.
- [ ] Spiral gallery: project items are real links in DOM order, keyboard focusable, focus pauses rotation and brings the item front; plain list/grid fallback for reduced-motion/no-JS; collapses to stack/carousel at narrow widths with ≥44 px targets.
- [ ] Image accordion: hover **and** focus/click/tap expand; each panel is a real link/button with the full image as target; fixed height/aspect-ratio so no CLS; label contrast 4.5:1 (or solid scrim); collapses to stack/grid on mobile; no hover-only content.
- [ ] 3D parallax: transform-only layered (or depth-map WebGL with its fallbacks); amplitude small (≤ ~10 px / ≤ 3–4°), text/CTA never move, real `<img>`/alt preserved; no pointer on mobile (scroll/static); reduced-motion static; preload only hero variants; pause out of view.
- [ ] Dither explosion: banner/scroll burst keeps the real image as `<img>` + `aria-hidden` canvas; static dithered poster; in-flow (no pin); dot count capped, DPR capped, rAF in-view only, cleanup; no flashing >3/s; text/CTA on solid surface; plain image fallback when canvas/JS fails.
- [ ] Tests: reduced-motion static, keyboard/aria slider, no-scroll-jack, WebGL/video failure fallback, cleanup on route change, 320 px layout + touch.
