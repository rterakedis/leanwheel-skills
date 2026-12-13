#!/usr/bin/env bash
# sabotage-emptydir.sh — self-test for the DD-85 fix in scripts/sabotage.sh. Zero model tokens.
#
# sabotage.sh moves an untracked fix file aside to put the tree in its reverted state. If the
# file was the folder's only content, the folder stayed behind EMPTY — and an empty folder is
# not the reverted state: a build step that rejects it (an empty asset-catalog-style folder
# made the compiler step fail) turns the RED run into an unrelated build error, so the gate
# "failed" without naming the item. This builds a scratch repo and checks:
#   1. the folder the fix emptied is gone during the RED run (the gate sees the reverted tree)
#   2. the RED run is then named, so sabotage.sh ends SABOTAGE OK
#   3. restore brings the folder and its file back
#   4. a folder that still holds a kept file is NOT removed (rmdir refuses non-empty)
#
# Usage:  bash scripts/test/sabotage-emptydir.sh      Exit: 0 all pass · 1 any failed

set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SAB="$HERE/../sabotage.sh"
PASS=0; FAIL=0
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT

check() {  # check <description> <command...> — passes when the command exits 0
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then PASS=$((PASS + 1)); echo "ok     $desc"
  else FAIL=$((FAIL + 1)); echo "NOT OK $desc"; fi
}
has() { grep -qF -- "$2" <<<"$1"; }
eq()  { [ "$1" = "$2" ]; }

R="$T/repo"; mkdir -p "$R"; cd "$R" || exit 1
git init -q . && git config user.email t@example.com && git config user.name t
echo base > README.md; git add README.md; git commit -q -m base

# The gate: the fix is Icon.icon/fix. Without it, the folder must not exist at all; an empty
# folder is a build error (EMPTY-FOLDER-ERROR, which does not name the item). Without the fix
# and without the folder the gate fails naming MISSING-FIX.
cat > gate.sh <<'EOF'
#!/bin/bash
if [ -d Icon.icon ] && [ -z "$(ls -A Icon.icon)" ]; then echo "EMPTY-FOLDER-ERROR: actool failed"; exit 3; fi
[ -f Icon.icon/fix ] && exit 0
echo "MISSING-FIX: Icon.icon/fix"; exit 1
EOF
chmod +x gate.sh; git add gate.sh; git commit -q -m gate

# 1-3: the fix is a new untracked file in a new folder; a kept test sits beside gate.sh.
mkdir Icon.icon; echo fixed > Icon.icon/fix
echo "kept" > keep_test.txt
OUT="$(bash "$SAB" --name MISSING-FIX -- ./gate.sh 2>&1)"; RC=$?
check "emptied folder: sabotage ends SABOTAGE OK (RED run is named)"  eq "$RC" 0
check "emptied folder: the summary line says so"  has "$OUT" "SABOTAGE OK: MISSING-FIX"
check "emptied folder: the empty folder never reached the gate"  eq "$(grep -c EMPTY-FOLDER-ERROR <<<"$OUT")" 0
check "emptied folder: restore brings the fix back"  test -f Icon.icon/fix
check "emptied folder: restore keeps the file's content"  eq "$(cat Icon.icon/fix)" fixed

# 4: a folder that still holds something else survives.
rm -rf Icon.icon keep_test.txt
mkdir Pack; echo fixed > Pack/fix; echo other > Pack/other_test.txt
cat > gate_test2.sh <<'EOF'
#!/bin/bash
[ -f Pack/other_test.txt ] || { echo "KEPT-FILE-GONE"; exit 5; }
[ -f Pack/fix ] && exit 0
echo "MISSING-FIX2"; exit 1
EOF
chmod +x gate_test2.sh
OUT="$(bash "$SAB" --name MISSING-FIX2 -- ./gate_test2.sh 2>&1)"; RC=$?
check "non-empty folder: kept file survives the RED run, sabotage OK" eq "$RC" 0
check "non-empty folder: restored"  test -f Pack/fix

echo "-- $PASS/$((PASS + FAIL)) checks passed"
[ "$FAIL" -eq 0 ]
