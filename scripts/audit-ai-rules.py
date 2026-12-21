#!/usr/bin/env python3
"""Validate the AI Rules repo's machine-readable layer.

Checks:
  1. every relative markdown link resolves;
  2. every checklists/*.json parses, has the required fields, and IDs are unique repo-wide;
  3. every rule ID referenced in evals/trap-prompts.json exists in a checklist;
  4. inline UI-xx tags in design/avoiding-ai-ui-slop.md §0 match design.json's UI-xx entries;
  5. every checklist `doc` path exists.
Exit 1 on any failure. Usage: python3 scripts/audit-ai-rules.py [repo-root]
"""
import json, re, sys
from pathlib import Path

root = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent)
problems = []

# 1) links
for md in list(root.rglob('*.md')) + list(root.rglob('*.template')):
    if '.git' in md.parts:
        continue
    text = md.read_text(encoding='utf-8')
    for m in re.finditer(r'\]\(([^)#\s]+)(#[^)]*)?\)', text):
        target = m.group(1).strip()
        if target.startswith(('http://', 'https://', 'mailto:')):
            continue
        if not (md.parent / target).resolve().exists():
            problems.append(f'broken link: {md.relative_to(root)} -> {target}')

# 2) checklists
ids = {}
required = {'id', 'rule', 'severity', 'enforcement', 'doc', 'check'}
for f in sorted((root / 'checklists').glob('*.json')):
    try:
        data = json.loads(f.read_text(encoding='utf-8'))
    except Exception as e:
        problems.append(f'{f.name}: invalid JSON: {e}')
        continue
    for entry in data.get('entries', []):
        missing = required - entry.keys()
        if missing:
            problems.append(f'{f.name}: entry {entry.get("id")} missing {sorted(missing)}')
        rid = entry.get('id')
        if rid in ids:
            problems.append(f'duplicate rule id {rid} in {f.name} and {ids[rid]}')
        ids[rid] = f.name
        if entry.get('severity') not in ('must', 'should'):
            problems.append(f'{f.name} {rid}: bad severity {entry.get("severity")!r}')
        if entry.get('enforcement') not in ('ci', 'test', 'review', 'manual'):
            problems.append(f'{f.name} {rid}: bad enforcement {entry.get("enforcement")!r}')
        # 5) doc path
        docfile = entry.get('doc', '').split('#')[0]
        if docfile and not (root / docfile).exists():
            problems.append(f'{f.name} {rid}: doc missing: {docfile}')

# 3) evals
evals = json.loads((root / 'evals' / 'trap-prompts.json').read_text(encoding='utf-8'))
for fx in evals.get('fixtures', []):
    for bucket in ('must', 'should'):
        for c in fx.get(bucket, []):
            if c['rule'] not in ids:
                problems.append(f'eval {fx["id"]}: unknown rule id {c["rule"]}')
    for d in fx.get('docs', []):
        if not (root / d).exists():
            problems.append(f'eval {fx["id"]}: missing doc {d}')

# 4) inline UI-xx tags vs design.json
design = json.loads((root / 'checklists' / 'design.json').read_text(encoding='utf-8'))
json_ids = {e['id'] for e in design['entries'] if e['id'].startswith('UI-') and 'avoiding-ai-ui-slop.md' in e['doc']}
slop = (root / 'design' / 'avoiding-ai-ui-slop.md').read_text(encoding='utf-8')
tagged = set(re.findall(r'\[(UI-\d{2})\]', slop))
for rid in sorted(tagged):
    if rid not in json_ids:
        problems.append(f'inline tag {rid} in avoiding-ai-ui-slop.md has no design.json entry')
for rid in sorted(json_ids):
    if rid not in tagged:
        problems.append(f'design.json {rid} is not tagged inline in design/avoiding-ai-ui-slop.md')

print(f'checklists: {len(ids)} rule IDs across {len(list((root/"checklists").glob("*.json")))} files; eval fixtures: {len(evals.get("fixtures", []))}; inline UI tags: {len(tagged)}')
if problems:
    print(f'FAILED ({len(problems)}):')
    for p in problems:
        print(' -', p)
    sys.exit(1)
print('OK: links, checklist schema, IDs, evals, inline tags all consistent.')
