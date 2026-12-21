# API Rate Limiting

> For the full DDoS/abuse-resistance picture (edge/CDN/WAF, origin hiding, slowloris, concurrency, cost guards, incident runbook), see [`../security/ddos.md`](../security/ddos.md).

Rate limiting protects availability, cost, and fairness: it stops one client (buggy, malicious, or just enthusiastic) from consuming shared capacity or burning paid API budget. This guide covers what to limit, the algorithms to use, how to key and communicate limits, and how to implement/test them.

## What to rate limit (in priority order)

1. **Authentication and account recovery** — login, signup, password reset, OTP/verification resend, MFA attempts. Brute force and enumeration live here. Lock or slow after repeated failures per account **and** per IP.
2. **Outbound communication** — endpoints that send email, SMS, or push notifications. Abuse here costs money and gets your domain blacklisted.
3. **Expensive / metered endpoints** — LLM/AI calls, file uploads & processing, PDF generation, search, maps/geocoding, third-party API passthroughs, bulk exports. Limit by user, by token/credit budget, and by concurrency.
4. **Write operations** — creates, comments, invites, webhook triggers. Limit bursts to stop spam loops and accidental double submits.
5. **General read endpoints** — sensible per-user/per-IP ceiling so a scraper or retry storm can't saturate the service.
6. **Webhooks and callbacks** — inbound and outbound (outbound retries need backoff+jitter and a cap).

Also cap request **size** (body bytes, upload size, array lengths, pagination page size) and **query cost** (max page size, max range, max filters). A rate limit doesn't help if one request can be arbitrarily expensive.

## Keying

- **Primary: authenticated subject.** User id, API key, workspace/tenant, or session. This is the fairest limit and follows the person across IPs.
- **Secondary: IP address** (IPv4 and /64 IPv6). Used for unauthenticated endpoints and as a backstop against credential stuffing. Honour `X-Forwarded-For` only from trusted proxies — otherwise clients spoof it.
- **Tertiary: resource/tenant quotas** for billing or plan-based limits (e.g. free tier 100 requests/day, Pro 10k/day), counted separately from burst limits.
- **Global concurrency caps** for long-running or upstream-bound work (max N in-flight jobs per user and overall), using a queue/worker pool.
- Never key solely on something attacker-controlled like a header, cookie value, or arbitrary query param.

## Algorithms

| Algorithm | Behaviour | Use for |
| --- | --- | --- |
| **Fixed window** | Counter per window (e.g. 100/min), reset at boundary | Simple, cheap. Allows 2× burst at window edges. |
| **Sliding window log** | Timestamps of every request in window | Accurate, memory-heavy; fine for strict low-volume limits (login). |
| **Sliding window counter** | Weighted mix of current and previous window | Good accuracy/memory trade-off; typical general-purpose limiter. |
| **Token bucket** | Bucket of tokens refilled at a steady rate; each request consumes one; bucket capacity = burst | Best for public APIs: steady rate + controlled burst tolerance. |
| **Leaky bucket** | Queue drains at fixed rate | Smooths traffic; good when upstream needs a constant pace. |
| **Concurrency limit** | Cap simultaneous in-flight requests | Slow/expensive endpoints (LLM, PDF, uploads). |

Prefer **token bucket or sliding-window counter** for general APIs, **sliding-window log / rolling counters** for auth, and **concurrency + cost budgets** for expensive work. Document the chosen burst and steady rate; don't pick numbers by vibes — base them on capacity and cost.

## Response behaviour

- Return **`429 Too Many Requests`** with:
  - `Retry-After: <seconds>` (or HTTP date)
  - `RateLimit-Limit`, `RateLimit-Remaining`, `RateLimit-Reset` (IETF draft headers) — or `X-RateLimit-*` if the repo already uses that convention; be consistent.
- Include a structured error body matching the API's error shape: `{ "code": "RATE_LIMITED", "message": "Too many requests. Try again in 30 seconds.", "retryAfter": 30 }`.
- Send rate-limit headers on **successful responses too**, so clients can self-throttle.
- For concurrent/queued work: return `429` with `Retry-After` or enqueue and return `202` with a status URL; don't hold the request open indefinitely.
- Don't leak whether an account exists in auth throttling responses — generic message.
- Fail **closed** on the limiter? For costly endpoints yes (reject if limiter store is down); for general reads consider fail-open with logging, never unlimited silently. Document the choice.

## Multi-instance and shared state

- Persist counters in a shared store (**Redis** is standard) — in-memory maps only work for single-process dev servers.
- Use **atomic** operations: Redis `INCR` + `EXPIRE` in a Lua script, or token bucket via Lua, or client libraries that implement atomic scripts (`rate-limiter-flexible`, `express-rate-limit` with a Redis store, `@nestjs/throttler` with Redis storage, `Bucket4j` + Redis, `django-ratelimit` + Redis).
- Set TTLs on every key so stale counters expire; namespace keys (`rl:{route}:{subject}`) to avoid collisions.
- If using edge/CDN limiting (Cloudflare WAF rate limiting, API Gateway, Vercel/Netlify), configure it as the coarse outer layer, with app-level limits as the precise inner layer. Document both.

## Implementing per stack

- **Express / Node:** `express-rate-limit` (use `rate-limit-redis` store for multi-instance) for general endpoints; `rate-limiter-flexible` for token bucket / per-user keys / LLM budgets; custom middleware keyed by `req.user?.id ?? req.ip` for auth routes.
- **NestJS:** `@nestjs/throttler` with `ThrottlerModule` global guard; `@Throttle()` for per-route overrides, `@SkipThrottle()` only where justified; use a Redis storage provider.
- **Spring Boot:** Bucket4j (`Bucket4jFilter` / `@RateLimit` annotations) with Redis or Hazelcast for distributed buckets; `spring-boot-starter-cache` for caching allowed limits.
- **Django:** `django-ratelimit` decorators or `django-axes` for login throttling; cache backend (Redis/Memcached) as the counter store.
- **Laravel:** `RateLimiter::for('api', ...)` in `RouteServiceProvider`; `throttle:60,1` middleware; Redis cache driver.
- **FastAPI / Flask:** `slowapi` (limits + decorators), Redis storage; `flask-limiter`.
- **Go:** `golang.org/x/time/rate` (token bucket) per key with an in-memory map + mutex for single instance, Redis-backed `ulule/limiter` for distributed.
- **Cloudflare Workers:** Durable Objects / KV-backed limiter for per-key limits; Worker `Cache` for short windows.

Example (Express, per-user with IP fallback):

```ts
import rateLimit from "express-rate-limit";
import { RedisStore } from "rate-limit-redis";

const keyBySubject = (req) => (req.user ? `user:${req.user.id}` : `ip:${req.ip}`);

export const apiLimiter = rateLimit({
  windowMs: 60_000,
  limit: 120,                       // 120 req / min per subject
  standardHeaders: "draft-7",       // RateLimit-* headers + Retry-After
  legacyHeaders: false,
  keyGenerator: keyBySubject,
  store: new RedisStore({ sendCommand: (...args) => redis.call(...args) }),
  handler: (_req, res) =>
    res.status(429).json({ code: "RATE_LIMITED", message: "Too many requests." }),
});

export const loginLimiter = rateLimit({
  windowMs: 15 * 60_000,
  limit: 10,
  keyGenerator: (req) => `login:${req.ip}:${req.body?.email ?? ""}`,
  skipSuccessfulRequests: true,     // only failed attempts count
});
```

## LLM / metered endpoints

- Limit in **two dimensions**: request count per minute *and* **tokens/cost budget** per day/week per user. Count actual usage from the provider response (or estimate before calling and reconcile after).
- Set an upstream **timeout** and **max output tokens**; reject requests over a size cap before calling the model.
- Cap **concurrency** (e.g. 1–3 in-flight generations per user) and queue the rest; return `429`/`202` with position/`Retry-After` rather than unbounded parallel calls.
- Cache deterministic results (same prompt+params+inputs → same answer) with a short TTL where the product allows.
- Add a **global circuit breaker / daily spend cap** so a bug or attack cannot drain the provider account.
- Bill/plan quotas are enforced server-side from the user's plan, never from client-provided plan info.

## Graceful client behaviour

- Clients should honour `Retry-After` and `RateLimit-*`, and use exponential backoff **with jitter** on 429/5xx.
- Idempotent retries for safe methods or with idempotency keys (see `api/README.md`).
- Document limits in the API docs/README: per-endpoint bucket, window, burst, and how to request a higher limit.

## Observability and tuning

- Emit metrics: requests allowed/rejected per route and limiter key, limiter store latency/errors, `429` rate, p95 latency.
- Alert on spikes in 429s (could be an attack, a broken client, or a limit set too low) and on limiter-store outages.
- Review limits against actual traffic (p95/p99 per subject) quarterly and after incidents; adjust and document.
- Log limiter rejections with subject id hash/route only — no PII or tokens.

## Tests

- Under the limit: request succeeds and headers show remaining/reset.
- At the limit: next request gets `429` with `Retry-After` and error body.
- After the window/refill: requests succeed again.
- Per-subject isolation: user A hitting the limit doesn't block user B; IP fallback works when unauthenticated.
- Spoofed `X-Forwarded-For` does not bypass (only trusted proxies).
- Auth limiter counts only failures where configured.
- Distributed behaviour: two app instances share the counter (integration test with Redis).
- Concurrency cap rejects/queues the (N+1)th in-flight request.
- Limiter-store failure behaviour matches the documented fail-open/closed choice.

## Checklist

- [ ] Auth, email/SMS, and expensive endpoints have dedicated, stricter limits.
- [ ] Keyed by authenticated subject first, IP as secondary; no attacker-controlled key.
- [ ] Shared store (Redis) with atomic ops and TTLs; confirmed working across multiple instances.
- [ ] `429` with `Retry-After`, `RateLimit-*` headers (also on 2xx), and structured error body.
- [ ] Request size / page size / query cost caps in place alongside counts.
- [ ] LLM/metered endpoints have token/cost budgets, concurrency cap, timeouts, and a global cap.
- [ ] Backoff with jitter documented for clients; limits documented in the API docs.
- [ ] Metrics, alerts, and tests cover allow/reject/recover paths.
