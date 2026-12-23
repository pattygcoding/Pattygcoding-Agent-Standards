# Login and Signup: Five Mistakes That Get Apps Rejected or Hacked

The five failure modes that show up again and again in app-store rejections and real account takeovers, with the control that prevents each. This is the short list a reviewer or agent checks before calling an auth flow done; full auth pitfalls are in [`pitfalls.md`](pitfalls.md), rate-limit design in [`../api/rate-limiting.md`](../api/rate-limiting.md), account deletion detail in [`../privacy/README.md`](../privacy/README.md).

**Enforcement:** `test` (rate limits, caps, delete flow) / `ci` / `review` / `manual` (App Store / Play review checklist).

## 1. Bots sign up freely

**The mistake:** open registration with no friction, no verification, and no cap — scripted signups create thousands of fake accounts, burn free credits/trials, spam invites, and turn the user table into a spam relay.

**The rule:**
- **Email verification before the account does anything useful** (sending invites, credits, API keys, posting). Unverified accounts expire and are purged.
- **Per-IP and per-email/per-device rate limits on signup** (e.g. 3/hour per IP, cooldown on the same email, global signup cap per hour with alerting), keyed by the real client IP behind a trusted proxy (`pitfalls.md` → trusted proxy headers).
- **Bot friction proportional to risk:** a proof-of-work or visible CAPTCHA/Turnstile on signup and reset **when signals say so** (rate-limit hits, datacenter IP, disposable-email domain, headless UA) — not a CAPTCHA that makes every human's first five seconds miserable. Server-side verification of the token, not just a client widget.
- **Disposable-email domains blocked** for free-tier/credit features; one account per verified email; no account-reuse loopholes.
- **Admin/API signup paths closed** in production; invites single-use, expiring, tied to the invited email.
- **Alerts** on signup spikes, verified→unverified ratio, credit grants, and invite sends.

## 2. Google but no Apple

**The mistake:** the app offers "Sign in with Google" (or Facebook/other third-party social login) and no "Sign in with Apple" on iOS — App Store Review Guideline 4.8 requires an equivalent privacy-focused option when third-party login is offered. It is a rejection, not a warning.

**The rule:**
- Any iOS app offering Google/Facebook/X/Twitter/other third-party social login **also offers Sign in with Apple** (or an equivalent login that limits data to name + email and lets users hide their email) — implemented, tested in TestFlight, and present on the same screen, not buried.
- **Email/password or magic-link login alone does not trigger 4.8**; the requirement bites when you add a third-party social provider. If you offer only Sign in with Apple + email, fine.
- Same rule for web apps in spirit: don't force a social provider as the only option; offer an email path (and make it accessible).
- Implementation: Sign in with Apple on iOS (`AuthenticationServices`/ASAuthorizationAppleIDProvider), web OAuth for the same Apple service ID; verify the Apple identity token server-side (issuer, audience, nonce, expiry) and handle **private relay emails** and **email-hidden** users (stable subject id, no assumption of a real email), plus "name only returned on first authorization".
- Don't forget account linking: the same person may arrive via Apple and Google — link by verified email with re-auth, never silently merge accounts (`pitfalls.md`).

## 3. Reset has no limit

**The mistake:** the "forgot password" endpoint sends email to any address as often as anyone asks — an attacker uses it to mail-bomb a victim, burn your email reputation/sender quota, enumerate accounts by response/timing, and test reset-token guessability.

**The rule:**
- **Rate-limit reset requests** per email (e.g. 3/hour, cooldown 60 s), per IP, and globally; return the same generic "if that address exists, we've sent a link" response with similar timing; no account-existence oracle.
- **Tokens:** CSPRNG ≥ 128 bits, hashed at rest, single-use with atomic claim, short expiry (≤ 1 hour, 15 minutes better), invalidated by password change and by issuing a newer token; in the URL only once, consumed on POST after an interstitial where link-scanners are a risk; no third-party assets/analytics on the reset page (`Referrer-Policy: no-referrer`).
- **Reset completes the security round:** revoke all other sessions, notify the old email/device, force re-login; optionally require re-auth for email change.
- **Don't disclose** whether the account exists; don't include the user's email in the reset link query; log resets (who/when, not the token).
- Same controls for **email-verification resend** and **magic-link/OTP send** endpoints (they are the same abuse surface): rate-limit per email/IP, expire unused links, single-use.

## 4. Secret keys in the app

**The mistake:** a Supabase `service_role` key, Stripe/Paddle secret, OpenAI/OpenRouter key, Resend key, or admin token ships in the client bundle (`VITE_*`, `NEXT_PUBLIC_*`, `appsettings`, `.env` pulled into the mobile binary, embedded in a desktop app) — anyone can pull it out of the JS or the IPA/APK and spend your money or read every row.

**The rule:**
- **Only public identifiers in client env:** Supabase `anon` key, Paddle client token, publishable keys, public API base URLs. Everything else stays server-side (env/secret manager) and is called through your own API.
- **Mobile and desktop bundles are public too** — decompiling an IPA/APK or an Electron/ASAR build gets the same secrets; do not put private keys in the app "because it's compiled". Proxy privileged calls through your backend.
- **Verify at release:** scan the built bundle (`dist/`, IPA/APK assets) for key patterns before publishing; CI secret scanning (`gitleaks`/`trufflehog`, `supply-chain.md`); search for `service_role`, `sk-`, `pk_live`, `secret` in client output; review `VITE_*` diffs in PRs as public.
- **If a secret was ever shipped:** rotate at the provider first (the old one is burned), then remove/redeploy; rely on RLS/authorization so an anon key leak is not a data breach (`../database/row-level-security.md`).
- Secrets in Git history, logs, error trackers, and URLs are the same mistake in different places (`pitfalls.md` → Secrets, data exposure, and privacy).

## 5. No delete account

**The mistake:** users can sign up but cannot delete the account or data in-app. **Apple requires in-app account deletion** for any app that lets users create an account (App Store Guideline 5.1.1(v)), and privacy laws (GDPR/CCPA) require an erasure path that actually works; "email us to delete" is not enough for the stores and is a weak answer for users.

**The rule:**
- **Real in-app delete flow** (mobile and web): Account → Delete account → consequences explained (what is deleted, what is kept for legal reasons, subscription cancellation, data export offer) → confirm (typed confirmation or re-auth for password accounts) → deletion queued/executed.
- **Deletion is a workflow, not a soft flag:** request recorded → processed within the stated window → all personal data removed or anonymised across primary DB, caches, search indexes, object storage, analytics ids, email lists (keep only legal suppression hash), sessions revoked, API keys removed, third-party subscriptions cancelled (Paddle/Stripe/RevenueCat), webhooks deleted. Soft-delete only with a documented purge schedule (`../privacy/README.md`).
- **Auth account and data together:** deleting the auth user must cascade (or the job must clean orphans) — the RT-023 pattern: deleting `auth.users` without cleaning `public.users` leaves orphan rows.
- **Subscriptions:** deleting the account must cancel or clearly warn about active paid subscriptions (Apple/Play require clear disclosure; web billing must cancel at the provider and state whether the period is refunded). Don't let a delete flow leave a recurring charge.
- **Store review notes:** provide a test account with demo data where review requires sign-in, and make sure the delete path works for that account; reviews reject "delete requires contacting support".
- **Account deletion is separate from "deactivate"/"pause"** if you offer that — label them distinctly, don't pass off deactivation as deletion.
- **Rate-limit and log** delete requests (who/when, not the data) and test the full flow (request → processed → login fails → data gone) in CI/QA.

## Checklist

- [ ] Signup: email verification required before useful actions; per-IP/per-email limits; adaptive bot friction with server-side verification; disposable-email blocking for free tiers; admin paths closed; signup spike alerts.
- [ ] If any third-party social login is offered on iOS, Sign in with Apple is present, implemented, server-verified, and handles private-relay/hidden email and account linking.
- [ ] Reset/verification/OTP/magic-link sends: per-email + per-IP + global limits; generic responses; CSPRNG hashed single-use short-lived tokens; sessions revoked on reset; no-referrer on reset page.
- [ ] Client bundle and mobile/desktop binaries contain only public keys; no service_role/secret keys; release scan + CI secret scanning; leaked keys rotated first.
- [ ] In-app account deletion (mobile + web): consequences explained, confirmation/re-auth, workflow processed, all data + auth rows cleaned, subscriptions cancelled, third-party tokens removed, tested end-to-end; delete path included in store review notes.
