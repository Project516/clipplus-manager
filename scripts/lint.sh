#!/usr/bin/env bash
# Repo rules that grep can check. Run from anywhere in the repo.
set -uo pipefail
# report sets fail, so it must run in this shell, not a pipe subshell.
shopt -s lastpipe
root=$(git rev-parse --show-toplevel) || exit 1
cd "$root"

fail=0
report() { # RULE, then matches on stdin
  local hits
  hits=$(cat)
  if [ -n "$hits" ]; then
    printf '%s:\n%s\n' "$1" "$hits" >&2
    fail=1
  fi
}

mapfile -t text < <(git ls-files | grep -v -E \
  -e '^core/vendor/' -e '^web/test-fixtures/' -e '(^|/)(Cargo|pnpm)[-.]lock' \
  -e '\.(svg|png|ico|mp3|flac|zip)$' -e '^LICENSE$' -e '^scripts/lint\.sh$')
# With no files, grep would read stdin and pass.
[ "${#text[@]}" -gt 0 ] || { echo "git ls-files listed no files" >&2; exit 1; }

grep -nP '[\x{2013}\x{2014}]' "${text[@]}" | report "Em or en dash, use a period or comma"

grep -niE '(//|#|/\*|\*|<!--).*(used to be|was changed to|before this change)' "${text[@]}" \
  | report "Comment narrates history"

grep -nE '/home/[a-z_][a-z0-9_-]*/|/Users/[A-Za-z]|\b(10\.[0-9]+|192\.168|172\.(1[6-9]|2[0-9]|3[01])|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7]))\.[0-9]+\.[0-9]+\b' \
  "${text[@]}" | report "Home path or private IP in public text"

grep -nE 'wss?://[A-Za-z0-9]' "${text[@]}" \
  | grep -vE 'wss?://([A-Za-z0-9.-]+\.invalid|[A-Za-z0-9.-]*example\.com|localhost|127\.0\.0\.1)([:/"'\'' ]|$)' \
  | report "Relay URL in source, use a .invalid or example.com host"

for qml in qml/*.qml; do
  grep -qF "\"$qml\"" build.rs || echo "$qml"
done | report "QML file missing from qrc_resources in build.rs"
grep -nF '.qml_files(' build.rs | report "qml_files runs qmlcachegen, which links Qt private API"

grep -nE 'image: registry\.fedoraproject\.org/fedora:' .github/workflows/build.yml \
  | grep -v '@sha256:' | report "CI container not pinned by digest"

# Branch protection requires the "build / CI" check.
grep -qE '^  build:$' .github/workflows/ci.yml && grep -qE '^  CI:$' .github/workflows/build.yml \
  || echo ".github/workflows: job build (ci.yml) or CI (build.yml) renamed" | report "Required check missing"

while IFS= read -r md; do
  dir=$(dirname "$md")
  # Blank out fenced code so example links do not count.
  awk '/^ *```/ { fence = !fence; print ""; next } { print fence ? "" : $0 }' "$md" \
    | grep -noP '\]\(\K[^)#[:space:]]+(?=(#[^)]*)?\))' | while IFS=: read -r line target; do
    case $target in http://* | https://* | mailto:*) continue ;; esac
    [ -e "$dir/$target" ] || echo "$md:$line: $target"
  done
done < <(git ls-files '*.md') | report "Broken relative Markdown link"

exit "$fail"
