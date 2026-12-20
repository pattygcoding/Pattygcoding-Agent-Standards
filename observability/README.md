# Observability, Logging, and Telemetry

You cannot fix what you cannot see. This covers structured logs, request correlation, redaction, metrics, alerts, and error reporting for apps, APIs, bots, and background workers.

**Enforcement:** `ci` / `review`.

## Structured logs

- **Log as structured events, not prose.** JSON (or key=value) with stable field names: `level`, `time` (ISO 8601 UTC), `msg`, `service`, `env`, `request_id`/`correlation_id`, `user_id` (internal, non-PII), `route`, `method`, `status`, `duration_ms`, `error.code`.
- **Request/correlation IDs:** generate or accept a per-request id at the edge, return it in the response (`X-Request-Id`), propagate it through async jobs and downstream calls, and include it in every log line and error report from that request. This is what lets you join a user report to a log line to an upstream call.
- **Log levels mean something:** `error` = broken/needs attention, `warn` = degraded but handled, `info` = state changes/startup/shutdown, `debug` = dev only. Don't log at `error` for expected validation failures; don't log at `info` on every tight-loop iteration.
- **No secrets or PII in logs:** never log passwords, tokens, Authorization/Cookie headers, API keys, full card numbers, full request bodies from auth/checkout endpoints, email bodies, or raw user content that isn't needed. Redact centrally with an allow-list (or a redaction helper) rather than trusting every call site. Emails: hash or mask (`a***@example.com`); IPs stay only as long as needed.
- **No `console.log` in committed production code.** Use the repo logger (or a tiny wrapper) with levels; development-only debug statements are removed before commit.
- **Never log and throw the same error silently in a catch**; if you log an error, include stack/cause and rethrow or return a structured error.

## CI guardrails for logging

- Lint rule / policy script fails on `console.log`/`print(` in source directories (allow explicit debug namespaces or test files).
- Secret-scanning check on the diff (gitleaks/trufflehog or a pattern check) fails the build on token-like strings.
- Tests can assert the logger redacts known-sensitive fields.

## Metrics and SLOs

- Emit counters/histograms for: request rate, error rate by status class, latency (p50/p95/p99), queue depth/age, job failures, external dependency latency/error rate, rate-limit rejections, auth failures.
- Define **SLOs for user-facing paths** (e.g. "95% of API requests < 400ms", "99.5% success over 30 days", "import job completes < 60s for 1k rows"). Metrics exist so you can see whether you're meeting them.
- Keep cardinality bounded: never use user ids, emails, full URLs, or raw error messages as metric label values. Use route templates (`/api/projects/:id`) and error codes.

## Alerts and error budgets

- **Alert on symptoms users feel** — error-rate/latency SLO burn, 5xx spikes, queue backlog age, failed payment webhooks, auth error spikes, disk/DB saturation — not on every individual error line.
- **Error budget:** if the SLO is burning faster than the budget, freeze feature work and fix reliability; state this in the ops runbook (`ops/README.md`).
- Every alert has a runbook link, a clear owner, and a "what to do first" line. Alerts that nobody acts on are noise — delete or fix them.
- Route unhandled exceptions (server and client) to an error tracker with release/version, request id, and redacted context; dedupe by fingerprint.

## Tracing and health

- Add distributed tracing when there are 2+ services or queues: trace id propagated via W3C `traceparent`, spans for DB, external HTTP, queue publish/consume.
- Liveness vs readiness: `/healthz` (process alive) and `/readyz` (dependencies usable). Don't put auth or heavy checks on the liveness probe.
- Log startup configuration (non-secret) and shutdown reason; graceful shutdown drains in-flight work (`jobs/README.md`).

## Log retention and access

- Set retention per environment (e.g. dev 7 days, prod 30–90 days) per policy; logs are internal data, access-restricted.
- Don't rely on logs as the audit trail for money/security events — those are explicit append-only records (`payments/README.md`, `security/README.md`).
- In the browser: send unhandled errors to the error tracker with a redacted breadcrumb trail (no tokens/PII), never log secrets in `console`.

## Anti-patterns

- `console.log("here")` and print-debugging left in diffs.
- Logging whole request objects or headers.
- Using user-supplied strings as metric labels (cardinality explosion; cost).
- Catching an error only to log it and continue as if nothing happened.
- Alerts with no action / alert fatigue.
- Health checks that report healthy while the DB is down.

## Checklist

- [ ] Every request has a correlation id, returned in headers and present in logs/error reports.
- [ ] Logs are structured JSON with stable fields and meaningful levels.
- [ ] Redaction helper/allow-list; no tokens, passwords, PII, or raw bodies in logs/errors.
- [ ] No `console.log`/`print` in committed source; CI policy/lint enforces it.
- [ ] Metrics for traffic, errors, latency, queues, dependencies with bounded labels.
- [ ] User-facing SLOs + alerts on symptoms with runbooks; error budget rule stated.
- [ ] Error tracker wired for server and client with release + request id + redaction.
- [ ] Health/readiness endpoints implemented; graceful shutdown logs reason.
