# AI, Agent Harness, and LLM Features

Rules for two related things: **agents working in the repo** (autonomous loops, harness discipline, common failure modes) and **LLM features inside products** (prompts, parsers, confidence gating, deterministic math).

| File | Covers |
| --- | --- |
| [`agent-loops.md`](agent-loops.md) | Stop conditions, caps, frozen fixtures, failure bucketing, no unbounded streak-chasing |
| [`meta-prompting.md`](meta-prompting.md) | Prompting the agent about how to prompt itself: rule precedence/conflict resolution, meta-prompting loop (frame → plan → generate → self-critique → red-team → verify → capture), task-brief/self-review/fix/red-team/rule-extraction/rules-maintenance templates, when not to meta-prompt, anti-patterns |
| [`proper-practice.md`](proper-practice.md) | Proper AI-assisted engineering vs vibe coding: understand before generating, context/constraints, small verified steps, verification gates, AI red flags checklist, good prompts, definition of done |
| [`llm-features.md`](llm-features.md) | Prompts as code, evals/fixtures, confidence gating, deterministic math, cost/timeouts, injection |
| [`costs-and-routing.md`](costs-and-routing.md) | AI cost and model routing: cheapest capable model with live-verified pricing, per-request/per-user/global spend caps + kill switch, cost logging, caching/batching, rate-limit throttling, deterministic fallbacks, failover, monthly review |
| [`pitfalls.md`](pitfalls.md) | Reward hacking, silent fallbacks, hallucinated packages, context drift, scope creep, over-engineering |

## Enforcement tags

Every rule in this folder carries one of these tags. The same tags are used across the repo index:

- **`ci`** — a workflow fails when the rule is broken (lint, test, policy check, size budget).
- **`test`** — a unit/integration/E2E test proves the rule.
- **`review`** — a human or reviewing agent checks it in the diff; no automated gate yet.
- **`manual`** — verified by a manual checklist/runbook step (rare; prefer converting to one of the above over time).

When a rule has no automated enforcement, say so honestly in the PR instead of implying it's gated.
