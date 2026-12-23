# Scaling and Backend Speed

The server side of "make it fast": scaling past one process, indexed queries, no N+1s, connection pools, server-side caching, pagination, and compressed API payloads. Front-end delivery (lazy loading, chunk splitting, image compression, minification, CDN, HTTP caching) is in [`../frontend/delivery.md`](../frontend/delivery.md); query-level indexing detail is in [`../database/performance.md`](../database/performance.md).

**Enforcement:** `ci` / `test` (query counts, cache headers, payload sizes) / `review` / `manual` (load test on staging).

## Load balancer and horizontal scaling

- **Make the app stateless first.** No in-memory sessions, uploaded files on local disk, or per-instance cron locks — put sessions in the database/Redis or signed cookies, files in object storage, jobs behind a queue. Then any instance can serve any request.
- **When one instance is enough, don't add a load balancer.** A 2 GB droplet serving a small site is fine until CPU/p95 latency or memory says otherwise; measure before adding moving parts.
- **When you do scale out:** put a load balancer / reverse proxy in front (Cloudflare, host LB, nginx/HAProxy, or the platform's built-in), with:
  - **Health checks** that are cheap and real (`/health` checks DB ping, not just "process is up"); unhealthy instances removed; graceful shutdown drains in-flight requests on deploy.
  - **Session affinity off** (stateless app), or documented sticky sessions only if a real legacy constraint exists.
  - **TLS termination** at the proxy with re-encryption to the origin where possible; forward the real client IP via the provider's header and configure trusted proxy hops (`security/ddos.md`, RT-001).
  - **Timeouts** on connect/read/idle at the LB, sized below the app's own timeouts; connection limits and slowloris protection (`security/ddos.md`).
  - **Zero-downtime deploy:** rolling or blue-green instances behind the LB, readiness gate, migrations run expand-then-contract so old and new code both run (`database/performance.md`).
  - **Cron/scheduled jobs** run once per cluster (leader lock or a queue), not once per instance.
- **Queues for anything slow:** email, imports, PDFs, AI calls, webhooks go through a queue with bounded workers (`jobs/README.md`); request handlers return quickly and report progress.
- **Document capacity:** after a staging load test record the knee (RPS, concurrent connections, p95) and what to scale first (workers → DB pool → instances → cache) in `ops/README.md`.

## Index the database

Rules live in [`../database/performance.md`](../database/performance.md) §"Index-backed queries". The short version:
- Every hot query path has an index that supports its predicates + ordering (composite: equality columns first, then range/sort; partial/expression/trigram where appropriate).
- Check with `EXPLAIN (ANALYZE, BUFFERS)` on realistic row counts, not an empty dev DB.
- Watch index-defeating patterns: functions on the indexed column, implicit casts, leading-wildcard `LIKE '%…'`, `OR` across columns, type mismatch.
- Every foreign key column has an index; unique constraints enforced by the DB.
- Crucially, **`CREATE INDEX CONCURRENTLY`** on large tables; unused indexes cost writes (`pg_stat_user_indexes` review).

## Kill N+1 queries

- **What it is:** one query for the parent list, then one query per row for a relation (100 proposals → 101 queries), usually from lazy ORM relations inside a loop or per-item serializer calls.
- **Fix:** eager-load/join (`include`, `populate`, `selectRelated`, PostgREST embedded selects), batch-load (`WHERE id IN (...)` / DataLoader-style boundary), or a single SQL view/aggregate; paginate before loading relations.
- **Detect:** log query count per request in dev/test; add a **query-count assertion** for key endpoints when the ORM supports it; a slow test with seeded rows (e.g. 50) catches it; look for queries repeated with only an id difference in logs.
- **Same pattern outside the DB:** per-item fetch to a payment/mail/LLM API inside a loop — batch or queue instead; per-item storage uploads; per-item file reads.

## Database connection pooling

- Use a pool with an explicit **max** sized so `pool × app instances × workers < DB max_connections` (leave headroom for migrations/admin); never one connection per request or per user.
- Set **acquire timeout**, `statement_timeout`, `lock_timeout`, and `idle_in_transaction_session_timeout`; release connections before slow external calls (don't hold a transaction open across an HTTP request/LLM call).
- Serverless: use a pooler (Supabase PgBouncer, Neon pooler, RDS Proxy) — direct connections from many lambdas exhaust Postgres.
- Monitor pool waiting/active counts and DB connection count; alert when pool waiters > 0 for a sustained period (`observability/README.md`).
- On Supabase/Postgres, check the pooler mode (transaction vs session) matches the ORM's needs (prepared statements off in transaction mode).

## Cache expensive queries and server-side caching

- **What to cache:** expensive reads — aggregate reports, pricing catalogs, search facets, parsed/imported data, dashboard summaries, LLM responses keyed by prompt hash. Not cheap point reads, not per-user fresh data without a key per user.
- **Where:** in-process memory (per-instance, small TTL) for single-instance/short-lived values; Redis/DB cache for shared state; HTTP `s-maxage` at the CDN for public responses (`frontend/delivery.md` §6).
- **Pattern:** cache-aside with TTL + **single-flight/stampede guard** (one miss recomputes while others wait or serve stale), explicit invalidation on write or version bump, never TTL-only for data the user just changed.
- **Correctness:** never cache across tenants/users in a shared cache slot; include user/tenant in the key only for private caches; don't cache authorization decisions longer than the role can change; don't cache errors (or only very briefly).
- **Observability:** log cache hit ratio and time saved; a cache with a 5% hit rate is added complexity — remove it.
- **Background refresh:** serve stale-while-revalidate for public reads; refresh on write; scheduled jobs fill dashboards/catalogs ahead of traffic.

## Paginate large lists

- **Cursor pagination preferred** for large/ordered sets (created_at + id keyset), `limit` + `next_cursor`; offset pagination only for small sets or admin tables with known bounds.
- **Server-side always:** never send 5,000 rows to the browser and slice. Hard-cap `limit` (e.g. max 100), clamp page size, return totals only where needed (or an approximate count).
- **Response shape:** `{ items, next_cursor, has_more }` (see `api/README.md`); document limits; reject negative/absurd limits with 400.
- **Virtualise on the client** only on top of server pagination (`frontend/performance.md`); exports use a background job or streaming, not a synchronous giant JSON.
- **Index the sort key** for the cursor so pagination stays fast at depth (keyset avoids the OFFSET scan cost).

## Compress API payloads

- **Enable Brotli/gzip on responses** (at the CDN/LB or Express `compression`), but skip mapping already-compressed content (images/video) and respect `Accept-Encoding`; verify `Content-Encoding` on the live URL.
- **Shrink the payload shape:** select only needed fields (no ORM entity dumps with relations), shorten keys only after measuring, strip nulls/empty arrays, round money to integer minor units, paginate, section responses so the first screen does not wait for everything.
- **Cap sizes:** request body limits per route (`security/file-uploads.md`), response size budgets for JSON endpoints, streaming/NDJSON for logs and large exports.
- **Don't compress secrets into the URL:** gzip does not shrink JSON already sent to the browser by much if the payload is padded with unused fields — the real win is selecting fewer columns.
- **HTTP/2+**: enable it at the proxy/CDN so many small chunk requests don't need domain sharding; keep-alive on upstream pooled connections.

## Front-end items in the same list

Covered in [`../frontend/delivery.md`](../frontend/delivery.md) and [`../frontend/performance.md`](../frontend/performance.md):
- **Add lazy loading** — images below the fold, iframes/video, heavy JS via dynamic import (`delivery.md` §1).
- **Split code into chunks** — entry + route + stable vendor chunks, no over-splitting, CI size gate (`delivery.md` §2).
- **Compress images** — AVIF/WebP + fallback, responsive widths, quality targets, EXIF strip, budgets (`delivery.md` §3).
- **Minify JS and CSS** — verified production build, drop dev code/console, Brotli/gzip (`delivery.md` §4).
- **Add CDN** — static assets first, cache keys, origin firewall, purge/verify (`delivery.md` §5).
- **Cache API responses** — per-endpoint HTTP cache table, ETag/304, no-store for private/mutations (`delivery.md` §6).
- **Defer non-critical scripts** — analytics/chat/widgets `defer`/`async` or load after interaction/consent; no render-blocking third-party CSS; self-host where possible (`performance.md`).
- **Loading skeletons** — skeleton that matches final geometry for routes and async sections, `role="status"`/`aria-busy`, no spinners for page/data loads (`design/avoiding-ai-ui-slop.md`, UI-09).
- **Debounce input handlers** — debounce/throttle search/resize/scroll/filter handlers (150–300 ms typical), abort in-flight fetches, keep keystroke handlers < 50 ms (`performance.md`).
- **Avoid unnecessary re-renders** — stable keys, don't create objects/functions in render props without memo, split state so one field doesn't re-render the whole tree, `React.memo`/`useMemo`/`useCallback` only where the Profiler shows a win; virtualise big lists; don't over-memoise (`performance.md`).
- **Remove unused dependencies** — audit before adding, run `npm depcheck`/`knip`/bundle analyser, delete unused packages/styles/icon sets/UI kits, watch transitive bloat and duplicate versions; lockfile diff is part of review (`security/supply-chain.md`).

## Coverage map (the classic optimisation list)

| Item | Rule location |
| --- | --- |
| Cache API responses | `frontend/delivery.md` §6 + this file |
| Load balancer | this file §"Load balancer and horizontal scaling" |
| Index the database | `database/performance.md` + this file |
| Compress images | `frontend/delivery.md` §3 |
| Loading skeletons | `design/avoiding-ai-ui-slop.md` (UI-09) |
| Cache expensive queries | this file + `frontend/delivery.md` §6 |
| N+1 database queries (avoid) | this file + `database/performance.md` |
| Debounce input handlers | `frontend/performance.md` |
| Split code into chunks | `frontend/delivery.md` §2 |
| Add CDN | `frontend/delivery.md` §5 + `security/ddos.md` |
| Server-side caching | this file |
| Paginate large lists | this file + `api/README.md` |
| Compress API payloads | this file |
| Unnecessary re-renders (avoid) | `frontend/performance.md` |
| Minify JS and CSS | `frontend/delivery.md` §4 |
| Add lazy loading | `frontend/delivery.md` §1 |
| Defer non-critical scripts | `frontend/performance.md` |
| Unused dependencies (remove) | `security/supply-chain.md` |
| Database connection pooling | this file + `database/performance.md` |

## Checklist

- [ ] App is stateless (sessions/files/jobs outside the process) before scaling out; LB health checks cheap and real; graceful drain on deploy; crons run once per cluster.
- [ ] Load test run on staging records capacity and scale order in the runbook.
- [ ] Hot queries have supporting indexes (`EXPLAIN ANALYZE` on realistic data); no index-defeating patterns; large-table indexes built concurrently.
- [ ] No N+1s on key endpoints (query-count assertion or seeded slow test); batched relation loads; no per-item external API calls in loops.
- [ ] DB pool capped (`pool × instances < max_connections`), acquire/statement/lock/idle timeouts set, connections released before slow external calls; pooler used serverless.
- [ ] Expensive reads cached with TTL + invalidation + stampede guard; cache keyed by tenant/user for private data; hit ratio tracked; errors not cached.
- [ ] Cursor pagination on large lists with hard `limit` cap; exports stream/background; sort key indexed.
- [ ] API responses Brotli/gzip compressed and trimmed to needed fields; body caps per route; HTTP/2+ enabled; `Content-Encoding` verified live.
- [ ] Front-end items from the coverage map each hold (lazy loading, chunk splitting, image compression, minify, CDN, skeletons, debounce, re-renders, deferred scripts, unused dependency cleanup).
