# Writing Voice: Proper Wording That Doesn't Sound AI-Generated

How to write copy, docs, PRs, commit messages, comments, emails, and release notes so they read like an experienced engineer wrote them — not like a language model. Applies to UI copy (alongside `design/avoiding-ai-ui-slop.md`), repo docs, and anything else a human reads.

**Enforcement:** `review` (plus the banned-phrase scan in `configs/ci-policy-check.sh` where wired).

## The standard

Write like a competent engineer explaining something to a colleague: **specific, plain, direct, short.** Every sentence should carry information the reader needs. If a sentence could be deleted without losing meaning, delete it.

- **Concrete over abstract:** name the thing, the number, the command, the file. "Import handles German `1.234,56` amounts" beats "robust internationalisation support".
- **Short sentences, one idea each.** Break long subordinate clauses apart.
- **Active voice, verb first** where natural: "Run `npm test`" not "Tests should be run".
- **Plain words.** Say "use", not "utilise"; "start", not "commence"; "help", not "facilitate"; "so", not "therefore"; "because", not "due to the fact that"; "to", not "in order to".
- **Consistent terminology** with the rest of the repo/site (use the product's own names: "Takeoff Engine", "takeoff", "manage subscription", etc.).
- **Sentence case for headings, labels, buttons, and commit subjects.** No title-case marketing headlines, no ALL CAPS except short eyebrows where the design does it.
- **No emojis, no exclamation marks** (except quoted UI copy that would legitimately have one, which here is none).
- **Punctuation restraint:** prefer commas and full stops over chains of em dashes. Use a semicolon only when it earns its place. Don't start sentences with "Additionally," / "Furthermore," / "Moreover," as filler.
- **Match the audience:** UI copy is short and scannable; docs are complete and precise; error messages say what happened + what to do; commit bodies explain why.
- **Write in US English** ("color", "organize", "customize") unless a repo specifies otherwise, and keep it consistent within a document.
- **Read it aloud.** If you'd be embarrassed to say it to a colleague, rewrite it. If it sounds like a press release, rewrite it.

## AI-writing tells: remove on sight

**Words and phrases to cut (or replace):**

- Hype/abstract nouns: delve, voyage/journey ("your digital journey"), landscape, realm, tapestry, ecosystem (unless literally software ecosystem), paradigm, synergy, leverage (as a verb), elevate, empower, supercharge, unleash, streamline, revolutionise, transform, revolution, game-changer, cutting-edge, state-of-the-art, robust, seamless, frictionless, holistic, comprehensive (as filler), innovative, dynamic, bespoke, curated, immersive, intuitive, powerful, next-generation, best-in-class, world-class.
- Verbs: utilise, facilitate, commence, terminate, endeavour, ascertain, showcase, underscore, harness, foster, bolster, accelerate (as filler), unlock, navigate (figurative), dive into, explore (as filler "let's explore"), **spearheaded** (and spearhead/spearheading — say "led", "started", "built", "ran").
- Connectives/hedges: additionally, furthermore, moreover, notably, importantly, ultimately, indeed, arguably, it's important to note that, it's worth noting that, it should be noted that, in today's fast-paced world, in an ever-evolving landscape, at the end of the day, when it comes to, with that being said, that being said, that said.
- AI sentence patterns: **"It's not X, it's Y."** (banned outright — UI copy, headings, docs, PRs) / "It's not just X, it's Y." / "X isn't just a tool; it's a…" / "Not just X — it's Y." / "More than just a…" / "Whether you're a … or a …, …" / **"Call it X, call it Y. Either way…"** (banned outright) / "The result? …" / "And that's exactly why…" / "That's precisely why…" / "Let's dive in." / "In conclusion," / "By the end of this guide, you'll…" / "Imagine a world where…" / "Say goodbye to X and hello to Y." / three-item lists of adjectives ("fast, reliable, and scalable") / rhetorical question openers / "This means that…" repeat-framing.
- Lists of exactly three with parallel structure in every paragraph (the LLM drumbeat). One tricolon in a piece is fine; four in four paragraphs is a signature.
- **Rhetorical contrast chains (the debate-bot voice):** "Unlike X, we…", "While others sit around…, we…", "We don't win by X, we win by Y" (same-stem contrasts), "We weren't a think tank; we are a do tank." One contrast in a piece is fine. A stack of them is banned: it reads like a model arguing against a cartoon version of the other side.
- **Definitional template:** "X is a bridge between A and B looking for C", "X is a platform that connects…". Say what the thing does in a real sentence with a noun and a verb.
- **Assistant rebuttal scaffold:** greeting + "As the person who ran this, let me clarify a few things." + structured point-by-point clarifications. That is chat-assistant response scaffolding, not a reply. Answer the specific claim; don't announce your authority to answer it.
- **Mic-drop explainers:** "That's how a job board works.", "That's how it works." after a plain fact. State the fact; drop the punchline.
- **Strawman opener:** "While others sit around complaining…" attacks a position nobody stated instead of the argument in front of you.
- **Reflexive hedge:** "Not every X will be right for every Y", "Results may vary", "This won't work for everyone". Models add these to sound reasonable; humans defending a product don't.
- **Generic future promise:** "As more X join, candidates will have access to a variety of…". No number, no date, no name. Cut it or make it concrete.
- **Slogan close:** "America is still the land of opportunity. We're going to keep proving it." End on the fact, the next step, or a plain question. Not a bumper sticker.
- **Vague intensifier "real":** "real opportunities", "real solutions", "real results". Say what the thing actually is.
- **"By the way,"** as the opener of a paragraph in a formal reply. It is a chat-model soft transition.
- Excessive rounding: "isn't just about code" / "it's about people".
- "Not only … but also …" outside genuine emphasis.
- Overusing bold in prose, or bullets where a paragraph reads better.
- Em dashes everywhere — one per paragraph is plenty; restructure instead.
- Emojis: none, ever, in docs/UI/commits/PRs (`design/avoiding-ai-ui-slop.md`).

**Structural tells:**

- Opening with a generic definition ("In software development, testing is the process of…") instead of the point.
- Restating the prompt as the first paragraph ("Sure! Here is a comprehensive guide to…").
- Summarising the same thing three times (intro, body, conclusion).
- Balanced "on the one hand / on the other hand" with no position taken.
- "Key takeaways" lists that repeat the body.
- Symmetrical paragraphs that all have the same length and rhythm.
- Placeholder-sounding names/examples ("John Doe", "Acme Corp", "your-company.com") when a real example exists.
- Cheerful filler sign-offs ("I hope this helps!", "Let me know if you have any questions!").

## Replacement table

| Instead of | Write |
| --- | --- |
| utilise, leverage | use |
| spearheaded / spearhead | led, started, built, ran |
| facilitate | help, make possible, do |
| commence / initiate | start |
| terminate | end, stop, close |
| endeavour | try |
| ascertain / determine | find, check |
| in order to | to |
| due to the fact that | because |
| at this point in time / currently | now |
| prior to | before |
| subsequent to / following | after |
| in the event that | if |
| a number of / numerous | several, many, 5 |
| additional | more, also (or nothing) |
| however | but |
| therefore | so |
| furthermore / moreover | also, and |
| approximately | about, ~ |
| demonstrates | shows |
| optimise | improve, speed up, reduce (say which) |
| seamless experience | (say what works without steps: "no login required") |
| powerful, robust, comprehensive | (delete or give the fact) |
| best practices | (name the practice) |
| solution | (name the thing: app, feature, fix) |
| implement a solution for X | fix X / add X |
| user-friendly | (say what makes it easy: "two fields", "one click") |
| cutting-edge / modern | (delete) |
| ensure | make sure, check |
| utilise the existing infrastructure | use the existing setup |

## Where the voice applies (with examples)

### UI copy

- Buttons: verb + object, sentence case. "Save changes", "Create account", "Send message", "Delete project". Not "Submit", "Get Started Now", "Continue to the next step".
- Headings: what the section is. "Pricing", "Import", "Billing" — not "Unlock Your Potential".
- Empty states: what would be here + one action. "No projects yet. Create a project to start estimating." Not "Nothing to see here! ✨".
- Errors: what happened, what to do. "Couldn't load your projects. Check your connection and try again." Not "Oops! Something went wrong 😅". Include a request id when support needs it.
- Success: short confirmation. "Changes saved." "Message sent."
- Tooltips/help: one sentence explaining the field or why. No restating the label.
- Onboarding: steps described by what the user does, not "embark on your journey".

### README / docs

- First line says what the repo is: "Takeoff Engine turns CSV and Excel takeoffs into client-ready estimates and proposals." Then quick start, scripts, deploy, structure (`docs/README.md`).
- No "Welcome to the ultimate guide to…", no badges-as-decoration you don't need, no "Table of contents" for a 30-line README.
- Commands exact and copy-pasteable; no `...` hiding important flags.
- Explain the why for non-obvious setup; don't narrate obvious steps ("Now open the file").

### Commit messages

- Subject: imperative, ≤ 72 chars, no period, Conventional Commit prefix where the repo uses it (`git-and-ci/README.md`).
  - Good: `fix(import): handle comma decimal separators in European CSVs`
  - Bad: `Updated the parser to fix the issue with numbers` / `This commit addresses various improvements to the import functionality`
- Body: why the change was needed, anything non-obvious, migration notes. Not "I have updated the code to…" — describe the change, not yourself.

### PR descriptions

- **What changed** (one paragraph, plain), **why**, **how it was verified** (commands/tests/live check), risks/rollback, screenshots for UI.
- Not "This PR introduces a comprehensive refactor of the authentication flow, ensuring a robust and seamless experience for users." Instead: "Replaces the hand-rolled session check with Firebase Auth's verifier. Fixes expired-session 401 loops. Tests: added `session.test.ts`; `yarn test` and `yarn build` pass."
- State what was not done/left; answer review questions directly.

### Code comments and docstrings

- Explain why, not what. "React 19 removes hoisted meta nodes itself; detaching them throws `removeChild` during commit." — good. "// Loop through items" — delete.
- Present tense, no exclamation, no "TODO: implement this properly" without an issue/owner.
- Docstrings: description, params, returns, throws, units (ms/bytes/cents). No "This function is designed to…" padding.

### Release notes / changelog

- User-facing: "Imports now handle German `1.234,56` numbers." "Fixed a bug where cancelling at period end did not update the status badge." Not "Various improvements and bug fixes." Not "We're excited to announce…".
- Breaking changes first, with the migration step.

### Emails and notifications

- Subject: what it is about, no clickbait, no "Action Required!!!".
- Body: why you're emailing, what to do, any deadline, sign-off with a real name. Promotional mail follows `email/README.md` (address, unsubscribe, ad notice).
- Plain text works; no "Dear valued customer". Use the person's name or "Hi" if unknown.

### Legal / policy pages

- Plain-language where possible (10th-grade reading), numbered sections, defined terms, dates. Legal precision may require longer sentences but still avoid buzzwords. Reviewed by counsel (`legal/README.md`).

## Rewrites (before → after)

| AI-sounding | Proper |
| --- | --- |
| "We're excited to announce a comprehensive overhaul of our import experience, delivering a seamless workflow for estimators." | "Import now accepts PlanSwift CSV exports and handles European number formats." |
| "This function is responsible for validating that the user has the appropriate permissions to access the resource." | "Throws 403 if the user isn't a member of the org that owns `project`." |
| "Oops! Something went wrong. Please try again later." | "Couldn't save the estimate. The server returned a 500 — your edits are still in this tab. Retry or copy them out." |
| "Unlock your potential with our cutting-edge takeoff platform." | "Turn a CSV takeoff into a priced, client-ready proposal." |
| "Leverages a robust, scalable architecture to deliver best-in-class performance." | "The API runs on Express + Supabase Postgres; pages are prerendered at build time." |
| "Please note that this action cannot be undone." | "This deletes the project and its files. It can't be undone." |
| "Delve into our comprehensive suite of tools designed to streamline your workflow." | "Price takeoffs, generate proposals, and export PDFs." |
| "Utilise the `--skip` flag in order to bypass the download step." | "Pass `--skip` to skip the download." |
| "It's important to note that tokens are stored securely." | "Tokens live in Keychain and never touch `UserDefaults`." |
| "We're committed to protecting your privacy and ensuring a secure experience." | "We collect your email, project files, and usage events. We don't sell data. See the Privacy Policy for retention." |
| "This PR addresses the aforementioned issue by implementing a comprehensive solution." | "Fixes the 404 on `/credits` by adding the route to the prerender table." |
| "Simply navigate to the settings page and toggle the option to enable it." | "Turn it on in Settings." |
| "Enhance your experience with our seamless, intuitive interface." | (delete; describe the feature instead) |

## Quick checks before you ship writing

1. **Grep the banned list** in the diff/English locale file (case-insensitive): `delve|leverage|seamless|robust|elevate|supercharge|utilize|utilise|streamline|empower|foster|comprehensive|cutting-edge|premier|unlock|game-chang|paradigm|journey|tapestry|landscape|furthermore|additionally|moreover|it's important to note|it's worth noting|in today's|at the end of the day|not just|more than just|whether you're|spearhead|call it .+, call it|that's precisely why|hope this helps`.
2. **Contrast-chain count:** if the piece has more than one "not X, but Y" / "Unlike X, we…" / "We don't win by X, we win by Y" construction, cut all but one. Same for tricolons: one per piece, not one per paragraph.
3. **Cut 10%:** delete one sentence per paragraph that adds no information; see if it reads better (it usually does).
4. **Read aloud test:** would a busy engineer say this? Does it sound like a brochure?
5. **Specificity test:** does every claim have a name/number/command/example behind it, or is it an adjective?
6. **Length test:** headings short; buttons ≤ 3 words; errors ≤ 2 sentences; README quick start ≤ 5 minutes.
7. **Consistency:** same terms, same tone, same punctuation as the rest of the repo/site.
8. **No emojis, no exclamation marks, restrained em dashes, no rhetorical patterns.**

## Anti-patterns

- Running copy through a "humanizer" that adds typos/slang/fake casualness — the target is plain professional writing, not performance.
- Rewriting in a breezy first-person voice ("Hey folks, quick one…") for product copy/UI; keep it neutral and direct.
- Using a thesaurus to avoid repeating a technical term — repeat the technical term.
- Over-compressing into fragments that lose the subject ("Fixed. Tests. Done.") where a sentence belongs.
- Turning every paragraph into bullets; prose is fine in READMEs, PRs, ADRs.
- "Human-sounding" exclamation or casual filler ("Honestly, this is awesome") — not the goal.
- Leaving AI leftovers in the diff: "Sure, here's the updated code", "Note that…", "In summary…".

## Checklist

- [ ] Banned list grepped; no buzzwords/hedges/rhetorical patterns/AI tics in code, copy, docs, commits, PRs. At most one contrast construction and one tricolon per piece; no "Call it X, call it Y", no "spearheaded", no "Hope this helps".
- [ ] Every claim specific (name/number/command) or deleted.
- [ ] UI copy: verb + object buttons, sentence case, errors say what to do, no emojis/exclamation marks.
- [ ] Docs/README: what/quick start/scripts/deploy/structure, exact commands, no filler intro or repeated summary.
- [ ] Commit subject imperative ≤ 72 chars, body explains why; PR what/why/verified.
- [ ] Comments explain why; stale/narrating comments removed; docstrings accurate.
- [ ] Read aloud + cut-10% tests done; terminology matches the product.
- [ ] Legal copy stays precise and council-reviewed; promotional email footer rules followed (`email/README.md`).
