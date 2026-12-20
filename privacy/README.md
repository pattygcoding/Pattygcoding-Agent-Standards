# Privacy, Consent, and Data Retention

Rules for handling personal data in apps, marketing sites, analytics, and bots: collect the minimum, get consent where required, honour user rights, and delete on schedule.

**Enforcement:** `review` / `manual` (plus `test` for DSAR/retention hooks).

## Data minimisation and inventory

- Collect only what the feature needs. Every field asks: why do we need this, how long do we keep it, who can see it?
- Keep a **PII inventory** in the repo (docs table): field → purpose → storage location → retention → who/what accesses it → lawful basis/consent source. Update it when adding a field/tracker.
- Don't collect sensitive data (health, government IDs, precise location, biometrics) unless the product explicitly requires it and it's justified.
- Prefer opaque identifiers; hash or pseudonymise where the raw value isn't needed (e.g. analytics user ids, suppression list keeps hash).

## Consent and tracking

- **No non-essential cookies/trackers before consent** where consent is required (EU/UK — ePrivacy/GDPR; plus California opt-out rules). Essential (session, CSRF, load-balancing) cookies need no consent but should be listed.
- Only load analytics/marketing tags (Google Analytics, pixels, heatmaps, ad tags) **after** the user opts in — gate the script injection itself, not just a config flag.
- Consent banner: reject-all as easy as accept-all (no dark patterns: no pre-ticked boxes, no hidden "manage", no "legitimate interest" trickery for optional trackers); remember the choice; allow changing it later (footer link "Cookie settings/Privacy").
- Store consent records: what was consented (categories), timestamp, version of the policy, and source; withdrawing consent stops the trackers on next load and at minimum at next visit.
- Server-side: don't set tracking cookies from responses before consent; analytics events carry no PII (see `observability/README.md`).
- **Email/SMS consent rules live in `email/README.md` (opt-in, unsubscribe, suppression).**
- **Email deliverability & link-scanner edge cases:** SPF/DKIM/DMARC, bounce/complaint webhooks, and one-time tokens that mail scanners pre-click — see [`web/README.md`](../web/README.md) §7.
- Logs/LLM features: personal data in prompts/retrieval is data-processing — keep within the same minimisation/retention rules; don't send PII to third-party LLM providers beyond what the feature requires; document processors.

## Third-party processors

- Keep a list of processors (hosting, DB, email, payments, analytics, error tracking, LLM providers) in the privacy doc: what data each receives, region, retention, DPA in place. Adding a processor is a change to that list.
- Don't embed third-party scripts that receive more data than the feature needs (e.g. full URL with tokens in referrer — set `Referrer-Policy` and strip sensitive query params before analytics; see `security/README.md` headers).
- Data residency: know where data is stored/processed if the product promises a region.

## User rights hooks (DSAR: access, export, delete)

- **Export (data subject access):** an endpoint/script that assembles all data for a user (account, content, settings, uploads list, email subscription state) as a machine-readable bundle (JSON/CSV/ZIP). Reuse the tenant-scoped query layer (`security/multi-tenancy.md`) so it only returns that user's data and requires authentication.
- **Delete (erasure):** a real delete path that removes or anonymises personal data across the primary DB, caches, search indexes, object storage, analytics identifiers, email lists (keep suppressed hash if legally required), and backups per policy. Soft-delete ≠ erasure unless documented with a purge schedule.
- Delete/export actions are authenticated, rate-limited, logged (who/when, not the data), and confirmed in the UI with a clear explanation of what will happen.
- Account deletion is a workflow with status (requested → processed) so it can be verified; cascading deletes tested.
- Handle related records: sessions/tokens revoked, API keys removed, webhooks deleted, subscriptions cancelled via provider (see `payments/README.md`).

## Retention and deletion TTLs

- Every data category has a **retention period** in the inventory: e.g. logs 30–90 days, analytics events 14 months, uploads until deleted by user + 30-day purge, backups 30 days, support emails 24 months, marketing suppression retained while suppression obligation exists.
- Implement retention with scheduled purge jobs (`jobs/README.md`) documented and monitored; verify deletion actually happened and count what was purged.
- Backups: documented retention; deletion from backups happens by expiry (and a documented restore-then-purge procedure if required).
- Temp files, upload caches, and error-tracker payloads (PII) have short TTLs or are redacted before storage.
- Don't keep data "just in case"; stale exports/snapshots containing PII are deleted on schedule.

## Security overlap

- Encryption in transit/at rest for personal data; access to PII restricted to roles that need it (least privilege); no PII in logs/traces/URLs (see `observability/README.md`, `security/README.md`).
- Breach readiness: know who can export/delete and how to revoke keys (`ops/README.md`).
- Children/age: don't knowingly collect data from children without the required parental consent flow if the product targets them.

## Tests and checks

- DSAR export includes all and only the user's data (test with two users).
- Delete removes/anonymises across DB, cache, storage, search; deleted user's login/session invalidated; related rows handled.
- Consent gate: tag scripts don't load before consent in a browser test; reject-all prevents them; consent remembered.
- Retention job purges records older than TTL and leaves newer ones.
- No PII in logs test (sample payloads) or lint redaction check.

## Checklist

- [ ] PII inventory kept; new fields/trackers update it; data minimised/pseudonymised.
- [ ] Consent gate on non-essential trackers; reject as easy as accept; choice remembered/changeable; consent records stored.
- [ ] Processor list + regions up to date; referrer/privacy headers set; no PII to analytics/logs.
- [ ] DSAR export endpoint authenticated and scoped; delete path real (DB, cache, storage, search, email, backups per policy) and tested.
- [ ] Retention TTL per data category with monitored purge jobs; backups retention documented.
- [ ] Privacy page/footer link reachable; contact path for requests.
- [ ] Tests cover export scope, deletion cascade, consent gating, retention purge, PII redaction.
