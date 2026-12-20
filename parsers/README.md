# Data Ingestion and Spreadsheet Parsers

Rules for code that ingests user-supplied files — CSV, TSV, Excel (XLSX), PDFs with tabular content, JSON exports — and turns them into structured records (estimates, takeoffs, imports, invoices). These bugs are expensive: a misparsed row becomes a wrong bid or a wrong invoice.

**Enforcement:** `test` / `ci` / `review`.

## Locale number formats (dot vs comma)

- **Never assume a single number format.** Inputs can be `1,234.56` (US/UK) or `1.234,56` (DE/NL/IT/ES/BR/etc.), or Swiss `1'234.56`, or French `1 234,56` with narrow/non-breaking spaces.
- Detect the format from the file as a whole (header/locale hints, column majority, explicit language setting), then parse every number in that column with the same format; do not decide per cell (values like `1.500` are ambiguous alone).
- Prefer a locale-aware parser (`Intl.NumberFormat` / `Intl` in JS, `Decimal` with locale in Python `babel`, `NumberFormat` in Java) over regex stripping. Validate the parsed result round-trips (`format(parse(x)) ≈ x`).
- **Currency:** detect currency symbol/code per column/cell; a column may contain `$` and `€` (multi-currency) — don't sum mixed currencies silently; convert or flag.
- **Percentages** may be `12%`, `0.12`, or `12` depending on the sheet — decide by column semantics and validate range (0–100% vs 0–1), never guess per row.
- **Store money as integers (minor units) or exact decimals**; parse to `Decimal`, not float. Only round at display time / final calculation, with explicit rounding mode (half-even or half-up documented).

## Dates and times

- Excel stores dates as serial numbers (with the 1900 leap-year bug) — use the library's date conversion, not `new Date(serial * 86400000)`.
- Ambiguous `03/04/2026` (US vs EU) must be resolved by locale/sheet metadata or flagged for review; never default silently.
- Store/report dates as date-only (`YYYY-MM-DD`) when no time is present — don't shift across timezones (see `web/README.md` and `database/README.md`).

## Headers, subtotals, and structure

- **Header rows are not always row 1.** Handle title rows, blank rows, multi-line headers, merged header cells (XLSX), and repeated headers on every page/sheet. Detect the header row robustly and expose the detected mapping for review.
- **Deduplicate totals and subtotals.** Sheets frequently contain line items followed by a "Subtotal"/"Total" row, group headers, section summaries, or repeated blocks. Summing everything double-counts. Identify and exclude subtotal/total rows via keyword + structure + arithmetic checks (`sum(line items) ≈ subtotal`), and verify extracted totals against computed sums; mismatch → review.
- **Addenda and layered documents.** Change orders, addenda, revised sheets, and layered PDFs override earlier lines. Apply them in order with an explicit precedence model (by id/line reference/date); never merge blindly by row position. Keep the source reference (sheet, row, page) on each parsed line.
- **Empty vs zero vs missing.** Blank cell ≠ 0. Missing quantity is "unknown", not 0; missing price is not "$0.00". Propagate explicit null/unknown and flag rows missing required fields rather than filling defaults.
- **Signs and exclusions.** Preserve negative quantities, credit lines, returns, "deduct"/"exclude"/"omit" flags, and parentheses negatives `(123.45)` exactly. Never `abs()` values, never drop rows because they're negative, never apply an exclusion flag twice. Sign semantics get unit tests per case.
- **Formulas:** read the cached value (XLSX) and keep the formula string for diagnostics; if no cached value exists, treat as unresolvable — don't evaluate arbitrary formulas.
- **Units and conversions:** capture the unit column (mm/m, LF/SF, kg/lb) and convert deterministically with documented factors; don't guess a unit when absent — use the project setting or flag.

## Encodings, delimiters, and malformed files

- Detect encoding (UTF-8 with/without BOM, UTF-16, Windows-1252) and delimiter (`,`, `;`, `\t`, `|`) by sniffing + header heuristic; allow the user to override.
- Handle quoted fields with embedded delimiters/newlines/quotes, ragged rows, trailing empty lines, and duplicate column names.
- Enforce **size and row limits** before parsing (and decompressed size for XLSX/zip — see `security/file-uploads.md`); parse in streaming mode for large files.
- Limit nesting/recursion; never let a malformed file hang the worker — use timeouts.
- **CSV/XLSX injection (export side):** when exporting cells that begin with `=`, `+`, `-`, `@`, tab, or CR, prefix with `'` or quote per the destination app's rules (see `security/file-uploads.md`).

## Parsing pipeline: deterministic first, LLM second

- Use deterministic parsing (libraries/column mapping) for everything it can handle — headers, numbers, dates, totals. Reserve the LLM for genuinely unstructured extraction (PDF text, free-form line descriptions) as described in `ai/llm-features.md`.
- The LLM never computes totals, signs, tax, or conversions; it returns candidate fields/line items with source references and confidence, validated and reconciled in code.
- Every parsed result carries a **provenance record** (file name/hash, sheet, row range, column mapping) so results can be audited and debugged.
- **Round-trip / invariant tests:** sum of line items equals extracted total; computed tax matches; quantities × unit prices match line totals; row count = source rows minus skipped (with counts of skipped by reason).

## Validation, confidence, and review

- Validate every parsed record against a schema (required fields, types, ranges, currency/unit compatibility).
- Assign confidence: deterministic parse + sanity pass = high; LLM-extracted or invariant mismatch = low → human review queue with reason codes and highlighted cells.
- Present the detected mapping/assumptions to the user before committing an import when the file is ambiguous (e.g. column mapping preview).
- Never silently drop bad rows; report them with counts and reasons, and let the user fix/re-upload.

## Fixtures and tests

- Keep a fixture corpus covering: US and EU number formats, multi-currency, subtotal rows, blank/zero/missing, negative/credit lines, parentheses negatives, merged headers, BOM files, semicolon-delimited CSV, ragged rows, Excel date serials, addenda overrides, huge row counts (generated), and every production bug ever fixed.
- Golden output files next to fixtures; tests diff parsed JSON exactly.
- Property tests/fuzzing for the number parser (round-trip, no float drift).
- Freeze fixtures during bug-fix loops (`ai/agent-loops.md`).

## Checklist

- [ ] Locale number/currency/date detection is file-level, not per-cell guesses; parsed with locale-aware library; money as Decimal/minor units.
- [ ] Header detection, subtotal/total dedupe, addenda precedence, and source references implemented and tested.
- [ ] Blank ≠ 0; missing required fields flagged; negative/credit/exclusion signs preserved and tested.
- [ ] Units captured and converted deterministically; formulas read as cached values.
- [ ] Encoding/delimiter sniffing with override; size/row/zip limits; streaming for big files.
- [ ] Deterministic math only; LLM (if any) returns data + confidence, never totals.
- [ ] Invariant checks (sums, tax, line totals) and mismatch → review with reason codes.
- [ ] Fixture corpus + golden outputs cover every listed edge case and every fixed bug.
- [ ] Export path sanitised against formula injection.
