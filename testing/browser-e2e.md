# Browser, E2E, and Visual Regression Testing

Rules for end-to-end (Playwright/Cypress) and visual tests: when to add them, how to keep them deterministic, and how to manage flaky tests.

**Enforcement:** `ci` / `test`.

## When to add E2E

Add a browser test when the behaviour spans the whole stack and can't be confidently covered by component/API tests:

- Critical user journeys: sign in/out, sign up, password reset, checkout/payment (test mode), core create/edit/delete flow, import/upload flow, settings that change account state.
- Routing and deep links, redirects, auth guards, `?lang=` preservation, browser back/forward.
- Anything that has broken in production at the integration seam (CORS, cookies, headers, asset loading, auth redirect loops).
- **Smoke suite** per deploy: home loads, main route renders, sign-in works, primary API responds — small and fast.

Don't use E2E for things cheaper to test lower: validation messages, formatting, component logic (unit/component tests), pure API rules (API tests). E2E is slow and flaky by nature — keep the suite lean and high-value.

## Deterministic fixtures and isolation

- Each test starts from a **known seeded state**: deterministic seed script/factory per test (or per worker), unique data per test run (randomised suffix), no dependence on pre-existing shared data.
- Auth via a programmatic fixture (storage state / API login / signed token), not by clicking through the login form in every test (except the login test itself).
- Mock or sandbox third-party services at the network boundary (`page.route`, test-mode providers, local stub servers); never hit real payment/email/LLM providers. Assert on requests the app sent where that's the contract.
- No arbitrary `waitForTimeout`; wait on observable state (locator visibility, network idle/response, URL change). Use Playwright's auto-waiting locators.
- Locators: role + accessible name first (`getByRole('button', { name: 'Save' })`), labels, test ids as last resort (`data-testid`). Never CSS structure selectors.
- Freeze time/randomness/locale where assertions depend on them (`page.clock`, seeded RNG, explicit `?lang=en`); run with a fixed timezone in CI.
- Tests clean up after themselves or run against an ephemeral database/branch; no shared mutable accounts.

## Visual regression (screenshots)

- Take screenshots of stable, meaningful areas (component/page in a fixed viewport, deterministic data, fonts loaded, animations disabled via `reducedMotion: 'reduce'`, images/fonts waited for).
- Mask dynamic regions (dates, avatars, ads) or use fixed fixtures; disable carets; use `animations: 'disabled'`.
- Run in a pinned browser version (container image) and fixed viewport/DPR; screenshot diffs across environments are noise.
- Keep snapshots in the repo and **review diffs deliberately** — a changed screenshot must be explained in the PR, never auto-accepted (`--update-snapshots` as a reflex is banned; see `ai/pitfalls.md`).
- Threshold: small anti-aliasing tolerance acceptable for fonts, but not so large that layout shifts pass. Prefer per-element snapshots over full-page where possible.
- Include dark theme and mobile viewport screenshots for key pages when both are supported.

## Accessibility in E2E

- Run automated axe checks on key routes/states in the browser suite (zero new serious/critical violations).
- Keyboard smoke: tab order on key flow, escape closes modal, focus trap/return verified in a few tests.
- See `accessibility/README.md`.

## CI integration

- Run on PR and on main/deploy; shard across workers for speed; upload trace/video/screenshots on failure (retain briefly) so failures can be debugged without rerunning locally.
- Retries: configure **0 retries on PR** (flakes must be fixed), or at most 1 retry with the failure marked "flaky" and reported — never hide a flaky failure by retrying until green.
- Keep total E2E wall time in a budget (e.g. < 5–10 min); move slow suites to a scheduled run.
- E2E against the **production build** served locally (or preview deploy), not the dev server, so build-time bugs are caught.
- Required checks: the smoke suite must be green before merge/deploy; the full suite follows the repo's policy but never blocks on known-quarantined tests.

## Flake quarantine policy

- A flaky test is a bug in the test or the app. When a test is suspected flaky:
  1. Reproduce and get evidence (trace, run 10× locally/CI).
  2. Fix the root cause (missing wait, shared state, time/locale, network). Most flakes are one of those.
  3. If it can't be fixed immediately, **quarantine**: move to a separate non-blocking job with a linked issue, owner, and expiry date (≤ 2 weeks); never delete the assertion.
  4. Quarantined tests are reported and reviewed weekly; expired quarantine fails CI.
- Track flake rate per test; a test with >2% flake rate is fixed or quarantined.
- Don't "fix" a flaky test by adding a sleep or retry loop.

## Tests to include in a typical app

- Auth: login success/failure, logout, session expiry redirect, protected-route redirect, open-redirect attempt on `?next=` rejected.
- Core CRUD flow end to end with server-rendered state verified after reload.
- Form validation error display and recovery; network failure shows error state with retry.
- File upload valid + invalid.
- Deep link reload works (history fallback); back/forward keeps state; 404 route.
- Locale switch persists and keeps `?lang=` across links.
- Mobile viewport smoke (no horizontal overflow, drawer opens/closes).
- Smoke suite per deploy.

## Checklist

- [ ] Critical journeys + smoke suite covered in E2E; logic lower down tested at unit/component level.
- [ ] Deterministic seeding, per-test unique data, auth via storage state, external services mocked.
- [ ] No `waitForTimeout`; role/label locators; time/locale/timezone fixed; animations reduced.
- [ ] Visual snapshots pinned browser/viewport, dynamic regions masked, diffs reviewed not auto-accepted.
- [ ] Axe checks on key routes; keyboard smoke tests.
- [ ] CI runs against production build, sharded, traces on failure, 0 PR retries, smoke required.
- [ ] Flake quarantined with issue + owner + expiry; root cause fixed; no sleep/retry workarounds.
