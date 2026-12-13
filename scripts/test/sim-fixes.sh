#!/usr/bin/env bash
# sim-fixes.sh — self-test for the DD-85 fixes in scripts/sim.sh. Zero model tokens, no Simulator.
#
# Pins four behaviours with PATH shims for xcrun / xcodebuild (no Xcode needed):
#   1. SIM_DEVICE_IPHONE selects the device, and every run prints which device it drives.
#   2. An unknown --route fails (launch, shots, dump) naming the known routes, before any
#      simulator is touched — it used to capture the root screen and exit 0.
#   3. A known route passes through; a project with no "routes" list is told the route was
#      not checked (never a silent pass).
#   4. Each `flow <Name>` writes its own log; a second flow no longer overwrites the first.
#
# Usage:  bash scripts/test/sim-fixes.sh      Exit: 0 all pass · 1 any failed

set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
SIM="$HERE/../sim.sh"
PASS=0; FAIL=0
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT

check() {  # check <description> <command...> — passes when the command exits 0
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then PASS=$((PASS + 1)); echo "ok     $desc"
  else FAIL=$((FAIL + 1)); echo "NOT OK $desc"; fi
}
has()   { grep -qF -- "$2" <<<"$1"; }
lacks() { ! grep -qF -- "$2" <<<"$1"; }
eq()    { [ "$1" = "$2" ]; }
ne()    { [ "$1" != "$2" ]; }

# ---- a throwaway project + shims ----------------------------------------------------
P="$T/proj"; mkdir -p "$P/scripts" "$P/.leanwheel" "$P/App.xcodeproj" "$T/bin"
cp "$SIM" "$P/scripts/sim.sh"
write_config() {  # write_config <routes-json-fragment-or-empty>
  cat > "$P/.leanwheel/sim.json" <<EOF
{"container":"App.xcodeproj","container_flag":"-project","scheme":"App","bundle_id":"com.example.app",
 "ui_test_target":"AppUITests","devices":{"iphone":"Default iPhone","ipad":"Default iPad"}$1}
EOF
}
CALLS="$T/calls.log"
cat > "$T/bin/xcrun" <<EOF
#!/bin/bash
echo "xcrun \$*" >> "$CALLS"
if [ "\$1 \$2 \$3 \$4" = "simctl list devices available" ]; then
  cat <<'LIST'
== Devices ==
-- iOS 26.0 --
    Default iPhone (AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA) (Shutdown)
    Stream-B-iPhone (BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB) (Shutdown)
    Default iPad (CCCCCCCC-CCCC-CCCC-CCCC-CCCCCCCCCCCC) (Shutdown)
LIST
fi
exit 0
EOF
cat > "$T/bin/xcodebuild" <<EOF
#!/bin/bash
echo "xcodebuild \$*" >> "$CALLS"
echo "log for: \$*"
echo "Test Suite passed"
exit 0
EOF
for t in sips open sleep; do printf '#!/bin/bash\nexit 0\n' > "$T/bin/$t"; done
chmod +x "$T"/bin/*

sim() {  # sim <args...> — sets OUT (stdout+stderr) and CODE; empty call log first
  : > "$CALLS"
  OUT="$(cd "$P" && SIM_SKIP_FRESHNESS_CHECK=1 PATH="$T/bin:$PATH" bash scripts/sim.sh "$@" 2>&1)"; CODE=$?; [ -z "${DBG:-}" ] || { echo "--- sim $* (rc=$CODE)"; echo "$OUT"; }
}

# ---- 1. device selection + announcement ---------------------------------------------
write_config ',"routes":["today","invoices"]'
sim doctor
check "device: default iphone resolves from sim.json"  has "$OUT" "device: Default iPhone (AAAAAAAA"
OUT="$(cd "$P" && SIM_DEVICE_IPHONE=Stream-B-iPhone PATH="$T/bin:$PATH" bash scripts/sim.sh boot 2>&1)"; CODE=$?
check "device: SIM_DEVICE_IPHONE is honoured (Stream-B's UDID)"  has "$OUT" "device: Stream-B-iPhone (BBBBBBBB"
check "device: the other stream's device is not used"            lacks "$OUT" "AAAAAAAA"
check "device: the device line comes first" eq "$(printf '%s\n' "$OUT" | head -1)" "sim: device: Stream-B-iPhone (BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB)"
: > "$CALLS"
(cd "$P" && SIM_DEVICE_IPHONE=Stream-B-iPhone PATH="$T/bin:$PATH" bash scripts/sim.sh flow Alpha >/dev/null 2>&1)
check "device: a flow's xcodebuild destination is Stream-B's UDID" \
  has "$(cat "$CALLS")" "id=BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB"

# ---- 2. unknown route fails before a device is touched -------------------------------
for sub in "launch --route nope" "shots demo --route nope" "dump --route nope"; do
  # shellcheck disable=SC2086
  sim $sub
  check "route: '$sub' exits non-zero"            ne "$CODE" 0
  check "route: '$sub' names the known routes"    has "$OUT" "Known routes: today, invoices"
  check "route: '$sub' touched no simulator" \
    eq "$(grep -c 'simctl' "$CALLS")" 0
  check "route: '$sub' ran no build" lacks "$(cat "$CALLS")" "xcodebuild"
done

# ---- 3. a known route passes; no table = said so, not silently passed ----------------
sim launch --route invoices
check "route: a known route is not refused"   eq "$CODE" 0
check "route: a known route reaches the app launch" has "$(cat "$CALLS")" "--route invoices"
sim launch --route "myapp://invoices"
check "route: a full URL passes through unchecked" eq "$CODE" 0
write_config ''
sim launch --route anything
check "route: no routes list -> still runs"     eq "$CODE" 0
check "route: no routes list -> says it did not check" has "$OUT" "not checked"
write_config ',"routes":["today","invoices"]'

# ---- 4. one log per flow -------------------------------------------------------------
rm -f "$P/.leanwheel/sim/"*.log
sim flow Alpha
check "flow: Alpha exits 0"                     eq "$CODE" 0
sim flow Beta
check "flow: Beta exits 0"                      eq "$CODE" 0
check "flow: Alpha's log survives a later flow" test -f "$P/.leanwheel/sim/flow-alpha.log"
check "flow: Beta has its own log"              test -f "$P/.leanwheel/sim/flow-beta.log"
check "flow: Alpha's log is Alpha's"  has "$(cat "$P/.leanwheel/sim/flow-alpha.log")" "AppUITests/AlphaFlow"
check "flow: Beta's log is Beta's"    has "$(cat "$P/.leanwheel/sim/flow-beta.log")" "AppUITests/BetaFlow"
check "flow: no shared flow.log is written" test ! -f "$P/.leanwheel/sim/flow.log"
check "flow: the success line names the log" has "$OUT" "flow-beta.log"

echo "-- $PASS/$((PASS + FAIL)) checks passed"
[ "$FAIL" -eq 0 ]
