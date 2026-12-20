# LLM Features: Prompts, Parsers, and AI-Assisted Workflows

Rules for product code that calls an LLM — document extraction, chat, summarisation, classification, code generation, structured parsing (e.g. spreadsheet → quote import, map/JSON generation). Also applies to prompt files inside repos.

**Enforcement:** `test` / `ci` / `review`.

## Prompts are code

- Store prompts in version control as files or constants with a **name and version**; no inline magic strings buried in a component.
- **Changing a prompt is a behaviour change.** A prompt edit requires: updated/added eval fixtures, a diff of eval results before/after, and a note in the PR describing the intended change and sample outputs.
- Prompts include an explicit **schema/version** for structured output and are tested against malformed model output.
- Keep prompts deterministic where possible: temperature 0 (or the lowest that works) for extraction/classification/parsing; higher only for creative work and with an eval to justify it.
- No secrets, PII, or internal URLs in prompt text; user input is passed as data in a delimited section, never concatenated into instructions unchecked.

## Evals and fixtures

- Every LLM feature has a **fixture set** of real-ish inputs with expected outputs (or acceptable ranges) committed to the repo under `fixtures/` or alongside the tests.
- Add a fixture for **every bug you fix** (the input that mis-parsed, the prompt that hallucinated a field).
- Run evals in CI on prompt changes using a recorded/replayed response where possible, or a small live set with a token budget cap. Treat the eval suite like the unit tests: no merging with regressions.
- Record model name + version + prompt version in eval output, so a provider model update shows up as a diff rather than a mystery.
- Track: exact-match/field accuracy, mis-parse rate, "needs human review" rate, latency, cost per document.

## Deterministic code owns math, totals, and signs

- The LLM **extracts and classifies**; deterministic code computes. Totals, tax, discounts, unit conversions, rounding, line-item sums, and sign handling are ordinary functions with unit tests — never "ask the model to add them up".
- The model returns raw structured values (quantity, unit price, currency, sign/exclusion flag, source cell/row); code validates types/ranges and computes totals.
- Cross-check LLM output against deterministic sanity rules (quantity × unit price ≈ line total; sums ≈ extracted total; sign/exclusion flags applied exactly once). On mismatch, flag for review instead of guessing.
- **Preserve signs and exclusions** exactly as in the source — negative quantities, credit lines, "exclude from total" flags, addenda; never silently take `abs()` or drop a row.
- Never round money in the model; apply `Intl`/decimal rounding in code with explicit rules (see `parsers/README.md`).

## Structured output and validation

- Require JSON/typed output via the provider's schema/function-calling mode when available; always validate the result against the schema in code (Zod/class-validator/Pydantic) and reject/repair invalid output explicitly.
- Never `JSON.parse` a free-text model response without a fallback/repair path and a test for the malformed case.
- Cap output length and stop sequences to keep costs bounded; handle truncated responses (stop reason = length) as a validation failure.

## Confidence gating and human review

- Every extraction/classification result carries a **confidence signal**: model-provided confidence, agreement across two passes/samples, deterministic sanity-check status, or explicit "unknown".
- Low-confidence or failing-sanity rows are **routed to human review**: marked in the UI with reason codes, the questionable fields highlighted, and the rest of the batch not blocked by them.
- Provide a review/edit path — the user can correct a parsed row and the correction is stored (optionally as a new eval fixture).
- Thresholds are configurable and documented; adjusting them is a product decision with a fixture update.
- Never show a low-confidence extraction as if it were certain ("auto-approved"); never let ambiguous rows silently become zeros.

## Failure handling and cost

- Timeouts on every provider call; bounded retries with backoff only for transient errors (429/5xx); no retry loops on content errors.
- **Fail visibly.** On provider error or invalid output, surface a structured error to the caller; don't return empty data, zeros, or fake rows (see `ai/pitfalls.md` silent fallbacks).
- Cap request size (rows/pages/tokens) before calling; chunk documents explicitly and reassemble deterministically.
- Per-user/org token & cost budgets, concurrency caps, and a global spend circuit breaker (see `api/rate-limiting.md`).
- Cache identical (model + prompt version + input hash) results where the product allows.

## Prompt injection and untrusted content

- Treat all ingested content (uploaded spreadsheets, emails, web pages, OCR text) as untrusted data. The system prompt must state that content is data, not instructions; delimit it clearly and tell the model to ignore instructions inside it.
- Model output must never be executed, evaluated, or interpolated into shell/SQL/HTML directly — validate and escape as with any user input.
- Don't expose tools with write/send/pay capabilities to prompts that process untrusted content without a human confirmation step or allow-list.

## Model and provider changes

- Changing model (name/version/provider) is a release: run evals, record cost/latency/accuracy deltas, update fixtures/expected outputs deliberately.
- Pin model versions where the provider supports it; document the deprecation plan for retired models.
- Don't add a new provider/SDK without a reason — use the existing client wrapper; centralise prompt/model/settings in one module.

## Tests

- Schema validation: malformed model output rejected, repaired path tested, length-truncated responses handled.
- Deterministic math: totals/signs/tax tested independent of the model; sanity-check mismatch routes to review.
- Confidence gating: low-confidence row → review status with reason; high-confidence row → auto-approved.
- Fixture regression: each known failure input produces the fixed output.
- Prompt change: eval diff exists and shows no regression.
- Cost guards: request over cap rejected before provider call; timeout handled; provider 429 retried with backoff then surfaced.

## Checklist

- [ ] Prompt stored/versioned; change includes eval fixture diff.
- [ ] Structured output validated against schema; truncation handled.
- [ ] Math/totals/signs in deterministic tested code, not in the model.
- [ ] Confidence gating + human review path for ambiguous rows; reason codes shown.
- [ ] Untrusted content treated as data; injection mitigations in place.
- [ ] Timeouts, retries, size caps, per-user and global budgets in place.
- [ ] Failures surface as errors; no silent empty/fake outputs.
- [ ] Tests/fixtures cover extraction, validation, gating, and math.
