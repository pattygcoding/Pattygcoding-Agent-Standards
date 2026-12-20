# Internationalisation (i18n)

How copy and locales work across the portfolio sites and any product with translation files.

## Source of truth

- **The English locale file is the only place English UI copy lives.** Depending on the repo it is **`en_us.json`** (e.g. PG-Website: `src/assets/lang/en_us.json`) or **`en.json`** (e.g. `src/lang/en.json`, `src/i18n/en.json`) — **check the repo first and use whichever it already has; don't add a second English file.** Below, "the English locale file" means that file.
- Never hardcode user-facing strings in components, templates, emails, or tests that assert visible text (assert on keys/roles instead where practical).
- Keys are nested by feature/page: `menu.home`, `contact.email`, `credits.labels.source`. Keep names descriptive and stable — **never rename existing keys just for tidiness**; they are referenced by code and by every locale file.
- Within a feature, do not duplicate keys that mean the same thing; reuse.
- Don't store sentences containing multiple placeholders concatenated from parts — use one key with interpolation (`{languages}`, `{count}`, `{items}`).
- Only leaf values are translated; structure (branches, arrays, numbers, URLs) must stay identical across locales.
- When a repo has only the English file (no other locales yet), still put copy in that file — it is the seed for any future translations and keeps copy reviewable in one place.

## Adding or changing a string

1. Add the key to the English locale file in the correct nested location (matching the feature's existing grouping).
2. Use it in code through the translation accessor (`t("…")` from `useLang()` in React pages, or the repo's equivalent). Never compute a key by concatenating untranslated fragments unless the repo already does so for dynamic groups.
3. **Do not translate other locales yourself for a new key.** Other locale files (e.g. `es_es.json`, `fr_fr.json`, `de_de.json`) are maintained separately by the repo owner — edit only the English file unless the task explicitly asks for another locale or the repo documents its own translation process. Don't invent a pipeline or script that doesn't exist in the repo.
4. If you are changing the English wording of an existing key, change only the English file; mention in the PR that other locales may now be stale so the owner can refresh them. Never blank or delete translations in other locale files.
5. When a string is intentionally English-only (brand names, credit lines, technical labels), note it in the PR.

## Placeholders and formatting

- Placeholder syntax is `{name}` and must match between the English file and every locale that has the key. Don't translate the placeholder itself.
- Don't build sentences by concatenating `t(a) + " " + t(b)`. Some languages reorder words. Use one string with placeholders.
- Plurals: avoid hardcoding `"1 item"`/`"2 items"` logic in components; prefer separate keys (`single`/`multiple`) as repos do, or `Intl.PluralRules`.
- Dates, numbers, currency, relative time: use `Intl.*` with the active locale, never manual string building.
- Text direction: set `dir` for RTL locales; use logical CSS properties (`margin-inline-start`, `padding-block`) where the repo supports RTL.
- Locale files that are edited by hand (or by whatever tooling the repo happens to use) must remain valid JSON; if the repo ships a validation script or test, run it before committing.

## Runtime behaviour

- The active language comes from the URL (`?lang=`) and is preserved across internal links by `LangAwareLink`. Use it for in-app navigation instead of plain `<Link>` so the language survives.
- `<html lang>` updates with the language.
- Missing key behaviour: fall back to the English locale value (the repo's `t()` falls back), and never render the raw key path to the user. If you add a key and another locale lacks it, the English value shows — that's expected; don't "fix" it by copying English into every locale.
- Language-specific pages need `hreflang`/canonical handling only if the site's SEO scripts already do it — check `scripts/generate-og-pages.ts` / `generate-redirects.ts` before adding routes.

## Copy voice

- Plain, direct, confident. No exclamation-mark marketing fluff, no filler ("Welcome to my…").
- Sentence case for headings and buttons; no ALL CAPS except short labels/eyebrows where the design uses it.
- Use the terms already used elsewhere in the English locale file for the same concept (e.g. "Featured Projects", "Portfolio", "Contact Me").
- Keep strings short enough for the tightest layout — German/Finnish expansions are ~30% longer; avoid fixed-width containers sized to English.
- No emojis or AI buzzwords (see `design/avoiding-ai-ui-slop.md`).

## Locale file hygiene

- Valid JSON, UTF-8, no BOM, consistent 2-space indentation in the repo's style.
- Key order mirrors the English file.
- No leftover `"[TODO]"`, no empty strings, no duplicate keys in the JSON object.
- Don't reformat an entire locale file to "clean it up"; touch only the keys in scope.

## Checklist

- [ ] English locale file is the repo's existing one (`en_us.json` or `en.json`) — no second English file added.
- [ ] Every new visible string has a key there; no hardcoded English in components.
- [ ] New keys placed under the right feature group; existing keys not renamed.
- [ ] Only the English file edited for new/changed English copy; other locales untouched.
- [ ] Placeholders valid (`{name}`) and not translated; no concatenated sentences.
- [ ] `?lang=` preserved on new internal links via `LangAwareLink`.
- [ ] Layout survives a 30% string expansion.
- [ ] If English-only change requested: only the English locale file edited (and say so in the PR/commit).
