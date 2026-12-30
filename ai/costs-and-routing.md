# AI Cost and Model Routing

LLM features are a variable bill billed by the token. Treat model choice, caps, caching, and fallbacks the same way as any other production cost: chosen deliberately, metered in code, capped, and reviewed.

**Enforcement:** `ci` (spend-cap and model-id checks where a shared client exists) / `test` (cap enforcement, fallback behaviour) / `manual` (monthly cost review).

## Pick the cheapest model that does the job

- Confirm the model id and current price against the provider's live model list at build/update time (`GET /api/v1/models` on OpenRouter, provider pricing page otherwise); do not hardcode a price or id from memory, and re-check when the provider changes its catalogue.
- Defaults: a small fast model for classification, extraction, drafts, summaries, and chat helpers; escalate to a stronger model only for tasks with evidence that the small one fails (eval results, not vibes). Record the chosen model and price in the repo (`docs/ai-models.md` or env comments).
- **No frontier model for a job a regex, parser, or deterministic function can do.** If the answer can be computed, compute it; use the model only for the part that genuinely needs language.
- Keep model ids in configuration/env (`TEXT_MODEL`, etc.) — one place to change, with a note on cost per million tokens.

## Caps in code (not just in a dashboard)

Every call path enforces, server-side:
- **Per-request limits:** `max_tokens` sized to the task (not the model default), input truncation with an explicit character limit, stop sequences where useful, request timeout.
- **Per-user limits:** daily request count and/or token/dollar cap per account, keyed to the authenticated user id; free tier gets the smaller model and a lower cap.
- **Global limits:** daily/monthly spend cap for the whole app, plus a hard **kill switch** (env flag) that turns the LLM feature off and falls back to the deterministic path or shows a plain "temporarily unavailable" state.
- **Concurrency:** bounded parallel requests and queue on expensive routes (`../api/rate-limiting.md`, `../security/ddos.md`).
- Always return HTTP `429` with `Retry-After` when a cap is hit, and never expose raw provider errors to the user.

## Meter it

- Log every call's model, input tokens, output tokens, latency, and **cost** (the provider response's reported cost where available) against the user and route. Aggregate per day.
- Alert on spend rate anomalies (hourly jump above a baseline) and on error-rate spikes — a retry loop is a cost attack.
- Review the monthly bill against these logs: which route, which users, which feature. Remove features that are not used enough to justify their spend.

## Caching, batching, and structure

- **Cache** deterministic work: hash the normalized prompt+model+params and store the result with a TTL (database or KV). Static summaries, translations, and repeated document questions hit cache first.
- **Batch** where latency allows (embeddings, bulk classification) instead of one call per row; batch jobs get their own smaller concurrency and nightly window.
- Trim context: send the minimum document/rows needed, strip boilerplate, cap conversation history and summarise older turns.
- For strict-JSON helpers disable reasoning where the provider supports it (`reasoning: {enabled: false}`) and give an output example; reasoning models with a small `max_tokens` return empty `content` and silently fall back.
- Don't stream when a short non-streamed response is fine (lower risk of dangling requests).

## Fallbacks and failure behavior

- Every LLM feature has a **deterministic fallback** (local generator, regex parser, manual form) that works when the key is missing, the cap is hit, the provider is down, or the response fails validation.
- Validate structured output against a schema; on failure retry once with the error fed back, then fall back. Never render model output as raw HTML or execute it as code (`../security/xss.md`, `../security/injection.md`).
- Surface the source honestly in the response (`"source": "llm" | "fallback"`) and test that the live path actually hits the model — a silent fallback that passes tests looks like a working feature and is not.
- Provider failover: a second provider or model id that satisfies the same interface, configured, tested, and capped separately. No retry storms: exponential backoff with a max attempt count.

## Prompt and eval economics

- Prompts live in code with a version; eval changes in CI against a small fixture set with a token budget cap (`llm-features.md`).
- Track cost per successful outcome (per document parsed, per draft generated), not only per call — a cheap model with a high retry rate can cost more than a good one.
- Keep prompt-cache/structure stable across calls so providers that support prompt caching can hit it; avoid rebuilding the entire prompt with timestamps or random ordering.

## Kill switch and review

- One flag per expensive capability (generation, embedding, summarisation) that a non-developer can flip via an env/ops toggle; document it in the runbook (`../ops/README.md`).
- Monthly review: total spend, cost by feature, top users, cap hits, fallback rate, model id/price check on the live catalogue, and one decision (keep, downsize model, raise cap, remove feature).
- If the key fails: confirm the fallback worked, then fix the key without redeploying the whole app if possible.

## Rate limits and throttling

External APIs, AI providers, and multi-agent/tool-heavy runs all enforce rate limits. Pace outbound traffic instead of retrying into a wall:
- **Honour response headers:** read `Retry-After`, `RateLimit-*`, and provider quota headers before sending the next request.
- **Pace and queue outbound requests:** use bounded concurrency and bounded batch sizes, and respect provider per-minute and per-day limits.
- **Back off with jitter:** on `429` or transient quota errors, use exponential backoff with jitter and a hard max attempt count. Never retry-storm or parallel-burst after a `429`.
- **Stop on exhausted quota:** pause or stop when quota is exhausted instead of hammering the endpoint; surface a clear error or fall back.
- **Cache deterministic calls:** avoid re-sending identical requests within a run or across retries.

## Checklist

- [ ] Model id and live price confirmed and recorded; cheapest capable model chosen; deterministic paths preferred where possible.
- [ ] Per-request `max_tokens`/input caps/timeouts in code; per-user daily caps; global daily/monthly cap; kill switch.
- [ ] Cost + tokens + latency logged per call and attributable to user and route; spend anomaly alert.
- [ ] Cache for deterministic calls; batch jobs for bulk work; context trimmed.
- [ ] Rate limits respected: `Retry-After`/`RateLimit-*` headers honoured, bounded concurrency/batch sizes, exponential backoff with jitter and max attempts, stop on exhausted quota.
- [ ] Deterministic fallback works when key/cap/provider/validation fails; `source` reported honestly and verified live.
- [ ] Structured outputs schema-validated; no raw model output rendered as HTML or executed.
- [ ] Prompt versioned, evals run in CI with a token budget, cost per successful outcome tracked.
- [ ] Monthly review: spend, top routes/users, fallback rate, live price check, decision recorded.
