# CSRF Protections

Cross-Site Request Forgery (CSRF) is what happens when another site makes a logged-in user's browser send a request to your app that the user never intended — because the browser automatically attaches cookies. This document covers the threat, which apps are exposed, and the concrete defences to use per stack.

## Threat model

A victim is signed in to your app (session cookie). They visit an attacker page, which auto-submits a form or fires a `fetch`.

```html
<!-- attacker.com -->
<form action="https://yourapp.com/api/account/email" method="POST">
  <input name="email" value="attacker@example.com" />
</form>
<script>document.forms[0].submit()</script>
```

The browser sends the request to `yourapp.com` **with the session cookie attached**. The server sees a valid session and believes the user changed their own email. The attacker can't read the response (same-origin policy), but the state change already happened.

**You are vulnerable when:**

- Authentication is ambient — a cookie (session, JWT-in-cookie, remember-me) that the browser attaches automatically.
- A state-changing request can be triggered from another origin without something the attacker can't know.
- The endpoint accepts simple requests (`application/x-www-form-urlencoded`, `multipart/form-data`, `text/plain`) which are **not** blocked by CORS preflight.

**You are not CSRF-vulnerable when:**

- Auth is an `Authorization: Bearer …` header read from JS/localStorage and never stored in a cookie the browser auto-sends. Cross-origin pages cannot set custom headers without CORS permission and a preflight.
- The request requires a value the attacker cannot guess or read (a synchronous CSRF token in the body/header or a custom header), enforced by the server.

SameSite cookies reduce but do not eliminate the risk (older browsers, subdomain attacks, `SameSite=None`, cross-site top-level GET navigations with Lax). **Use defence in depth; don't rely on one layer.**

## Defence layers

1. **Session cookie attributes** (always): `HttpOnly; Secure; SameSite=Lax` (or `Strict`). `SameSite=None` only with a documented reason and `Secure` set. Use the `__Host-` prefix for the session cookie where possible.
2. **Anti-CSRF token on state-changing requests** (all cookie-auth forms and XHR/fetch).
3. **Origin / Referer validation** — reject cross-origin writes as a backstop.
4. **Explicit CORS allow-list** for credentialed API requests — never `Access-Control-Allow-Origin: *` with credentials.
5. **No state changes over GET.**
6. **Custom header requirement** (e.g. `X-Requested-With` or `X-CSRF-Token`) for JSON APIs — cross-origin pages cannot add it without CORS approval.

### Token patterns

- **Synchronizer token (session-bound):** server generates a random token per session, stores it server-side, embeds it in the form/response, verifies on every state-changing request. Best for server-rendered HTML apps (Rails, Django, Laravel, Spring, ASP.NET).
- **Double-submit cookie (stateless):** server sets a random token in a cookie (`__Host-csrf`, `SameSite=Lax`, **not HttpOnly** so JS can read it), client sends the same value in `X-CSRF-Token` (or body field), server verifies cookie === header in constant time. Best for SPAs with a JSON API. Strengthen it by: using the `__Host-` prefix, binding the token to the session (HMAC of token + session id), and rotating on login/logout/session change.
- **Signed double-submit (recommended stateless form):** token = `random.sig` where `sig = HMAC(key, random || userId-or-session)`; verify HMAC and match against cookie. Prevents cookie-substitution attacks on sibling pages/subdomains.
- **Fetch Metadata (defence in depth):** check `Sec-Fetch-Site` (`same-origin`/`none` allowed; `cross-site` rejected) and `Sec-Fetch-Mode` on modern browsers.

Never store a CSRF token in localStorage (persists across sessions/XSS) — a JS-readable cookie or a token embedded in the HTML response is fine. CSRF tokens do not protect against XSS; if an attacker can run JS on your origin, CSRF defences are bypassed.

## Framework implementations

Don't hand-roll crypto; use the framework's primitive and keep it enabled.

- **Django:** `CsrfViewMiddleware` is on by default; templates get `{% csrf_token %}`. For AJAX, read `csrftoken` from the cookie and send `X-CSRFToken`. Exempt with `@csrf_exempt` **only** for signature-verified webhooks.
- **Ruby on Rails:** `protect_from_forgery with: :exception` (default). Rails embeds the token in forms; JS reads `<meta name="csrf-token">` and sends `X-CSRF-Token`. Skip controllers only for token-auth APIs/webhooks (`skip_forgery_protection`).
- **Laravel:** `VerifyCsrfToken` middleware on web routes; Blade gets `@csrf`; JS sends `X-XSRF-TOKEN` (reads `XSRF-TOKEN` cookie automatically if using axios). Exclude only webhook routes.
- **Spring Security:** enabled by default. For SPAs, use `CookieCsrfTokenRepository.withHttpOnlyFalse()` + `CookieCsrfTokenRequestAttributeHandler`, and have the client echo the `XSRF-TOKEN` cookie in `X-XSRF-TOKEN`. Disable CSRF only for stateless Bearer-token endpoints.
- **ASP.NET Core:** `[ValidateAntiForgeryToken]` / `AutoValidateAntiforgeryTokenAttribute`; Razor `@Html.AntiForgeryToken()`; JS reads the `RequestVerificationToken` form field or the antiforgery cookie.
- **Express:** `csurf` is deprecated. Use a maintained implementation (e.g. `csrf-csrf` for double-submit, `lusca.csrf`, or a small custom double-submit) — see pattern below. Add the middleware to all cookie-authenticated routes.
- **NestJS:** register the same style of middleware globally (or via a Guard). Verify the token for every non-`GET` route. `@Public()` routes may skip but must justify it.
- **Next.js / Remix:** Server Actions and form actions have framework-level Origin checks; still validate `Origin`/`Host` explicitly in middleware for API routes that rely on cookies. Don't expose a cookie-auth POST route that bypasses the check.

## Implementation example (Express, double-submit)

```ts
import crypto from "node:crypto";
import cookieParser from "cookie-parser";

const CSRF_COOKIE = "__Host-csrf";
const allowedOrigins = new Set(["https://yourapp.com"]);

function newToken() {
  return crypto.randomBytes(32).toString("base64url");
}

function safeEqual(a: string, b: string) {
  const ab = Buffer.from(a);
  const bb = Buffer.from(b);
  return ab.length === bb.length && crypto.timingSafeEqual(ab, bb);
}

// Issue a token that JS can read (so the SPA can send it back in a header)
app.use(cookieParser());
app.get("/api/csrf", (req, res) => {
  const token = req.cookies[CSRF_COOKIE] || newToken();
  res.cookie(CSRF_COOKIE, token, {
    httpOnly: false,        // JS must read it to echo the header
    secure: true,
    sameSite: "lax",
    path: "/",
    maxAge: 1000 * 60 * 60 * 8,
  });
  res.json({ csrfToken: token });
});

// Verify on every unsafe method for cookie-authenticated routes
function csrfProtection(req, res, next) {
  if (["GET", "HEAD", "OPTIONS"].includes(req.method)) return next();

  const origin = req.get("origin") ?? req.get("referer");
  if (!origin || !allowedOrigins.has(new URL(origin).origin)) {
    return res.status(403).json({ code: "CSRF_ORIGIN", message: "Cross-site request rejected" });
  }

  const cookie = req.cookies[CSRF_COOKIE];
  const header = req.get("x-csrf-token");
  if (!cookie || !header || !safeEqual(cookie, header)) {
    return res.status(403).json({ code: "CSRF_TOKEN", message: "Invalid CSRF token" });
  }
  next();
}

app.use("/api", csrfProtection);
```

Client side, every unsafe request sends the header:

```ts
const { csrfToken } = await fetch("/api/csrf", { credentials: "include" }).then((r) => r.json());

await fetch("/api/account/email", {
  method: "POST",
  credentials: "include",
  headers: { "Content-Type": "application/json", "X-CSRF-Token": csrfToken },
  body: JSON.stringify({ email }),
});
```

Notes:
- Refresh/rotate the token on login and logout; clear it on logout.
- If you bind the token to the session (recommended), verify `HMAC(token)` matches the current session id, so a stolen cookie from another session cannot be paired with a token.
- Don't send the CSRF cookie on cross-origin requests without an explicit CORS allow-list.

## Webhooks and non-browser callers

Webhooks are not CSRF-protected by cookies because they don't carry any; protect them with the provider's signature instead:

- Read the **raw request body** (before JSON parsing) and compute the HMAC with the provider's secret; compare in constant time (`crypto.timingSafeEqual`).
- Reject missing/invalid signatures with `401` and log the provider request id.
- Reject stale timestamps (e.g. > 5 minutes old) to prevent replay; track delivery ids for idempotency.
- Don't put webhook routes behind the cookie CSRF middleware (they have no token); isolate them under their own path and middleware chain.
- **Server-to-server token-auth APIs** (`Authorization: Bearer`) don't need CSRF tokens — but make sure the token is not accepted from a cookie.

## SPA + separate API origin

The common failure mode: React app on `app.example.com`, API on `api.example.com`, cookies with `SameSite=None`, CORS `*` with credentials. Fix:

- CORS: exact origin allow-list, `credentials: true` only for that origin, explicit allowed headers (`Content-Type`, `X-CSRF-Token`).
- On the API, verify both `Origin` and the CSRF header; don't trust the presence of a cookie alone.
- Prefer a **BFF** (the SPA origin's server proxies to the API with a server-held token) or same-origin API if you can — no cross-origin cookie at all.
- If `SameSite=Lax`: cross-site `fetch` won't send the cookie, but cross-site top-level GET navigation still will — so keep GET handlers side-effect free.

## Common mistakes

- Disabling CSRF middleware ("it broke my form") instead of adding the token.
- Implementing mutation as `GET /delete?id=…` or `GET /logout`.
- Relying on `Content-Type: application/json` alone: simple cross-origin **forms** can't send JSON, but don't assume every endpoint enforces JSON and don't accept `text/plain` bodies on cookie-auth routes.
- Putting CSRF tokens in `localStorage` (XSS-readable and persistent).
- Checking token format only, not equality / signature, or comparing with `==` instead of a constant-time compare.
- CORS `*` with `credentials: true` (browsers reject it, so people switch to reflecting the Origin — never do that).
- Not rotating tokens on login/logout, or not regenerating the session id on privilege change (session fixation).
- Treating SameSite alone as sufficient (older clients, `SameSite=None`, sibling-subdomain attacks).
- Forgetting login CSRF (attacker logs the victim into the attacker's account) — validate Origin/token on login forms too.

## Tests to write

- Missing token on a write → `403`, state unchanged.
- Wrong token → `403`.
- Valid token → succeeds.
- Cross-origin `Origin`/`Referer` on a write → `403`.
- Token rotated/cleared after logout; old token rejected.
- GET on a mutating route → not allowed (405/404), no state change.
- Webhook: bad signature rejected, stale timestamp rejected, valid signature accepted.
- CORS preflight: only allowed origins receive `Access-Control-Allow-Origin` with credentials.

## Checklist

- [ ] Session cookies are `HttpOnly; Secure; SameSite=Lax|Strict` (or documented `None` + `Secure`).
- [ ] CSRF middleware enabled globally for cookie-authenticated routes; only signed webhooks and Bearer-token APIs exempted, with comments.
- [ ] Token issued, echoed in `X-CSRF-Token` (or form field), compared in constant time, rotated on login/logout.
- [ ] `Origin`/`Referer` validated on writes as a backstop.
- [ ] CORS is an explicit origin allow-list; no `*` with credentials; no Origin reflection.
- [ ] No state-changing GETs.
- [ ] Webhook routes verify HMAC over the raw body with timestamp tolerance.
- [ ] Tests cover the reject/accept paths above.
