# Database Performance, Locking, and Zero-Downtime Migrations

Rules for keeping queries fast and deploys safe against production data. Complements `database/README.md` (modelling, safety, migrations basics).

**Enforcement:** `review` / `ci` / `test` (where query-plan tests exist).

## Index-backed queries

- Every hot query path has an index that supports it; check with `EXPLAIN (ANALYZE, BUFFERS)` on realistic data — not just "it works on the empty dev DB".
- Index for the actual predicates and ordering: composite indexes ordered by equality columns first, then range/sort; partial indexes for common filters; cover indexes for index-only scans where it matters.
- Watch for index-defeating patterns: functions on the indexed column in WHERE (use expression indexes or rewrite), implicit casts, `LIKE '%…'` leading wildcard (use trigram/full-text), `OR` across columns (consider `UNION`/composite), type mismatches.
- Every foreign key column has an index (FK checks and joins); unique constraints are enforced by the DB, not only the app.
- Avoid `SELECT *` on wide tables and loading large blobs/JSON columns for list views.
- N+1 queries are bugs: batch/join/eager-load; add a query-count assertion in tests for key endpoints if the ORM supports it.
- Pagination at the DB level with `LIMIT` + keyset/cursor for large sets; offset pagination only for small/admin tables.
- ` COUNT(*)` and aggregations on large tables: precompute/cache or approximate; don't run them on every page load.

## Timeouts and resource limits

- Set **statement timeout** (e.g. `statement_timeout = '5s'`) and **lock timeout** (`lock_timeout = '2s'`) per role/connection (or per query in the app) so a runaway query or blocked migration fails fast instead of queueing everything behind it.
- Set idle-in-transaction timeout; close connections promptly; use connection pooling with a sane max (pool size × instances < DB max connections).
- Batch bulk inserts/updates (e.g. 500–1000 rows per statement) instead of one giant statement or one-per-row round-trips.
- Avoid long transactions that hold locks while doing network calls or file I/O.

## Zero-downtime schema changes (expand / contract)

Deploy schema and code in expand → migrate → contract steps, each independently deployable and reversible:

1. **Expand:** add new nullable column/table/index (`CREATE INDEX CONCURRENTLY` in Postgres for large tables; don't block writes). Old code keeps working.
2. **Dual-write / backfill:** deploy code writing both old and new shapes (or trigger/backfill job in batches with throttling); backfill in chunks, monitor replication/load.
3. **Switch reads:** deploy code reading the new shape; verify.
4. **Contract:** after the new code is stable, drop old columns/indexes (separate deploy, after backups).
5. **Rename** = add new + dual write + backfill + switch + drop old (never `ALTER TABLE RENAME` in place on live systems).
6. **NOT NULL / CHECK constraints** on existing data: backfill first, add constraint `NOT VALID` then `VALIDATE CONSTRAINT`; avoid table rewrites that lock.
7. **Enum changes:** add new values without removing old ones; use check constraints or lookup tables rather than native enums where removal would be needed.

- Every migration states its lock profile and expected runtime on the largest table; large backfills are batched jobs, not single statements in a migration.
- **Rollback vs forward-fix:** destructive steps (drops) are separated from code deploys so rollback of code doesn't need data restore; a migration that can't be rolled back needs a written forward-fix plan (`ops/README.md`).
- Test migrations against a production-like snapshot (row counts, indexes) in staging/CI; measure lock time.

## Read replicas and consistency

- Be explicit per query whether it reads primary or replica; read-your-writes paths (after a user's own mutation) read the primary or wait for replication.
- Replica lag is normal: tolerate it in listings/analytics; never use lagging replicas for auth/permission checks or "has my write landed?" logic.
- Analytics/heavy reporting on replicas with timeouts; don't let it starve the primary.
- After failover, connections reconnect with retry/backoff (`jobs/README.md`).

## Monitoring and review

- Track slow query log/top queries, index usage (`pg_stat_user_indexes` — unused indexes cost writes), cache hit ratio, lock waits/deadlocks, replication lag, DB CPU/connections.
- Alert on lock waits, deadlocks rising, connection saturation, replication lag threshold, disk usage.
- Review checklist for every migration PR: lock profile, backfill plan, index `CONCURRENTLY`, timeout settings, rollback/forward-fix, test on realistic data.

## Tests

- Query-plan tests (EXPLAIN) for critical queries on a seeded dataset: asserts index use, no seq scan on large tables.
- Migration test: run up/down (if applicable) against seeded DB; verify no data loss; run app's type/contract tests against migrated schema.
- N+1 guard: assert max query count for key endpoints.
- Timeout behavior: long query aborts at statement timeout, returns clean error.
- Concurrency: two simultaneous writers to the same row/state produce one winner and a clear conflict error, not lost updates.

## Checklist

- [ ] Hot queries indexed; `EXPLAIN` verified; FK columns indexed; no N+1; DB-level pagination.
- [ ] Statement timeout + lock timeout configured; pool sizing sane; batched bulk writes; no network I/O in transactions.
- [ ] Migrations follow expand/contract; `CREATE INDEX CONCURRENTLY`; batched backfills; destructive steps separate.
- [ ] Migration lock profile + rollback/forward-fix documented; tested on production-like data.
- [ ] Read-replica usage explicit; read-your-writes goes to primary.
- [ ] Slow query/lock/deadlock/replication metrics + alerts; unused indexes reviewed.
- [ ] Tests cover plans, migrations, N+1, timeouts, concurrent updates.
