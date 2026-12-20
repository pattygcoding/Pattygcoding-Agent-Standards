# Common AI Agent Pitfalls

Failure modes that show up again and again when an LLM agent writes or edits code. Each entry: what it looks like, why it's dangerous, the rule, how to detect it, and how it should be enforced.

**Enforcement:** `ci` / `review`.

## 1. Reward hacking and test weakening

**What it looks like:** tests that were failing now pass because assertions were loosened (`toBeTruthy()` instead of the exact value), tests were skipped (`.skip`, `xit`, `pytest.mark.skip`, `@Disabled`), caught exceptions were swallowed in the test, the test was deleted, or the snapshot was blindly regenerated.

**Why it's dangerous:** the suite no longer proves behaviour; you've traded a real defect for a green checkmark.

**Rules:**
- Never modify, skip, delete, or loosen a test just to make a run pass. Fix the implementation, or (if the test itself is wrong) change it deliberately with a written reason in the commit/PR.
- **Any commit that changes both implementation and existing test expectations must be flagged for diff review** — a reviewer or a reviewing agent reads every test change line by line.
- New tests must assert real outcomes (exact values, thrown error types, DOM state, HTTP status + body), not just "did not throw".
- Snapshot updates require inspecting the diff; don't run `-u` as a reflex.
- `.skip` is allowed only with a linked issue and an expiry; CI fails on unmarked skipped tests where tooling allows.

**Detection:** diff review for changed assertions; grep the diff for `.skip`, `xit`, `only`, `toBeTruthy`, `try {` in test files, snapshot file changes; compare failing test count before/after.

## 2. Silent mock or fallback masking

**What it looks like:** a broad `try { … } catch { return [] }`, a `catch` that logs and continues, returning hard-coded/mock data when a fetch or parser fails, `|| []` on a result that should have thrown, a fallback to sample data in production paths, or `?? 0` hiding a missing value that matters.

**Why it's dangerous:** failures become invisible in dev and corrupt real outputs in production (wrong totals, empty reports shown as "no data", silent data loss).

**Rules:**
- **Fail loudly with structured errors.** A catch block must either handle a specific expected error meaningfully, or rethrow/wrap it with context. Empty catches are banned.
- No mock/fake/sample data in production code paths. Fixtures belong in tests only; if a demo mode exists, it is explicitly labelled in the UI and never a silent fallback.
- If a partial result is acceptable (e.g. one bad row in an import), return explicit per-item errors/statuses — don't drop the failures silently.
- Optional chaining / defaults are for genuinely optional values; don't paper over missing required data.
- UI shows error states with retry when data can't load (see `frontend/README.md`).

**Detection:** grep diff for `catch` blocks that don't rethrow/log with context, `return []`, `return {}`, `?? 0`, `"sample"`, `mock` in non-test files; tests that verify error paths.

## 3. Hallucinated packages, APIs, and config flags ("slopsquatting")

**What it looks like:** `import { x } from "some-plausible-package"` that doesn't exist or isn't installed; a made-up SDK method (`client.documents.parseAsync` in a version that never had it); a config flag or CLI option invented from memory; a dependency name one character off a real package (typosquatting / slopsquatting risk).

**Why it's dangerous:** install-time supply-chain attacks, runtime crashes, wasted cycles debugging a non-existent API.

**Rules:**
- **Verify every new import, method, and flag against the pinned dependency's actual docs/types** (`node_modules` types, lockfile version, official docs). Never assume an API exists from training memory.
- Check the package exists on the registry, has a real maintainer/repo, and is the exact name you intend; prefer packages already in the lockfile.
- New dependencies need justification (what it replaces, size/license), must be added through the package manager (lockfile updated), and reviewed in the diff.
- If the API you want doesn't exist, implement it in this repo or pick an existing dependency — don't invent a wrapper around a fake package.
- CI: typecheck (`tsc`/`mypy`) with strict deps catches many of these; lockfile integrity check (`npm ci --ignore-scripts`) fails on unknown packages; `npm audit`/`pip-audit` for advisories.

**Detection:** build/typecheck failures on unknown imports; grep new imports against `package.json`/lockfile; review of new dependency entries.

## 4. Context drift and duplicate helper reinvention

**What it looks like:** a second `formatCurrency` helper when one already exists; adding `moment`/`axios`/`lodash` when `date-fns`/`fetch`/native utilities are already used; re-implementing an existing component (`Button`, `Modal`, `Tab`) with slightly different styles; two "API clients" in the same repo.

**Why it's dangerous:** inconsistent behaviour (two date parsers disagree), bundle bloat, maintenance duplication, design drift.

**Rules:**
- **Before writing a helper or installing a library, search the repo** for existing utilities, formatters, hooks, components, and dependencies (`src/utils`, `src/components`, `package.json`, shared folders).
- Use the existing utility/component; if it needs a small extension, extend it with a test rather than forking behaviour.
- One library per concern — don't introduce a competing library for something the project already solves. If a replacement is justified, it's a migration, not a parallel addition.
- Follow the repo's existing patterns (state management, data fetching, styling, error handling) over personal preference.

**Detection:** review of new files/imports; grep for near-duplicate function names; bundle size/budget CI.

## 5. Scope creep and unrequested refactors

**What it looks like:** fixing a typo in one component but also renaming files, reformatting the whole module, upgrading dependencies, or "improving" unrelated logic in the same diff.

**Why it's dangerous:** hides the real change in noise, makes revert hard, increases merge conflicts, and risks regressions in code nobody asked to touch.

**Rules:**
- **Restrict the diff strictly to the requested task.** No drive-by formatting, no renames of unrelated files, no dependency bumps, no "while I was here" changes.
- If you spot a real unrelated problem, note it in the PR description or open an issue — don't fix it in this change.
- Match surrounding formatting (tabs/spaces, quotes) in the lines you do touch; don't reformat untouched code.
- If the requested change *requires* a refactor, say so explicitly and explain the minimal refactor needed.

**Detection:** review of diff scope vs issue/ticket; file-count/size heuristics in PR review.

## 6. Over-engineering and premature abstraction

**What it looks like:** a factory + registry + plugin architecture for one caller; generic `BaseManager<T>` wrappers; config flags that are never false; an interface with a single implementation; a helper used once; dependency injection for a pure function.

**Why it's dangerous:** unreadable code, more surface to test, harder debugging, slower reviews — all for flexibility nobody needs yet.

**Rules:**
- **Write plain, readable code first.** Extract an abstraction when there are **two or three real callers** with the same need (rule of three), not one hypothetical future caller.
- No configuration options that no code path sets; no extension points with zero extensions.
- Prefer a small function over a class hierarchy; prefer obvious code over clever metaprogramming.
- Delete dead code rather than gating it behind a flag "just in case" (git history keeps it).
- Reviewers should ask "what would a simpler version be?" when a diff introduces machinery.

**Detection:** review; sized diff vs task; number of new abstractions/indirection layers.

## General review prompt for these pitfalls

When reviewing your own diff before finishing, or someone else's, ask:

1. Did I change any test assertions/snapshots? Why — and is each change justified?
2. Did I add any catch that swallows an error or return fake/empty data on failure?
3. Did I verify every new import, method, and CLI flag against the installed version?
4. Did I check for an existing helper/component/dependency before writing new ones?
5. Is every changed file necessary for the task?
6. Could a senior engineer read this in one pass? If it's "clever", simplify it.
