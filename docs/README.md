# Documentation, Comments, and Decision Records

Code is read far more often than written. These rules cover READMEs, comments/docstrings, changelogs, and architecture decision records so the next human or agent can pick up a repo without archaeology.

> For wording style (banned AI phrases, replacements, examples across docs/commits/PRs/errors) see [`../writing/README.md`](../writing/README.md).

**Enforcement:** `review`.

## README rules

Every repo has a README that lets someone go from clone to running in under 5 minutes:

1. **What this is** — one or two sentences on the product/purpose (no marketing slop — see `design/avoiding-ai-ui-slop.md`).
2. **Quick start** — prerequisites (Node/Python/.NET version), install command (match the lockfile), env vars (names only, point to `.env.example`), dev command, test command.
3. **Scripts table** — every `package.json`/Makefile/justfile script and what it does (build vs deploy vs test variants like `test:unit`, `test:e2e`).
4. **Deploy** — how the site ships (CI workflow name or local deploy command + branch/host) and how to verify it worked. If the agent is expected to deploy, write the exact steps here (`git-and-ci/README.md`).
5. **Architecture** — a short folder map and where the important things live (routes, components, API client, state, i18n file, design tokens, database schema/migrations).
6. **Environment/config** — required env vars, secret store (Infisical/GitHub secrets), any runtime constraints.
7. **Testing** — how to run each test type, how to update fixtures/snapshots (and the rule that snapshots need review).
8. **Never/Don't touch** — generated files, legacy folders, deploy branches, migration history.
9. **Links** — link to `AGENTS.md` / AI Rules and any adapter (`adapters/<stack>.md`).

- Keep README sections accurate: if setup/scripts/deploy change in a PR, update the README in the same PR. A stale quick-start is a bug.
- Don't paste secrets or real tokens into examples; use placeholders (`your-api-key`).
- Keep the root README concise (≤ ~1–2 screens); put long docs in `docs/` and link them (e.g. `docs/ACCESSIBILITY.md`, `docs/BILLING_RULES.md`, `docs/QA_TEST_COVERAGE.md` — Takeoff Engine's pattern).

## Comments and docstrings

- **Explain why, not what.** Code says what; a comment explains a non-obvious decision, invariant, trade-off, workaround, or a dismissed alternative. Good: `// React 19 removes hoisted meta nodes itself; detaching them throws removeChild during commit.` Bad: `// increment counter`.
- Comment every **non-obvious constant/threshold** (why 5s? why 128px?) and every **security-relevant line** (escaping, validation, allow-list, why an exception is safe).
- **Suppressions must carry a reason**: `// eslint-disable-next-line … -- <why>`; `@ts-expect-error`/`# type: ignore` with a sentence; no blanket `eslint-disable` at file top without a comment block.
- **Docstrings/JSDoc** on exported functions/classes that aren't self-evident: purpose, params (types are in TS), return, throws, side effects, and units (ms vs s, bytes, minor units). Keep them short and truthful — update them in the same change.
- **No commented-out code.** Delete it; git remembers. No "TODO" without a ticket/owner context when it affects behaviour; `TODO(name): …` is fine in code for genuinely tracked follow-ups.
- **No fake/stale comments** — if you change behaviour, update or delete the comment describing it. Don't narrate tool calls or "what I changed" in comments.
- Magic numbers → named constants/tokens; regexes get a comment with an example of what they match (or a test).
- Keep comments plain, in English, no emojis (`design/avoiding-ai-ui-slop.md`), no shouting.

## Changelog and versions

- Apps/products: a `CHANGELOG.md` (Keep a Changelog format: `Added/Changed/Fixed/Removed/Deprecated/Security`) or generated release notes from conventional commits; update per user-facing release.
- Libraries/packages: SemVer (`MAJOR.MINOR.PATCH`), changelog entries per version, breaking changes called out first (`release/README.md`).
- Link the PR/issue for each entry; write from the user's perspective ("Import now handles German number formats", not "refactor parser.ts").

## Architecture Decision Records (ADRs)

Write a short ADR in `docs/adr/NNNN-title.md` when a decision is **hard to reverse** or **surprising without context**: choosing a library/framework/provider, schema design, auth approach, hosting/deploy strategy, data retention design, a deliberate deviation from AI Rules.

Template (keep it to one page):

```markdown
# ADR-NNNN: <decision title>
- Status: proposed | accepted | superseded by ADR-XXXX
- Date: YYYY-MM-DD
## Context
What problem forced a decision; constraints (time, cost, team, provider limits).
## Decision
What we chose, in one paragraph.
## Consequences
What becomes easier/harder; follow-ups; what we're explicitly not doing.
## Alternatives considered
Options rejected and why (one line each).
```

- ADRs are append-only: supersede rather than rewrite; don't delete old ones (link "superseded").
- If code contains a non-obvious workaround with a comment pointing at an ADR (`see docs/adr/0003-…`), that's the right pattern.

## In-code docs / generated docs

- API docs: generated from the contract where possible (OpenAPI/Swagger, GraphQL schema, proto, TypeScript types) — `api/versioning.md`.
- Design system / component contracts: in the component README or comment block (`design/tokens.md`).
- Database: schema migrations + a short data-model section in README/docs (`database/README.md`).
- Runbooks: deploy/rollback/kill switches/observability links in `docs/runbook.md` or README (`ops/README.md`).
- Legal pages live in the app (components/markdown), not in repo docs (`legal/README.md`).

## Review checklist

- [ ] README quick start / scripts / deploy / folder map still accurate after the change.
- [ ] New env vars listed in `.env.example` and README; no secrets in docs.
- [ ] New non-obvious logic has a "why" comment; suppressions carry reasons; no commented-out code.
- [ ] Docstrings/JSDoc updated for changed exported functions; units documented.
- [ ] Changelog/release notes entry added for user-facing changes; version bumped where the repo versions.
- [ ] Hard-to-reverse decision captured as an ADR; links from code where relevant.
- [ ] Comments updated/deleted where behaviour changed; no emojis/AI fluff in docs.
