# Machine-Readable Configs and Policy Templates

Starter files to copy into a repo so the rules are enforced by tooling rather than prose. Each file has a comment header explaining where it goes and what it does.

| File | Drop into | Enforces |
| --- | --- | --- |
| [`.editorconfig`](.editorconfig) | repo root | Indentation, line endings, final newline, charset |
| [`pull_request_template.md`](pull_request_template.md) | `.github/pull_request_template.md` | Verification checklist, risk/rollback notes, test-change disclosure |
| [`AGENTS.md.template`](AGENTS.md.template) | repo root as `AGENTS.md` | Points agents at AI Rules + repo-specific overrides |
| [`SECURITY.md.template`](SECURITY.md.template) | repo root as `SECURITY.md` | Vulnerability disclosure policy shown on the Security tab |
| [`dependabot.yml`](dependabot.yml) | `.github/dependabot.yml` | Weekly dependency/Actions updates with triage policy in comments |
| [`oxlint.snippet.json`](oxlint.snippet.json) | merge into `.oxlintrc.json` | Deny `console.log`, raw `any`, `debugger`, `eval`, etc. |
| [`../checklists/`](../checklists/README.md) | read by agents/scripts | Machine-readable rule IDs (UI-xx, SEC-xx, …), severity, enforcement, how-to-check; validated by `scripts/audit-ai-rules.py` |
| [`../evals/`](../evals/README.md) | run manually / on rule or model changes | Trap-prompt fixtures + must/should checks to test the rules system itself |
| [`hermes-standing-rules.md`](hermes-standing-rules.md) | injected into `~/.hermes/SOUL.md` by `scripts/apply-hermes-rules.sh` | Always-on Hermes AI Rules block (UI hard bans, no vibe coding, assets/legal, writing voice, security/RLS/rate limits, Paddle/mobile pointers); kept in sync by a 6h Hermes cron watchdog |
| [`ci-policy-check.sh`](ci-policy-check.sh) | `scripts/ci-policy-check.sh`, called from CI | Fails on secrets, `console.log`, `.skip`/`.only`, raw hex colours in components, default AI gradients, large committed assets, AI-writing tells in markdown, Lucide imports, Inter/Geist/Space Grotesk/IBM Plex Mono/JetBrains Mono font refs, ✨ sparkle glyphs, hotlinked remote media and Google Fonts hosts (`fonts.googleapis.com`, `fonts.gstatic.com`, `legal/ip-and-copyright-safety.md`), SQL migrations creating tables without RLS, drop-shadow classes/box-shadow (UI-04), `border-left` accent stripes (UI-07), font files with no nearby licence (LEGAL-05), string-built shell commands/`shell:true`/untrusted `run: ${{ }}` interpolation (SEC-14/16), banned crypto primitives (MD5/SHA-1/ECB/`createCipher`, SEC-17/18), and raw-HTML sinks without a sanitiser nearby (SEC-23) |

## Usage notes

- Copy the file, tweak paths/patterns to the repo, commit it. Don't link to this folder from another repo's build — each repo owns its copy.
- Add these to the repo's CI workflow (a `policy` job running `bash scripts/ci-policy-check.sh`), plus the repo's own lint/typecheck/test/build gates.
- Revisit policy scripts when they false-positive: fix the pattern, don't disable the job.
- Python repos: mirror the JS rules with `ruff`/`flake8` (no `print`, no bare `except`) and the same script adapted for `py` paths.

## Enforcement tags reminder

- **ci** — these files and workflow steps.
- **test** — unit/integration/E2E assertions.
- **review** — PR template checkboxes (human/reviewing agent).
- **manual** — runbooks (`ops/README.md`).
