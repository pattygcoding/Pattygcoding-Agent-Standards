#!/usr/bin/env bash
# Keep Patrick's AI Rules permanently injected into Hermes' always-on SOUL.md.
# Idempotent: replaces the marked block (or appends it if missing); preserves everything
# else in SOUL.md. Safe to run after every `hermes update`, reboot, or AI Rules edit.
# Usage: bash scripts/apply-hermes-rules.sh [path-to-rules.md] [path-to-SOUL.md]
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RULES_MD="${1:-$HERE/configs/hermes-standing-rules.md}"
SOUL_MD="${2:-${HERMES_HOME:-$HOME/.hermes}/SOUL.md}"

[ -f "$RULES_MD" ] || { echo "missing rules file: $RULES_MD" >&2; exit 1; }
mkdir -p "$(dirname "$SOUL_MD")"
[ -f "$SOUL_MD" ] || : > "$SOUL_MD"

python3 - "$RULES_MD" "$SOUL_MD" <<'PY'
import re, sys
rules = open(sys.argv[1], encoding='utf-8').read().strip()
soul_path = sys.argv[2]
soul = open(soul_path, encoding='utf-8').read()
start = '<!-- HERMES-AI-RULES:START -->'
end = '<!-- HERMES-AI-RULES:END -->'
assert start in rules and end in rules, 'rules file must carry START/END markers'
if start in soul and end in soul:
    new = re.sub(re.escape(start) + r'.*?' + re.escape(end), lambda _: rules, soul, flags=re.S)
    action = 'updated'
else:
    new = soul.rstrip() + '\n\n' + rules + '\n'
    action = 'appended'
if new != soul:
    tmp = soul_path + '.tmp'
    open(tmp, 'w', encoding='utf-8').write(new)
    import os; os.replace(tmp, soul_path)
print(f'AI Rules block {action}: {soul_path}')
PY
