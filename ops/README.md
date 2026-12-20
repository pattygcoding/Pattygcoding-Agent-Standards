# Operations: Incident Response, Rollback, and Kill Switches

What to do when production is broken — and the switches that need to exist before it is.

**Enforcement:** `manual` (runbooks) / `review` (the controls they rely on).

## Feature flags and kill switches

- Any risky or expensive capability ships behind a **flag/switch** that can be turned off without a deploy: LLM features, imports/exports, new checkout flow, background jobs, third-party integrations, email sending, new UI surfaces.
- Flag storage: config/env/service (e.g. DB-backed config, provider like LaunchDarkly/Unleash, or env vars with a config service). Reading must be cheap and cached; flipping must not require a build.
- **Fail-safe default:** if the flag store is unreachable, choose the safe state per flag (usually OFF for new/risky features, ON for critical existing paths) and document it.
- Kill switches for external dependencies: disable the provider call and show a graceful UI state (`frontend/README.md` error states).
- Flags are temporary: each has an owner, a removal ticket, and is cleaned up once fully rolled out — dead flags are tech debt (`ai/pitfalls.md` over-engineering).
- Admin toggles are server-checked admin-only, audited (who flipped what when), and never reachable from normal user sessions (`security/multi-tenancy.md`).

## Rollback vs forward-fix

Decide fast using these criteria:

- **Rollback (redeploy previous version / revert the commit)** when: the release broke something user-facing, data wasn't migrated destructively, and the previous version is still compatible with the current schema/state. Typical: broken UI route, bad config, regression in behaviour.
- **Forward-fix (small patch forward)** when: the fix is small, obvious, and faster than a revert; or the rollback itself would break because of a schema/config change (expand/contract has already moved past).
- **Never roll back** across a destructive migration or a payment/ledger state change — design deploys so that schema changes are expand/contract (`database/performance.md`) and code rollback stays safe.
- Rollback procedure must be written down per repo: which command (revert commit + push / re-deploy previous build / toggle flag / revert `gh-pages` deploy), who can run it, and how to verify it worked (check the live URL/assets, not just the command exit code).
- Verify rollback itself periodically (a rollback path never exercised is broken).

## Incident response playbook

When something is broken in production:

1. **Detect/confirm** — alert fires or a user reports; check monitoring (error rate, latency, queue age, live site) and the latest deploys/flags/config changes. Correlate with the change log (who deployed what, when).
2. **Mitigate first, debug second** — stop the bleeding: flip the kill switch, roll back, disable the failing job, throttle/block the offending path, or restore from backup. Restoring service beats a perfect root cause.
3. **Communicate** — quick status message to affected users/stakeholders (what's affected, what we're doing, next update time). Use a status page for public-facing outages if available.
4. **Investigate** — with mitigation in place, use logs/traces (`observability/README.md`) and a consistent request id to find the cause; preserve evidence (raw events, logs, the failing fixture) before cleanup.
5. **Fix and verify** — deploy the fix through the normal path; verify on the live system with a real check (not just CI green). Watch metrics for recurrence.
6. **Postmortem** — see template below. Blameless, factual, with actions that have owners and dates.

## Postmortem template

```markdown
# Incident: <short title>
- Date/time (UTC), duration, severity, affected surfaces
- Impact: who/what was affected (users, data, money, availability), how many
- Timeline: detection, mitigation, resolution (with timestamps and links to commits/flags/alerts)
- Root cause: technical cause + contributing factors (why wasn't it caught? what made it worse?)
- Detection: how did we find out? Could it be faster?
- Response: what went well / what slowed us down
- What fixed it (mitigation + permanent fix)
- Action items: [ ] owner — task — due date (include tests/monitors/flags that prevent recurrence)
- Links: incident channel, dashboards, traces, PRs, related docs
```

- Store postmortems in the repo (`docs/incidents/`) or the team wiki; reference them from the relevant code where a guard was added.
- Every action item gets an owner and a date; review open items in `weekly-review-planning` style catch-ups. An incident without a follow-up test/monitor/flag fix is likely to recur.

## Customer/user communications

- Templates for: investigating, mitigated, resolved, and (if data was affected) data-incident notice.
- Facts only — what happened, what's affected, what users should do, when the next update comes. No blaming, no speculation.
- If personal data may have been exposed: notify per legal/contractual timelines, involve the data-protection process (`privacy/README.md`), preserve evidence.

## Backups, restores, and drills

- Backups automated and monitored (`database/README.md`); restore procedure written and **test-restored on a schedule** (a backup never restored is not a backup).
- Document RPO/RTO expectations per project (even informally: "daily DB backup, restore within an hour").
- Credentials/keys rotation procedure for exposed secrets (`security/README.md`): revoke, rotate, redeploy, audit usage.

## Runbook essentials per repo (keep in README/docs)

- How to deploy and how to roll back (commands/paths).
- Where logs/metrics/errors live and how to query them by request id.
- Where the kill switches are and what each controls.
- Who to contact/escalate to; on-call expectations if any.
- Where the secrets are stored and how to rotate the critical ones.
- Known failure modes and their first response (e.g. "queue backlog → scale workers", "provider 429 → enable cache flag").

## Checklist

- [ ] Risky features behind flags/kill switches with documented fail-safe defaults and owners/expiry.
- [ ] Rollback path written down and exercised; expand/contract keeps rollback safe.
- [ ] Detection: alerts + dashboards with request ids; known deploy/change log.
- [ ] Playbook followed: mitigate → communicate → investigate → fix → verify → postmortem.
- [ ] Postmortem template used; actions have owners/dates and produce tests/monitors/flags.
- [ ] User comms templates ready; data-incident path defined.
- [ ] Backups restore-tested; secret rotation procedure documented.
- [ ] Repo runbook has deploy/rollback, observability links, switches, contacts.
