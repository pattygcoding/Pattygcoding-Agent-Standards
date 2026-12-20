# Dependency and Supply-Chain Policy

Rules for adding, updating, and trusting third-party code: packages, GitHub Actions, container images, and toolchain.

**Enforcement:** `ci` / `review`.

## Adding a dependency

- **Don't add a package for a one-liner.** Check whether the standard library, an existing dependency, or a few lines of well-tested local code solve it. A dependency is an ongoing liability (size, CVEs, licence, maintenance).
- Justify every new dependency in the PR: what it does, why not in-house/existing, maintenance activity, licence, bundle/install size.
- Check the package is **real and the right one**: exact name on the registry (typosquatting/slopsquatting — see `ai/pitfalls.md`), real maintainers, linked source repo, downloads/age, recent releases, security advisories, and whether it publishes install scripts.
- Prefer well-maintained packages used by the rest of the account's stack; avoid abandoned, single-maintainer hobby packages for critical paths, and avoid pulling an entire framework for one feature.
- **One library per concern:** don't add a competing date/HTTP/state/CSS library when the repo already uses one.

## Lockfile integrity

- Commit the lockfile (`package-lock.json`, `yarn.lock`, `pnpm-lock.yaml`, `Cargo.lock`, `poetry.lock`, `requirements.txt` with hashes, `gradle.lockfile`). Never commit without it; never hand-edit it.
- CI installs with the lockfile strictly: `npm ci`, `yarn install --frozen-lockfile`, `pnpm install --frozen-lockfile`, `pip install --require-hashes` where applicable. A lockfile mismatch fails the build.
- **Install scripts are code execution:** use `npm ci --ignore-scripts` in CI where the repo does (and document if a postinstall is required). Don't pipe installers to a shell (`curl … | bash`). Review packages that need lifecycle scripts.
- Pin exact versions in manifests where the repo does; avoid unbounded ranges on runtime deps in apps.
- No git URLs/forks/tarball URLs as dependencies unless pinned to a commit and justified.
- Python: constrain transitive deps (`pip-tools`/`uv lock`/`poetry`), use virtualenvs, no `--trusted-host`.

## Licence compliance

- Allow-list compatible licences for new deps: MIT, Apache-2.0, BSD-2/3, ISC, 0BSD, MPL-2.0 (file-level), CC0 for assets; flag GPL/AGPL/SSPL/proprietary for explicit review before adding (copyleft in shipped client code is a problem).
- CI/licence scanner (`license-checker`, `pip-licenses`, `cargo-deny`) reports licences for new packages; a run can fail on disallowed licences.
- Keep third-party licence notices/attribution files up to date where required (e.g. bundled WASM/JS assets, fonts — see `design/` font licensing).

## Vulnerability triage

- Enable Dependabot/renovate (or scheduled `npm audit`/`pip-audit`/`osv-scanner`) and **triages transitively**, not just direct dependencies.
- Policy: **critical/high** exploitable in a reachable path → fix/upgrade before release (patch or temporary mitigation documented); **medium** → scheduled within the sprint; **low/informational** → review periodically.
- Don't merge automated bump PRs with red CI; don't ignore advisories by adding `npm audit` suppressions silently — document the reason and the compensating control.
- Review lockfile diffs of dependency upgrades for unexpected new transitive packages or install scripts.
- Container/base images: pin digests, rebuild regularly, scan images, use minimal bases, run as non-root.

## CI and GitHub Actions supply chain

- GitHub Actions: pin **third-party actions to a full commit SHA** with a comment of the version (e.g. `uses: owner/action@<40-char-sha> # v1.2.3`); first-party `actions/*` may use a major tag but prefer pinning when the workflow edits it.
- Minimal `permissions:` per workflow (`contents: read` default); no `pull_request_target` with secrets; don't expose repository secrets to fork PRs; don't echo secrets; avoid `eval` of PR titles/branch names in `run:`.
- Secrets come from the repo/org secret store or a secret manager, never in workflow YAML; rotate on exposure.
- Self-hosted runners: treat as privileged; don't run untrusted PR code on them.
- Artifacts and caches: don't trust downloaded artifacts from untrusted workflows without checksums; cache poisoning via lockfile-less caches is a known vector.

## SBOM and provenance (for released products)

- Generate an SBOM (`syft`, `cyclonedx-npm`) at release for shipped applications; keep it with the release artifacts.
- Record build provenance where available (attestations, provenance in CI); sign release artifacts for desktop/binary distribution.

## Anti-patterns

- `npm install some-lib` with no check, no lockfile update reviewed.
- Adding a 200 KB dependency for a 3-line utility.
- Ignoring `npm audit` output because "it's always noisy" — triage it.
- `uses: some-org/action@main` in workflows.
- Docker `FROM node:latest` and running as root.
- Copying a package name from memory without verifying it exists.
- Accepting an AGPL dependency into a closed-source client bundle.

## Checklist

- [ ] New dependency justified (not a one-liner), exact name verified, maintained, licence allowed, size considered.
- [ ] Lockfile updated and committed; CI installs strictly from it; install scripts considered (`--ignore-scripts`).
- [ ] No git/tarball/unpinned deps without documented reason.
- [ ] Licence scan passes for new packages; notices updated.
- [ ] `npm audit`/`pip-audit`/renovate enabled; critical/high triaged with an owner; no silent suppressions.
- [ ] Actions pinned to SHAs (third-party); minimal `permissions:`; no secrets to forks.
- [ ] Images pinned by digest, non-root, minimal; SBOM generated for releases.
