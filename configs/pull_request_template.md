# Copy to .github/pull_request_template.md

## What changed

<!-- One paragraph: what behaviour changed and why. Link the issue/ticket. -->

## Scope check

- [ ] Diff is limited to this task (no drive-by formatting, unrelated renames, or dependency bumps)
- [ ] No secrets, `.env`, build output, or `node_modules` committed
- [ ] No new dependency without justification (or: none added)
- [ ] No new/changed test assertions or snapshots unless explained below

## How it was verified

- [ ] Typecheck
- [ ] Lint
- [ ] Unit/component tests
- [ ] Production build
- [ ] E2E / smoke (if applicable)
- [ ] Manual pass (keyboard, light/dark theme, 320px/desktop)
- [ ] Live URL verified after deploy (if deployed)

Paste key output/links:

## Test or fixture changes

<!-- If any existing test, assertion, or snapshot changed, explain why. Required by ai/pitfalls.md reward-hacking rule. -->

- None
- [ ] Explained below:

## Risk and rollback

- Risk level: low / medium / high
- Rollback plan: <!-- revert commit / redeploy previous / flag off — name the flag -->
- Feature flag / kill switch: <!-- name or N/A -->

## AI Rules check (see Pattygcoding-Agent-Standards)

- [ ] Accessibility: semantics, keyboard, focus, names, contrast (if UI)
- [ ] Security: input validation, authz, CSRF/CORS as applicable; no secrets; no raw HTML/shell/SQL
- [ ] i18n: new copy went in the repo's English locale file only (`en.json` or `en_us.json`), placeholders intact (if user-facing text)
- [ ] Design: no default AI gradients/emojis; tokens used; fonts unchanged (if UI)
- [ ] Observability: no PII/secrets in logs; structured errors (if backend/logging)
- [ ] Data: migration is expand/contract-safe with rollback/forward-fix noted (if schema change)
