# Internationalisation (i18n)

How copy and locales work across the portfolio sites and any product with translation files.

## Source of truth

- **`en_us.json` is the only place English UI copy lives.** Never hardcode user-facing strings in components, templates, tests that assert visible text (assert on keys/roles instead where practical), or emails without a template.
- Keys are nested by feature/page: `menu.home`, `contact.email`, `credits.labels.source`. Keep names descriptive and stable — **never rename existing keys just for tidiness**; they are referenced by code and by every locale file.
- Within a feature, do not duplicate keys that mean the same thing; reuse.
- Don't store sentences containing multiple placeholders concatenated from parts — use one key with interpolation (`{languages}`, `{count}`, `{items}`).
- Only leaf values are translated; structure (branches, arrays, numbers, URLs) must stay identical across locales.

## Adding or changing a string

1. Add the key to `en_us.json` in the correct nested location (matching the feature's existing grouping).
2. Use it in code through the translation accessor (`t("…")` from `useLang()` in React pages). Never compute a key by concatenating untranslated fragments unless the repo already does so for dynamic groups.
3. Do not edit other locale files by hand for a new key unless the repo's pipeline requires it. Locales are regenerated/translated by the pipeline (`npm run translate` / `src/assets/lang/lang.py`).
4. If you are changing English wording of an existing key, also clear or refresh that key in other locales via the pipeline — stale translations are worse than untranslated fallbacks in some cases; follow the repo's process.
5. When a string is intentionally English-only (brand names, credit lines, technical labels), note it in the PR so translators don't churn it.

## Translation pipeline

- The pipeline script (`src/assets/lang/lang.py` / `npm run translate`) reads `en_us.json` and generates or updates locale files; `comp/en_us_diff_paths.json` tracks which paths need translating.
- `validate.py` checks: every locale is valid JSON, contains all diff paths, and has matching placeholders. Run it before committing locale changes.
- Use `translate:skip` / `translate:retry` variants for incremental runs; don't hand-edit hundreds of generated files.
- Never commit machine-translated content for a key you didn't change.

## Placeholders and formatting

- Placeholder syntax is `{name}` and must match between `en_us.json` and every locale (`validate.py` enforces this). Don't translate the placeholder itself.
- Don't build sentences by concatenating `t(a) + " " + t(b)`. Some languages reorder words. Use one string with placeholders.
- Plurals: avoid hardcoding `"1 item"`/`"2 items"` logic in components; prefer separate keys (`single`/`multiple`) as the repo does or `Intl.PluralRules`.
- Dates, numbers, currency, relative time: use `Intl.*` with the active locale, never manual string building.
- Text direction: set `dir` for RTL locales; use logical CSS properties (`margin-inline-start`, `padding-block`) where the repo supports RTL.

## Runtime behaviour

- The active language comes from the URL (`?lang=`) and is preserved across internal links by `LangAwareLink`. Use it for in-app navigation instead of plain `<Link>` so the language survives.
- `<html lang>` updates with the language.
- Missing key behaviour: fall back to `en_us.json` value (the repo's `t()` falls back), and never render the raw key path to the user.
- Language-specific pages need `hreflang`/canonical handling only if the site's SEO scripts already do it — check `scripts/generate-og-pages.ts` / `generate-redirects.ts` before adding routes.

## Copy voice

- Plain, direct, confident. No exclamation-mark marketing fluff, no filler ("Welcome to my…").
- Sentence case for headings and buttons; no ALL CAPS except short labels/eyebrows where the design uses it.
- Use the terms already used elsewhere in `en_us.json` for the same concept (e.g. "Featured Projects", "Portfolio", "Contact Me").
- Keep strings short enough for the tightest layout — German/Finnish expansions are ~30% longer; avoid fixed-width containers sized to English.

## Locale file hygiene

- Valid JSON, UTF-8, no BOM, consistent 2-space indentation in the repo's style.
- Key order mirrors `en_us.json`.
- No leftover English placeholder keys like `"[TODO]"`, no empty strings, no duplicate keys in the JSON object.

## Checklist

- [ ] Every new visible string has an `en_us.json` key; no hardcoded English in components.
- [ ] New keys placed under the right feature group; existing keys not renamed.
- [ ] Placeholders in `en_us.json` documented by usage and not translated.
- [ ] `validate.py` (or equivalent) passes after locale changes.
- [ ] `?lang=` preserved on new internal links via `LangAwareLink`.
- [ ] Layout survives a 30% string expansion (longest existing locale or forced test).
- [ ] If English-only change requested: only `en_us.json` edited, other locales untouched (and say so in the PR/commit).
