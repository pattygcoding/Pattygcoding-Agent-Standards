# Proper AI-Assisted Engineering (Not Vibe Coding)

Rules for using AI coding tools like a professional engineer instead of "vibe coding" — generating, pasting, and shipping whatever looks plausible. Vibe coding is fine for a throwaway spike; it is not acceptable in any repo in this account.

**Enforcement:** `review` / `manual` (plus `ci`/`test` gates listed below).

## What "vibe coding" is (and why it fails)

Vibe coding is: prompt → accept the generated code → run it once → ship. Symptoms:

- The author **cannot explain** how the code works or why it's correct.
- No tests, or tests written/weakened to match whatever the code does.
- "It worked on my machine / in the preview" with no verification of edge cases, error paths, security, or the live deploy.
- Whole files/features replaced without reading the surrounding codebase; existing utilities, patterns, and design tokens ignored.
- Large diffs with no rationale, no plan, no rollback story.
- The model's confident prose ("this should work", "this is now secure") taken as evidence.

It fails predictably: production bugs on the untested paths, security holes in the generated code, duplicated logic, regressions in untouched features, and code nobody can maintain.

**Allowed use of vibe coding:** a timeboxed throwaway spike (`spike` practice) where the code is deleted before the real implementation, or a personal script not committed to a shared repo. If it's going into a product repo, the rules below apply.

## The proper workflow

### 1. Understand before you generate

- Read the relevant code first: the feature's files, the API contract, tests, tokens/patterns, `AGENTS.md`/adapter, and the AI Rules docs for the task (`README.md` task routing). Never ask for code in a module you haven't looked at.
- Write down the task in concrete terms: inputs, expected output, constraints, failure modes, and what "done" means. If the request is ambiguous, resolve the ambiguity (or state the assumption) before writing code.
- Ask for a **plan first** for anything non-trivial (more than ~1 file or ~50 lines): files to touch, approach, tests to add, risks. Review the plan, then implement in small steps.

### 2. Give the model the right context and constraints

- Point it at the standards (`Pattygcoding-Agent-Standards`), the stack adapter, and the repo's own conventions.
- Provide the real failing input/fixture, the exact error, the relevant code excerpts — not a vague "make the import work".
- State the constraints explicitly: package manager, file locations, naming, "no new dependencies", "only touch these files", "no refactors", "follow the existing CSS tokens", test framework.
- Tell it the anti-patterns for the task (e.g. "no `any`", "no `dangerouslySetInnerHTML`", "use idempotency key", "don't rename keys").
- One task per change. Don't bundle "fix this bug and also redesign the header and upgrade the deps".

### 3. Implement in small, verifiable steps

- Smallest change that moves toward the goal; run the check after each step (typecheck, test, click through the UI).
- **Read every line you keep.** If you can't explain a line, don't ship it — rewrite it, ask, or remove it.
- Prefer the existing helper/component/pattern over a new one; if the model proposes a new abstraction, apply the rule-of-three test (`ai/pitfalls.md`).
- Verify every new API call, method, config flag, and package against the installed version/docs — models hallucinate APIs (`ai/pitfalls.md` §3). Check `node_modules` types, lockfile versions, official docs.
- Don't let the model introduce a second library for something the repo already solves (moment vs date-fns, axios vs fetch, lodash vs native).
- If the model writes tests: make sure they assert real outcomes and would **fail** if the feature were broken. A test that passes against the buggy code is not a test.

### 4. Verify properly before claiming done

- Run the actual gates: typecheck, lint, tests, production build; where the repo deploys, run the deploy and **verify the live result** (not just the exit code).
- Exercise the feature manually like a user: happy path, empty, error, slow network, keyboard, small screen, light/dark theme. For payments/emails/webhooks: test the duplicate/retry path (`security/double-execution.md`).
- Check the diff for the AI red flags below. If anything is unexplained, fix or remove it.
- Report honestly: what was run, what passed, what couldn't be run and why, what's left. Never say "should work" or "verified" without the check behind it.
- If a gate fails, follow `ai/agent-loops.md` (caps, hypotheses, stop conditions) — don't loop forever or weaken the check.

### 5. Keep human ownership

- A human (or a reviewing agent with fresh eyes) reviews the diff before merge: scope, correctness, security, tests, wording, docs.
- Hard-to-reverse decisions get an ADR (`docs/README.md`) so the *reasoning* survives, not just the generated code.
- You are accountable for behaviour, not the model: "the AI wrote it" is not a defence in an incident postmortem (`ops/README.md`).
- Delete the spike. Don't leave experimental/generated dead code in the repo "because it works".

## Verification gates by change type (minimum)

| Change | Must have before done |
| --- | --- |
| Bug fix | Reproducing test (failing before, passing after) or explicit reason why not; manual reproduction verified |
| New UI | Component test for states, keyboard/focus check, light+dark, 320px, strings via locale file, no raw hex/gradients/emojis |
| New endpoint | Auth + per-object authz test, validation (400/422), error envelope, rate limit, idempotency if it writes, contract test |
| Payment/webhook/credits | Idempotency/replay tests, signature/timestamp test, double-charge test, provider test-mode run, reconciliation considered |
| Parser/import | Fixture + golden output, locale/edge cases, invariant sums, confidence/review path |
| LLM feature | Eval fixtures before/after, schema validation, deterministic math off-model, cost/timeout guards |
| Schema/migration | Expand/contract plan, tested on realistic data, rollback/forward-fix written |
| Dependency | Justification, lockfile diff reviewed, licence/CVE check, bundle-size impact |
| Config/deploy/CI | Dry run or branch test, rollback path, verified on live/preview after merge |
| Docs/copy | Read aloud, banned-phrase scan, links checked, matches actual behaviour |

## Red flags in AI-generated code (review checklist)

Read the diff looking for these — they are the frequent tells and defects:

- **Unexplained code:** complex logic, clever one-liners, or a new abstraction nobody can explain. Simplify or delete.
- **Hallucinated APIs/packages/flags:** imports not in `package.json`, methods that don't exist in the installed version, made-up CLI flags, plausible-but-wrong config keys. Verify each.
- **Silent fallbacks / swallowed errors:** `catch {}`, `?? []`, `return []` on failure, `|| mockData`, `try?` ignoring errors. Fail loudly (`ai/pitfalls.md` §2).
- **Test weakening:** assertions loosened, `.skip`/`.only`, snapshots regenerated, tests asserting only truthiness or "doesn't throw". Restore real assertions.
- **Over-engineering:** factory + registry + plugin layers for one caller; interfaces with one implementation; config options nothing sets; base classes and generic wrappers where a function would do (`ai/pitfalls.md` §6).
- **Duplicate helpers:** new `formatDate`/`formatCurrency`/`Button`/`fetchJson` when one exists; two date/HTTP/state libraries. Search the repo first (`ai/pitfalls.md` §4).
- **Scope creep:** reformatted untouched code, renamed unrelated files, drive-by dependency bumps, "while I was here" changes, whole-file rewrites of working modules (`ai/pitfalls.md` §5).
- **Narrating comments / stale comments:** `// Now we loop through the items`, comments describing what the code obviously does, comments contradicting changed behaviour, "TODO: implement" left behind. Comments explain *why* (`docs/README.md`).
- **Placeholder/generic content:** Lorem ipsum, "Acme", "John Doe", fake emails, fake statistics, "coming soon" mock data in production paths, hardcoded English strings outside the locale file.
- **Generic AI styling/copy:** purple/blue gradients, glassmorphism, card-itis, sparkles, emojis, "Seamless. Powerful. Modern." landing copy, buzzword soup, fonts pulled at random (`design/avoiding-ai-ui-slop.md`, `writing/README.md`).
- **Accessibility/UX omissions:** `<div onClick>`, missing labels/alt/focus styles, no loading/empty/error states, hover-only controls, fixed heights clipping text.
- **Security shortcuts:** raw HTML concatenation, `dangerouslySetInnerHTML` without sanitising, string-built SQL/shell, `alarm`/`eval`, unvalidated redirects, CORS `*`, disabled CSRF/CSP "to fix" something, secrets in client env, tokens in `localStorage`/`UserDefaults`.
- **Big-bang diffs:** hundreds of lines across many unrelated files with no plan; refactors mixed with behaviour changes; no tests.
- **Style mismatch:** different quote style/indentation/naming/folder structure from the surrounding code; tabs vs spaces changed; new CSS files when the repo co-locates styles.
- **No verification:** PR says "done" without commands run, or "tests pass" without the test output/CI link; "should work"; unverified deploy claims.
- **Dependency sprawl:** a package added for a one-liner, an abandoned/unvetted package, install scripts, unpinned Actions.
- **Fake robustness claims:** comments/PR claims ("fully accessible", "production-ready", "handles all edge cases") unsupported by tests or evidence.

## Prompts that produce proper work (not vibes)

- Instead of "build a pricing page", say: *"Add a `/pricing` route to this React+Vite app. Read `AGENTS.md` and the AI Rules `design/`, `accessibility/`, `frontend/seo.md` docs first. Follow the existing `PricingPage` pattern in `src/core/components/landing/`. Use design tokens, no gradients/emojis, strings in the English locale file, add `<SeoHead>` metadata, add the route to the prerender table and sitemap. Show me a plan before editing."*
- Instead of "fix the import bug", say: *"Here is the failing CSV fixture and the expected parsed output. Add a fixture + golden test reproducing the failure first, then fix the parser without editing the fixture. One hypothesis at a time; stop after 3 attempts and report."*
- Instead of "make it secure", say: *"Review this diff against `security/pitfalls.md` and `security/double-execution.md`: list each issue with file:line, the exploit/duplicate scenario, and the minimal fix. Don't change code yet."*
- Instead of "write a README", say: *"Write the README following `docs/README.md`: what it is, quick start with exact commands from package.json, scripts table, deploy steps, folder map, env vars. No buzzwords, no emojis, don't invent features."*
- End big prompts with the verification requirement: *"Before finishing, run typecheck, lint, tests, build and paste the output; state anything you couldn't run."*

## Team/human hygiene for AI-assisted work

- Keep `AGENTS.md` current in each repo (stack, commands, overrides) so agents don't guess (`configs/AGENTS.md.template`).
- Record decisions/trade-offs in the PR description and ADRs; don't rely on a chat transcript that will be lost.
- Review AI diffs more carefully than hand-written ones in security-, payment-, migration-, and parser-code — that's where generated mistakes cost most.
- Don't paste secrets, customer data, or unreleased sensitive material into prompts/tools (and don't let agents read them from the repo into context unnecessarily).
- Track when a feature was largely AI-generated if it's high-risk (payments, auth, legal text) so it gets an extra review pass.
- If the model is stuck in a loop or keeps guessing, stop and read the code/error yourself. Asking for a plan or a smaller step beats more retries.

## Definition of done for AI-assisted work

- [ ] I can explain every non-trivial line in the diff.
- [ ] Every new API/package/flag verified against the installed version/docs; no hallucinated deps.
- [ ] Tests added/updated for the behaviour (and would fail on the old bug); no weakened assertions.
- [ ] Typecheck, lint, tests, production build run and passing (output included or linked); deploy verified live where applicable.
- [ ] Manual pass: happy path + empty/loading/error + keyboard + mobile + themes (UI), or the relevant abuse/duplicate/edge paths (backend).
- [ ] No red-flag patterns from the checklist (silent fallbacks, over-abstraction, duplicates, scope creep, placeholders, generic styling/copy).
- [ ] Security review against `security/` docs for anything touching auth, input, uploads, money, secrets.
- [ ] Docs/README/env/changelog updated; wording reviewed against `writing/README.md`.
- [ ] Diff is small, scoped, reversible; commit/PR explains what and why; a human/reviewer approved.
