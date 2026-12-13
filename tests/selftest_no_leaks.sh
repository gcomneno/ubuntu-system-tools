#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
HOOK="$ROOT/extra/no-leaks.sh"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

printf '%s\n' 'ordinary fixture' > "$tmp/clean"
"$HOOK" "$tmp/clean" || fail 'clean file rejected'

home_base=/home
printf '%s\n' "$home_base/synthetic-user/fixture" > "$tmp/path-hit"
key_name=TOKEN
sentinel=synthetic-nonsecret-ci-fixture
printf '%s\t= \t%s\n' "$key_name" "$sentinel" > "$tmp/assignment-hit"
if "$HOOK" "$tmp/path-hit" "$tmp/assignment-hit" > "$tmp/output" 2>&1; then
  fail 'synthetic local path and credential assignment should be rejected'
fi
grep -Fq -- "$tmp/path-hit" "$tmp/output" || fail 'synthetic path not reported'
grep -Fq -- "$tmp/assignment-hit" "$tmp/output" || fail 'synthetic assignment not reported'
if grep -Fq -- "$sentinel" "$tmp/output"; then fail 'scanner printed the matching text'; fi

mkdir "$tmp/empty-path" "$tmp/broken-path"
printf '%s\n' '#!/bin/bash' 'exit 2' > "$tmp/broken-path/grep"
chmod u+x "$tmp/broken-path/grep"
if PATH="$tmp/empty-path" /bin/bash "$HOOK" "$tmp/clean" > "$tmp/output" 2>&1; then
  fail 'missing scanner should be rejected'
fi
grep -Fq 'grep is unavailable' "$tmp/output" || fail 'missing scanner not reported'
if PATH="$tmp/broken-path" /bin/bash "$HOOK" "$tmp/clean" > "$tmp/output" 2>&1; then
  fail 'scanner exit status 2 should be rejected'
fi
grep -Fq 'scanner failed while checking:' "$tmp/output" || fail 'scanner error not reported'

printf '%s\n' 'OK: no-leaks accepts clean input, redacts matches, and fails closed'
