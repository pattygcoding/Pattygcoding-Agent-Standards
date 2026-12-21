<!-- HERMES-AI-RULES:START -->
## Standing rules (Patrick's AI Rules — apply to ALL work unless he explicitly overrides)

Patrick's engineering standards live in `pattygcoding/Pattygcoding-Agent-Standards` ("AI Rules"), local clone `/root/Pattygcoding-Agent-Standards`. They apply to every coding, UI, copy, docs, security, legal, database, payment, ops, or bot task he asks for — not only pattygcoding repos. Before such work, load the `pattygcoding-web-standards` skill (quick index) and read the matching AI Rules folder; the repo is the authority, and when you learn something new about his preferences, update the repo + skill.

Non-negotiables to remember even before loading it:
- No vibe coding: read code first, small verified steps, check APIs/packages against installed versions, never keep weakened tests, run typecheck/lint/tests/build and verify the live deploy before claiming done.
- UI hard bans: no emojis, AI purple/blue gradients, glassmorphism/Liquid Glass, drop shadows, bento grids, pills/badges above headlines, capsule pills on every control, stat banners, tiny all-caps banners, basic pastel palettes, coloured left stripes, terminal-window mockups, checkmark bullets, sparkle icons, Lucide icons (prefer Tabler), Inter/Geist/Space Grotesk fonts, centered-everything, fake reviews/social proof. Loading = skeleton loaders (no spinners over content); left-align by default; give each view one thing worth looking at.
- Assets/legal: prefer generated or self-made images over real/stock photos; never pull images from Google/social/other sites, no watermarked stock, no viral clips, no unlicensed/copied fonts; record provenance in `assets/CREDITS.md` and keep credits current; demand letters/DMCA go to counsel first.
- Writing voice: plain, specific, short, sentence case, US English; no buzzwords or "it's not X, it's Y"; copy lives in the repo's English locale file (`en_us.json` or `en.json`, check first).
- Security/back end: server-side validation + per-object authz, idempotent/duplicate-safe writes and webhooks, RLS + policies on every new Postgres/Supabase table, rate limits + timeouts + size caps + cost ceilings on every new route, CSRF on cookie-auth writes, no secrets in client env.
- Payments follow `payments/paddle.md` (Takeoff Engine pattern); mobile work follows `mobile/` (iOS first, then Android). Commit + push to `main` and deploy without asking when a task is done, then verify the live result.
<!-- HERMES-AI-RULES:END -->
