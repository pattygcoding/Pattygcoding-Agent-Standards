# UX and Interaction Principles

Ten practical rules for how an interface should respond to a person — the tactile, timing, and cognitive-load side of design that the visual rules in [`avoiding-ai-ui-slop.md`](avoiding-ai-ui-slop.md) do not cover. None of these require a heavy animation library; most are a 120–220 ms transition, a transform, or a layout decision.

**Enforcement:** `review` / `test` (keyboard/focus/timing) / `manual` (feel on a real device).

## The principles

### 1. Pulse to confirm

When a tap or click succeeds, give immediate, local feedback on the control itself — a brief scale pulse (≈ 0.96 → 1, 120–160 ms), a quick background/border change, or a checkmark swap — so the user knows the input landed before the network answers. Pressed state (`:active`, 80–120 ms) is the minimum; if the action is async, the control also shows its pending state (disabled + label like "Saving…") and only then resolves.

- Pulse is confirmation, not decoration: keep amplitude tiny (≤ 4% scale), duration under ~180 ms, never loop it, never delay the action to finish the animation.
- Pair with `aria-live` or a visible state change for non-pointer users — a screen-reader user needs the same confirmation.
- Reduced motion: replace the pulse with an instant colour/border change, never a bounce.

### 2. Expand the same element

When something opens from a control (a card, a menu, a row detail, a search field, a modal), it should visually grow out of **that** control — same position, same border, same colour, same corner radius — not appear from the centre of the screen or a different corner. Spatial continuity tells the user where the thing came from and where it will go back.

- Use a shared layout transition (e.g. FLIP/animate the shared element, `view-transition-name`, or a simple transform-origin at the trigger) rather than a cross-screen fade; duration ~180–260 ms ease-out, reverse a little faster.
- If a dialog must be centred (rare, and only for confirmations — UI-21), anchor the motion to the trigger with a scale/transform-origin so it still reads as coming from the button.
- Keyboard/focus: move focus into the opened element, return it to the trigger on close; no focus trap outside modals.
- Don't expand a different element from where the user clicked "because it fits the grid better" — that is the bug this rule prevents.

### 3. Crossfade icons with blur

Swapping an icon (play ↔ pause, sun ↔ moon, menu ↔ close, copy ↔ copied) should crossfade both icons over ~150–200 ms, ideally with a slight blur (1–2 px) and/or tiny scale at the midpoint so it reads as one morphing control rather than two shapes popping. Stack both icons in the same grid cell, animate opacity/scale/filter, and hide the inactive one from assistive tech (`aria-hidden` + update the button's accessible name).

- Keep the button's hit area (≥ 44 px) and position fixed during the swap — no layout jump.
- `prefers-reduced-motion`: instant swap, no blur/scale; the accessible name still updates.
- Label changes on state toggle are part of the swap: if a text label changes too, crossfade the label the same way instead of snapping.
- Don't rotate 180°/spin as a default icon swap — it reads as a loading spinner.

### 4. Rubber band past the edge

When a scrollable or draggable area reaches its end, let it resist and spring back (rubber-band / overscroll) rather than stopping abruptly or allowing unbounded scroll into blank space. This applies to horizontal carousels, image galleries, sheets/drawers dragged past their snap point, pull-to-refresh, and custom sliders.

- On the web, native overscroll where available (`overscroll-behavior`, momentum scrolling); for custom drags, apply resistance `offset = drag * (1 - drag / (max + resistance))` and spring back on release (~200–300 ms ease-out).
- Never let a drag leave the element invisible/clipped with no spring-back, and never hijack normal page scroll (no `preventDefault` on wheel — landing effects rule).
- Keyboard/touch: the same content must be reachable via buttons, arrow keys, or native scroll — rubber band is padding, not the only navigation.
- Reduced motion: snap back instantly without the spring animation.

### 5. Pause with gradual deceleration

*(Item 5 in the source list is partly cut off in the screenshot — add the exact wording.)*

Standing rule while waiting: when motion has to stop (auto-playing carousel, marquee, countdown, video, animated demo), decelerate to a stop over ~200–300 ms instead of cutting to black/freezing mid-frame; and honour a visible pause control for any motion over 5 seconds (WCAG 2.2.2). Never start motion the user cannot stop.

### 6. Stage the focus

An interface should make one thing the obvious focus at a time: the primary action is the only high-contrast filled button; secondary actions are quieter; tertiary is text/ghost. In a form, show the current step and dim or collapse the rest; in a long page, one section's heading/CTA stands out; in an empty state, one action. This is UI-14 ("one thing worth looking at") applied to interaction.

- Use contrast, size, weight, and position — not extra colours or badges — to stage focus; only one element should look "selected" per region.
- When the user moves through a flow, shift the focus with them: scroll the next step into view, move focus programmatically (with `tabindex="-1"` + focus), announce step changes.
- Don't stage focus with animation that distracts from the action; a quick highlight/dim is enough.

### 7. Fitts's law

Targets should be big and close to where the pointer/finger already is.

- Touch targets **≥ 44 × 44 px** (WCAG 2.5.8 minimum is 24 px, but 44 is the house rule) with ≥ 8 px spacing between adjacent targets; full-row hit areas for list rows, not just the text.
- Primary actions sit where the hand lands: bottom of mobile sheets, right side of a desktop dialog header (or bottom-right for destructive confirm), end of the form — not hidden top-left.
- Full-width controls on mobile for primary actions; the entire card can be a link when it navigates, while nested buttons stop propagation.
- Destructive actions are far from the primary action (Fitts's law on purpose: make "Delete" harder to hit by accident, e.g. shifted with a confirm dialog or typed confirmation).
- Don't put tiny icon-only controls close together (`×` next to `…` next to `+`); space them, or move one to a menu.

### 8. Hick's law

Decision time grows with the number and complexity of choices. Reduce the number of visible options at each step.

- One primary action per view; a long list of equally styled choices gets grouped, defaulted, or progressively disclosed ("Advanced" at the bottom, search/filter first for > ~7 items).
- Navigation: keep top-level items ~5–7, tuck rarely used items into a menu; long settings pages get sections with in-page nav, not a wall of toggles.
- Defaults are the best option for most people, and remain visible and changeable — don't hide choices behind "More" without showing the current value.
- In dialogs, two or three buttons maximum; the close `×` is separate and obvious.

### 9. Doherty threshold

Productivity jumps when a system responds in **under ~400 ms** (aim for **≤ 100 ms** for taps/clicks). Response is more than speed — it is perceived responsiveness.

- Acknowledge every interaction immediately (pressed state, pulse — rule 1); for anything slower than ~400 ms show optimistic UI or a skeleton in the target area (UI-09) rather than a spinner, and keep the control's pending state visible.
- Never block the main thread for > 50 ms during a transition; start the visual change before the data fetch resolves where safe.
- Pre-warm or prefetch what the next step needs (route chunks, next page of a list, lookup data) once the user shows intent; debounce search inputs 150–300 ms (performance.md) so typing stays instant.
- If work can take seconds, show progress with what is happening ("Importing 42 of 180 rows"), not a generic bar; allow the user to keep working where possible.

### 10. Motion with purpose

*(Item 10 in the source list is cut off in the screenshot — add the exact wording.)*

Standing rule: every transition must explain where something came from, where it went, or that an action succeeded. Duration 120–220 ms for small UI, 200–300 ms for larger transitions, ease-out on entrance, ease-in on exit; animate `transform`/`opacity` only (no layout properties); respect `prefers-reduced-motion` by replacing motion with instant state changes; and one signature move per page (landing effects rule). If an animation does not communicate state or place, remove it.

## Checklist

- [ ] Buttons give pressed + success feedback under 100 ms (rule 1), with pending state for async work and an aria-live equivalent.
- [ ] Opened panels/menus/details grow from their trigger and return focus correctly (rule 2, 6).
- [ ] Icon toggles crossfade icons (with blur/scale) and update the accessible name; no spin as a toggle (rule 3).
- [ ] Draggable/scrollable edges resist and spring back; native scroll/keys still reach all content (rule 4).
- [ ] Any motion over 5 s has a pause control and pauses/decelerates gracefully (rule 5, 10); reduced-motion path verified.
- [ ] One high-contrast primary action per view; focus follows the user through flows (rule 6, 8).
- [ ] Touch targets ≥ 44 px with spacing; destructive actions separated; full-row/card hit areas where they navigate (rule 7).
- [ ] Choices per step limited to ~5–7, defaults set, progressive disclosure for advanced options (rule 8).
- [ ] All interactions acknowledged ≤ 400 ms (ideally ≤ 100 ms), skeletons for slower loads, optimistic UI where safe, search debounced (rule 9).
- [ ] Every animation has a purpose and a reduced-motion equivalent; transforms/opacity only (rule 10).
