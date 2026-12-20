# Pattygcoding Agent Standards

A working guide for AI coding agents (Hermes, Claude Code, Codex, Copilot, …) contributing to Patrick Goodwin's projects under the `pattygcoding` GitHub account.

These are the defaults an agent should follow unless a repository's own README or config says otherwise. Every rule here exists because it prevents a real, recurring class of defect — not to add ceremony.

## How to use this guide

1. Read this file first, then open the category folder that matches the change you are about to make.
2. Treat each rule as a checklist item for your own diff before you open a pull request or push to `main`.
3. When a repo contradicts this guide (older code, different framework, explicit exception), the repo wins — but say so in the PR description.
4. If you learn a new lesson on a project, open a PR adding it here so the next agent starts smarter.

## Categories

| Folder | What it covers |
| --- | --- |
| [`accessibility/`](accessibility/README.md) | WCAG 2.2 AA, semantics, keyboard and focus behaviour, ARIA, motion and contrast |
| [`security/`](security/README.md) | CSRF, XSS, authn/authz, headers and CSP, secrets, supply chain, input validation |
| [`api/`](api/README.md) | Rate limiting, status codes, validation, pagination, idempotency, versioning |
| [`email/`](email/README.md) | Promotional/transactional email compliance: physical postal address (CAN-SPAM), opt-out, GDPR/CASL |
| [`frontend/`](frontend/README.md) | React + TypeScript conventions, state, styling, performance, error states |
| [`design/`](design/README.md) | UI layout, typography, colour and theming, components, motion, content design |
| [`i18n/`](i18n/README.md) | `en_us.json` as the source of truth, the translation pipeline, placeholders, key naming |
| [`testing/`](testing/README.md) | What to test, how to test it, and the gates that must pass before merge |
| [`database/`](database/README.md) | Schema changes, migrations, query safety, money and time data |
| [`git-and-ci/`](git-and-ci/README.md) | Commits, branches, PRs, CI workflows, deploys — including when the agent pushes and deploys itself |

## Deeper guides

- [`design/avoiding-ai-ui-slop.md`](design/avoiding-ai-ui-slop.md) — anti-slop UI guidance: restrained visual design, the five UI states, writing copy without buzzwords, and a pre-ship checklist.
- [`security/csrf.md`](security/csrf.md) — CSRF protections in depth: threat model, synchronizer vs double-submit tokens, framework notes, Express example, webhooks, tests, checklist.
- [`api/rate-limiting.md`](api/rate-limiting.md) — API rate limiting in depth: algorithms (token bucket, sliding window, concurrency), keying, 429 headers, per-stack implementations, LLM cost budgets, metrics, tests, checklist.
- [`email/README.md`](email/README.md) — Email compliance: the US CAN-SPAM physical postal address requirement for promotional email, ad labelling, one-click unsubscribe, suppression lists, and EU/UK/CA rules.

## The ten rules that matter most

1. **Never commit secrets.** No keys, tokens, passwords, private URLs, or `.env` files. Use the repo's secret store (e.g. Infisical, GitHub Actions secrets).
2. **Validate everything that crosses a trust boundary** — request bodies, query params, headers, webhooks, file uploads. Validate on the server even when the client already validates.
3. **Authorise on the server, per request.** Hiding a button is not access control.
4. **Accessibility is a requirement, not a polish pass.** Keyboard reachable, visible focus, correct semantics, labelled controls, 4.5:1 text contrast.
5. **`en_us.json` is the only place English copy lives.** Never hardcode user-facing strings in components. Every new string gets a key in `en_us.json`; other locales follow the pipeline.
6. **Every state has a design.** Loading, empty, error, offline, and success states are part of the feature — not an afterthought.
7. **Tests prove behaviour, not implementation.** Add or update tests for every bug fix and every new rule-bearing function.
8. **Small, reversible changes.** One concern per commit/PR; no drive-by refactors mixed with a feature.
9. **Verify before claiming done.** Run the build, typecheck, lint, and tests. If you could not run something, say so plainly.
10. **Fix the root cause.** Don't paper over a failing check with a suppression, `any`, or `!` unless the exception is deliberate and commented.

## Repo conventions at a glance

- **Package manager:** follow the lockfile in the repo (`yarn.lock` → Yarn, `package-lock.json` → npm). Don't mix.
- **TypeScript:** `strict` on. Avoid `any`; when it is genuinely needed (dynamic i18n access, third-party gaps), keep it to one documented line with an eslint-disable explaining why.
- **Lint:** run the repo's own linter (`oxlint`, eslint) with zero new warnings.
- **Tests:** Vitest/Jest for units and components, `node:test` where used. Keep tests deterministic — seed randomness, fake timers, no live network.
- **Format:** match the surrounding file (tabs vs spaces, quote style). Don't reformat files you didn't otherwise change.
- **Docs:** if behaviour, setup, or a public contract changes, update the README/docs in the same change.

## Agent workflow checklist

Before you start:
- [ ] Pull the latest default branch and confirm working tree is clean.
- [ ] Read the repo README, `package.json` scripts, and CI workflows.
- [ ] Note the project's existing patterns; follow them over personal preference.

Before you finish:
- [ ] Build, typecheck, lint, and tests pass locally (or the blocker is clearly reported).
- [ ] No secrets, debug logs, or commented-out code left behind.
- [ ] Accessibility and i18n rules applied to new UI.
- [ ] Security rules applied to new endpoints, forms, or data flows.
- [ ] Commit messages follow the repo's style; PR description explains what changed and why.
- [ ] If the repo deploys from CI or a deploy script, confirm the pipeline is green — don't assume.

## Exceptions

A rule may be waived when the cost clearly outweighs the risk (a throwaway spike, a one-off script, a third-party constraint). When waiving one: state the reason in a code comment or PR note, keep the waiver as narrow as possible, and open a follow-up issue if it should be fixed later.
