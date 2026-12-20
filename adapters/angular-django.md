# Adapter: Angular + Django (DRF)

For projects with an Angular frontend and a Django / Django REST Framework backend (two deploys, one API contract).

Baseline standards still apply: `api/`, `api/versioning.md`, `security/`, `accessibility/`, `frontend/`, `i18n/`.

## Toolchain and commands

- **Frontend:** Node version pinned (`.nvmrc`/`engines`), the repo's package manager (`npm ci` vs `yarn --frozen-lockfile`), Angular CLI version from the repo. Commands: `ng build` (production config), `ng test` (or the repo's Vitest/Jest runner), `ng lint`, `ng e2e` if configured. Standalone components + signals are the modern default when the repo's Angular version supports them — don't mix NgModule style into a standalone codebase or vice versa.
- **Backend:** Python version pinned (`.python-version`/`pyproject.toml`), virtualenv or uv/poetry; commands: `python manage.py check`, `python manage.py makemigrations --check --dry-run`, `python manage.py migrate`, `python manage.py test` (or `pytest`), `ruff format --check`, `ruff check` (or `flake8`/`black` per repo), plus type check if used (`mypy`/`pyright`).

## API contract between the two

- DRF serializers are the contract; expose a schema (drf-spectacular `spectrum`/OpenAPI) and generate/validate TypeScript client types for Angular from it — don't hand-write duplicate interfaces that drift (`api/versioning.md`).
- Consistent error envelope on DRF (custom exception handler) and typed error handling in Angular (HttpInterceptor): map field errors to forms.
- Version the API path (`/api/v1/`); additive changes; deprecation headers per `api/versioning.md`.
- Auth between Angular and Django: session cookie + CSRF (Django's CSRF cookie `csrftoken` sent as `X-CSRFToken`) or JWT/OAuth with `Authorization` header (no CSRF needed) — pick per repo and document it; don't mix. Cookie auth requires CORS with `credentials: true`, explicit origins, and `SameSite` settings (`security/csrf.md`).
- Local dev: `localhost:4200` → API on `localhost:8000`; configure proxy/CORS in one place, and make sure production uses same-origin or the documented API base URL.

## Django / DRF specifics

- **Security defaults stay on:** `CsrfViewMiddleware`, `SecurityMiddleware` (HSTS/SSL redirect), `XFrameOptionsMiddleware`, `ALLOWED_HOSTS` explicit, `DEBUG = False` in prod, `SECRET_KEY` from env, `SECURE_PROXY_SSL_HEADER` only if behind a trusted proxy.
- **Permissions:** DRF `DEFAULT_PERMISSION_CLASSES = [IsAuthenticated]` by default (allow-list public endpoints), object-level permissions via `get_queryset()` scoped to the requesting user/tenant (`security/multi-tenancy.md`) — never `Model.objects.get(pk=...)` then a check after; use `get_object_or_404(self.get_queryset(), pk=...)`.
- Validation in serializers (`validate_*`) plus model constraints/DB constraints; `select_related`/`prefetch_related` to avoid N+1; pagination default + max; throttling (`DEFAULT_THROTTLE_CLASSES`/ScopedRateThrottle) for auth/expensive endpoints (`api/rate-limiting.md`).
- Transactions: `@transaction.atomic` for multi-step writes; `select_for_update()` for races; `F()` expressions for increments.
- Migrations: generated and committed; destructive/two-phase changes per `database/performance.md`; `makemigrations --check` in CI fails on missing migrations.
- Settings split by environment (`settings/base.py`, `prod.py`, `dev.py`) — no secrets in any settings file; `python-decouple`/env vars.
- Templates (if any server-rendered): autoescaping on; `|safe`/`mark_safe` only on sanitised content; CSRF token in forms.
- Tasks (Celery/ARQ) follow `jobs/README.md`: idempotent, retry with backoff, DLQ, graceful shutdown; don't run long work in request/response.
- Email: Django's email backends configured with SPF/DKIM-sending provider; templates include the compliance footer for promotional mail (`email/README.md`).
- Files/media: never serve `MEDIA_ROOT` directly from Django in production if avoidable; validate uploads (`security/file-uploads.md`), storage with tenant-scoped paths and signed URLs.
- Logging: `LOGGING` dict with JSON formatter, request/correlation id, no PII (`observability/README.md`); Django's server-error logs routed to the error tracker.

## Angular specifics

- **Zones/signals:** if the repo uses signals or zoneless change detection, don't introduce patterns that rely on implicit zone patching; use `OnPush` components; `async` pipe or `toSignal` over manual subscriptions; unsubscribe on destroy for anything manual.
- **HttpClient:** one API client service layer with base URL, interceptors (auth token/session, correlation id, error mapping); don't call `HttpClient` from components directly if a service exists; typed generics for responses from the generated contract.
- **Routing:** lazy-loaded feature routes, route guards for auth (functional guards), route resolvers for page data; query params for filters/tabs/pagination (`web/README.md` history rules).
- **Forms:** Reactive Forms with typed form groups; validators client-side + server errors mapped to controls; show errors next to fields, `aria-describedby`, on submit focus first invalid field (`accessibility/`).
- **Accessibility:** Angular CDK a11y (`cdkTrapFocus`, `cdkAriaDescriber`) or accessible primitives; semantic HTML in components, no `[innerHTML]` on untrusted content (Angular escapes by default — don't bypass with `bypassSecurityTrustHtml`).
- **i18n:** Angular i18n or the repo's chosen library (`i18next`/transloco); no hardcoded strings; locale formatting via `DatePipe`/`DecimalPipe` with locale data.
- **Perf:** budget config in `angular.json` enforced; lazy-load heavy libs; trackBy/track on loops; virtual scroll (`cdk-virtual-scroll-viewport`) for long lists (`frontend/performance.md`).
- **SSR/prerender:** if Angular Universal/prerender is configured, route metadata (`Title`/`Meta` services) set per route for OG/SEO (`frontend/seo.md`).

## Testing

- Django: unit tests for services/validators, DRF `APITestCase`/`APIClient` for auth/validation/permissions/status codes, `django.test.override_settings` for settings, `TransactionTestCase` where transactions matter; pytest-django if the repo uses pytest.
- Angular: Jasmine/Karma or Jest/Vitest per repo for unit tests, Component Harness + Testing Library style queries (`getByRole`) where available; Playwright/Cypress E2E for critical journeys (`testing/browser-e2e.md`); contract test that generated TS types match OpenAPI schema.

## Top pitfalls for agents

1. `queryset.get(pk=...)` unscoped → IDOR; always scope `get_queryset()` by user/tenant.
2. N+1 queries from missing `select_related`/`prefetch_related`.
3. Forgetting CSRF on cookie-auth Angular POSTs (missing `withCredentials` + `X-CSRFToken`) or opening CORS to `*` with credentials.
4. `DEBUG=True`/`ALLOWED_HOSTS=['*']`/secret in settings.
5. Editing generated migration or skipping `--check` in CI.
6. Hand-written TS interfaces drifting from DRF serializers instead of generating from the schema.
7. Hardcoded strings in templates; bypassing Angular escaping/`DomSanitizer` on user content.
