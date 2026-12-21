# XSS and Output Safety

Cross-Site Scripting is still the most common high-impact web vulnerability: untrusted data reaches the browser as executable script. This covers the types, the contexts that change the escaping rules, React specifics, CSP, sanitisation, and how to test it.

**Enforcement:** `test` / `review` / `ci`.

## The four types (know which one you're fixing)

1. **Stored XSS** — attacker's payload is saved server-side (profile name, comment, imported spreadsheet cell, file metadata, project title) and rendered to other users later. Highest impact; comes from user content rendered without escaping.
2. **Reflected XSS** — payload in the request (query param, path, header) is echoed into the response unescaped (search results, error messages, "not found: <path>").
3. **DOM-based XSS** — client-side code writes attacker-controlled data into a dangerous sink (`innerHTML`, `outerHTML`, `document.write`, `insertAdjacentHTML`, `eval`, `new Function`, `setTimeout("string")`, `location =`, `element.setAttribute("href", …)`, `jQuery.html()`, `dangerouslySetInnerHTML`, `v-html`). No server involvement; comes from reading `location.search`/`hash`/`document.referrer`/postMessage/localStorage and inserting it.
4. **Mutation XSS / sanitizer bypass** — a sanitised HTML fragment re-parses into executable markup (malformed nesting, `<noscript>`, `<style>`, SVG/MathML, comments, template syntax). Sanitisers need to be current and configured for HTML, not a hand-rolled regex.

**Root cause in all four: untrusted data is concatenated into an output context without the escaping that context requires.** The fix is context-appropriate encoding + not having dangerous sinks reachable by untrusted data at all.

## Output contexts and the right escaping

| Context | Correct output | Never |
| --- | --- | --- |
| HTML text content (`<div>{x}</div>`) | HTML-entity encode `< > & " '` (React/Go templates do this) | `dangerouslySetInnerHTML`, `innerHTML`, `v-html` with raw data |
| HTML attribute value (`<a title="{x}">`) | HTML-entity encode and quote the attribute (`"…"`) | unquoted attributes, `on*` handlers built from data |
| URL attribute (`href`, `src`, `action`) | allow-list scheme (`https:`, `http:`, `mailto:`, `tel:` where intended) + encode; reject `javascript:`, `data:` (unless image data URL allow-listed), `vbscript:`, control chars/whitespace tricks (`java\tscript:`) | putting raw data in `href`/`src`; trusting a regex that only checks "starts with http" (check scheme after URL parse) |
| JavaScript context (`<script>var x = …</script>`, inline handlers) | avoid; if unavoidable, JSON-encode with `<` `>` `&` escaped (`\u003c`) — e.g. `JSON.stringify` + replace `<` with `\u003c` (what `window.__PRERENDER_PRICING__` does) | string interpolation into JS, `eval`, `new Function` |
| CSS context (`style="…"` / `<style>`) | allow-list values/tokens; don't let user input into style strings | raw `style` attribute with user values |
| Inline `style` via CSSOM | `el.style.color = value` (property assignment) | `el.setAttribute('style', 'color:'+x)` |
| DOM sink (`innerHTML`) | use `textContent` / `createElement` / framework text binding; if HTML is required, sanitise with a maintained library | `el.innerHTML = untrusted` |
| JSON in script tag | JSON-encode and escape `<`, `>`, `&`, U+2028/U+2029 (`\u003c` etc.) | pretty JSON with raw `</script>` breakouts |
| Markdown / rich text | disable raw HTML (markdown-to-HTML then sanitise; DOMPurify on the output) | `marked` → `innerHTML` with `html: true` and no sanitiser |
| Email templates | HTML-escape fields + template-engine autoescaping; sanitise before rendering | concatenating user data into HTML email bodies |
| Attributes passed to `window.open`/`postMessage` targets | validate origin against allow-list; `postMessage` handler checks `event.origin` and schema | wildcard `*` target origin with sensitive data; trusting `event.data` without validation |

**URL safety helper:** parse with `new URL(value, location.origin)`, allow only expected `protocol` values, reject credentials in URL (`username`/`password`), and prefer relative app paths validated against an internal-path rule (`/^\/(?!\/)/` and no `\` or scheme) for redirects.

## React / Vite specifics

- React escapes text children and attribute values — **use JSX text `{value}`** and props; that's the safe default. Don't "fix" a display issue by switching to `dangerouslySetInnerHTML`.
- `dangerouslySetInnerHTML={{ __html: … }}` — only with sanitised HTML (DOMPurify with explicit `ALLOWED_TAGS/ATTRS`, or output from a trusted renderer of escaped content) and a comment explaining the source+why. Lint rule in `configs/oxlint.snippet.json` flags its use.
- `href={userValue}` is **not** safe automatically: React warns for `javascript:` in newer versions but don't rely on it — validate scheme before passing.
- `target="_blank"` always with `rel="noopener noreferrer"`.
- Object URLs (`URL.createObjectURL`) are same-origin; revoke after use; don't load uploaded HTML/SVG directly into an `<iframe>` or `<img>` without care (SVG can execute script when navigated directly — sanitise/rasterise, `security/file-uploads.md`).
- React 19 hoists `<title>`/`<meta>`/`<link>`; never inject them from untrusted strings.
- Custom markdown/wikilink renderers: escape before formatting, sanitise after; plain URLs auto-linked must be scheme-checked.
- `window.__PRERENDER_*` inlined JSON: escape `<` to `\u003c` (Takeoff's prerender does this).
- `postMessage`: always `event.origin` allow-list and schema validation; don't `eval` messages.
- Third-party embeds (iframes, widgets): `sandbox` attribute with minimal capabilities, `referrerpolicy`, `allow` restrictions; isolate on a separate origin if untrusted.

## Server-side (APIs and stored HTML)

- **Escape on output, validate on input.** Input validation is not an XSS defence — a valid "name" can contain `<script>`.
- Store the raw value (or a normalised form) and escape when rendering into each context; don't store pre-escaped HTML (causes double-escaping and breaks JSON APIs) unless the field is explicitly rich text.
- Return JSON with `Content-Type: application/json` and `X-Content-Type-Options: nosniff`; never `text/html` for API bodies containing user data.
- **JSON hijacking / XSSI:** for JSON served to browsers with cookies, use `nosniff` and non-executable content type; don't return top-level arrays in a way old browsers could execute; prefer `fetch` with `application/json`.
- Error pages: never reflect the requested URL/param unescaped ("<h1>Not found: /<script>…"). Escape or omit.
- Templates (Jinja/Handlebars/Go templates/EJS): autoescape on; `|safe`/`{{{ }}}`/`text/template` vs `html/template` (Go: always `html/template` for HTML, `text/template` only for non-HTML) only on trusted content with a comment.
- Headers from user input: reject CR/LF (`\r\n`) in values used in HTTP headers (header injection) — modern frameworks reject, but validate.
- CSV/Excel export formula injection is a different injection class — see `security/file-uploads.md` and `security/injection.md`.

## Raw HTML rendering: default answer is no

Rendering a string as HTML (`dangerouslySetInnerHTML`, `v-html`, `innerHTML`, `outerHTML`, `insertAdjacentHTML`, `document.write`, `element.html()`, `{{{triple-stache}}}`, `|safe`, `Markup()`, `bypassSecurityTrustHtml`, `ng-bind-html`, `setHTMLUnsafe`, `srcdoc`, `iframe` with HTML, server-side template `| safe`) means **everything in that string can execute** — `<script>`, event handlers (`<img onerror>`), `javascript:` links, `<svg onload>`, `<iframe srcdoc>`, CSS exfiltration, meta refresh. If any part of the string is user, LLM, webhook, imported-file, or third-party content, this is stored XSS unless you sanitise it on the server with an allow-list.

- **Default: don't.** Render content as text (`{value}` in React/JSX, `textContent` in DOM) or as structured data mapped to components. Markdown → parse to an AST with raw HTML **disabled**, then render AST nodes to components/escaped text — don't `marked`/`markdown-it` with HTML passthrough and then strip later.
- **When a product truly requires rich HTML** (support tickets with formatting, CMS body, email preview, pasted docs): the **only** acceptable pipeline is **server-side sanitisation with a strict allow-list** (`sanitize-html`, `DOMPurify` on the server via jsdom, `bleach`/`nh3` in Python) allowing only the needed tags/attributes (`p,a[href],ul,ol,li,strong,em,code,pre,blockquote,table…`), `href` schemes limited to `http/https/mailto`, no `style`, no `id`/`name` (DOM clobbering), no `data-*` events, `target="_blank"` forced `rel="noopener noreferrer"`. Sanitise on **store** and again on render (defence in depth); reject if the sanitiser throws.
- **Never sanitise with regex**, never "escape everything except our 3 allowed tags", never trust a client-side sanitiser (DOMPurify in the browser protects the DOM but the stored data is still malicious for other consumers/emails/APIs), never sanitise first and then run a second transform that reintroduces HTML (Markdown/emoji/autolink after sanitising).
- **LLM output is untrusted HTML.** Models emit `<a href>`/`<img>`/`<script>` when asked for "HTML" and can echo injected markup. Render model output as text/Markdown-AST, or sanitise with the same strict allow-list; never `dangerouslySetInnerHTML(modelOutput)`. In chat UIs, render structured message parts, not raw HTML.
- **Emitted emails / PDFs / exports** are also output contexts: sanitise HTML for email (separate stricter allow-list, no scripts, no external CSS/JS), avoid raw user HTML in PDF templates (`../parsers/README.md`).
- **<iframe srcdoc> / innerHTML templates**: treat as raw HTML sinks; if you must embed third-party HTML, use a sandboxed iframe on a separate origin (`sandbox` without `allow-same-origin`, CSP) instead of injecting into your DOM.
- **CSP as backstop only** (`script-src 'self'` with nonces/hashes, no `unsafe-inline`, `object-src 'none'`, `frame-ancestors 'none'`) — CSP fails open on older/embedded webviews and doesn't stop DOM XSS in your own script; sanitisation + escaping is the control, CSP is the seatbelt.
- **Tests:** every raw-HTML sink gets payload tests — `<img src=x onerror=alert(1)>`, `<svg onload=alert(1)>`, `<script>alert(1)</script>`, `<a href="javascript:alert(1)">`, `<iframe srcdoc="…">`, `<math><mtext><style>…`, `<img src=x onerror="fetch('//evil')">`, CSS `url(javascript:)`, `data:text/html` — assert the rendered DOM has no script/event handler/`javascript:` link and the sanitiser strips `style`/`id`/`name`/unknown tags. Include a stored round-trip test (save → read → render) for sanitised content.

## Content-Security-Policy (defence in depth)

CSP doesn't fix XSS bugs but limits their blast radius: it stops inline `<script>` payloads and blocks unknown script sources.

- Start with a **nonce- or hash-based** CSP for scripts (`script-src 'self' 'nonce-…'` or `'sha256-…'`), which is the only way to block injected inline scripts without `'unsafe-inline'`. Vite's build can hash inline scripts; for SPAs serving static HTML on GitHub Pages, a strict CSP is harder — at minimum avoid `'unsafe-eval'`, restrict `connect-src`/`img-src`/`font-src`/`frame-ancestors` to known origins.
- No `'unsafe-eval'`; avoid `'unsafe-inline'` in `script-src`; if a third-party script requires it, isolate that script on another origin or accept the trade-off with a comment.
- Use `object-src 'none'`, `base-uri 'none'` (or `'self'`), `frame-ancestors 'none'`, `form-action 'self'`.
- Report-only first: deploy `Content-Security-Policy-Report-Only` with a report endpoint to find violations, then enforce.
- Add **Trusted Types** (`require-trusted-types-for 'script'`) where the browser supports it to catch DOM sinks (`innerHTML`) at runtime.
- Consider `require-corp`? only with correct headers; not required here.

## Sanitising rich HTML (when you truly need HTML)

- Use a maintained sanitiser: **DOMPurify** (browser + jsdom on server) or a server-side equivalent (bleach/`nh3` in Python, `sanitize-html` in Node with explicit allow-list). Keep it updated — bypasses get published.
- **Allow-list, not deny-list:** tags (`p, br, strong, em, ul, ol, li, a, code, pre, blockquote, h1–h6` if needed), attributes (`href, title, rel, target` on `a`), and URL schemes (`https, http, mailto`). Strip `style`, `class`, `id`, event handlers, `svg`/`math` unless required and configured.
- Re-run sanitisation on **render**, not only on save (old stored content may predate the current rules); sanitise on both if the pipeline allows.
- `target="_blank"`/`rel` rewriting: force `rel="noopener noreferrer"` on links.
- Don't build HTML from markdown with raw HTML enabled and no sanitiser; don't trust `marked`/`markdown-it` "safe" options without verification.
- If the feature only needs formatting, prefer a structured model (blocks) rendered to React elements over HTML strings.

## Client-side storage and other DOM sinks

- Never store tokens in `localStorage`/`sessionStorage` if the app is XSS-prone — prefer httpOnly cookies (which also brings CSRF considerations, `csrf.md`). Any JS on the origin can read storage.
- `document.write` — never with untrusted data; avoid entirely in app code.
- `eval`, `new Function`, `setTimeout(string)`, `setInterval(string)` — banned on untrusted data; lint with `no-eval`.
- Element property traps: `iframe.src`, `script.src`, `object.data`, `embed.src`, `link.href`, `form.action`, `button.formAction`, `base.href` — all URL sinks; validate schemes; `iframe.src` to same-origin content only with sandbox.
- DOM clobbering: untrusted HTML with `id`/`name` attributes can shadow globals (`window.x`) — sanitise strips `id`/`name`, or use `let`/module-scoped variables rather than relying on named globals/window lookups.
- CSS injection via user-controlled class names/inline styles: avoid; if a theme mechanism exists, map to known tokens.
- `javascript:`/`data:text/html` in pasted links: validate before rendering (`web/README.md` §5).
- `window.location = userValue` is a DOM XSS sink; use router navigation with validated paths.

## Testing

- **Payload corpus** (assert they render as text, never execute):
  `<script>alert(1)</script>`, `"><img src=x onerror=alert(1)>`, `'><svg/onload=alert(1)>`, `javascript:alert(1)`, `JaVaScRiPt:alert(1)`, `&#106;avascript:alert(1)`, `"><details open ontoggle=alert(1)>`, `<math><mtext><table><mglyph><style><!--</style><img title="--><img src=1 onerror=alert(1)>">` (mXSS), `<a href="data:text/html,<script>alert(1)</script>">`, `<iframe srcdoc="<script>alert(1)</script>">`, `<img src=x onerror=alert\`1\`>`.
- Component tests: render untrusted strings in every context (text, attribute, href, aria-label, title, markdown, error message) and assert no script executes/no `dangerouslySetInnerHTML` path; test URL scheme rejection with `javascript:`, `data:`, whitespace/control-char variants.
- Server tests: reflected params in 404/error pages are escaped; JSON endpoints return `application/json` + `nosniff`.
- Sanitiser tests: known-bad HTML fixtures sanitised to expected allow-list; mXSS payload neutralised; links get `rel="noopener noreferrer"`.
- E2E: XSS payloads in query/hash render inert; CSP header present (and report-only violations logged in staging).
- Static checks: lint denies `dangerouslySetInnerHTML` (with documented exceptions), `eval`, `new Function`, `innerHTML =` with non-literal in updated code; grep for `v-html`, `bypassSecurityTrustHtml` (Angular), `{!! !!}` (Blade).

## Anti-patterns

- "We validate input so escaping is unnecessary." — wrong; output encoding is the fix.
- Sanitising with regexes (`replace(/<script>/g, "")`); allow-lists via DOMPurify only.
- Trusting `innerText`-like transformations or CSS `content` to make HTML safe.
- Reflecting the URL in "not found" pages / search box without escaping.
- Passing raw HTML through markdown renderers with `html: true`.
- Serving user data as `text/html` JSON responses.
- `'unsafe-inline'` + `'unsafe-eval'` CSP with no comment/trade-off analysis.
- `postMessage` handlers without `origin` check.
- Using `target="_blank"` without `noopener`.

## Checklist

- [ ] All user data rendered via framework text binding (`{value}`), not HTML concatenation.
- [ ] `dangerouslySetInnerHTML`/`innerHTML`/`v-html` only with sanitised content + comment; lint guards it.
- [ ] Every URL sink validates scheme (`http`/`https`/`mailto`/`tel` allow-list; internal paths regex for redirects).
- [ ] Markdown/rich text sanitised (DOMPurify/sanitize-html allow-list) on render; raw HTML disabled by default.
- [ ] Server escapes on output per context; JSON endpoints `application/json` + `nosniff`; error pages escape params.
- [ ] JSON inlined in HTML escapes `<`, `>`, `&`, U+2028/2029.
- [ ] CSP enforced (no `unsafe-eval`; nonce/hash for scripts; `object-src 'none'`, `frame-ancestors 'none'`, `base-uri`); Report-Only run before enforcing; Trusted Types where feasible.
- [ ] `postMessage` origin allow-list + schema; iframes sandboxed; `target=_blank` has `noopener noreferrer`.
- [ ] No tokens in localStorage/sessionStorage where cookies are available; `eval`/`document.write` unused.
- [ ] Tests: payload corpus in every context, URL scheme rejection, sanitiser fixtures/mXSS, reflected-param escaping, CSP present; lint/static checks.
