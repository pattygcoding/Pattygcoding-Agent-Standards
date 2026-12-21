# Meta-Prompting: Prompting the Agent About How to Prompt Itself

Meta-prompting here means two things: (1) prompts that make an agent plan, critique, and revise its own work instead of one-shot generating it; and (2) the **meta layer of the AI Rules** — rules that tell the agent how to apply, prioritise, self-audit, and improve the rules themselves. This doc is both: the practice and the templates.

**Enforcement:** `review` (agent behaviour) / `manual` (rule maintenance).

## Where the AI Rules already meta-prompt (and where they don't)

Already covered elsewhere:
- **Task-scoped context prompts** — the root README "Start here: task routing" table says which docs to read per task type; `configs/AGENTS.md.template` points the agent at the rules and commands; stack adapters override generic docs.
- **Prompt examples** — `ai/proper-practice.md` has "Prompts that produce proper work" (what to say instead of "build a pricing page"/"make it secure"); `design/avoiding-ai-ui-slop.md` §5 has constraint prompts and anti-pattern lists.
- **Agent-loop control** — `ai/agent-loops.md` caps attempts, stop conditions, one hypothesis per attempt, frozen fixtures.
- **Wording / prompt quality for LLM features** — `ai/llm-features.md`, `writing/README.md` (banned phrases, "it's not X, it's Y").
- **Hermes integration** — `~/.hermes/SOUL.md` carries a standing-rules block telling the agent to load the skill and read the matching folder before work, and that new learnings must be written back.

Not covered until this doc:
- **What to do when rules conflict** (repo `AGENTS.md` vs adapter vs generic doc vs user's explicit instruction) and how to surface the conflict.
- **A required self-review pass**: after producing work, re-read the diff against the specific rule checklists, name the rules applied, and fix violations before claiming done.
- **Red-team/edge-case prompting** of your own output (adversarial user, abuse path, duplicate request, empty/error state, mobile, themes, screen reader, slow network).
- **How to prompt an agent with the rules** (rule-citing briefs, "list which rules you applied", "don't edit yet — critique first").
- **How to turn a failure/incident back into a rule** (retro → one imperative rule in the right folder → cross-link → no narrative), and when *not* to add a rule (one-off preference, already covered, contradicts an existing rule without replacing it).
- **How the rules themselves are prompted/maintained** — an agent editing AI Rules must apply AI Rules to the edit (no buzzword bloat, no duplicated rule, no contradiction, `writing/README.md` voice).

## Rule precedence and conflict resolution

When two instructions disagree, apply in this order (highest first):

1. **The user's explicit, current instruction** — overrides the docs for this task. If it contradicts a hard ban, do as asked but say which rule you're overriding in one line (don't silently break it, don't argue repeatedly).
2. **The repo's own `AGENTS.md` / `.cursorrules` / adapter** (`adapters/<stack>.md`) — project-specific conventions (commands, layout, framework overrides) win over generic folder docs.
3. **The AI Rules folder docs for the task** (`design/`, `security/`, `payments/`, `legal/`, …) — the authority for standards.
4. **Generic defaults / model habits** — never preferred over 1–3.

If two AI Rules docs conflict (e.g. an older line contradicts a newer hard ban), the **newer, more specific rule wins** for the task — and the agent fixes the stale doc in the same change (leave no contradictory text). If the conflict is with the user's preference vs an old doc, update the doc; don't just obey it silently. Never resolve a conflict by ignoring a security or legal rule — flag it instead.

## Meta-prompting loop (apply to every non-trivial task)

1. **Frame** — restate the task as: goal, audience, constraints, files in scope, out of scope, definition of done. Route it through the root README table and read the matching docs *before* generating (`ai/proper-practice.md` §1).
2. **Plan** — for anything > ~1 file or ~50 lines: list files to touch, approach, rules that apply (name them with paths), tests to add, risks. Review the plan; only then generate.
3. **Generate small** — one step, smallest change, existing patterns/helpers/tokens first.
4. **Self-critique before declaring done** — run the "Self-review prompt" below against your own diff using the matching `checklists/*.json` rule IDs; fix and repeat until clean. Do not ask the user to catch violations your rules already list.
5. **Adversarial pass** — run the "Red-team prompt" (edge cases, abuse, duplicates, accessibility, mobile, themes, tests that would fail if broken).
6. **Verify** — typecheck/lint/tests/build + live check; paste/state evidence; list anything not run.
7. **Capture** — if you learned a reusable preference/rule, write it back: skill (`skill_manage`) + AI Rules folder (one imperative rule + why) + cross-link. If Hermes's SOUL block needs updating, edit `configs/hermes-standing-rules.md` and run `scripts/apply-hermes-rules.sh`.

### When not to meta-prompt

- Trivial asks (one-line answer, rename, status check) — don't spin the full loop; match effort to weight.
- The user is explicitly in a hurry or wants a spike — timebox and say what verification was skipped.
- Don't loop on self-critique forever: two revision passes max unless a real defect remains; if still failing, stop and report (`ai/agent-loops.md` caps). Never weaken a test or delete a rule to make the self-review "pass".
- Don't ask the agent "are you sure?" in a loop — it's not evidence. Evidence is running the check.

## Meta-prompt templates

**Task brief (provide/ask for before coding):**
> Goal: <concrete outcome>. Read the AI Rules routing table and the docs for `<task type>`; list the files you will touch, the rules that apply (with paths), tests to add, and risks — then stop and show the plan. Constraints: <stack, package manager, files in scope, no new deps, no refactors outside scope, follow existing tokens/patterns>. Done means: <checks + live verification>.

**Self-review prompt (agent reviews its own diff, no edits yet):**
> Review this diff against the AI Rules. Load the matching `checklists/*.json` files (e.g. `design.json`, `security.json`, `database.json`, `legal.json`, `payments.json`, `ai.json`, `writing.json`) and go entry by entry: say PASS or FAIL per rule ID (`UI-04`, `SEC-02`, …) with `file:line` and the exact fix. List rules you *did not* satisfy and can't fix. Do not change code yet.

**Rule-ID citation:** name the IDs you applied in the PR/answer (e.g. "applied UI-01..UI-21, WRITE-02..05, SEC-07"). Check that your work also passes the trap fixtures in `../evals/` if the change touches a covered area.

**Fix prompt:**
> Fix only the FAIL items above, smallest diff per item. After each fix, re-run the check that proves it. Don't touch unrelated lines. Report: what changed, what was verified (command + result), what remains.

**Red-team prompt (after the happy path works):**
> Assume this change is adversarial/real-world messy: empty state, 1 item and 1,000 items, 60-char word, slow network, offline, double-click, retry/replay, another signed-in user/tenant, screen reader + keyboard only, 320px, light+dark, reduced motion, locale formatting. For each, say what happens now and whether a test covers it; add missing tests/states. For payment/webhook/upload/AI paths, also list the abuse/duplicate/cost scenario.

**Rule-extraction prompt (after a failure/incident or user correction):**
> From this correction/failure, write ONE imperative rule (with a short "why") in the right AI Rules folder, in the repo's voice (plain, specific, no buzzwords). Check whether an existing rule already covers it or conflicts (update/replace rather than duplicate). Link it from the folder README and any cross-referenced checklists; if it's a standing Hermes-level rule, update `configs/hermes-standing-rules.md` and re-apply to SOUL.md. Don't add a rule for a one-off preference that isn't generalisable.

**Rules-maintenance prompt (editing AI Rules itself):**
> Apply AI Rules to the edit: no duplicate rule (search first), no contradiction with existing rules, list entries updated where the doc is indexed (folder README, root README task routing / deeper guides, `configs/AGENTS.md.template` if it lists it), check links, keep bullets to one rule each ("rule + why"), run the AI-writing-tell grep, commit + push, and verify the remote file. Keep the repo a guide for agents: imperative sentences, concrete lists, no narrative fluff.

## Prompting practices that make rules land

- **Cite the rules in the brief** ("Use `design/avoiding-ai-ui-slop.md` §0 + `accessibility/README.md`; list which rules you applied") — an agent that names the rule is far less likely to skip it than one told to "make it nice".
- **Put constraints as bans + replacements** ("no pill borders → hairline borders; no spinners → skeletons") rather than taste adjectives ("modern", "clean"). The banned list is the strongest legal prompt; "make it modern" is the weakest (`design/avoiding-ai-ui-slop.md` §5).
- **Give real examples/fixtures** (failing CSV, real long strings, real error from logs) not descriptions-of-examples.
- **One task per prompt/commit**; don't bundle a bug fix, redesign, and dep upgrade.
- **Ask for the plan before code** on anything non-trivial; reject plans that don't name rules/tests.
- **Ask for evidence, not assurance** — "paste the test output, state what couldn't run" beats "confirm it works".
- **Fresh-eyes review** — after generating, a second pass (new context/session/agent or a structured checklist review) catches what the author missed; that's what the review prompts simulate.
- **Don't over-prompt:** a 2,000-word brief for a one-line change is itself slop. Enough context to make the right change, no more.
- **Never paste secrets/customer data** into prompts (`ai/llm-features.md`, `security/README.md`).

## Anti-patterns

- "Be thorough and production-ready" — vague, no checkable behaviour; replace with concrete gates.
- Asking the model "is this correct/secure/accessible?" without the checklist or the command — it will say yes to itself; require FAIL items with `file:line` and command output.
- Self-review that turns into "looks good" — a self-review with zero findings on a non-trivial diff means the review prompt was too soft; the self-review checklist should be run item by item.
- Editing the rule doc to match buggy code; deleting a failing test to satisfy the checklist; "fixing" a rule conflict by dropping the security rule.
- Adding every preference as a new folder/rule instead of editing the existing one; duplicate rules in README + deep guide that drift.
- Meta-prompting as procrastination — endless plans/critiques with no working artifact. The deliverable is the tested code, not a beautiful plan.
- Prompting the agent to "sympathize/be human" in code review instead of demanding evidence.
- Re-running the same failed prompt without changing context/hypothesis (`ai/agent-loops.md`).

## Checklist

- [ ] Task routed via root README; matching AI Rules docs read before generating; plan shown for non-trivial work (files, rules cited, tests, risks).
- [ ] Rule precedence applied (user > repo AGENTS/adapter > AI Rules folder > defaults); any conflict flagged and the stale doc fixed, never silently ignored.
- [ ] Self-review run item by item against the relevant checklists with `file:line` FAIL items — not a rubber-stamp "LGTM".
- [ ] Red-team pass: empty/1000/overflow, slow/offline, double-submit/retry, cross-user/authz, keyboard/screen reader, 320px, light/dark, reduced motion, locale, abuse/cost; missing tests added.
- [ ] Verification evidence captured (commands + results, live check) and gaps stated; no claims without evidence.
- [ ] Learnings written back: one imperative rule + why in the right folder (dedupe checked, cross-links updated); Hermes-level rules synced via `configs/hermes-standing-rules.md` + `scripts/apply-hermes-rules.sh`; skill updated.
- [ ] AI Rules edits apply AI Rules to themselves: no contradictions/duplicates, links valid, voice plain, remote verified after push.
- [ ] Effort matched to task (no full meta-loop on trivial asks; no unbounded self-critique loops; two revision passes max before reporting).
