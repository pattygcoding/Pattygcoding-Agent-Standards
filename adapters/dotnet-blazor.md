# Adapter: .NET, ASP.NET Core, and Blazor

For C#/.NET services, APIs, and Blazor (WASM or Server) frontends.

Baseline standards still apply: `security/`, `api/`, `observability/`, `testing/`, `git-and-ci/`.

## Toolchain and commands

- Pin the SDK in `global.json`; target framework explicit in every `.csproj` (e.g. `net9.0`/`net10.0` — use what the repo targets, don't upgrade casually).
- `dotnet restore` (locked mode where available), `dotnet build -c Release`, `dotnet test`, `dotnet format --verify-no-changes`, analyzer warnings as errors in CI (`TreatWarningsAsErrors` or `-warnaserror`).
- EF Core: `dotnet ef migrations add <Name>` / `dotnet ef database update`; migrations committed. For production, generate idempotent SQL scripts (`dotnet ef migrations script --idempotent`) or run via a migration job, not app startup in production unless the repo already does.
- Blazor WASM publish: `dotnet publish -c Release`; note trimming/AOT settings and publish size.

## Project layout and conventions

- Solution layout: `<Product>.Api`, `<Product>.Domain`/`.Core`, `<Product>.Infrastructure`, `<Product>.Tests` (+ `<Product>.Web` for Blazor). Feature folders inside Api/Web (`Features/Credits/...`) over technical-layer sprawl.
- Nullable reference types enabled; no `!` (null-forgiving) sprinkled to silence warnings — handle null properly.
- `async`/`await` all the way: never `.Result`/`.Wait()` (deadlocks in ASP.NET), pass `CancellationToken` to EF/HTTP calls.
- DTOs ≠ EF entities; map explicitly (no over-posting from request bodies — bind to request DTOs/records, validate with DataAnnotations/FluentValidation).
- JSON: `System.Text.Json` with consistent options (`JsonSerializerDefaults.Web`, camelCase, enums as strings where the API contract says so); no `Newtonsoft` in new code unless the repo already uses it.
- Dependency injection via constructor; no service locator (`IServiceProvider.GetService` in logic); scoped vs singleton lifetimes respected (don't inject scoped DbContext into singleton — use `IServiceScopeFactory` in background services).

## Security specifics

- **CSRF:** ASP.NET Core antiforgery for cookie-auth forms/API (`[ValidateAntiForgeryToken]` / `AutoValidateAntiforgeryTokenAttribute`, `@Html.AntiForgeryToken()`); API controllers with JWT Bearer don't need it. Don't disable globally.
- **Auth:** ASP.NET Core Identity or the provider SDK; `[Authorize]` on controllers/pages by default plus per-resource ownership checks (policies/requirements, resource-based `IAuthorizationService`). Never trust role/tenant id from query/body (`security/multi-tenancy.md`).
- **CORS:** named policies with explicit origins/methods/headers; `AllowCredentials` only with explicit origins.
- **Headers:** security headers middleware/HSTS; `UseHttpsRedirection`; don't expose developer exception page in production (`UseDeveloperExceptionPage` dev only).
- Validation: request DTO validation + server-side domain checks; never rely on Blazor client validation alone.
- Secrets: `dotnet user-secrets` in dev, environment/secret manager in prod — nothing in `appsettings*.json` committed.

## Blazor specifics

- **Blazor Server:** state on the server per circuit — don't store large objects per circuit; handle `Dispose` for subscriptions/timers; authorize components with `<AuthorizeView>`/`[Authorize]`; never send secrets to the client.
- **Blazor WASM:** everything client-side is public — no secrets; prerendering vs interactive render modes understood before adding auth; keep initial payload small (trim, AOT only where needed); lazy-load routes.
- Accessibility: use semantic HTML in components, `@bind` inputs with labels, focus management, no `<div onclick>`; follow `accessibility/`.
- JS interop kept minimal and isolated in a service (`IJSRuntime`), never sprinkled inline.

## Data and reliability

- EF Core queries: `AsNoTracking()` for reads, projection to DTOs (no tracking entities serialized), explicit `OrderBy` before pagination, no client-side evaluation of filters (`database/performance.md`).
- Transactions for multi-step invariants; concurrency tokens (`[Timestamp]`/`IsConcurrencyToken`) for edits.
- HTTP clients via `IHttpClientFactory` with timeout + retry (`Microsoft.Extensions.Http.Resilience`/Polly) for transient failures only.
- Background work: `IHostedService`/`BackgroundService` with cancellation, scoped service creation per iteration, bounded concurrency, and observability (`jobs/README.md`).

## Testing

- xUnit (or the repo's framework) with `WebApplicationFactory<Program>` integration tests for APIs (auth, validation, status codes, error envelope).
- EF Core with SQLite-in-memory for unit tests or Testcontainers for real provider behaviour (migrations/constraints); avoid EF InMemory provider for tests that rely on relational behaviour.
- `bUnit` for Blazor component tests; Playwright for E2E critical journeys (`testing/browser-e2e.md`).
- Test direction: Domain logic pure unit tests; Api integration tests via `WebApplicationFactory`; migrations tested against a real DB.

## Top pitfalls for agents

1. `.Result`/`.Wait()` causing deadlocks; missing `CancellationToken`.
2. Over-posting EF entities directly from request bodies.
3. Injecting a scoped `DbContext` into a singleton / background service.
4. Ignoring nullability warnings with `!` instead of handling nulls.
5. Forgetting antiforgery validation on new cookie-auth forms/endpoints.
6. Adding a package that fights the existing JSON/auth/EF stack (Newtonsoft vs System.Text.Json, duplicate auth handlers).
7. Generated migration reviewed without lock/backfill implications (`database/performance.md`).
