# Git, Pull Requests, CI, and Deploys

## Commits

- Follow Conventional Commits: `feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`, `perf:`, `ci:`. Scope optional (`feat(credits): …`).
- Subject in imperative mood, ≤ 72 chars, no trailing period. Body explains **why**, and what changed if non-obvious.
- One logical change per commit. Don't mix formatting-only churn with behaviour changes.
- Never commit: secrets, `.env`, build output (`build/`, `dist/`), `node_modules`, editor/system files, large binaries outside assets.
- Don't rewrite history that has been pushed to shared branches (`main`) unless the user explicitly asks.

## Branches and pull requests

- Work on a branch from the default branch when the change is risky, large, or needs review; small obvious fixes can go straight to `main` if that matches the repo's workflow.
- PR description: what changed, why, how it was verified, screenshots for UI, and any follow-ups.
- Keep PRs small and reviewable; split a large change into stacked or sequential PRs.
- Don't merge with failing required checks. Address review comments or explain why not.
- Delete merged branches unless the repo keeps them.

## Working with the user's repos

- Inspect first: README, `package.json` scripts, CI workflows, recent commit style, existing patterns. Match them.
- **Commit, push, and deploy as part of finishing the task** — Patrick expects the agent to run `git push origin main` (and the repo's deploy step) rather than asking him to. Report the resulting commit hash and what you verified live.
- If the remote has diverged from local (e.g. source changes only exist in a deploy branch), say so plainly and reconcile before editing rather than overwriting.
- Never force-push `main` or `gh-pages` unless explicitly asked.
- Verify remote state after pushing: read back the branch (`git ls-remote`, `gh api`) and the deployed site — a successful push command is not proof the deploy landed.

## CI workflows (GitHub Actions)

- Set minimal `permissions:` (`contents: read` by default; `pages: write`/`id-token: write` only for Pages deploy).
- Pin actions to a version tag at minimum; third-party actions to a full commit SHA with a comment of the version.
- Cache dependencies (`setup-node` with `cache: npm|yarn`) and use `npm ci` / `yarn --frozen-lockfile`.
- Use concurrency groups with `cancel-in-progress` for deploy/preview workflows.
- Secrets only in `secrets.*`, never echoed; use `env:` blocks, not inline interpolation of untrusted input in `run:` scripts.
- Pin the runtime version (`node-version`, `python-version`) explicitly.
- Avoid Node 20-based actions where newer majors exist (the runner warns they are deprecated) — bump to current major when editing a workflow.
- Jobs should fail loudly: no `continue-on-error` on real checks.

## Red-CI discipline

- **Check the base branch before you start.** If CI on the default branch is red (or the PR's required checks fail for reasons unrelated to your change), **halt new feature/fix commits** and deal with the red build first.
- **Never stack new commits on a broken base.** Fixing forward on top of a red base hides which commit broke what and makes revert impossible. Bisect or revert the offending commit, confirm green, then continue.
- **Bisect, don't guess:** use `git bisect` (or the CI history/first-failing-build) to identify the breaking commit; if it's yours, revert or fix it in its own commit. If it's someone else's (or a flaky infra failure), don't silently work around it — report it, and revert/mark the culprit only with the user's awareness.
- **Reverting is a first-class move.** `git revert <sha>` (never force-push/rewrite shared history) is preferred over hot-patching a broken build in the same PR.
- Keep one concern per PR — regressions get their own revert/fix PR so the history stays readable.
- Once green again, re-run the full gates (typecheck, lint, tests, build) before resuming feature work.
- **Automated enforcement:** make the default branch protected with required checks; use `gh run list --limit 5` / `gh pr checks` to see state before pushing. Don't merge with failing or pending required checks (`git-and-ci` CI expectations).

## GitHub repository hardening (do once per repo)

Set these on every repo (Settings → …) so agents and humans get guardrails for free:

- **Branch protection** on the default branch: require the CI checks (typecheck/lint/test/build + policy job) to pass; block force-push and deletion; require PR before merging where the workflow uses PRs; require review approval where possible.
- **Secret scanning + push protection** (and Dependabot alerts/security updates) enabled; add `.github/dependabot.yml` from `configs/dependabot.yml`.
- **Secret & privacy settings:** restrict Actions to specific/verified marketplace actions if feasible; read-only `GITHUB_TOKEN` default (`Settings → Actions → General → Workflow permissions`); disable "Allow GitHub Actions to create and approve pull requests" unless a workflow needs it.
- **Pages/deploy settings:** the deploy branch (`gh-pages`) protected or at least documented as deploy-only; CNAME/custom domain + HTTPS enforced.
- **Security policy:** add `SECURITY.md` (`configs/SECURITY.md.template`) so vulnerability reports have a private channel.
- **Repo hygiene:** description + topics, `.gitignore`, `.editorconfig` (`configs/.editorconfig`), `LICENSE` where applicable, `AGENTS.md` (`configs/AGENTS.md.template`), default branch named `main`.
- Review access: collaborators and deploy keys kept minimal; deploy keys read/write only where needed; remove stale keys/tokens.

## Deploys

- Know the deploy mechanism before editing: CI deploy on push (e.g. GitHub Pages via a workflow) vs a local script (`npm run deploy` publishing `build/` to `gh-pages`/host).
- Deploy from a clean, verified build of the committed source. Run typecheck, tests, and the production build first.
- Platform-specific scripts (e.g. Windows `copy` in `predeploy`) can fail on Linux agents — replicate the step portably or do the copy manually, and note it.
- After deploying, verify: fetch the live URL and confirm the new assets/content are actually served (cache may take a minute — poll).
- Don't touch the deploy branch (`gh-pages`, `dist` branches) by hand unless that is its documented workflow.
- Record in the report: commit hash pushed, deploy command, live verification result.

## Release notes and docs

- When user-facing behaviour changes, update README/docs/changelog in the same PR.
- Tag releases (`vX.Y.Z`) for libraries/products that version; keep changelog entries user-facing.

## Checklist

- [ ] Conventional commit message; one concern per commit.
- [ ] No secrets/build artifacts/node_modules staged.
- [ ] Docs updated if behaviour/setup changed.
- [ ] CI green on the pushed commit.
- [ ] Push performed and remote state confirmed.
- [ ] Deploy run (if the repo deploys) and live site verified.
