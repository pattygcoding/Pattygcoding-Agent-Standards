# Multi-Tenancy and Row-Level Isolation

Rules for any system where multiple users, teams, or organisations share the same database/storage. The core failure is the **cross-tenant IDOR**: user A reading, writing, exporting, or deleting tenant B's data because a query was scoped by object id only, or trusted a client-supplied tenant id.

**Enforcement:** `test` / `security` / `review`.

## Tenancy model

- Decide and document the tenancy model: single-tenant per deployment, shared schema with `tenant_id`/`org_id` on every row, schema-per-tenant, or DB-per-tenant. Record it in the repo docs and stick to it.
- Every tenant-owned table has a non-null `tenant_id` column with an index and a foreign key to the tenant/org table. Composite unique constraints include `tenant_id` (e.g. unique project name per tenant, not globally).
- The **tenant is derived from the authenticated session** (the user's membership in an org), never from a request body/query/header the client controls. If an API accepts an org id in the URL, verify the session user is a member of that org before doing anything.

## Enforcement on every read, write, and export

- Put tenant scoping in a single layer that cannot be forgotten:
  - **Postgres RLS** (`ENABLE ROW LEVEL SECURITY` + `CREATE POLICY tenant_isolation USING (tenant_id = current_setting('app.tenant_id')::uuid)`), with the connection setting `app.tenant_id` per request/transaction; app DB role is not superuser/bypassrls. Full RLS guide incl. Supabase `auth.uid()`, `anon`/`authenticated`/`service_role`, `with check`, Storage/Realtime, tests and pitfalls: [`../database/row-level-security.md`](../database/row-level-security.md).
  - Or a repository/data-access layer where every query builder injects `tenant_id = ?` and there is no raw "find by id" without scope.
  - Or Firestore/Supabase security rules / ORM global scopes — tested.
- **By-id lookups** always go through the scoped query: `findOne({ id, tenantId })`, not `findById(id)` then a permission check afterwards (still leaks existence/timing and easy to miss).
- **Every** read path is scoped: lists, detail, search, autocomplete, counts, aggregations, reports, CSV/PDF exports, file downloads, webhook subscriptions, API keys, audit logs, notifications.
- **Join paths** too: joining to a tenant-owned table must keep the tenant constraint (or join via the parent that is scoped); a join through a global table can leak other tenants' rows.
- Writes, updates, deletes: `UPDATE … WHERE id = ? AND tenant_id = ?` and check affected rows; never update by bare id. Bulk operations (delete all, reassign, import) re-verify tenant scope for every id.
- **Storage** (S3/Firebase Storage/blob): path prefix per tenant (`tenants/{tenant_id}/...`), download URLs signed server-side only after the same authorisation check; list operations scoped. Never rely on hard-to-guess object keys as security.
- **Caches, queues, search indexes, and analytics** carry tenant id in the key/index/document and are filtered on the way out (`jobs/README.md`).
- **LLM / external calls** sending tenant data (retrieval, prompts, embeddings) are scoped to that tenant's documents; caches for LLM responses keyed by tenant (`ai/llm-features.md`).

## Service roles, admin bypass, and privileged operations

- The normal application DB role has no `BYPASSRLS`, no table ownership that skips policies, and no broad grants. A separate restricted role is fine; **never** use the service/admin key in client or normal request paths.
- Service-role/admin access (migrations, support tooling, background jobs that legitimately cross tenants) is explicit, audited, and not reachable from user requests. Background workers set the tenant context per job/message.
- If admin tooling can see across tenants, it requires an admin role check on the server (not UI) and logs every access (who/what/when).
- Impersonation/support access requires explicit grant + audit trail; no silent "god mode" flags from query params.

## Testing cross-tenant isolation

Write explicit IDOR tests with two tenants (A and B) for every new resource/endpoint:

- A's session requesting B's object id → `404` (preferred, doesn't confirm existence) or `403`; never `200`.
- List/search endpoints only return A's rows even with B's filters injected.
- Update/delete on B's id → no rows affected / rejected; verify B's row unchanged afterwards.
- Export/download/report endpoints for A never include B's data (including via filter params or sort injection).
- File/object download URL for B's file rejected for A.
- A cannot create a record attributed to B by sending `tenant_id`/`org_id` in the body; the server ignores or rejects it.
- Admin/service path tests verify auth is required and logged.
- RLS policies: test with the app role directly (raw SQL/SDK) that no rows leak without a tenant context and that setting the wrong tenant id returns nothing.

## Checklist

- [ ] Tenancy model documented; every tenant-owned table has non-null indexed `tenant_id` with composite uniques.
- [ ] Tenant id derived from session/membership; client-supplied tenant/org ids validated against membership.
- [ ] Scoped data layer or RLS enforced for all reads/writes/deletes/exports/counts/joins; no unscoped `findById`.
- [ ] Storage paths tenant-prefixed; signed URLs issued only after authorisation.
- [ ] Caches, queues, search indexes, analytics, and LLM caches include tenant id.
- [ ] App role cannot bypass RLS; service/admin paths are explicit, server-checked, and audited.
- [ ] Cross-tenant tests (two tenants) for every resource and export path are part of the suite.
