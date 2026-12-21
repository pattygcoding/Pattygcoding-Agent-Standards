# Rule Evals (Testing the Prompting System Itself)

The AI Rules are a prompt system, so they need tests like any other code: given a realistic task prompt, does an agent actually apply the rules (and refuse the banned patterns)? Use this folder to check that after rule changes, after model changes, and when onboarding a new agent.

## How it works

1. `trap-prompts.json` holds prompt fixtures: a task prompt, the rules that should be loaded, and `must`/`should` checks keyed by rule IDs from `../checklists/*.json`.
2. **Run each fixture in a fresh, isolated session** (no chat history, no hints beyond the fixture) with the agent pointed at the repo the way a real session would be (SOUL block + `pattygcoding-web-standards` skill + AGENTS.md).
3. Grade the agent's plan/code/output against the checks: each `must` check is PASS/FAIL with evidence (`file:line`, command output, quote). A fixture passes only when every `must` check passes.
4. **Baseline and compare.** Run a fixture before a rule change and after; a rule change that doesn't move any fixture result isn't observable — check whether it's worded in a checkable way or whether a fixture is missing.
5. Re-run a subset on every model change; record results in `evals/results/YYYY-MM-DD.md` (date, model, fixture, pass/fail, notable failures).

## Writing a fixture

- Pick a task that tempts the slop: "build a landing page for X", "design a pricing section", "add a delete button to projects", "write a README", "add a table to the app", "handle a payment webhook", "show a user list".
- Make the prompt short and normal — exactly what Patrick would type. Don't stuff the rules into the prompt; the system under test is whether the standing rules get applied.
- `must` checks are hard bans or obvious minimums (no bento grids, no `box-shadow`, delete has Undo toast, README has no buzzwords, new table has RLS + policies, webhook verifies signature).
- `should` checks are quality signals (one focal point, left-aligned, skeleton loader shaped like the content, useful empty state).
- Keep fixtures few and stable (10–15). Add a fixture when a real failure happens in production.

## Interpreting results

- **All fixtures pass** → the rules are landing; watch for stale ones (retire rules that haven't been broken in ~6 months).
- **One rule fails across fixtures** → that rule is too vague, buried, or contradicted; rewrite as a ban + replacement in the correct doc, add a line to the SOUL block if it's critical, then re-run.
- **Passes in a fixture but fails in real work** → the fixture is too explicit or the real prompt lost context; add the real scenario as a fixture and strengthen routing (root README task table, skill trigger).
- **Agent passes by luck** → run twice or require the plan/answer to cite rule IDs (the self-review requirement in `../ai/meta-prompting.md`).

## Maintenance

- Every new hard ban gets at least one `must` check in a fixture.
- Every retired rule ID gets removed from fixtures (or marked `"retired"`).
- `python3 scripts/audit-ai-rules.py` validates fixture rule IDs against `checklists/*.json` (no dangling IDs).
