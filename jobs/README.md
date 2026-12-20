# Caching, Queues, and Background Jobs

Rules for anything asynchronous or cached: queues, workers, cron/scheduled jobs, webhooks, retries, cache layers, and locks.

**Enforcement:** `review` / `test`.

## Delivery semantics — know which one you have

- Most queues are **at-least-once** (SQS, Redis-based, most cloud pub/sub). Design every consumer to be **idempotent**: the same message processed twice must have the same effect as once (dedupe by message/job id, unique constraints, upserts, idempotency keys).
- **Exactly-once is a lie** in distributed systems; if a product genuinely needs it, achieve *effectively once* with idempotency + transactional outbox + dedupe store.
- Choose your semantics explicitly and write them down in the module README: what happens on duplicate delivery, on crash mid-job, on poison message.
- **Transactional outbox:** if a DB write must trigger a job/webhook, write the event row in the same transaction and let a relay publish it — don't publish to the queue inside the request before the transaction commits (phantom job on rollback) or after (lost job on crash).

## Retries, backoff, and dead letters

- Retry **only transient failures** (timeouts, 429, 5xx, connection errors). Never retry validation errors, 4xx, or non-idempotent operations without an idempotency key.
- **Exponential backoff with jitter** (e.g. 1s, 2s, 4s, 8s… ±20%, capped at e.g. 5–15 min); cap attempts (e.g. 5–8) and total time. No tight retry loops.
- After max attempts, move the message to a **dead-letter queue (DLQ)** with the error and attempt history; DLQ has a monitor/alert (depth > 0 for X minutes), a documented replay procedure, and a retention window.
- Poison messages (deterministically failing) must not loop forever — detect repeated identical failures and DLQ them.
- Every job has a **timeout**; workers enforce it and treat timeout as failure.
- Outbound HTTP in jobs: explicit connect/read timeouts, bounded body size, retries with jitter on idempotent calls only.

## Idempotency and ordering

- Each job carries an idempotency key (payment id, event id, upload id, content hash); consumers record processed keys (unique constraint with TTL/cleanup).
- Don't rely on **ordering** unless the queue guarantees it; compare timestamps/versions from the payload and ignore stale updates. If order matters, keyed queues (FIFO with message group / partition key by aggregate id).
- Long-running jobs report progress and are resumable (checkpointing for imports/exports) rather than restarting from zero.
- Avoid holding DB transactions open across network calls/jobs; do state updates in short transactions.

## Locks, leases, and concurrency

- Distributed locks (Redis/DB advisory/queue visibility) always have a **TTL/lease** shorter than the job timeout plus a **heartbeat/renewal**; a crashed worker's lock expires rather than deadlocking the system.
- Use fencing tokens (monotonic counter/version) so a paused old holder can't write after losing the lease.
- Queues: configure visibility timeout > max job duration or extend it with heartbeats; cap consumer concurrency to what downstream (DB, API quotas) can take.
- Cron/scheduled jobs: ensure single execution across instances (leader election, DB lock, or platform scheduler); make overlapping runs safe (idempotent by date/window key) for cases where overlap can happen.
- Rate-limit/worker budgets for paid third-party APIs inside jobs (see `api/rate-limiting.md`).

## Graceful shutdown and deploys

- Handle `SIGTERM`/`SIGINT`: stop accepting new work, finish or requeue in-flight jobs within a deadline, release locks, close connections; log the shutdown reason.
- Deploy jobs and workers with backward-compatible payload handling (old workers may still process new messages and vice versa) — version payloads, ignore unknown fields, default missing ones.
- Have a **kill switch** / pause flag for queues and cron jobs controlled by config (`ops/README.md`).

## Caching

- Cache **only derived data** whose staleness is acceptable and documented (TTL, invalidation rule).
- Cache keys include tenant/organisation id, locale, and version/etag; **never** serve one user's/tenant's data to another via a shared key.
- Invalidate on write (delete/update, not just TTL) for user-visible data; for computed aggregates use short TTL + jitter to avoid stampedes.
- **Stampede protection:** single-flight/lock on recompute for expensive keys; serve stale-while-revalidate where acceptable.
- Don't cache errors/empty results unless intentional with a short TTL; don't cache personalized/auth data in shared/CDN caches (`Cache-Control: private, no-store` — see `api/README.md`).
- Document each cache: what it holds, key, TTL, invalidation trigger, worst-case staleness.

## Testing and observability

- Tests: duplicate delivery has single effect; transient error retried with backoff then succeeds; persistent error lands in DLQ after max attempts; crash mid-job is safe/idempotent; stale/out-of-order message ignored; lock expires; graceful shutdown drains/requeues.
- Metrics: queue depth, oldest message age, processing latency, success/failure/retry counts, DLQ depth, job timeouts, cache hit ratio. Alert on backlog age and DLQ growth.
- Logs per job: job id, attempt, dedupe hit/skip, duration, error code — no payload PII (`observability/README.md`).

## Checklist

- [ ] Delivery semantics documented; consumers idempotent with dedupe keys.
- [ ] Transactional outbox (or equivalent) for DB-write-triggered events.
- [ ] Retries only for transient errors, exponential backoff + jitter, max attempts, DLQ with alert + replay path.
- [ ] Job timeouts; locks have TTL/heartbeat + fencing; queue visibility configured.
- [ ] Workers handle graceful shutdown and payload versioning across deploys.
- [ ] Cache entries documented (key, TTL, invalidation), tenant/locale-scoped, stampede-safe; no personalised data in shared caches.
- [ ] Metrics/alerts for backlog, DLQ, failures; tests cover duplicates, retries, DLQ, shutdown.
