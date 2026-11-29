#!/usr/bin/env bash
# hook-pipefail.sh — self-test for the DD-85 pipefail fix in the shipped hooks. Zero model tokens.
#
# `printf '%s' "$text" | grep -q PATTERN` under `set -o pipefail` is a fail-open: grep -q exits at
# its first match, printf then dies of SIGPIPE on text larger than the pipe buffer, the pipeline
# reports failure, and a hit reads as a miss. guard-secrets BLOCKS on a hit, so a secret near the
# top of a large Write passed. The hooks now feed the text as a here-string. This plants a
# secret on line 1 of a ~300 KB payload and expects each hook to still see it.
#
# Usage:  bash scripts/test/hook-pipefail.sh      Exit: 0 all pass · 1 any failed

set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
HOOKS="${HOOKS_DIR:-$HERE/../../.claude/skills/setup/stubs/hooks}"   # HOOKS_DIR: prove the test against an older copy
PASS=0; FAIL=0
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT

check() {  # check <description> <command...> — passes when the command exits 0
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then PASS=$((PASS + 1)); echo "ok     $desc"
  else FAIL=$((FAIL + 1)); echo "NOT OK $desc"; fi
}
eq() { [ "$1" = "$2" ]; }

command -v jq >/dev/null 2>&1 || { echo "skip: jq not installed (the hooks' large-payload path needs it)"; exit 0; }

# A hit on line 1, then ~300 KB of filler: far past a 64 KB pipe buffer.
filler="$(yes 'fillerlinewithnospacesnothingtomatchhere0123456789' | head -n 6000)"
payload() {  # payload <file_path> <first line>
  jq -n --arg f "$1" --arg c "$2
$filler" '{tool_name:"Write",tool_input:{file_path:$f,content:$c}}'
}

# The advisory hooks only act in a project that carries their reference docs.
PROJ="$T/proj"; mkdir -p "$PROJ/docs/ux" "$PROJ/docs/setup/swift"
: > "$PROJ/docs/ux/DESIGN.md"; : > "$PROJ/docs/setup/swift/testability.md"
export CLAUDE_PROJECT_DIR="$PROJ"

# guard-secrets blocks (exit 2) on a hit anywhere in the text.
payload "app.txt" 'AKIAABCDEFGHIJKLMNOP' > "$T/secret.json"
bash "$HOOKS/guard-secrets.sh" < "$T/secret.json" >/dev/null 2>&1; rc=$?
check "guard-secrets: a secret on line 1 of a 300 KB write is still blocked (exit 2)" eq "$rc" 2

# The advisory hooks print a note on a hit; a miss prints nothing.
payload "Foo.swift" 'Color(red: 1, green: 0, blue: 0)' > "$T/color.json"
out="$(bash "$HOOKS/guard-design-tokens.sh" < "$T/color.json" 2>&1)"
check "guard-design-tokens: a literal on line 1 of a 300 KB write is still noted" \
  grep -qF "hardcoded Color" <<<"$out"

payload "Foo.swift" 'Button("x") { }' > "$T/button.json"
out="$(bash "$HOOKS/guard-a11y-id.sh" < "$T/button.json" 2>&1)"
check "guard-a11y-id: a Button on line 1 of a 300 KB write is still noted" \
  grep -qF "a11y-id note" <<<"$out"

payload "Foo.swift" "Text(\"No thanks, I don't want to save\")" > "$T/dark.json"
out="$(bash "$HOOKS/guard-dark-pattern.sh" < "$T/dark.json" 2>&1)"
check "guard-dark-pattern: confirmshaming on line 1 of a 300 KB write is still noted" \
  grep -qiF "confirmshaming" <<<"$out"

# A clean large payload must still pass (the fix must not make the hooks trigger-happy).
payload "app.txt" 'nothing to see' > "$T/clean.json"
bash "$HOOKS/guard-secrets.sh" < "$T/clean.json" >/dev/null 2>&1; rc=$?
check "guard-secrets: a clean 300 KB write passes (exit 0)" eq "$rc" 0

echo "-- $PASS/$((PASS + FAIL)) checks passed"
[ "$FAIL" -eq 0 ]
