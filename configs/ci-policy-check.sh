#!/usr/bin/env bash
# Copy to scripts/ci-policy-check.sh in a repo and run from CI.
# Fails the build on common AI Rules violations in changed/committed files.
# Usage: bash scripts/ci-policy-check.sh [path ...]   (defaults to current dir)
set -uo pipefail

TARGETS=("${@:-.}")
FAIL=0
note() { printf 'POLICY: %s\n' "$1" >&2; FAIL=1; }

# Only scan source-like files, skip generated/vendor dirs.
list_files() {
  for t in "${TARGETS[@]}"; do
    git -C "$t" ls-files 2>/dev/null || find "$t" -type f 2>/dev/null
  done | grep -Ev '(^|/)(node_modules|build|dist|\.git|\.next|coverage|public/assets|vendor|wasm-pack-out)/' \
       | grep -Ev '\.(png|jpe?g|gif|webp|avif|svg|ico|woff2?|ttf|eot|wasm|pdf|zip|lock)$' \
       | sort -u
}

FILES=$(list_files)

# 1) Secrets / credential-looking strings (basic; pair with gitleaks in CI for real coverage)
if printf '%s\n' "$FILES" | grep -q .; then
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    if grep -nE '(AKIA[0-9A-Z]{16}|-----BEGIN (RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----|(api[_-]?key|secret|password|token)["'"'"']?\s*[:=]\s*["'"'"'][A-Za-z0-9_\-]{20,}["'"'"']|gh[pousr]_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9]{20,})' "$f" >/dev/null 2>&1; then
      note "possible secret in $f"
      grep -nE '(AKIA[0-9A-Z]{16}|-----BEGIN (RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----|(api[_-]?key|secret|password|token)["'"'"']?\s*[:=]\s*["'"'"'][A-Za-z0-9_\-]{20,}["'"'"']|gh[pousr]_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9]{20,})' "$f" | head -3 >&2
    fi
  done <<< "$FILES"
fi

# 2) console.log / print debugging in source (allow *.test.*, *.spec.*, scripts/)
while IFS= read -r f; do
  case "$f" in *.test.*|*.spec.*|*/scripts/*|*/config/*) continue;; esac
  case "$f" in *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.vue|*.svelte)
    if grep -nE '\bconsole\.(log|debug|trace)\s*\(' "$f" >/dev/null 2>&1; then
      note "console.log left in $f"; grep -nE '\bconsole\.(log|debug|trace)\s*\(' "$f" | head -3 >&2
    fi
    if grep -nE '\bdebugger\b' "$f" >/dev/null 2>&1; then note "debugger statement in $f"; fi
    ;;
  esac
done <<< "$FILES"

# 3) Test weakening: skipped/focused tests without an expiry annotation
while IFS= read -r f; do
  case "$f" in *.test.*|*.spec.*|*/tests/*|*/test_*.py|*_test.py|*Test.java|*Tests.cs)
    if grep -nE '(\b(it|test|describe|suite)\s*\.\s*(skip|only)\b|\bxit\s*\(|\bxdescribe\s*\(|\bxtest\s*\(|@(Disabled|Ignore)\b|pytest\.mark\.skip\b)' "$f" >/dev/null 2>&1; then
      note "skipped/focused test in $f (needs linked issue + expiry, see ai/pitfalls.md)"
      grep -nE '(\b(it|test|describe|suite)\s*\.\s*(skip|only)\b|\bxit\s*\(|\bxdescribe\s*\(|\bxtest\s*\(|@(Disabled|Ignore)\b|pytest\.mark\.skip\b)' "$f" | head -3 >&2
    fi
    ;;
  esac
done <<< "$FILES"

# 4) Raw hex colours in component styles (should use design tokens) — excludes token/theme definition files
while IFS= read -r f; do
  case "$f" in *tokens*|*theme*|*variables*|*globals*|*index.css|*app.css) continue;; esac
  case "$f" in *.css|*.scss)
    if grep -nE '#[0-9a-fA-F]{3,8}\b' "$f" >/dev/null 2>&1; then
      note "raw hex colour in $f (use a design token — design/README.md)"
      grep -nE '#[0-9a-fA-F]{3,8}\b' "$f" | head -3 >&2
    fi
    ;;
  esac
done <<< "$FILES"

# 5) AI-default gradient tell (blue/purple/indigo/cyan linear gradients) in styles
while IFS= read -r f; do
  case "$f" in *.css|*.scss|*.tsx|*.jsx)
    if grep -nEi '(linear|radial|conic)-gradient\([^)]*(#(6[0-9a-f]7|7[0-9a-f]eea|764ba2|8b5cf6|7c3aed|a855f7)|indigo|purple|violet|from-indigo|from-purple|via-purple|to-cyan|to-pink)' "$f" >/dev/null 2>&1; then
      note "default AI purple/blue gradient in $f (design/avoiding-ai-ui-slop.md)"
    fi
    ;;
  esac
done <<< "$FILES"

# 6) Large committed binary assets (budget check) — > 1 MB, non-media-source exceptions noted
while IFS= read -r f; do
  [ -f "$f" ] || continue
  size=$(wc -c < "$f" 2>/dev/null || echo 0)
  if [ "$size" -gt 1048576 ]; then
    case "$f" in *.wasm) ;; *) note "large file >1MB: $f ($((size/1024)) KB) — compress or load lazily (frontend/performance.md)";; esac
  fi
done <<< "$FILES"

# 7) AI-writing tells in markdown/docs (see writing/README.md) — warn-level list of the strongest tells.
while IFS= read -r f; do
  case "$f" in *.md)
    if grep -nEi "\b(delve|leverage|seamless|supercharge|unleash|elevate your|streamline|empower|cutting-edge|best-in-class|state-of-the-art|game-chang|paradigm|it'?s important to note|it'?s worth noting|in today'?s fast-paced|at the end of the day|not just [a-z ]+, (it'?s|but)|whether you'?re a .+ or a|spearhead\w*|call it [a-z ]+, call it|that'?s precisely why|hope this helps)\b" "$f" >/dev/null 2>&1; then
      note "AI-writing tell in $f (see writing/README.md)"
      grep -nEi "\b(delve|leverage|seamless|supercharge|unleash|elevate your|streamline|empower|cutting-edge|best-in-class|state-of-the-art|game-chang|paradigm|it'?s important to note|it'?s worth noting|in today'?s fast-paced|at the end of the day|not just [a-z ]+, (it'?s|but)|whether you'?re a .+ or a|spearhead\w*|call it [a-z ]+, call it|that'?s precisely why|hope this helps)\b" "$f" | head -3 >&2
    fi
    ;;
  esac
done <<< "$FILES"

# 8) UI hard bans (design/avoiding-ai-ui-slop.md §0): Lucide icons, Inter/Geist/Space Grotesk/IBM Plex Mono/JetBrains Mono, sparkle glyphs
while IFS= read -r f; do
  case "$f" in
    *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.vue|*.svelte|*.css|*.scss|*.html|*.json)
      if grep -nE "from ['\"]lucide-react|from ['\"]lucide['\"]|require\(['\"]lucide-react|@fontsource/(inter|geist|space-grotesk|ibm-plex-mono|jetbrains-mono)|fonts\.googleapis\.com/[^\"' ]*(Inter|Geist|Space\+Grotesk|IBM\+Plex\+Mono|JetBrains\+Mono)|@fontsource-variable/(inter|geist|space-grotesk|ibm-plex-mono|jetbrains-mono)" "$f" >/dev/null 2>&1; then
        note "banned UI dependency/font in $f (no Lucide icons; no Inter/Geist/Space Grotesk/IBM Plex Mono/JetBrains Mono — design/avoiding-ai-ui-slop.md §0)"
        grep -nE "from ['\"]lucide-react|from ['\"]lucide['\"]|require\(['\"]lucide-react|@fontsource/(inter|geist|space-grotesk|ibm-plex-mono|jetbrains-mono)|fonts\.googleapis\.com/[^\"' ]*(Inter|Geist|Space\+Grotesk|IBM\+Plex\+Mono|JetBrains\+Mono)|@fontsource-variable/(inter|geist|space-grotesk|ibm-plex-mono|jetbrains-mono)" "$f" | head -3 >&2
      fi
      if grep -nE "font-family[^;]*\b(Inter|Geist|Space Grotesk|JetBrains Mono|IBM Plex Mono)\b|fontFamily[^,}]*['\"](Inter|Geist|Space Grotesk|JetBrains Mono|IBM Plex Mono)" "$f" >/dev/null 2>&1; then
        note "banned font (Inter/Geist/Space Grotesk/IBM Plex Mono/JetBrains Mono) in $f — use the allowed project tokens"
        grep -nE "font-family[^;]*\b(Inter|Geist|Space Grotesk|JetBrains Mono|IBM Plex Mono)\b|fontFamily[^,}]*['\"](Inter|Geist|Space Grotesk|JetBrains Mono|IBM Plex Mono)" "$f" | head -3 >&2
      fi
      if grep -n '✨' "$f" >/dev/null 2>&1; then
        note "sparkle glyph in $f (banned — design/avoiding-ai-ui-slop.md §0)"
      fi
      ;;
  esac
done <<< "$FILES"

# 9) Hotlinked remote media (images/video/audio/fonts) — use licensed, self-hosted assets (legal/ip-and-copyright-safety.md)
while IFS= read -r f; do
  case "$f" in
    *.html|*.htm|*.tsx|*.jsx|*.vue|*.svelte|*.css|*.scss)
      if grep -nEi "(<img[^>]+src=|src=)[\"']https?://[^\"']*\.(jpe?g|png|gif|webp|avif|svg|mp4|webm|mp3|wav|woff2?)[^\"']*[\"']|url\([\"']?https?://[^)\"']*\.(jpe?g|png|gif|webp|avif|svg|mp4|webm|woff2?|ttf)" "$f" >/dev/null 2>&1; then
        note "hotlinked remote media in $f — self-host a licensed asset (legal/ip-and-copyright-safety.md)"
        grep -nEi "(<img[^>]+src=|src=)[\"']https?://[^\"']*\.(jpe?g|png|gif|webp|avif|svg|mp4|webm|mp3|wav|woff2?)[^\"']*[\"']|url\([\"']?https?://[^)\"']*\.(jpe?g|png|gif|webp|avif|svg|mp4|webm|woff2?|ttf)" "$f" | head -3 >&2
      fi
      if grep -nEi "fonts\.googleapis\.com|fonts\.gstatic\.com" "$f" >/dev/null 2>&1; then
        note "Google Fonts hotlink in $f - self-host the licensed font file (legal/ip-and-copyright-safety.md)"
        grep -nEi "fonts\.googleapis\.com|fonts\.gstatic\.com" "$f" | head -3 >&2
      fi
      ;;
  esac
done <<< "$FILES"

# 10) Postgres/Supabase migrations: a file that creates tables must also enable RLS (database/row-level-security.md)
while IFS= read -r f; do
  case "$f" in
    *.sql)
      if grep -qiE '\bcreate table\b' "$f" && ! grep -qiE 'enable row level security' "$f"; then
        note "migration creates a table without ENABLE ROW LEVEL SECURITY in $f (database/row-level-security.md)"
      fi
      ;;
  esac
done <<< "$FILES"

# 11) Drop shadows (design UI-04) in Tailwind classes / CSS — focus rings are allowed
while IFS= read -r f; do
  case "$f" in
    *.tsx|*.jsx|*.vue|*.svelte)
      if grep -nE '\bshadow-(sm|md|lg|xl|2xl|inner|\[)' "$f" >/dev/null 2>&1; then
        note "drop shadow class in $f (UI-04: no drop shadows — hairline border + surface step)"
        grep -nE '\bshadow-(sm|md|lg|xl|2xl|inner|\[)' "$f" | head -3 >&2
      fi
      ;;
    *.css|*.scss)
      if grep -nE 'box-shadow\s*:' "$f" | grep -vE 'focus|ring' >/dev/null 2>&1; then
        note "box-shadow in $f (UI-04: no drop shadows; focus-visible rings only)"
        grep -nE 'box-shadow\s*:' "$f" | grep -vE 'focus|ring' | head -3 >&2
      fi
      ;;
  esac
done <<< "$FILES"

# 12) Coloured left stripe accent bars (design UI-07)
while IFS= read -r f; do
  case "$f" in
    *.css|*.scss|*.tsx|*.jsx|*.vue|*.svelte)
      if grep -nE '\bborder-l-([2-9]|\[)|border-left\s*:\s*[2-9][0-9]*px\s+(solid|var\()' "$f" >/dev/null 2>&1; then
        note "coloured left stripe in $f (UI-07: no border-left accent bars)"
        grep -nE '\bborder-l-([2-9]|\[)|border-left\s*:\s*[2-9][0-9]*px\s+(solid|var\()' "$f" | head -3 >&2
      fi
      ;;
  esac
done <<< "$FILES"

# 13) Font files without a licence file (legal LEGAL-05 / UI-02)
#     (list_files skips binaries, so discover fonts separately)
FONTS=""
for t in "${TARGETS[@]}"; do
  if git -C "$t" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    FONTS+="$(git -C "$t" ls-files | grep -Ei '\.(woff2?|ttf|otf)$' | sed "s|^|$t/|")"$'\n'
  else
    FONTS+="$(find "$t" -type f \( -iname '*.woff' -o -iname '*.woff2' -o -iname '*.ttf' -o -iname '*.otf' \) 2>/dev/null | grep -Ev '/(node_modules|dist|build|\.git)/')"$'\n'
  fi
done
while IFS= read -r f; do
  [ -n "$f" ] && [ -f "$f" ] || continue
  dir=$(dirname "$f")
  if ! ls "$dir" 2>/dev/null | grep -qiE 'ofl|license|licence|apache|copying'; then
    if ! find "$dir/.." -maxdepth 2 -type f \( -iname 'OFL*' -o -iname 'LICENSE*' -o -iname 'LICENCE*' -o -iname 'COPYING*' \) 2>/dev/null | grep -qi .; then
      note "font file without a nearby licence file: $f (LEGAL-05: commit the OFL/Apache licence or record the paid web licence)"
    fi
  fi
done <<< "$FONTS"

# 14) Shell execution with dynamic strings (security/shell-execution.md SEC-14): exec(execSync with template/+, shell:true, os.system, shell=True, workflow run: ${{ ... }}
while IFS= read -r f; do
  case "$f" in
    *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs)
      if grep -nE '\b(child_process|node:child_process)\b|\bexecSync?\(|\bshell\s*:\s*true\b' "$f" >/dev/null 2>&1; then
        if grep -nE '\bexec(Sync)?\([`"'"'"'][^)]*\$\{|\bshell\s*:\s*true\b|\bexec(Sync)?\([^"'"'"'`]' "$f" >/dev/null 2>&1; then
          note "possible shell command built from a string in $f (SEC-14: argv array, shell:false — security/shell-execution.md)"
          grep -nE '\bexec(Sync)?\([`"'"'"'][^)]*\$\{|\bshell\s*:\s*true\b|\bexec(Sync)?\([^"'"'"'`]' "$f" | head -3 >&2
        fi
      fi
      ;;
    *.py)
      if grep -nE '\bos\.system\(|\bos\.popen\(|subprocess\.[a-z_]+\([^)]*shell\s*=\s*True|subprocess\.[a-z_]+\(f"|shell\s*=\s*True' "$f" >/dev/null 2>&1; then
        note "shell=True/string command in $f (SEC-14: subprocess.run([...]) argv array, shell=False)"
        grep -nE '\bos\.system\(|\bos\.popen\(|subprocess\.[a-z_]+\([^)]*shell\s*=\s*True|subprocess\.[a-z_]+\(f"|shell\s*=\s*True' "$f" | head -3 >&2
      fi
      ;;
    *.yml|*.yaml)
      if grep -nE 'run:.*\$\{\{[^}]*(github\.event|inputs|head_ref|github\.head)' "$f" >/dev/null 2>&1; then
        note "workflow run: interpolates untrusted event data in $f (SEC-16: pass via env: — security/shell-execution.md)"
        grep -nE 'run:.*\$\{\{[^}]*(github\.event|inputs|head_ref|github\.head)' "$f" | head -3 >&2
      fi
      ;;
  esac
done <<< "$FILES"

# 15) Banned crypto primitives + raw-HTML sinks (security/crypto.md SEC-17..19; security/xss.md SEC-23)
while IFS= read -r f; do
  case "$f" in
    *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs|*.py|*.java|*.cs|*.go|*.rb|*.php)
      if grep -nE "createHash\(\s*['\"](md5|sha1)['\"]|createHmac\(\s*['\"](md5|sha1)['\"]|hashlib\.(md5|sha1)\(|MessageDigest\.getInstance\(\s*\"(MD5|SHA-?1)\"|(md5|sha1)\.(New|Sum)|md5\(|sha1\(|aes-[0-9]+-ecb|createCipher\(|createDecipher\(|createCipheriv\(\s*['\"]aes-[0-9]+-ecb" "$f" >/dev/null 2>&1; then
        # allow explicit non-security annotations
        hits=$(grep -nE "createHash\(\s*['\"](md5|sha1)['\"]|createHmac\(\s*['\"](md5|sha1)['\"]|hashlib\.(md5|sha1)\(|MessageDigest\.getInstance\(\s*\"(MD5|SHA-?1)\"|(md5|sha1)\.(New|Sum)|md5\(|sha1\(|aes-[0-9]+-ecb|createCipher\(|createDecipher\(" "$f" | grep -vE 'non-security' | head -3)
        if [ -n "$hits" ]; then
          note "banned crypto primitive in $f (SEC-17/18: no MD5/SHA-1/ECB/legacy createCipher — security/crypto.md)"
          printf '%s\n' "$hits" >&2
        fi
      fi
      if grep -nE '\bdangerouslySetInnerHTML\b|\bv-html=|\binnerHTML\s*=|\bouterHTML\s*=|\binsertAdjacentHTML\(|\bdocument\.write\(|\bsetHTMLUnsafe\(|bypassSecurityTrustHtml|\|\s*safe\b|Markup\(' "$f" >/dev/null 2>&1; then
        if ! grep -nE 'sanitize|DOMPurify|bleach|nh3|sanitize-html|escapeHtml|//\s*SAFE-RAW-HTML' "$f" >/dev/null 2>&1; then
          note "raw HTML sink in $f without a sanitiser nearby (SEC-23: escape or server-side sanitise — security/xss.md)"
          grep -nE '\bdangerouslySetInnerHTML\b|\bv-html=|\binnerHTML\s*=|\bouterHTML\s*=|\binsertAdjacentHTML\(|\bdocument\.write\(|\bsetHTMLUnsafe\(|bypassSecurityTrustHtml|\|\s*safe\b|Markup\(' "$f" | head -3 >&2
        fi
      fi
      ;;
  esac
done <<< "$FILES"

if [ "$FAIL" -ne 0 ]; then
  printf '\nPolicy check failed — fix the items above (see Pattygcoding-Agent-Standards).\n' >&2
  exit 1
fi
echo "Policy check passed."
