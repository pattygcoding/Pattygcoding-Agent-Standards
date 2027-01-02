# Six doors: pre-launch security audit for vibecoded apps

Apps built quickly with AI coding tools tend to fail in the same six places. Attackers check them in order from cheapest to hardest: open DevTools, query the database directly with the public key, change an id in the URL, tamper with browser requests, hammer an unprotected AI route, and abuse signup, password reset, or file uploads.

Run this audit before launch and after any large AI-written change. Each door below explains what attackers try, why it works on AI-built apps, how to check your app, and a short prompt you can paste into a coding agent to fix it.

**Enforcement:** `test` (SEC-24 through SEC-27, DB-10, AI-10) / `review` (SEC-28).

## Rule mapping

| Door | Attack vector | Enforcing rule IDs | Deeper guide |
| --- | --- | --- | --- |
| 1. Keys in your frontend | Open DevTools, search the bundle, copy a secret key | `SEC-10`, `SEC-24` | [`login-and-signup.md`](login-and-signup.md), [`README.md`](README.md#secrets-and-configuration) |
| 2. The database left open | Read or write private rows and buckets with only the public key | `DB-02`, `DB-03`, `DB-05`, `DB-06`, `DB-07`, `DB-10` | [`../database/row-level-security.md`](../database/row-level-security.md) |
| 3. Change the number in the URL | Swap `/orders/1041` for `/orders/1040` on reads, downloads, edits, or deletes | `SEC-01`, `SEC-11`, `SEC-27` | [`multi-tenancy.md`](multi-tenancy.md) |
| 4. Trust the browser | Edit the price, plan, credits, discount, or role in a request | `PAY-01`, `PAY-03`, `PAY-04`, `PAY-08`, `SEC-01` | [`../payments/paddle.md`](../payments/paddle.md), [`double-execution.md`](double-execution.md) |
| 5. Your AI endpoint, on your bill | Call the AI route in a loop with no login or spending cap | `AI-05`, `AI-09`, `AI-10` | [`../ai/costs-and-routing.md`](../ai/costs-and-routing.md), [`../ai/llm-features.md`](../ai/llm-features.md) |
| 6. Signup, login, and uploads | Script fake accounts, replay old reset links, upload `.html` or `.svg` | `SEC-07`, `SEC-25`, `SEC-26` | [`login-and-signup.md`](login-and-signup.md), [`file-uploads.md`](file-uploads.md) |
| Pre-launch process | Run the full audit before launch and after large AI changes | `SEC-28` | This guide |

## Door 1: keys in your frontend

**What attackers try.** They open F12 DevTools or download your built JavaScript, search for prefixes like `sk-`, `sk_live`, `service_role`, `whsec_`, `AIza`, or `PRIVATE KEY`, and look for `.map` files referenced by `sourceMappingURL`. With a copied secret key they drain your AI or payment account, send mail as you, or read every database row.

**Why it works on AI-built apps.** Builders put backend API keys into `VITE_*`, `NEXT_PUBLIC_*`, or `REACT_APP_*` to make a prototype call an API directly from the browser, or leave source maps published in production. Removing a key from the latest commit also leaves it readable in git history.

**How to check yours.**
- Only public identifiers may ship in client code or `VITE_*` / `NEXT_PUBLIC_*` / `REACT_APP_*` variables: publishable `pk_` keys, Firebase web config, and a Supabase `anon` key protected by RLS. Everything else belongs server-side.
- Inspect the production build output for source maps and secret patterns:
  ```bash
  find dist build .next/static -name '*.map' 2>/dev/null
  grep -rnE 'sourceMappingURL|service_role|sk-|sk_live_|rk_live_|whsec_|BEGIN [A-Z ]*PRIVATE KEY' dist build .next/static 2>/dev/null
  ```
- Scan the full git history, in addition to the working tree:
  ```bash
  gitleaks detect --source . --verbose
  # or a quick history grep if gitleaks is not installed:
  git log -p -S 'service_role' --oneline
  ```
- If any secret was ever built into a client bundle or committed to git, rotate it at the provider first. Deleting the line or rewriting git history does not invalidate a leaked key.

**Fix prompt.**
```text
Audit this repo and its production build output for Door 1 (SEC-10, SEC-24).
1. List every VITE_*, NEXT_PUBLIC_*, REACT_APP_*, and hardcoded key or token in client code. Move every non-public secret to server-side routes read from server env vars.
2. Disable public production source maps so no *.map files or sourceMappingURL comments ship to users.
3. Scan git history for leaked secrets and report every exposed key with file and commit hash so I can rotate them immediately.
```

See [`login-and-signup.md`](login-and-signup.md) and [`README.md`](README.md#secrets-and-configuration) for release scan setup and key rotation steps.

## Door 2: the database left open

**What attackers try.** They copy your public Supabase URL and `anon` key (or Firebase project id) from the browser network tab and query every table and storage bucket directly with `curl` or a browser console. If Row Level Security is off or permissive, they dump every user's rows and upload or overwrite files.

**Why it works on AI-built apps.** AI tools frequently create tables without enabling RLS, or add `USING (true)` / `WITH CHECK (true)` policies to clear an error during development. On Firebase, test-mode rules with `allow read, write: if true;` or a date-only rule (`request.time < timestamp.date(...)`) stay deployed to production.

**How to check yours.**
- Review every Postgres/Supabase migration and Firebase rules file: every private table, view, Storage bucket, and Realtime publication must be default-deny. Flag any `USING (true)`, `WITH CHECK (true)`, `if true`, or date-only Firebase rule on private data.
- Probe your live database and storage as a logged-out client holding only the public `anon` key. Every private table must return zero rows (`[]`) or `401`/`403`, and storage must refuse unauthenticated writes:
  ```bash
  curl -sS "https://<project>.supabase.co/rest/v1/<table_name>?select=*" \
    -H "apikey: <ANON_KEY>" \
    -H "Authorization: Bearer <ANON_KEY>"
  ```
- Repeat the probe for every table in your schema and test an unauthenticated `POST` upload to each storage bucket.

**Fix prompt.**
```text
Audit database and storage access for Door 2 (DB-02, DB-03, DB-05, DB-06, DB-07, DB-10).
1. Inspect every SQL migration, RLS policy, Storage policy, Realtime publication, and Firebase rules file. Remove any USING (true), WITH CHECK (true), if true, or date-only test-mode rule on private data.
2. Enable default-deny RLS with explicit per-command USING and WITH CHECK policies scoped to the authenticated owner/tenant on every private table and bucket.
3. Add automated tests that query every table and bucket as an unauthenticated anon client, User A, and User B, proving anon gets zero rows and cannot write.
```

See [`../database/row-level-security.md`](../database/row-level-security.md) for policy templates, `security_invoker` views, and service-role guardrails.

## Door 3: change the number in the URL

**What attackers try.** They sign in as their own account, open `/orders/1041` or `/api/invoices/1041/download`, and change `1041` to `1040` or another user's UUID. They try the same swap on PDF downloads, CSV exports, signed file links, edit endpoints, and delete actions.

**Why it works on AI-built apps.** Generated handlers check that a user is logged in and then fetch `WHERE id = $1` without scoping to the authenticated user or tenant. Because the UI only renders buttons for the user's own rows, casual clicking misses the bug.

**How to check yours.**
- Grep every API route, server action, and RPC that accepts an id (`:id`, `req.params`, `searchParams`, body `id`/`userId`/`orgId`) and confirm the query filters by the session's verified user or tenant id before reading, changing, or deleting.
- Test with two separate accounts (User A and User B). Capture User A's URLs and request payloads for every endpoint the UI hides behind buttons: detail views, file downloads, invoices, exports, edit calls, and delete calls. Replay each request with User B's session cookie or bearer token and confirm every one returns `403` or `404`.

**Fix prompt.**
```text
Audit every route, server action, and query accepting an object id for Door 3 (SEC-01, SEC-11, SEC-27).
1. List every endpoint that takes a record, invoice, export, file, download, edit, or delete id.
2. Scope every read, update, download, and delete server-side to the authenticated user or tenant from the session (never from request body or query params), returning 403 or 404 on mismatch.
3. Write cross-account tests with User A and User B covering read, download, edit, and delete on each route.
```

See [`multi-tenancy.md`](multi-tenancy.md) for tenant-scoped query wrappers and service-role boundaries.

## Door 4: trust the browser

**What attackers try.** They intercept a checkout, upgrade, or profile-update request in DevTools or `curl` and change `price`, `amount`, `discount`, `credits`, `plan: "pro"`, or `role: "admin"`. They also hit `/api/billing/mock` or replay a client-side `checkout.completed` call to get paid features for free.

**Why it works on AI-built apps.** Prototype checkout flows pass prices or credit amounts from the browser to the backend, grant entitlements on a client redirect instead of a verified webhook, spread `req.body` straight into an ORM update (mass assignment), or leave dev/mock billing routes enabled in production.

**How to check yours.**
- Search checkout, billing, and profile handlers for client-supplied `price`, `amount`, `plan`, `role`, `credits`, `isAdmin`, or `discount` fields. Prices, plans, credit grants, limits, discounts, and roles must come from a server-owned catalog and server-side state.
- Confirm your payment webhook handler verifies the provider signature over the raw request body before changing any subscription or credit balance, and that entitlements update only from verified provider state.
- Check that mock or admin billing endpoints require admin auth and are disabled in production builds.
- Send a `PATCH` to your profile endpoint with `{"role": "admin", "plan": "pro", "credits": 99999}` and confirm the server rejects or ignores every privileged field.

**Fix prompt.**
```text
Audit billing, checkout, webhooks, and role/plan updates for Door 4 (PAY-01, PAY-03, PAY-04, PAY-08, SEC-01).
1. Move all price, plan, credit, limit, discount, and role decisions server-side using an authoritative server catalog; strip or reject privileged fields from client payloads.
2. Verify payment webhook signatures over the raw body and grant entitlements only from verified, idempotent provider events.
3. Disable all mock and test billing routes in production and gate admin billing routes behind server-side admin checks.
4. Add tests for tampered price/plan/role payloads, invalid webhook signatures, and production blocking of mock billing routes.
```

See [`../payments/paddle.md`](../payments/paddle.md) and [`double-execution.md`](double-execution.md) for catalog caching, webhook verification, and duplicate-event guards.

## Door 5: your AI endpoint, on your bill

**What attackers try.** They copy the `fetch("/api/ai/...")` call from the Network tab and run it in a loop from a script with no login cookie, huge prompts, and maximum output tokens. They also prompt-inject the endpoint to print your system prompt and scrape your model key's quota until your bill spikes.

**Why it works on AI-built apps.** AI demos wire up a single proxy route to OpenAI, Anthropic, or Gemini with no auth middleware, no per-user quota, no server-side `max_tokens` or input length cap, and no hard spend limit in the provider console.

**How to check yours.**
- Call every AI route directly with `curl` without any session cookie or auth header (API docs in one hand, no credentials in the other). Expect `401` unless the route is explicitly documented as anonymous and guarded by strict IP and global caps.
  ```bash
  curl -i -X POST https://your-app.example/api/ai/generate \
    -H "Content-Type: application/json" \
    -d '{"prompt":"test"}'
  ```
- Verify server-side enforcement of: per-user per-minute and per-day rate limits, an app-side spend ceiling, input character/byte caps, and a server-set `max_tokens` limit (ignoring any client-supplied `max_tokens` or `model`).
- Check the AI provider console (OpenAI, Anthropic, Google, OpenRouter) and confirm a hard monthly spend cap is set.
- Confirm per-user usage (user id, model, tokens, estimated cost) is logged on every call.
- Read every system prompt as if it were public: remove secrets, internal endpoints, or logic that must stay hidden.

**Fix prompt.**
```text
Audit every AI/LLM endpoint for Door 5 (AI-05, AI-09, AI-10).
1. Require authentication on every AI route (return 401 when logged out). If an anonymous AI route is required, document it and add strict per-IP and global caps.
2. Enforce per-user per-minute and per-day limits, an app-side spend ceiling, server-side input size limits, and a server-enforced max_tokens cap.
3. Log usage per user (model, input/output tokens, estimated cost) and scrub any secrets or sensitive internal details from system prompts so they are safe to publish.
4. Add tests proving unauthenticated calls return 401, oversized prompts are rejected, and quota exhaustion returns 429 with Retry-After.
```

See [`../ai/costs-and-routing.md`](../ai/costs-and-routing.md) and [`../ai/llm-features.md`](../ai/llm-features.md) for spend ceilings, model routing, and rate-limit backoff.

## Door 6: signup, login, and uploads

**What attackers try.** They script thousands of signups with disposable emails to farm free credits, probe login and forgot-password responses to harvest registered emails, replay old password-reset links, or upload an `.html` or `.svg` file containing `<script>` so it executes on your domain and steals user sessions.

**Why it works on AI-built apps.** Generated auth flows hand out free trial credits on account creation before email verification, leave reset tokens reusable or valid for days, return `"No account with that email"` vs `"Wrong password"`, and store uploaded files in a public bucket under the user's original filename with whatever `Content-Type` the browser sent.

**How to check yours.**
- **Signup and credits:** sign up with an unverified email and confirm free credits, trial credits, and paid actions stay at `0` until the verification link is completed. Confirm signup is rate-limited per IP and per email.
- **Password reset:** request a reset link, use it once, and replay the exact same link; the second attempt must fail. Confirm token expiry is 1 hour or less.
- **Account enumeration:** compare status code, response body, and timing on login, signup, and forgot-password for an existing email vs a nonexistent email. They must match (or return a neutral "check your email" message).
- **Uploads:** try uploading an `.html` file, an `.svg` file with `<script>`, and a `.png` file whose contents are actually HTML. Confirm all three are rejected. Confirm accepted images are re-encoded, stored in a private-by-default bucket under unguessable keys, and served either from a separate origin or as `Content-Disposition: attachment` with `X-Content-Type-Options: nosniff`.

**Fix prompt.**
```text
Audit signup, login, password reset, and file uploads for Door 6 (SEC-07, SEC-25, SEC-26).
1. Rate-limit signup and block free credits, trial credits, and paid usage until email verification completes.
2. Make password-reset tokens single-use with expiry <= 1 hour, and return identical neutral messages (and similar timing) on login, signup, and forgot-password so account existence is never revealed.
3. Enforce a short MIME allowlist with magic-byte sniffing on uploads, block HTML and SVG uploads, re-encode images, store files in private-by-default buckets with unguessable keys, and serve them from a separate origin or as an attachment with X-Content-Type-Options: nosniff.
4. Add tests covering unverified credit balance = 0, reset token replay and expiry, auth enumeration parity, and malicious HTML/SVG/spoofed-MIME uploads.
```

See [`login-and-signup.md`](login-and-signup.md) and [`file-uploads.md`](file-uploads.md) for bot friction, archive/pixel caps, and storage policies.

## Check all six at once

Paste this prompt into a coding agent before launch or after any large AI-assisted change:

```text
Run a six-door pre-launch security audit on this repository and the live site (if a URL is configured). Report the worst problems first, cite exact file:line for every finding, and either fix each defect with tests or report why it is blocked.

Check all six doors in order:
1. Keys in frontend (SEC-10, SEC-24): inspect client env vars, built assets, *.map files, sourceMappingURL, and full git history. Confirm only public keys ship and list any exposed secret that needs rotation.
2. Open database and storage (DB-02, DB-03, DB-05, DB-06, DB-07, DB-10): inspect RLS policies, Storage/Realtime rules, and Firebase rules for USING (true), WITH CHECK (true), if true, or date-only test rules. Probe every table and bucket as an unauthenticated anon client and confirm zero rows returned and writes refused.
3. ID guessing / IDOR (SEC-01, SEC-11, SEC-27): check every route and query taking an id (records, downloads, invoices, exports, file links, edits, deletes) for server-side owner/tenant scoping; verify with two accounts.
4. Client-trusted price/plan/role (PAY-01, PAY-03, PAY-04, PAY-08, SEC-01): confirm prices, plans, credits, limits, discounts, and roles come from server state; confirm raw-body webhook signature verification and that mock/admin billing routes are disabled in production.
5. Open AI endpoint (AI-05, AI-09, AI-10): confirm login is required (401 logged out), per-user per-minute and per-day limits exist, input size and max_tokens are capped server-side, app + provider spend caps are documented/enforced, usage is logged per user, and system prompts are safe to publish.
6. Signup, login, and uploads (SEC-07, SEC-25, SEC-26): confirm signup rate limits, email verification before credits/trials, single-use <= 1 hour reset links, generic non-enumerating auth replies, short MIME allowlist + magic-byte sniffing + image re-encoding, blocked HTML/SVG uploads, private buckets with unguessable keys, and separate-origin or attachment + X-Content-Type-Options: nosniff delivery.

End with a PASS/FAIL table across all six doors and every rule ID checked.
```

## Then

- Run the six-door audit before every launch and after any large AI-written change (`SEC-28`).
- Automated audits catch the common doors, while subtle business-logic and compliance flaws need human eyes: any app handling payments, health data, or children's data gets a human security review before launch.

---

Adapted from "How vibecoded apps actually get hacked" by @LiveLoveSEO ([source on X](https://x.com/LiveLoveSEO/status/2138643841980711090)).
