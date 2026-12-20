# Autonomous Loops and Stop Conditions

Rules for any agent (or script) that iterates on its own: "keep trying until tests pass", "fix until CI is green", retry-until-success loops, self-healing jobs, and long-running generation pipelines.

**Enforcement:** `review` / `manual` (plus `ci` where a policy script can enforce it).

## Why this exists

Unbounded retry loops are how agents burn token budgets, pick up unrelated changes, weaken tests to make progress, and quietly turn a one-line fix into a 40-commit mess. An agent that never stops is not persistent — it is uncontrolled. Every loop needs a stop condition that is decided **before** the loop starts.

## Hard caps (must exist before the loop runs)

Every autonomous loop defines, in its prompt/script and in the task log, all of:

- **Wall-clock cap** — e.g. 20 minutes of work, or 3 CI runs, whichever comes first.
- **Attempt cap** — e.g. max 3 fix attempts per failing test, max 5 CI cycles. "7 in a row" streak-chasing is banned; each retry must be a *different* hypothesis, not a re-roll.
- **Commit cap** — e.g. max 5 commits in one autonomous run; beyond that it must stop and report.
- **Token / cost cap** — a budget for the run (e.g. `$2` or N tokens); the loop stops when spent and reports what's left.
- **File/scope cap** — the loop may only touch files within the requested scope; touching anything else ends the run.
- **Blast-radius cap** — no deploys, migrations, mass renames, dependency additions, or deletions inside an autonomous loop unless explicitly listed as allowed for that task.

When a cap is hit: **stop, summarise what was tried and what failed, list the remaining hypothesis, and hand back to the user.** Never silently extend the cap.

## Stop conditions (all of them)

A loop ends when any of these is true — success is only one of them:

1. Success criterion is met and verified (tests pass, CI green, output validated).
2. **Same failure repeated twice** with the same root cause (don't keep poking it).
3. **Failure buckets keep changing** with no reduction in count (thrashing).
4. **No progress in N attempts** (N = 2–3): the diff is empty, the error is identical, or the score doesn't improve.
5. A cap above is reached.
6. The loop needs information it cannot obtain (missing credentials, missing product decision, ambiguous requirement) — stop and ask.
7. The fix would require weakening tests, changing public contracts, or work outside scope — stop and escalate.
8. **CI is red on the base branch** — stop; you're fixing on top of someone else's breakage (see `git-and-ci/README.md` red-CI discipline).

## Frozen regression fixtures

- Before iterating, **freeze the inputs**: capture the failing input (CSV/XLSX/JSON/prompt/request) into a fixture file under the repo's test fixtures, named after the issue, and commit or attach it to the task.
- **Never edit the fixture** to make the failure go away. The fixture is the contract; changing it is a deliberate decision with a note explaining why the expected output changed.
- For parsers/importers, keep a **golden output** (expected parsed rows/JSON) next to the fixture; the loop compares against the golden file.
- Snapshots/golden files updated during a loop require a diff review: a human-readable summary of every changed line.

## Diffed failure buckets

Instead of "is it fixed yet?", track **counts per failure bucket** between attempts:

```text
attempt 1: 14 failing  → parse_sign: 9, parse_number: 3, unexpected_header: 2
attempt 2: 14 failing  → parse_sign: 9, parse_number: 2, unexpected_header: 3   ← thrashing, stop
attempt 3:  6 failing  → parse_sign: 6                                          ← real progress
```

- Bucket failures by assertion/error type (or by test name prefix).
- Log the bucket table each attempt; the loop must show the diff between attempts.
- If total failing count doesn't decrease within 2 attempts, or a bucket grows while another shrinks, **stop** — the hypothesis is wrong, not the test.

## One hypothesis per attempt

- Each iteration: state the hypothesis ("rows are being double-counted because the subtotal row matches the amount column"), make the **smallest** change that tests it, run the check, record the result.
- Do not stack multiple speculative fixes in one attempt — you won't know what worked and can't revert cleanly.
- Do not refactor while the loop is running. Cleanup is a separate pass after the loop ends successfully.

## Reporting

When a loop ends (success or stop), report:

- Attempts used vs caps, time/cost spent.
- What changed (commit list/diff summary).
- What passed and what remains failing, with the failure buckets.
- For each remaining failure: the current hypothesis and what would be needed to test it.
- Whether any fixtures/tests were touched and why.

## Anti-patterns

- "Keep going until it works" with no caps.
- Re-running CI unchanged hoping for a different result (flaky retry disguised as fixing).
- Trying the same fix with tiny variations ("7-in-a-row" streak-chasing).
- Editing/deleting the failing test or fixture to get green.
- Editing multiple files outside scope to "clean up on the way".
- Ignoring a red base branch and stacking commits.
- Leaving the loop running as a background process with no timeout.
