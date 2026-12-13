#!/usr/bin/env bash
# catalog-sync.sh — self-test for scripts/xcode-catalog-sync.py. Zero model tokens, no Xcode.
#
# The sync script is the String Catalog gate for dev-story, the final cycle and code-review
# (DD-81, DD-86). Its default path must stay on the command line — `xcodebuild build` then
# `xcrun xcstringstool sync` — because Xcode's MCP path stops at an approval prompt no agent may
# answer. The Xcode path is a fallback taken only when an Info.plist string changed, and the
# output must say so. `--check` must report drift without touching the tree.
#
# `xcodebuild`, `xcrun` and `pgrep` are PATH shims that log every call. The fake build writes
# one .stringsdata per architecture and a built Info.plist whose camera string comes from
# $FAKE_USAGE; the fake `xcstringstool sync` adds the key "New key" when $FAKE_ADD=1; the fake
# `mcpbridge` refuses, so a run that reaches Xcode ends in exit 2 here.
#
# Usage:  bash scripts/test/catalog-sync.sh
# Exit:   0 all checks pass · 1 any check failed

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SYNC="$ROOT/scripts/xcode-catalog-sync.py"
FIX="$ROOT/scripts/test/fixtures/catalog-sync"
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
PASS=0; FAIL=0

check() {
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then PASS=$((PASS + 1)); echo "ok     $desc"
  else FAIL=$((FAIL + 1)); echo "NOT OK $desc"; fi
}
has()     { printf '%s\n' "$OUT" | grep -qF -- "$1"; }
lacks()   { ! printf '%s\n' "$OUT" | grep -qF -- "$1"; }
called()  { grep -qF -- "$1" "$W/calls"; }
never()   { ! grep -qF -- "$1" "$W/calls"; }
last_is() { [ "$(printf '%s\n' "$OUT" | tail -1)" = "$1" ]; }
eq()      { [ "$1" = "$2" ]; }
same()    { cmp -s "$1" "$2"; }

# ---- shims ---------------------------------------------------------------------------------
mkdir -p "$W/bin"
cat > "$W/bin/xcodebuild" <<'EOF'
#!/usr/bin/env bash
echo "xcodebuild $*" >> "$CALLS"
[ "${FAKE_BUILD_FAIL:-0}" = 1 ] && { echo "App.swift:1: error: boom"; exit 65; }
dd=""; while [ $# -gt 0 ]; do [ "$1" = -derivedDataPath ] && dd="$2"; shift; done
[ -n "$dd" ] || exit 0
for arch in arm64 x86_64; do
  o="$dd/Build/Intermediates.noindex/App.build/Debug-iphonesimulator/App.build/Objects-normal/$arch"
  mkdir -p "$o"; echo '{}' > "$o/ContentView.stringsdata"
  x="$dd/Build/Intermediates.noindex/App.build/Debug-iphonesimulator/WidgetExtension.build/Objects-normal/$arch"
  mkdir -p "$x"; echo '{}' > "$x/WidgetView.stringsdata"
done
# The real log's line for a catalog: spaces in paths are backslash-escaped. FAKE_OWNER names the
# target that compiles Localizable.xcstrings; "none" prints no line, as when no target has it.
if [ "${FAKE_OWNER:-App}" != none ]; then
  printf "CompileXCStrings %q %q (in target '%s' from project 'App')\n" \
    "$dd/Build/Intermediates.noindex/App.build/Debug-iphonesimulator/${FAKE_OWNER:-App}.build/" \
    "$REPO/App/Resources/Localizable.xcstrings" "${FAKE_OWNER:-App}"
fi
app="$dd/Build/Products/Debug-iphonesimulator/App.app"; mkdir -p "$app"
python3 -c 'import plistlib,sys; plistlib.dump({"CFBundleName": "App", "NSCameraUsageDescription": sys.argv[2]}, open(sys.argv[1], "wb"))' \
  "$app/Info.plist" "${FAKE_USAGE:-The camera scans receipts.}"
EOF
cat > "$W/bin/xcrun" <<'EOF'
#!/usr/bin/env bash
echo "xcrun $*" >> "$CALLS"
if [ "$1" = mcpbridge ]; then echo "shim: Xcode is waiting for the user to approve this request" >&2; exit 1; fi
[ "$1 $2" = "xcstringstool sync" ] || exit 1
shift 2; cats=()
while [ $# -gt 0 ] && [ "$1" != --stringsdata ]; do cats+=("$1"); shift; done
[ "${FAKE_ADD:-0}" = 1 ] || exit 0
for c in ${cats[@]+"${cats[@]}"}; do
  python3 -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["strings"]["New key"]={"comment":"Added"}; open(p,"w").write(json.dumps(d,indent=2,sort_keys=True))' "$c"
done
EOF
printf '#!/usr/bin/env bash\necho "pgrep $*" >> "$CALLS"; exit 0\n' > "$W/bin/pgrep"
chmod +x "$W/bin/"*

fresh() {  # a committed checkout with both catalogs
  rm -rf "$W/repo"; mkdir -p "$W/repo/.leanwheel"
  cp -R "$FIX/App" "$W/repo/App"; cp "$FIX/sim.json" "$W/repo/.leanwheel/sim.json"
  git -C "$W/repo" init -q && git -C "$W/repo" add -A \
    && git -C "$W/repo" -c user.name=t -c user.email=t@t commit -qm base
  cp "$W/repo/App/Resources/Localizable.xcstrings" "$W/loc.before"
  HEAD0="$(git -C "$W/repo" rev-parse HEAD)"
}
run() {  # run [env…] -- [args…] — sets OUT and CODE
  local envs=(); while [ "$1" != -- ]; do envs+=("$1"); shift; done; shift
  : > "$W/calls"
  OUT="$(env ${envs[@]+"${envs[@]}"} CALLS="$W/calls" REPO="$W/repo" PATH="$W/bin:$PATH" python3 "$SYNC" "$@" "$W/repo" 2>&1)"; CODE=$?
}
LOC="$W/repo/App/Resources/Localizable.xcstrings"

# ---- default path: command line, never Xcode -------------------------------------------------
fresh; run -- --check
check "in-sync: exits 0"                                eq "$CODE" 0
check "in-sync: last line is the contract"              last_is "CATALOG: in-sync"
check "in-sync: builds with xcodebuild into its own DerivedData" called "-derivedDataPath"
check "in-sync: …for a generic destination (no booted device)" called "generic/platform=iOS Simulator"
check "in-sync: merges with xcstringstool sync"         called "xcrun xcstringstool sync"
check "in-sync: …one architecture's .stringsdata only"  never "x86_64/ContentView.stringsdata"
check "in-sync: never opens Xcode (no mcpbridge)"       never "mcpbridge"
check "in-sync: never hands InfoPlist.xcstrings to xcstringstool (it would drop its keys)" \
  never "InfoPlist.xcstrings"

# ---- a catalog gets only the strings of the target that compiles it --------------------------
check "owner: the app's catalog gets the app's strings"      called "ContentView.stringsdata"
check "owner: …and never the widget extension's"             never "WidgetView.stringsdata"
fresh; run FAKE_OWNER=WidgetExtension -- --check
check "owner: a widget's catalog gets the widget's strings"  called "WidgetView.stringsdata"
check "owner: …and never the app's"                          never "ContentView.stringsdata"
# Syncing against no strings would delete every key, so an unmatched catalog gets them all, aloud.
for owner in none App_App; do
  fresh; run FAKE_OWNER=$owner -- --check
  check "owner $owner: unmatched catalog still gets every target's strings" called "WidgetView.stringsdata"
  check "owner $owner: …and the output says so"              has "no target's strings could be matched"
done

# ---- --check: drift reported, tree untouched -------------------------------------------------
fresh; run FAKE_ADD=1 -- --check
check "check drift: exits 1"                            eq "$CODE" 1
check "check drift: names the added key"                has "+ 'New key'"
check "check drift: last line is the contract"          has "CATALOG: drift 1 catalog(s)"
check "check drift: working catalog byte-identical"     same "$LOC" "$W/loc.before"
check "check drift: nothing committed"                  eq "$(git -C "$W/repo" rev-parse HEAD)" "$HEAD0"
check "check drift: no mcpbridge"                       never "mcpbridge"

# ---- write mode: catalog rewritten in place, never committed ---------------------------------
fresh; run FAKE_ADD=1 --
check "write: exits 0 on drift"                         eq "$CODE" 0
check "write: catalog rewritten"                        grep -qF '"New key"' "$LOC"
check "write: nothing committed"                        eq "$(git -C "$W/repo" rev-parse HEAD)" "$HEAD0"

# ---- Info.plist usage string changed → Xcode fallback, said out loud -------------------------
fresh; run FAKE_USAGE="The camera now also scans invoices." -- --check
check "plist: names the changed key and the fallback"   has "NSCameraUsageDescription) — only an Xcode IDE build updates this catalog; falling back to Xcode"
check "plist: goes through mcpbridge"                   called "xcrun mcpbridge"
check "plist: does not run xcstringstool"               never "xcstringstool"
check "plist: refused approval is exit 2 (blocked)"     eq "$CODE" 2
check "plist: …with the unavailable contract line"      has "CATALOG: unavailable — Xcode fallback could not run"

# ---- --xcode forces the IDE path ------------------------------------------------------------
fresh; run -- --check --xcode
check "--xcode: goes through mcpbridge"                 called "xcrun mcpbridge"
check "--xcode: no command-line build"                  never "xcodebuild build"

# ---- could-not-run cases are exit 2, never a pass ---------------------------------------------
fresh; run FAKE_BUILD_FAIL=1 -- --check
check "build failed: exits 2"                           eq "$CODE" 2
check "build failed: unavailable, catalog not trusted"  last_is "CATALOG: unavailable — build failed — catalog not trusted"
fresh; git -C "$W/repo" rm -q -r App/Resources && git -C "$W/repo" -c user.name=t -c user.email=t@t commit -qm none
run -- --check
check "no catalog: CATALOG: none, exit 0"               eq "$CODE:$(printf '%s\n' "$OUT" | tail -1)" "0:CATALOG: none"

echo "---"
echo "catalog-sync: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
