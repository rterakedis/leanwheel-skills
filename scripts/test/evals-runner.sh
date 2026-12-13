#!/usr/bin/env bash
# evals-runner.sh — self-test for scripts/evals.sh. Zero model tokens.
#
# evals.sh is the only sanctioned way to RUN a project's regression net, and five skills
# depend on its report line and exit code (DD-71). This test pins its behavior against
# committed fixtures so an edit to the parser cannot silently weaken a gate.
#
# It asserts *which* cases passed and failed and *why*, not just the exit code: an exit 1
# on the negative fixture would still be satisfied if only one of its six failure modes
# worked, which is exactly the vacuous gate this runner exists to prevent.
#
# Usage:  bash scripts/test/evals-runner.sh        (from the repo root or anywhere)
# Exit:   0 all checks pass · 1 any check failed

set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
RUNNER="$HERE/../evals.sh"
FIX="$HERE/fixtures/evals-runner"
PASS=0; FAIL=0
TMPD="$(mktemp -d)"; trap 'rm -rf "$TMPD"' EXIT

check() {  # check <description> <command...> — passes when the command exits 0
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then PASS=$((PASS + 1)); echo "ok     $desc"
  else FAIL=$((FAIL + 1)); echo "NOT OK $desc"; fi
}
has()     { printf '%s\n' "$1" | grep -qF -- "$2"; }
lacks()   { ! printf '%s\n' "$1" | grep -qF -- "$2"; }
last_is() { [ "$(printf '%s\n' "$1" | tail -1)" = "$2" ]; }
eq()      { [ "$1" = "$2" ]; }

run_in() {  # run_in <dir> <args...> — sets OUT and CODE
  OUT="$(cd "$1" && shift && bash "$RUNNER" "$@" 2>&1)"; CODE=$?
}

# ---- green: everything that should pass does, for the right reasons ----------------
run_in "$FIX/green"
check "green: exits 0"                          eq "$CODE" 0
check "green: report line is exact" \
  last_is "$OUT" "RUN all: 8/8 command pass, 1 judge skipped. Regressions: none"
check "green: batching — 8 cases scored by 7 invocations" \
  eq "$(printf '%s\n' "$OUT" | grep -c '^-- run: ')" 7
check "green: README format example never parsed"   lacks "$OUT" "should-never-run"
check "green: disabled case skipped, not run"       has "$OUT" "1 disabled case(s) skipped"
check "green: fenced case parsed"                   has "$OUT" "PASS e2e.checkout-1"
check "green: trailing comment stripped from type:" has "$OUT" "PASS 1.1-1"
check "green: '#' inside a needle kept verbatim"    has "$OUT" "PASS 1.2-3"
# A Swift Testing suite line is `✔ Suite "Name" passed`, so an expectation pinning it must
# escape the inner quote. Before the unescape fix the backslash survived into the needle and
# grep -F could never match — every such case failed at exit 0, reporting a green suite as a
# regression. 9.1-7 is its twin: the fix must not make the matcher permissive.
check "green: escaped quote in needle matches"      has "$OUT" "PASS 1.4-1"
check "green: -only-testing: that runs tests is unaffected" has "$OUT" "PASS 1.4-2"

run_in "$FIX/green" --list
check "list: runs nothing"                          lacks "$OUT" "PASS"
check "list: 10 cases from 2 files (README excluded)" \
  has "$OUT" "10 case(s) parsed from 2 file(s)"

run_in "$FIX/green" --epic 1 --case 1.1 --quiet
check "scope: --epic + --case narrows to 2 cases" \
  last_is "$OUT" "RUN epic 1: 2/2 command pass, 0 judge skipped. Regressions: none"
check "scope: --quiet suppresses PASS lines"        lacks "$OUT" "PASS"

# --file skips scope resolution; the run must still reach its report line and exit 0 on green.
run_in "$TMPD" --file "$FIX/green/docs/evals/epic-1.md" --case 1.1
check "scope: --file exits 0 when its cases pass"   eq "$CODE" 0
check "scope: --file names the file in the report line" \
  last_is "$OUT" "RUN file epic-1.md: 2/2 command pass, 0 judge skipped. Regressions: none"

# ---- negative: every failure mode fails, each named, each for its own reason --------
run_in "$FIX/neg"
check "neg: exits 1"                                eq "$CODE" 1
check "neg: 0 of 9 pass"                            has "$OUT" "RUN all: 0/9 command pass"
check "neg: red exit code"          has "$OUT" "FAIL 9.1-1 — exit 1, expected 0"
check "neg: absent needle"          has "$OUT" "FAIL 9.1-2 — output does not contain"
check "neg: empty output never passes vacuously" \
  has "$OUT" "FAIL 9.1-3 — empty output — gate cannot discriminate"
check "neg: regex miss"             has "$OUT" "FAIL 9.1-4 — output does not match"
check "neg: unparseable expect"     has "$OUT" "FAIL 9.1-5 — unparseable expect"
check "neg: missing run: is a failure, not a shifted field" \
  has "$OUT" "FAIL 9.1-6 — enabled command case has no run: field"
check "neg: escaped-quote needle still discriminates" \
  has "$OUT" "FAIL 9.1-7 — output does not contain"
check "neg: -only-testing: matching nothing never passes vacuously" \
  has "$OUT" "FAIL 9.1-8 — 0 tests executed — gate cannot discriminate"

# DD-85: a filter that matched nothing can print no run line at all, and `TEST SUCCEEDED`
# alone is not proof a test ran. The case's own expect: is satisfied; the run-line guard fails it.
check "neg: -only-testing: with no run line never passes (DD-85)" \
  has "$OUT" "FAIL 9.1-9 — no test run line with a non-zero count"

# ---- the simulator in use is printed first (DD-85) ----------------------------------
run_in "$FIX/green" --quiet
check "device: default run says it uses the project default" \
  eq "$(printf '%s\n' "$OUT" | head -1)" "evals: simulator device: project default (.leanwheel/sim.json devices.iphone; set SIM_DEVICE_IPHONE or --device to choose)"
OUT="$(cd "$FIX/green" && SIM_DEVICE_IPHONE=Stream-B-iPhone bash "$RUNNER" --quiet 2>&1)"
check "device: SIM_DEVICE_IPHONE is named on the first line" \
  eq "$(printf '%s\n' "$OUT" | head -1)" "evals: simulator device: Stream-B-iPhone (SIM_DEVICE_IPHONE)"
OUT="$(cd "$FIX/green" && SIM_DEVICE_IPHONE=Stream-B-iPhone bash "$RUNNER" --device Stream-C-iPhone --quiet 2>&1)"
check "device: --device wins over the environment" \
  eq "$(printf '%s\n' "$OUT" | head -1)" "evals: simulator device: Stream-C-iPhone (--device)"
# The exported device must reach the cases' commands (sim.sh reads it from the environment).
mkdir -p "$TMPD/docs/evals"
printf '### EVAL 1.1-1 — sees the device\ntype: command\nenabled: true\nrun: echo "device=$SIM_DEVICE_IPHONE"\nexpect: output-contains:"device=Stream-C-iPhone"\n' > "$TMPD/docs/evals/epic-1.md"
run_in "$TMPD" --device Stream-C-iPhone --quiet
check "device: --device is exported to the case's command" \
  last_is "$OUT" "RUN all: 1/1 command pass, 0 judge skipped. Regressions: none"
OUT="$(cd "$FIX/green" && bash "$RUNNER" --list 2>&1)"
check "device: --list stays a pure listing (no device line)" lacks "$OUT" "simulator device"

# ---- usage errors ------------------------------------------------------------------
run_in "$FIX/empty"
check "usage: no eval files exits 2"                eq "$CODE" 2
run_in "$FIX/green" --no-such-flag
check "usage: unknown flag exits 2"                 eq "$CODE" 2

echo "-- $PASS/$((PASS + FAIL)) checks passed"
[ "$FAIL" -eq 0 ]
