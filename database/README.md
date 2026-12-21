# Database and Persistence

> **Row Level Security** (Postgres/Supabase policies, default-deny, `using`/`with check`, `anon`/`authenticated`/`service_role`, Storage/Realtime/views, tests, pitfalls): [`row-level-security.md`](row-level-security.md).

## Schema changes and migrations

- Every schema change ships as a migration file committed to the repo (Alembic, Prisma, TypeORM, EF Core, Flyway, Firestore rules). Never apply ad-hoc changes to a live database by hand.
- Migrations are forward-only and reversible where possible; test the rollback path for destructive changes.
- Deploy order: add new nullable columns → backfill → switch code → drop old columns in a later release. Avoid dropping/renaming columns in the same deploy that removes their usage.
- Keep migrations idempotent/guarded where the tool allows; document any data loss.
- Review generated SQL for table-lock risks on large tables.

## Query safety and performance

> Full guide (index-backed query checks, statement/lock timeouts, expand/contract zero-downtime migrations, read replica lag): [`performance.md`](performance.md).

- Parameterised queries only. No string concatenation of SQL with any external value, including ORDER BY/column names (allow-list those).
- Index columns used in WHERE/JOIN/ORDER BY for hot queries; check EXPLAIN for new queries on large tables.
- Avoid N+1 queries — use joins, eager loading, or batched lookups.
- Paginate queries at the database level; never `SELECT *` then slice in application code.
- Select only needed columns for list views.
- Wrap multi-step invariants in transactions; use unique constraints to enforce uniqueness instead of check-then-insert.

## Data modelling

- **Money:** integer minor units (cents) or a decimal type — never floating point. Store currency alongside the amount. Same for quantities that must be exact.
- **Time:** store UTC (`timestamptz` / UTC epoch), convert at the edges. Don't store local times without a timezone. Include timezone for user preferences.
- **IDs:** prefer UUIDv7/ULID/nanoid over sequential integers for public identifiers; don't expose internal sequence IDs in URLs.
- **Soft deletes** only when required by the product — otherwise hard delete with cascading rules documented.
- Enums/status columns: constrain in the DB (check constraint or enum type) and in the application type.
- Every table has `created_at` and `updated_at` unless there's a reason not to.

## Rules, security, and backups

- Database access rules (Row Level Security — see [`row-level-security.md`](row-level-security.md) — Firestore security rules, per-tenant filtering) are tested like code — include a test that an unauthorised read/write fails.
- App DB users get least privilege: no DDL at runtime, no superuser.
- Backups are automated, monitored, and **restore-tested** — a backup that has never been restored is not a backup.
- Never dump production data into development or tests; anonymise a sample if needed.
- No PII in logs, analytics, or error reports from query layers.
- Connection strings and credentials come from the secret manager, never source.

## Events, queues, and logs

- Writes that trigger side effects (emails, webhooks, payments) use an outbox/queue pattern or an explicit transaction boundary; don't send inside a request transaction without failure handling.
- Idempotency keys / unique constraints on consumer side to survive at-least-once delivery.

## Checklist

- [ ] Schema change has a committed, reviewed migration (and rollback if destructive).
- [ ] Queries parameterised; new hot queries indexed; no N+1.
- [ ] Money stored as integer cents/decimal; timestamps UTC.
- [ ] Access rules/RLS covered by tests.
- [ ] No production data or credentials in tests/dev.
- [ ] Backup/restore implications considered for destructive changes.
