#!/usr/bin/env bash
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cli="$root/bin/who-uses"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/home" "$tmp/projects" "$tmp/runtime"
export HOME="$tmp/home" PROJECTS_DIR="$tmp/projects" TMPDIR="$tmp/runtime"
unset WHO_USES_HELP_LANGUAGE

"$cli" --help >"$tmp/en" 2>"$tmp/err"
test ! -s "$tmp/err"
grep -qx 'SYNOPSIS' "$tmp/en"
WHO_USES_HELP_LANGUAGE=en "$cli" -h >"$tmp/explicit" 2>"$tmp/err"
cmp "$tmp/en" "$tmp/explicit"
test ! -s "$tmp/err"
WHO_USES_HELP_LANGUAGE=it "$cli" help >"$tmp/it" 2>"$tmp/err"
test ! -s "$tmp/err"
grep -qx 'SINTASSI' "$tmp/it"
grep -Fq 'who-uses scan <term> [options]' "$tmp/it"
WHO_USES_HELP_LANGUAGE=it "$cli" scan fixture --help >"$tmp/nested"
cmp "$tmp/it" "$tmp/nested"

# All option tokens remain available under both languages.
for help in en it; do
  sed -nE 's/^  (-[^[:space:]]+)(, --help)?[[:space:]].*/\1\2/p' "$tmp/$help" >"$tmp/$help.flags"
done
test -s "$tmp/it.flags"
cmp "$tmp/en.flags" "$tmp/it.flags"

WHO_USES_HELP_LANGUAGE=unsupported "$cli" --help >"$tmp/fallback" 2>"$tmp/err"
cmp "$tmp/en" "$tmp/fallback"
grep -qx 'Unsupported help language; showing English (en).' "$tmp/err"

"$cli" --help-md >"$tmp/markdown"
WHO_USES_HELP_LANGUAGE=it "$cli" --help-md >"$tmp/markdown.it"
cmp "$tmp/markdown" "$tmp/markdown.it"
status=0
WHO_USES_HELP_LANGUAGE=it "$cli" >"$tmp/implicit" 2>"$tmp/err" || status=$?
test "$status" -eq 2
test ! -s "$tmp/err"
cmp "$tmp/en" "$tmp/implicit"

# Fake only ripgrep, keeping the real command parser and JSON reducer. This
# avoids scanning the host or adding a new dependency to make check.
cat >"$tmp/bin/rg" <<'RG'
#!/usr/bin/env bash
case "${@: -2:1}" in
  fixture-hit)
    printf '%s\n' '{"type":"match","data":{"path":{"text":"./fixture/requirements.txt"},"line_number":2,"submatches":[{"start":0}]}}'
    exit 0 ;;
  fixture-absent) exit 1 ;;
  '[') exit 2 ;;
  *) exit 99 ;;
esac
RG
chmod +x "$tmp/bin/rg"
export PATH="$tmp/bin:$PATH"

for term in fixture-hit fixture-absent '['; do
  case "$term" in
    fixture-hit) expected_status=1 ;;
    fixture-absent) expected_status=0 ;;
    '[') expected_status=2 ;;
  esac
  status=0
  "$cli" scan "$term" --deps-only --json >"$tmp/baseline" 2>"$tmp/baseline.err" || status=$?
  test "$status" -eq "$expected_status"
  test ! -s "$tmp/baseline.err"
  case "$term" in
    fixture-hit) grep -Fq '"total_matches":1' "$tmp/baseline" ;;
    fixture-absent) grep -Fq '"total_matches":0' "$tmp/baseline" ;;
    '[') grep -Fq '"error": "rg error (invalid pattern or scan failure)"' "$tmp/baseline" ;;
  esac
  for lang in en it unsupported; do
    status=0
    WHO_USES_HELP_LANGUAGE="$lang" "$cli" scan "$term" --deps-only --json \
      >"$tmp/current" 2>"$tmp/current.err" || status=$?
    test "$status" -eq "$expected_status"
    cmp "$tmp/baseline" "$tmp/current"
    cmp "$tmp/baseline.err" "$tmp/current.err"
  done
done
printf '%s\n' 'OK: who-uses help localization and JSON invariance'
