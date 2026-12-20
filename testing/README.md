# Testing and Quality Gates

> E2E, visual regression, and flake quarantine: [`browser-e2e.md`](browser-e2e.md).

## What must be tested

- **Every bug fix** starts with a failing test that reproduces it (or a clear explanation why one isn't feasible).
- **Rule-bearing code** — calculations, validation, pricing, filters, parsers, state machines, auth/permission checks — needs unit tests covering happy path, boundaries, and invalid input.
- **Components** with behaviour (forms, toggles, menus, filters) get Testing Library tests that query by role/label and assert user-visible outcomes.
- **API endpoints** get at least: valid request, invalid input (400/422), unauthenticated (401), unauthorised (403), not found (404), and any rate-limit or idempotency behaviour.
- **Regression coverage** for anything that has broken before.

## How to test

- Query by role, label, or text — not by CSS class or test id unless unavoidable.
- Test behaviour and contracts, not implementation details (no asserting on private state or call counts of internal helpers).
- Deterministic tests only: seed randomness, freeze time, mock network and external services, no real credentials, no sleep-based waits.
- One assertion theme per test; descriptive names (`rejects duplicate email addresses`, not `test1`).
- Keep unit tests fast (milliseconds); mark integration/E2E separately if the repo has them.
- Snapshot tests sparingly and keep them small; review snapshot changes in the diff instead of blindly updating.

## Where tests live

- Co-located: `Component.test.tsx`, `helper.test.ts` next to the source, following the repo's convention.
- Test fixtures live under the test folder; don't reuse production data.
- E2E tests (if present) cover critical journeys only: sign-in, primary create/edit flow, checkout, etc.

## Local gates before saying "done"

Run the repo's own scripts — do not invent commands:

- Typecheck (`tsc --noEmit` or `typecheck` script)
- Lint (`oxlint` / `eslint`)
- Unit/component tests (`vitest`, `jest`, `node --test`, `pytest`)
- Production build (`yarn build` / `npm run build`)
- Any repo-specific validation script the repo provides (locale JSON checks, roundtrip checks, accessibility audit)

If a step cannot run in the environment (missing secrets, native toolchain, platform-specific command like Windows `copy`), say so explicitly and explain what you did instead. Never claim a gate passed without running it.

## CI expectations

- CI must be green on the head commit before merge/deploy. No merging with failing or pending required checks.
- Don't weaken CI to make it pass: no `continue-on-error`, no `|| true`, no skipping tests, no `--no-verify` hooks. Fix the code, or fix the workflow with a documented reason.
- New code paths get CI coverage (new scripts get run in a workflow step; new packages get added to the matrix/lint scope).
- Flaky tests are fixed or quarantined with a tracked issue — not retried silently forever.

## Manual verification

- For UI changes: run the app, click through the changed flow, check keyboard navigation, light/dark themes, narrow and wide viewports, loading/error states.
- For deploys: verify the live URL serves the new asset hash/content after deployment, not just that the deploy command exited 0.
- For API changes: exercise with real requests (curl/HTTP client) against a local or staging instance.

## Coverage philosophy

Coverage is a signal, not a target. 100% coverage of trivial getters is not valuable; 0% coverage of a pricing calculator is unacceptable. Prioritise:
1. Money, billing, permissions, and data-loss paths.
2. Input parsing and validation.
3. State transitions and concurrency.
4. User-visible flows.

## Checklist

- [ ] New/changed behaviour has tests; bug fixes have a regression test.
- [ ] Tests are deterministic and don't depend on network/time/locale accidents.
- [ ] Typecheck, lint, tests, and build run green locally (or blocker reported).
- [ ] Manual pass on the affected UI/flow, including keyboard and themes.
- [ ] CI is green on the final commit; deployment (if any) verified on the live site.
