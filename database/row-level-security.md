# Row Level Security (Postgres / Supabase)

How to design, write, test, and deploy Row Level Security so a client or server bug can't read or write another user's/tenant's rows — Postgres RLS rules with Supabase-specific guidance (auth schema, `anon`/`authenticated`/`service_role`, Storage, Realtime, Edge Functions). Companion to [`../security/multi-tenancy.md`](../security/multi-tenancy.md) (tenant isolation) and [`README.md`](README.md) (schema/migrations).

**Enforcement:** `test` / `ci` (policy lint + access tests) / `review`.

## What RLS is and what it is not

- RLS adds `USING`/`WITH CHECK` predicates to every query on a table for every role it applies to. It is **defence in depth** behind your API's own ownership checks — not a substitute for server-side authz, and it doesn't protect you if the client holds a role that bypasses it.
- **Bypassed by design:** table owners, roles with `BYPASSRLS`/superuser, and (in Supabase) the `service_role` JWT. RLS protects `anon` and `authenticated` requests through PostgREST/the client SDK, plus any custom role that doesn't have `BYPASSRLS`. If your app talks to Supabase **entirely via the server** with one owner/service-role connection, RLS never fires — you must enforce ownership in SQL/your API and test that; RLS becomes relevant the moment a browser/app uses the anon key + user JWT, Storage, Realtime, or Edge Functions with the caller's JWT.
- **RLS does not hide existence of tables/columns** — grants do. Revoke `SELECT` on internal tables from `anon`/`authenticated`; don't expose tables you don't intend via PostgREST — check the exposed schema list in `supabase/config.toml`/API settings and keep `auth`/internal schemas out of it.

## Default-deny setup (every new table, no exceptions)

```sql
-- 1) Enable RLS. A table with RLS enabled and NO policies denies all
--    non-bypass access ("default deny"). That is the baseline.
alter table public.estimates enable row level security;

-- 2) Explicit grants: Supabase grants anon/authenticated broadly by default
--    in the public schema (historically via default privileges). Grant only what you need.
revoke all on table public.estimates from anon, authenticated;
grant select, insert, update, delete on table public.estimates to authenticated;
revoke insert, update, delete on table public.estimates from anon;
```

- **Every migration that creates a table must `enable row level security` in the same migration** — plus policies in the same PR. A table without RLS is a failing review/CI item. Use a migration-time check/test (`select tablename from pg_tables where schemaname='public' and rowsecurity=false`).
- **Do not use `FORCE ROW LEVEL SECURITY`** unless you understand it (it makes RLS apply to the table owner too, breaking typical server paths); prefer keeping the owner role strictly server-side and never shipping its key to clients.
- **`bypassrls` roles:** only the owner/service role; never grant it to app roles; check `select rolname from pg_roles where rolbypassrls` in review. Server routes that need cross-tenant access use an explicit, audited server-only path, never the user's JWT.
- **Views bypass RLS** — a view runs as its owner (security definer behavior by default) and can leak rows. On Postgres 15+ set `ALTER VIEW ... SET (security_invoker = true);` on every view exposed to clients (and views on views), or grant the underlying tables only through RLS-respecting views. `SECURITY DEFINER` functions need `set search_path` and careful `USING` checks — avoid them on client-callable paths.
- **Functions/triggers:** `SECURITY DEFINER` functions run as the owner and can bypass RLS for their body — treat them as privileged code: pin `search_path`, validate caller (`auth.uid()`), and never let them accept arbitrary table/column names. Prefer `security invoker` functions and RPCs that go through RLS or explicitly check `auth.uid()`.

## Identity in policies (Supabase and generic Postgres)

Supabase exposes the JWT to PostgREST as `auth.uid()` / `auth.jwt()` / `request.jwt.claims` (Postgres role `authenticated`, with `anon` for anonymous requests):

```sql
-- owner-only rows
create policy "estimates_select_own"
  on public.estimates for select
  to authenticated
  using (user_id = (select auth.uid()));

create policy "estimates_insert_own"
  on public.estimates for insert
  to authenticated
  with check (user_id = (select auth.uid()));

create policy "estimates_update_own"
  on public.estimates for update
  to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));   -- prevent re-assigning to someone else

create policy "estimates_delete_own"
  on public.estimates for delete
  to authenticated
  using (user_id = (select auth.uid()));
```

Key rules:

- **Wrap `auth.uid()` in `(select auth.uid())`** (or a scalar subquery) so Postgres evaluates it once per query (initplan) instead of per row — a substantial performance difference on tables of any size. Same for `auth.jwt()` and `current_setting`.
- **`USING` filters rows visible/changed; `WITH CHECK` validates new row values.** `INSERT` needs `WITH CHECK`; `UPDATE`/`DELETE` need `USING` and `UPDATE` needs `WITH CHECK` or a user can move a row to another owner. Omitting `WITH CHECK` on UPDATE is a classic cross-tenant write hole.
- **Don't rely on `user_metadata`** in `auth.jwt()` (`raw_user_meta_data`) for authorization — users can update their own user metadata in Supabase Auth. Use `app_metadata`/`raw_app_meta_data` (server-set) or a lookup table/claim you control; `tenant_id`/`role` claims must come from server-controlled data, not client-supplied fields.
- **`current_setting('app.user_id', true)`** for non-Supabase Postgres (set per transaction with `set_config('app.user_id', $1, true)` / `SET LOCAL`) — same rules apply; a missing setting must yield NULL → no rows, never a default that matches everything. Never build policies as `user_id::text = current_setting('app.user_id')` without handling the empty-string case (cast errors/deny).
- **Anonymous requests:** `to anon` policies only for genuinely public data (published posts, catalogue); never a blanket `using (true)` for the whole table. If you don't want anonymous access, don't grant `anon` anything (and verify PostgREST returns permission denied).
- **New row ownership:** policies that only check `using (...)` on UPDATE/INSERT without `with check` and vice-versa; also remember child tables (e.g. `estimate_items`) need their own RLS (via `exists (select 1 from estimates e where e.id = estimate_id and e.user_id = auth.uid())`) — RLS doesn't inherit through foreign keys. Index the columns used in policies (`user_id`, `org_id`, `estimate_id`)
  so policy checks don't force seq scans.
- **Soft deletes / statuses:** include them in policies (`deleted_at is null`) so trashed rows aren't readable via the API; audit columns (`created_by`, `updated_at`) don't need a policy but don't let clients set privileged columns like `role`, `plan`, `credits`, `is_admin` — restrict via column grants or a trigger/RPC, because `WITH CHECK (user_id = auth.uid())` alone still lets a user set `is_admin=true` on their own insert unless that column is checked/revoked.
- **`ON CONFLICT` / `upsert` / `RETURNING`:** all run under RLS; upsert needs insert+update policies and returns only rows the caller can see — test account for this.
- **Role/table privilege layering:** grants first (role may touch the table), then RLS (which rows). Revoke on `anon`/`authenticated` by default; grant per-command (`select`/`insert`/`update`/`delete` separate), and consider column-level grants for sensitive columns (`credits`, `role`, `paddle_subscription_id`).
- **Admin/staff access** uses a separate policy path (`exists (select 1 from org_members where ... and role='admin')` or a server-only service-role call), not a user-editable JWT claim.

## Supabase specifics

- **Server-side access (Express + `pg`, like takeoff-engine-backend):** if the API connects as the Postgres owner/service role, RLS is bypassed — your SQL `WHERE user_id = $1` and `roleAuth` middleware are the enforcement (and must be tested per `security/multi-tenancy.md`). If you want RLS to be the last line even for server queries, connect as a dedicated non-owner role, set `app.user_id`/`request.jwt.claims` per transaction (`SET LOCAL role authenticated; SELECT set_config('request.jwt.claims', $json, true);`) or issue Supabase client queries with the user's JWT — then test that the server path works under RLS and no service-role key leaks (`SUPABASE_SERVICE_ROLE_KEY` server env only, never `VITE_*`).
- **Supabase client SDK from the browser/app:** uses the anon key + the user's access token → `authenticated` role; every table it touches must have RLS + policies. Don't expose tables that are only meant for server use by forgetting to revoke grants.
- **Storage:** bucket objects are protected by Storage RLS policies on `storage.objects` (`select`/`insert`/`update`/`delete`), keyed on `bucket_id` and path prefix — write policies such as `(storage.foldername(name))[1] = (select auth.uid())::text` and `bucket_id = 'estimates'`. Private buckets + signed URLs for anything sensitive; never rely on unguessable paths. Uploads check MIME/size at the API/Storage policy level (`security/file-uploads.md`).
- **Realtime:** Postgres Realtime respects RLS for `postgres_changes` — but only if the table has RLS with policies for the subscribing role; also restrict which tables are in the `supabase_realtime` publication and consider private channels + authorization (`realtime.messages` policies). Don't publish `public.estimates` to Realtime without RLS.
- **Edge Functions / RPC:** functions called with the user's JWT run as `authenticated`; `service_role` only inside the function when explicitly needed and after checking `auth.getUser()` — never accept a client-supplied user id as authoritative. Deno functions: verify the JWT (`supabase.auth.getUser(jwt)`), not `getSession`.
- **Auth settings:** email confirmation, secure JWT secret, short-lived access tokens checked on server ops, `auth.users` is not exposed via PostgREST (keep it out of exposed schemas); `profiles`/`public.users` mirror must not be insertable without `id = auth.uid()`.
- **Migrations:** keep RLS changes in SQL migrations (`supabase/migrations/*.sql`), not dashboard-only edits; enable RLS + policies in the same migration that creates the table; when adding a column with authorization meaning, update policies + tests in the same PR. `supabase db diff`/`migration new` output reviewed like code.
- **Service-role leaks:** check the client bundle (`VITE_*`, `NEXT_PUBLIC_*`), mobile apps, and logs for `service_role`/`SUPABASE_SERVICE_ROLE_KEY`; a shipped service key means all RLS is moot (rotate and audit).

## Testing (required — RLS bugs are invisible until exploited)

- **Migration lint test:** fail if any `public` table has `rowsecurity = false` or no policy (except an explicit allowlist like spatial_ref_sys, migration metadata).
- **Policy tests against a real Postgres (PGlite/`supabase db` local) with real roles:** connect as `authenticated` with a test JWT/claims for user A and user B; assert A cannot select/update/delete B's rows, cannot insert a row owned by B, cannot move a row to B via UPDATE, cannot set privileged columns (`role`, `credits`, `plan`), gets empty results (not errors with data) on cross-user reads; `anon` sees only public tables/rows and is denied writes; missing/empty `app.user_id` returns zero rows (no fallback match); service/owner path tested separately with explicit checks.
- **Child tables, views, upsert, RETURNING, Storage, Realtime:** each covered by at least one test; views under `security_invoker` tested with user roles; `ON CONFLICT` upsert does not update another user's row.
- **Policy/column audit:** enumerate `pg_policies` per table in review (or a script in CI) — every policy has `to` role, no `using (true)` on private tenants, every UPDATE policy has `with check`, every INSERT policy has `with check`.
- **Negative tests are the ones that matter:** a test that only proves the owner can read their row passes on a completely unprotected table. Add `tests` that would fail if RLS were disabled (e.g. select as user B).
- **Browser E2E for Supabase-client features:** a second signed-in user must not see the first user's data in the network tab; signed-out user gets no data; direct REST call with the anon key returns `[]`/error.

## Common RLS pitfalls

- Table created in a migration without RLS (Postgres default is off) — instantly readable by `authenticated`/`anon` through PostgREST even if your UI never queries it directly.
- Policy written with `using (user_id = auth.uid())` on SELECT only — INSERT/UPDATE/DELETE get their own commands; `for all` must include `with check`.
- `user_metadata`/client-supplied `tenant_id` trusted in policies; app_metadata/claims never refreshed after a role change (re-verify on server for sensitive ops).
- Service-role key in a `VITE_*`/`NEXT_PUBLIC_*` var or mobile bundle — RLS completely bypassed.
- Views / `SECURITY DEFINER` functions / RPCs bypassing RLS, or `search_path` hijack; `security_invoker` missing on Postgres 15+ views.
- Child tables/joins without their own policies; FK cascade exposing other users' rows.
- `current_setting('app.user_id', true)` unset → `NULL` compares false (good) vs `''` matching default/empty values (bad); using `::uuid` cast on an empty string raising errors instead of returning no rows.
- Policies evaluated per row calling `auth.uid()`/`auth.jwt()` uncached — slow at scale; wrap in `(select ...)` and index predicate columns.
- RLS enabled but `grant all` still on anon/authenticated — the role can touch tables; grants are the first gate.
- Dashboard-only policy edits drifting from migrations; policy tests that run as owner/superuser and prove nothing.
- Realtime publication publishing tenant tables with no RLS; Storage buckets public when the data isn't.
- Assuming RLS protects server code using the owner connection — it doesn't; write and test the `WHERE user_id = ...`/authorization checks in that path.
- Exporting/aggregating counts without RLS-scoped views; `count(*)` extending beyond the caller's rows.

## Checklist

- [ ] Every new table enables RLS in the same migration + policies for the exact `to` roles/commands; no policy-less tables in `public` (CI/migration test enforces).
- [ ] Grants revoked/limited per command and column for `anon`/`authenticated`; only server roles have `bypassrls`/ownership; service-role key server-only and never in a client bundle.
- [ ] Policies use `(select auth.uid())`/`app_metadata`-derived claims (never client-editable `user_metadata` or body-supplied ids); INSERT `with check`, UPDATE `using` + `with check`, DELETE `using`, SELECT `using`.
- [ ] Child tables, views (`security_invoker`), functions/RPCs (`security definer` only when necessary + pinned `search_path`), Storage buckets, Realtime publications all have their own access rules.
- [ ] Sensitive columns (`role`, `plan`, `credits`, `is_admin`, subscription ids) cannot be set by clients even on their own rows.
- [ ] Tests as `anon`, user A, user B, missing-claim, and owner/server path prove cross-user reads/writes/moves/upserts fail (and would fail if RLS were disabled); browser E2E second-user check done.
- [ ] Policies/migrations in repo (no dashboard-only drift); predicate columns indexed; policy performance checked with EXPLAIN on a realistic dataset.
- [ ] RLS changes in every PR that adds a table, a view, a Storage policy, or an auth-relevant column; server-role paths keep their own ownership checks + tests.
