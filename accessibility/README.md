# Accessibility (WCAG 2.2 AA)

Target level: **WCAG 2.2 AA** for every public web surface. Accessibility is treated as an engineering requirement on par with typing or tests.

## Structure and semantics

- Use real HTML elements first: `<button>` for actions, `<a href>` for navigation, `<main>`, `<header>`, `<nav>`, `<footer>`, `<section>` with a heading. Add ARIA only when no native element works.
- One `<h1>` per page. Heading levels descend in order; never pick a heading level for its size — style it with CSS.
- Every form control has a programmatically associated label (`<label for>` or `aria-label` when visually hidden). Placeholders are not labels.
- Landmarks and regions have accessible names when there is more than one of the same kind (`aria-label="Social links"`).
- Tables are for tabular data, with `<th scope>`; don't use tables for layout.
- Icon-only controls carry an accessible name (`aria-label` or a visually hidden span). Decorative icons get `aria-hidden="true"`.
- `aria-labelledby` / `aria-label` values must reference existing IDs and match the visible label.

## Keyboard and focus

- Every interactive element is reachable and operable with the keyboard alone, in a logical order.
- Visible focus indicator on everything focusable — never `outline: none` without an equally visible replacement.
- Custom widgets (menus, tabs, comboboxes, dialogs, carousels) follow the WAI-ARIA Authoring Practices keyboard pattern: Escape closes, arrow keys move within composites, Enter/Space activates.
- Route changes move focus to the new main region (or the heading). Provide a skip-to-content link as the first focusable element.
- Focus is trapped in modal dialogs while open and restored to the trigger on close.
- No keyboard traps. Nothing important depends on hover-only or drag-only interaction (dragging has a pointer alternative).

## Motion, timing, and media

- Respect `prefers-reduced-motion: reduce`: disable or shorten non-essential animation, parallax, autoplay, and transitions.
- No content flashes more than three times per second. Avoid aggressive scroll-jacking.
- Nothing important times out without a warning and a way to extend; session timeouts warn before they expire.
- Video with speech has captions; audio has a transcript. Autoplaying media can be paused/stopped and is muted by default.

## Colour and contrast

- Body text contrast ≥ 4.5:1; large text (≥ 24px, or ≥ 18.66px bold) ≥ 3:1. UI component boundaries, focus rings, and meaningful icons ≥ 3:1 against adjacent colours.
- Colour is never the only carrier of meaning (pair with text, icon, or pattern).
- Check both light and dark themes — themed sites must pass in both.
- Text over images or gradients needs a scrim/solid backing or verified contrast on the worst-case region.

## Content and copy

- `lang` is set on `<html>` and updated when the language changes.
- Link text describes the destination — avoid bare "click here" / "read more" when there are several. External links opened in new tabs announce that (`(opens in a new tab)` in title/visually hidden text) and carry `rel="noopener noreferrer"`.
- Error messages identify the field, describe the problem, and say how to fix it; they are linked with `aria-describedby` and announced (`aria-live` / `role="alert"`).
- Page `<title>` changes per route: `Page Name - Site Name`.

## Forms and validation

- Don't rely on placeholder text to communicate required format; show hints next to the field.
- Required fields are marked in text, not only with a red asterisk.
- Validation errors appear next to the field and in a summary on submit; focus moves to the summary or first invalid field.
- Don't use CAPTCHA or puzzle walls when an accessible alternative exists; provide audio/hidden alternatives where CAPTCHA is unavoidable.

## Testing and verification

- Automated: axe-core or equivalent in component tests or CI; zero new serious/critical violations.
- Manual minimum per feature: full keyboard pass, screen-reader spot check (NVDA/VoiceOver), 200% zoom, reduced-motion mode, one dark and one light theme.
- Add component tests for keyboard behaviour and accessible names, not just snapshot markup.
- Don't mark accessibility work complete based only on the automated tool — it catches roughly a third of issues.

## Anti-patterns to reject in review

- `<div onClick>` used as a button.
- Positive `tabIndex` values.
- `outline: none` with no replacement focus style.
- `aria-label` duplicating visible text differently (label-in-name mismatch).
- Icon-only buttons with no name; unlabeled inputs; `<img>` without `alt`.
- Motion or animation with no reduced-motion branch.
- Modal built without focus management.
