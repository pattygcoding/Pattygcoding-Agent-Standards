# Machine-Readable Rule Checklists

One JSON file per category so agents and scripts can enumerate rules mechanically instead of skimming prose: the self-review prompt (`../ai/meta-prompting.md`) iterates entries and marks PASS/FAIL with `file:line`, and CI/audit scripts can read the same IDs.

Schema per entry:

```json
{
  "id": "UI-01",
  "rule": "short imperative rule",
  "severity": "must | should",
  "enforcement": "ci | test | review | manual",
  "doc": "design/avoiding-ai-ui-slop.md#anchor",
  "check": "how to verify (grep, test, look)"
}
```

Rules of the road:
- **IDs are stable.** Never renumber or reuse an ID; deprecate it (`"status": "retired"`) and add a new one.
- **One entry = one checkable rule.** If it can't be checked by grep, a test, or a 10-second look, it's a preference, not a checklist entry.
- **The doc is authoritative for nuance; the JSON is the index.** When a doc rule changes, update its entry in the same commit (the `checklists-sync` evals/audit catches drift between `UI-xx` tags in markdown and JSON IDs).
- **Categories:** `design.json`, `security.json`, `database.json`, `legal.json`, `payments.json`, `ai.json`, `writing.json`, `frontend.json`, `accessibility.json`, `mobile.json`, `testing.json`, `git-and-ci.json`.
