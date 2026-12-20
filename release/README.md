# Releases, Versioning, and Rollouts

How changes go from merged to users safely — version numbers, changelogs, tags, staged rollouts, and deprecation.

**Enforcement:** `review` / `ci`.

## Versioning

- **Apps/services** (portfolio sites, Takeoff Engine): the deployed commit is the version; display/build a build id (commit SHA + date) in metadata or health endpoint. Optionally SemVer in `package.json` for release notes (`v1.4.0`), but the deploy is keyed on commit.
- **Libraries/packages/APIs/SDKs:** SemVer strictly — `MAJOR` for breaking, `MINOR` for backward-compatible features, `PATCH` for fixes. Pre-release tags (`-beta.1`) for previews; never reuse a version number.
- **Database/schema versions** are migration timestamps — independent of app SemVer (`database/performance.md`).
- **Minecraft mods / WASM packages / desktop binaries:** version in `gradle.properties`/`Cargo.toml`/`package.json` bumped per release and mirrored in metadata (`mods.toml`/`fabric.mod.json`); MC/loader compatibility range updated deliberately.

## Changelog and release notes

- Maintain `CHANGELOG.md` (Keep a Changelog: Added/Changed/Fixed/Removed/Deprecated/Security) or generate release notes from Conventional Commits (`git-and-ci/README.md`).
- Write for users: what changed and why it matters, migration steps for breaking changes first, links to PRs/issues. Group fixes separately from features.
- Every user-facing change gets an entry in the same PR; internal-only changes can be omitted or grouped under "Internal".

## Release checklist

Before tagging/publishing a release:

- [ ] Default branch green (typecheck, lint, tests, build, prerender where applicable).
- [ ] Version bumped (where the project versions) and changelog updated.
- [ ] Lockfile/peer deps consistent; `npm pack`/`cargo publish --dry-run`/build artifacts inspected where applicable.
- [ ] Migrations expand/contract-safe; rollback or forward-fix plan written (`database/performance.md`, `ops/README.md`).
- [ ] Feature flags/kill switches in place for risky changes (`ops/README.md`).
- [ ] Docs/README/env example updated; breaking changes announced with migration guide.
- [ ] Artifacts signed/checksummed/SBOM where distribution requires (`security/supply-chain.md`).
- [ ] Post-release verification steps listed (curl live route, smoke test, error-rate watch).

## Tags, GitHub Releases, and artifacts

- Annotated git tags (`git tag -a v1.2.0 -m "…"`) on the release commit; push tags explicitly (`git push origin v1.2.0`). Never move/force-push a published tag — cut a new patch.
- GitHub Releases for anything with artifacts/changelog: attach built artifacts (not `node_modules`/source maps leaks), paste notes, link the compare view.
- Don't commit build artifacts to `main` (deploy branches like `gh-pages` are the exception, and only via the deploy script).
- Release provenance/SBOM for binaries (`security/supply-chain.md`); checksums file alongside downloads.

## Rollouts and deploys

- **Deploy order:** expand schema → deploy compatible code → backfill/switch → contract (drop old) as separate steps (`database/performance.md`). Code rollback must remain safe across each step.
- **Staged rollout** for risky features: behind a flag → enable for yourself/internal → percentage/cohort → all (`ops/README.md` kill switch). Watch error rate/latency/user reports between stages.
- **Static sites** (GitHub Pages/gh-pages): hashed assets + no-cache HTML (`web/README.md` §8); after deploy verify the live title/canonical/asset hashes (poll past CDN cache, `frontend/seo.md`). Keep the previous deploy reachable for quick rollback (redeploy previous commit or `git revert` + redeploy).
- **Preview/staging deployments** for PRs where the host supports it — test in the preview before merging; staging uses test-mode payments/keys and is `noindex` + auth-gated (`security/pitfalls.md`).
- **Canary/blue-green** for services with traffic: route a fraction of traffic, compare error/latency metrics to baseline, promote or roll back automatically/manually.
- **Post-deploy checks:** the release checklist's verification steps (not just "CI green and deploy exited 0"); monitor dashboards for 15–30 minutes after a risky release.

## Deprecation and sunsetting

- Announce deprecations (docs, changelog, in-product notice) with a sunset date; APIs use `Deprecation`/`Sunset`/`Link` headers (`api/versioning.md`).
- Remove code only after the sunset window and after usage metrics show zero/near-zero traffic; delete dead flags after full rollout (`ops/README.md`).
- Removing a feature/route: keep redirects for web URLs (301) (`frontend/seo.md`), keep old package versions published (never unpublish), note breaking change in the next MAJOR.

## Checklist

- [ ] Versioning scheme followed (SemVer for libs/APIs; commit-based build id for apps); tags annotated, never moved.
- [ ] Changelog/release notes written for users, breaking changes with migration steps.
- [ ] Release checklist passed: green CI, version/changelog, migrations safe + rollback plan, flags, docs/env updated, artifacts/SBOM.
- [ ] Deploy order expand/contract; previous version rollback path verified.
- [ ] Risky change rolled out behind a flag in stages; post-deploy live verification + metric watch.
- [ ] Preview/staging verified with test keys + noindex.
- [ ] Deprecations announced with sunset date, usage monitored, removed only after window; old URLs redirected; no unpublished package versions.
