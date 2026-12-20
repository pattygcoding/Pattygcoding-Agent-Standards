# Bots, Integrations, and Webhooks

Standards for Discord bots, automation services, webhook receivers, and integrations (e.g. PGBot-Hermes alert bots, cruise deal digest jobs, GitHub/Discord notifications).

**Enforcement:** `review` / `test` / `ci`.

## Tokens, secrets, and least privilege

- Bot tokens/API keys/webhook URLs are secrets: environment/secret manager only, never in code, logs, error messages, or committed `.env`. Rotate on any exposure (Discord developer portal → Reset Token).
- **Least privilege:** request the minimum OAuth scopes/intents the bot needs; Discord privileged intents (message content, guild members, presence) only if the feature requires them and the portal enables them. Keep a second "dev/test bot" token separate from production; never point tests at the live bot user.
- If the bot runs on behalf of the owner/account, keep the allow-list of permitted guilds/channels/users in config (`DISCORD_ALLOWED_GUILDS`, etc.) and ignore DMs/other guilds unless intended.
- Store user/account credentials and OAuth tokens encrypted at rest; never echo them in chat responses.

## Delivery semantics (things happening twice)

- Gateway events and webhooks can be delivered more than once / retried; Discord rate limits and API retries can duplicate side effects. **Make handlers idempotent** keyed by event/message id (`security/double-execution.md`).
- Do not process your own bot's messages or other bots' messages in loops (ignore `author.bot` unless explicitly needed) — avoids reply loops and self-triggering.
- For scheduled digests/alerts: track the last processed window/state so restart/re-run doesn't re-post or double-email; dedupe by item URL/id; respect per-channel posting limits (e.g. one message per digest, thread/chunk long content).
- Outbound webhook POSTs: set timeouts, retry only 429/5xx with backoff + jitter, treat 4xx as permanent failure (log, don't hammer), cap retry attempts, and respect `Retry-After`.

## Discord API behaviour

- **Rate limits:** handle HTTP 429 (read `retry_after`/`X-RateLimit-Reset-After`, wait, retry), and global limits; queue outbound messages per channel; avoid bursts (space bulk edits). Use the library's rate-limit-aware scheduler rather than raw `fetch` loops where one exists.
- **Intents & events:** subscribe only to needed event types; handle `shard`/`ready` reconnects; persist state that must survive restarts (not just memory).
- **Permissions checks:** before acting on a command, verify the invoking user's permissions/roles **server-side** (not just hiding the command); validate target IDs belong to the allowed guild/channel; never let a user control another guild's resources via a provided ID.
- **Input validation:** command arguments are untrusted — validate types/ranges/IDs; mention parsing uses IDs not names where possible; strip/escape user text before putting it in markdown messages (backticks, `@everyone`/`@here` mention suppression via `allowedMentions: { parse: [] }` unless intentionally pinging); cap message length (2000 chars) and split/truncate safely.
- **Responses:** prefer ephemeral (`flags: EPHEMERAL`) for errors/private data; defer (`DEFERRED`) within 3 seconds for slow work then follow up; never leak stack traces or internal paths to chat — log with correlation id and show a generic error + id.
- **Components (buttons/selects/modals):** validate `custom_id` belongs to your bot and the user may interact; enforce access control on button/select handlers too (a button in a channel isn't authorization); dedupe repeated clicks; disable components after use where appropriate.
- **Slash command registration:** register per-guild in dev, globally in prod (global propagation delay); keep definitions in code, version them; don't add duplicate command names.
- **Attachments/files:** validate size/type, never execute or reflect uploaded content into code; sandbox previews (`security/file-uploads.md`).

## Webhook receivers and third-party integrations

- **Verify signatures** (HMAC over raw body, timestamp tolerance, event-id dedupe) per provider; reject unsigned/invalid with `401` and log request id (`payments/README.md`, `security/csrf.md`).
- Respond fast (2xx within provider timeout) and process asynchronously (`jobs/README.md`); retries are expected.
- Don't trust payload fields for authz (e.g. a "user_id" in a webhook body isn't a login); look up the entity by provider id in your DB.
- Allow-list inbound IPs only where the provider publishes stable ranges; signature verification is the primary control.
- Outbound calls to third-party APIs: credentials from env, timeouts, retries with jitter, circuit breaker for repeated failures, quotas (`api/rate-limiting.md`), and caching where allowed.
- OAuth integrations: state parameter, PKCE, redirect URI allow-list, token refresh + rotation, revoke on disconnect, per-user token isolation (`security/pitfalls.md`).

## Automation scripts and cron

- Idempotent by design (window keys, processed-item sets); single-instance via lock/leader or dedupe row (`jobs/README.md`); log what was processed and why skipped; exit non-zero with a readable error on failure so CI/monitoring notices.
- Never run destructive actions (mass delete, mass DM, kick/ban, channel purge) on a schedule without dry-run mode + explicit allow-list + confirmation threshold.
- Keep API budgets: cap max messages/posts per run, backoff on rate limits, don't scrape aggressively or against provider ToS.

## Observability and testing

- Structured logs with correlation/run id, guild/channel/command ids (no tokens/email/PII), duration, outcome; metrics for commands handled, errors, rate-limit waits, queue depth; alerts on repeated failures/auth errors (`observability/README.md`).
- Tests: command/argument validation, permission denial, mention-suppression, dedupe/idempotency (same event twice), 429 handling with `Retry-After`, webhook signature accept/reject, rate-limit backoff, message chunking, allowed-guild filtering.
- Use a test/mock server or recorded fixtures; never hit production channels from tests.

## Checklist

- [ ] Tokens in env/secret store; dev vs prod bots separated; least-privilege scopes/intents; allowed guilds/channels configured.
- [ ] Handlers idempotent by event/message id; ignore own/bot messages; scheduled runs dedupe by window/item; no duplicate digests.
- [ ] 429/`retry_after` handled; per-channel send queue; backoff on outbound webhooks; timeouts everywhere.
- [ ] Permission checks server-side (role/user), target guild/channel validation; button/select handlers authorised; ephemeral errors, deferred acknowledgements.
- [ ] User text escaped / mentions suppressed (`allowedMentions`), length-capped; attachments validated.
- [ ] Webhook receivers verify signatures + timestamp + event dedupe, ack fast, process async.
- [ ] Logs/metrics/alerts without secrets/PII; tests cover validation, denial, dedupe, rate limit, signature, chunking.
