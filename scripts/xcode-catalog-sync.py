#!/usr/bin/env python3
"""Usage: xcode-catalog-sync.py [--check] [--xcode] [--project PATH] [--scheme NAME]
                             [--destination SPEC] [--catalog PATH]... [--keep-open]
                             [--timeout SECONDS] [checkout-root]

Brings this checkout's String Catalog(s) in line with the code, from the command line.

`xcodebuild` extracts strings (.stringsdata) but never merges them into an `.xcstrings`
catalog, so every agent build leaves the catalog stale — new keys missing, translator comments
out of date — and the drift surfaces later as an unexplained diff on `main`. This script does
the merge itself: a clean `xcodebuild build` into a throwaway DerivedData, then
`xcrun xcstringstool sync <catalog> --stringsdata <its own target's .stringsdata, one
architecture>` — the same merge an Xcode IDE build performs (measured byte-identical, DD-86).
No Xcode window, no approval prompt.

Fallback to Xcode: `InfoPlist.xcstrings` follows the Info.plist keys, which no .stringsdata
carries — `xcstringstool sync` would delete its keys. When a built Info.plist string (a
`*UsageDescription`, or a key the catalog already extracted) differs from that catalog, the
script says so and has the running Xcode build the checkout through its MCP server
(`xcrun mcpbridge`, Xcode 26.3+, MCP enabled in Settings → Intelligence; Xcode asks the
operator to approve each new connection). `--xcode` forces that path.

Configuration (no project paths are hard-coded):
  project      --project, else `container` in .leanwheel/sim.json (the simulator harness
               writes it, PROJECT-relative), else the first *.xcworkspace / *.xcodeproj
               found within 3 levels of the checkout root (hidden dirs skipped)
  scheme       --scheme, else `scheme` in .leanwheel/sim.json, else the only scheme listed
  destination  --destination (default 'generic/platform=iOS Simulator' — no booted device)
  catalogs     --catalog (repeatable), else every git-tracked *.xcstrings under the root

  checkout-root  defaults to the git root of the current directory
  --check        report only: exit 1 if the synced catalog would differ from HEAD; the working
                 tree is left exactly as it was. Without it the catalog is rewritten in place
                 for review and commit. Never commits anything.
  --xcode        sync through the running Xcode instead of the command line
  --keep-open    Xcode path: leave the project open afterward (default: close it if we opened it)
  --timeout N    seconds for the build, or for one MCP reply on the Xcode path (default 900)

Output: human-readable progress, then one machine-readable last line:
  CATALOG: in-sync | CATALOG: drift <n> catalog(s) | CATALOG: none | CATALOG: unavailable — <why>

Exit: 0 in sync (or drift without --check, or no catalog tracked) · 1 drift under --check ·
      2 could not run (no toolchain, build failed, Xcode needed but not running / not approved,
      timeout) — a gate must treat 2 as BLOCKED, never as a pass.
"""
import json
import plistlib
import select
import shlex
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

MAX_BUILDS = 4
DEFAULT_TIMEOUT = 900
DEFAULT_DESTINATION = "generic/platform=iOS Simulator"
PLIST_TABLE = "InfoPlist"  # Xcode's fixed name for the catalog that follows Info.plist keys


def fail(why):
    print(f"xcode-catalog-sync: {why}", file=sys.stderr)
    print(f"CATALOG: unavailable — {why}")
    return 2


class Bridge:
    """Minimal MCP stdio client for `xcrun mcpbridge` — one request in flight at a time."""

    def __init__(self, timeout):
        self.timeout = timeout
        self.proc = subprocess.Popen(
            ["xcrun", "mcpbridge"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
            stderr=subprocess.PIPE, text=True, bufsize=1,
        )
        self.next_id = 0
        self.request("initialize", {
            "protocolVersion": "2025-06-18", "capabilities": {},
            "clientInfo": {"name": "leanwheel-xcode-catalog-sync", "version": "1"},
        })
        self.send({"jsonrpc": "2.0", "method": "notifications/initialized"})

    def send(self, msg):
        self.proc.stdin.write(json.dumps(msg) + "\n")
        self.proc.stdin.flush()

    def readline(self, deadline):
        # select() so a reply that never comes (approval prompt left unanswered, Xcode hung)
        # ends in a clear exit 2 instead of a silent hang that a gate would wait on forever.
        while True:
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise RuntimeError(f"no reply from mcpbridge within {self.timeout}s — "
                                   "was Xcode's approval prompt answered?")
            ready, _, _ = select.select([self.proc.stdout], [], [], min(remaining, 1.0))
            if ready:
                line = self.proc.stdout.readline()
                if line == "":
                    err = self.proc.stderr.read().strip()[:400]
                    raise RuntimeError(f"mcpbridge exited — {err or 'no stderr'}")
                if line.strip():
                    return line
            elif self.proc.poll() is not None:
                err = self.proc.stderr.read().strip()[:400]
                raise RuntimeError(f"mcpbridge exited — {err or 'no stderr'}")

    def request(self, method, params):
        self.next_id += 1
        self.send({"jsonrpc": "2.0", "id": self.next_id, "method": method, "params": params})
        deadline = time.monotonic() + self.timeout
        while True:
            try:
                msg = json.loads(self.readline(deadline))
            except json.JSONDecodeError:
                continue  # mcpbridge occasionally logs non-JSON to stdout
            if msg.get("id") != self.next_id:
                continue  # notifications / progress
            if "error" in msg:
                raise RuntimeError(f"{method}: {msg['error'].get('message', msg['error'])}")
            return msg["result"]

    def tool(self, name, **args):
        result = self.request("tools/call", {"name": name, "arguments": args})
        # mcpbridge fills `content` but not always `structuredContent`; read either.
        data = result.get("structuredContent")
        if data is None:
            text = "".join(c.get("text", "") for c in result.get("content", []))
            try:
                data = json.loads(text)
            except ValueError:
                data = {"message": text}
        if result.get("isError"):
            raise RuntimeError(f"{name}: {data.get('message', data)}")
        return data

    def close(self):
        try:
            self.proc.stdin.close()
        except OSError:
            pass
        self.proc.terminate()


def git(root, *args):
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True)


def read_sim(root):
    sim = root / ".leanwheel" / "sim.json"
    try:
        return json.loads(sim.read_text()) if sim.exists() else {}
    except (ValueError, OSError):
        return {}


def find_project(root, explicit, sim):
    """--project, else sim.json's container, else discovery (workspace before project,
    mirroring Xcode's own resolution order; hidden dirs skipped, so .build/.git stay out)."""
    if explicit:
        return (root / explicit).resolve() if not Path(explicit).is_absolute() else Path(explicit)
    container = sim.get("container")
    if container:
        p = Path(container)
        return p if p.is_absolute() else (root / p).resolve()
    for pattern in ("*.xcworkspace", "*.xcodeproj"):
        hits = sorted(
            p for p in root.glob(f"**/{pattern}")
            if len(p.relative_to(root).parts) <= 3
            and not any(part.startswith(".") for part in p.relative_to(root).parts)
            and ".xcodeproj" not in str(p.parent)  # skip the workspace nested in every xcodeproj
        )
        if hits:
            return hits[0]
    return None


def find_catalogs(root, explicit):
    if explicit:
        return [Path(c) if Path(c).is_absolute() else (root / c).resolve() for c in explicit]
    out = git(root, "ls-files", "-z", "--", "*.xcstrings").stdout
    return [(root / rel).resolve() for rel in out.split("\0") if rel]


def rel(root, path):
    try:
        return str(path.relative_to(root))
    except ValueError:
        return str(path)


def head_bytes(root, catalog):
    r = subprocess.run(["git", "-C", str(root), "show", f"HEAD:{rel(root, catalog)}"],
                       capture_output=True)
    return r.stdout if r.returncode == 0 else b""


def semantic_summary(head, new_bytes):
    """Added / removed / changed keys against HEAD, ignoring key order — Xcode re-sorts keys a
    hand edit inserted out of place, which inflates the line diff without changing anything."""
    try:
        old = json.loads(head).get("strings", {}) if head else {}
    except ValueError:
        old = {}
    new = json.loads(new_bytes).get("strings", {})
    lines = [f"  + {k!r}" for k in new if k not in old]
    lines += [f"  - {k!r}" for k in old if k not in new]
    for k in old:
        if k in new and old[k] != new[k]:
            stale = new[k].get("extractionState") == "stale" != old[k].get("extractionState")
            lines.append(f"  ~ {k!r}" + ("  (now stale: no call site; its translations are kept)" if stale else ""))
    return "\n".join(lines) or "  (key order only — no string or comment changed; commit the re-sorted file)"


# ---- command-line path ---------------------------------------------------------------------

def resolve_scheme(project, explicit, sim, timeout):
    if explicit:
        return explicit
    if sim.get("scheme"):
        return sim["scheme"]
    r = subprocess.run(["xcodebuild", "-list", "-json", *container_args(project)],
                       capture_output=True, text=True, timeout=timeout)
    try:
        info = json.loads(r.stdout)
    except ValueError:
        return None
    schemes = (info.get("workspace") or info.get("project") or {}).get("schemes", [])
    return schemes[0] if len(schemes) == 1 else None


def container_args(project):
    return ["-workspace" if project.suffix == ".xcworkspace" else "-project", str(project)]


def stringsdata_files(dd):
    """One copy of each .stringsdata per target, preferring arm64. A universal simulator build
    emits every file once per architecture; feeding both is redundant (measured identical) and a
    file can exist for one architecture only, so dedupe by name rather than pick a directory."""
    chosen = {}
    for f in sorted((dd / "Build" / "Intermediates.noindex").rglob("*.stringsdata")):
        arch_dir = f.parent
        key = (str(arch_dir.parent) if arch_dir.parent.name == "Objects-normal" else str(arch_dir), f.name)
        if key not in chosen or arch_dir.name == "arm64":
            chosen[key] = f
    return sorted(chosen.values())


def catalog_owners(log):
    """{catalog path: {target build dir, relative to Intermediates.noindex}} from the build log's
    `CompileXCStrings <target build dir> <catalog> (in target 'T' from project 'P')` lines."""
    owners = {}
    for line in log.splitlines():
        if not line.startswith("CompileXCStrings "):
            continue
        try:
            _, build_dir, catalog = shlex.split(line.split(" (in target ")[0])[:3]
        except ValueError:
            continue
        _, found, target_dir = build_dir.partition("/Intermediates.noindex/")
        if found:
            owners.setdefault(Path(catalog).resolve(), set()).add(target_dir.strip("/"))
    return owners


def owned_files(catalog, files, owners, dd):
    """The .stringsdata of the target(s) that compile this catalog. Xcode gives a catalog only its
    own target's strings; merging every target's put a widget extension's key in the app's catalog.
    Returns None when the owner is unknown or extracted no strings (a Swift package compiles its
    catalog in a separate resource-bundle target): syncing against nothing would delete every key."""
    base = dd / "Build" / "Intermediates.noindex"
    dirs = [base / d for d in owners.get(catalog.resolve(), ())]
    return [f for f in files if any(d in f.parents for d in dirs)] or None


def plist_drift(catalog, dd):
    """Keys where the catalog no longer matches the built Info.plist, or [] if some built product's
    Info.plist matches it. Compared: every *UsageDescription string the product declares, plus
    every key the catalog holds as `extracted_with_value` (what Xcode extracted from the plist)."""
    try:
        data = json.loads(catalog.read_text())
    except (ValueError, OSError):
        return ["(catalog unreadable)"]
    lang = data.get("sourceLanguage", "en")
    strings = data.get("strings", {})

    def value(k):
        return (strings.get(k, {}).get("localizations", {}).get(lang, {})
                .get("stringUnit", {}).get("value"))

    extracted = {k for k, v in strings.items() if v.get("extractionState") == "extracted_with_value"}
    best = None
    products = dd / "Build" / "Products"
    plists = [p for pattern in ("*/*.app/Info.plist", "*/*.app/Contents/Info.plist",
                                "*/*.appex/Info.plist", "*/*.app/PlugIns/*.appex/Info.plist")
              for p in sorted(products.glob(pattern))]
    for plist in plists:
        try:
            built = plistlib.loads(plist.read_bytes())
        except Exception:
            continue
        keys = extracted | {k for k, v in built.items()
                            if isinstance(v, str) and k.endswith("UsageDescription")}
        bad = sorted(k for k in keys if built.get(k) != value(k))
        if not bad:
            return []
        if best is None or len(bad) < len(best):
            best = bad
    return best if best is not None else ["(no built Info.plist found)"]


def cli_build(root, project, o, sim, dd):
    """Clean build into a throwaway DerivedData: a reused one keeps .stringsdata of deleted
    sources, which would keep their keys alive in the catalog. Not -quiet: catalog_owners() reads
    the log. Returns (reason it failed or None, build log)."""
    scheme = resolve_scheme(project, o["scheme"], sim, o["timeout"])
    if not scheme:
        return "no scheme — pass --scheme or set `scheme` in .leanwheel/sim.json", ""
    cmd = ["xcodebuild", "build", *container_args(project), "-scheme", scheme,
           "-destination", o["destination"], "-derivedDataPath", str(dd)]
    print(f"building {rel(root, project)} (scheme {scheme}) with xcodebuild …")
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=o["timeout"])
    except subprocess.TimeoutExpired:
        return f"xcodebuild did not finish within {o['timeout']}s", ""
    if r.returncode != 0:
        tail = [l for l in (r.stdout + r.stderr).splitlines() if "error:" in l.lower()][:10]
        for line in tail:
            print(f"  {line}", file=sys.stderr)
        return "build failed — catalog not trusted", ""
    return None, r.stdout


def cli_sync(target, files):
    r = subprocess.run(["xcrun", "xcstringstool", "sync", str(target),
                        "--stringsdata", *map(str, files)], capture_output=True, text=True)
    if r.returncode != 0:
        return f"xcstringstool sync failed — {(r.stderr or r.stdout).strip()[:300]}"
    return None


# ---- Xcode path (fallback) -----------------------------------------------------------------

def xcode_sync(root, project, catalogs, o):
    """Has the running Xcode build the checkout until every catalog stops changing.
    Returns None on success, else the reason it could not run."""
    if subprocess.run(["pgrep", "-x", "Xcode"], capture_output=True).returncode != 0:
        return "Xcode is not running — open Xcode (MCP enabled in Settings → Intelligence) first"
    bridge = None
    try:
        bridge = Bridge(o["timeout"])
        try:
            already_open = str(project) in bridge.tool("XcodeListWorkspaces").get("message", "")
        except RuntimeError:
            # Not yet approved: only XcodeOpenWorkspace may run, and it raises the approval prompt.
            already_open = False
        ws = bridge.tool("XcodeOpenWorkspace", path=str(project))
        ws_id = ws["workspaceIdentifier"]
        print(f"building {rel(root, project)} in Xcode ({ws_id}, scheme {ws.get('activeScheme')}) …")
        # One build is not always enough: after a source revert the catalog kept the old value
        # through the build that compiled the revert and only caught up on the next (measured
        # 2026-10-30, Xcode 27.0). So build until two consecutive builds leave every catalog
        # byte-identical — an in-sync tree costs one extra no-op build (~0s).
        previous = None
        for attempt in range(1, MAX_BUILDS + 1):
            build = bridge.tool("BuildProject", workspaceIdentifier=ws_id)
            errors = [e for e in build.get("errors", []) if e.get("classification") == "error"]
            print(f"  build {attempt}: {build.get('buildResult', '?')} in {build.get('elapsedTime', 0):.0f}s")
            if errors:
                for e in errors[:10]:
                    print(f"  {e.get('filePath')}:{e.get('lineNumber')}: {e.get('message')}", file=sys.stderr)
                return "build failed — catalog not trusted"
            current = [c.read_bytes() for c in catalogs]
            if current == previous:
                break
            previous = current
        else:
            return f"catalog still changing after {MAX_BUILDS} builds"
        if not o["keep_open"] and not already_open:
            bridge.tool("XcodeCloseWorkspace", workspaceIdentifier=ws_id)
    except (RuntimeError, OSError, KeyError, json.JSONDecodeError) as exc:
        print("  Is Xcode running with MCP enabled (Settings → Intelligence), and was its approval prompt allowed?",
              file=sys.stderr)
        return str(exc)
    finally:
        if bridge:
            bridge.close()
    return None


# ---- main ----------------------------------------------------------------------------------

def parse_args(argv):
    opts = {"check": False, "xcode": False, "keep_open": False, "project": None, "scheme": None,
            "destination": DEFAULT_DESTINATION, "catalogs": [], "timeout": DEFAULT_TIMEOUT,
            "root": None}
    it = iter(argv)
    for a in it:
        if a == "--check":
            opts["check"] = True
        elif a == "--xcode":
            opts["xcode"] = True
        elif a == "--keep-open":
            opts["keep_open"] = True
        elif a in ("--project", "--scheme", "--destination"):
            opts[a[2:]] = next(it, None)
        elif a == "--catalog":
            opts["catalogs"].append(next(it, None))
        elif a == "--timeout":
            opts["timeout"] = int(next(it, DEFAULT_TIMEOUT))
        elif a in ("-h", "--help"):
            print(__doc__)
            sys.exit(0)
        elif a.startswith("--"):
            print(f"xcode-catalog-sync: unknown option {a}", file=sys.stderr)
            sys.exit(2)
        else:
            opts["root"] = a
    return opts


def main(argv):
    o = parse_args(argv)
    if o["root"]:
        root = Path(o["root"]).resolve()
    else:
        top = subprocess.run(["git", "rev-parse", "--show-toplevel"], capture_output=True, text=True)
        if top.returncode != 0:
            return fail("not inside a git checkout and no checkout-root given")
        root = Path(top.stdout.strip()).resolve()

    catalogs = find_catalogs(root, o["catalogs"])
    if not catalogs:
        print("no git-tracked *.xcstrings under the checkout — nothing to sync")
        print("CATALOG: none")
        return 0
    missing = [c for c in catalogs if not c.exists()]
    if missing:
        return fail(f"catalog not found: {', '.join(rel(root, c) for c in missing)}")

    sim = read_sim(root)
    project = find_project(root, o["project"], sim)
    if project is None or not project.exists():
        return fail(f"no .xcworkspace/.xcodeproj under {root} — pass --project or set "
                    "`container` in .leanwheel/sim.json")
    if sys.platform != "darwin":
        return fail("not macOS — xcodebuild is unavailable here")

    original = {c: c.read_bytes() for c in catalogs}
    result = {}  # catalog -> bytes after sync
    dd = Path(tempfile.mkdtemp(prefix="catalog-sync-dd-"))
    try:
        use_xcode = o["xcode"]
        if use_xcode:
            print("--xcode: syncing through the running Xcode")
        else:
            try:
                why, log = cli_build(root, project, o, sim, dd)
            except (OSError, subprocess.TimeoutExpired) as exc:
                why, log = f"xcodebuild could not run — {exc}", ""
            if why:
                return fail(why)
            plist_cats = [c for c in catalogs if c.stem == PLIST_TABLE]
            code_cats = [c for c in catalogs if c.stem != PLIST_TABLE]
            changed = {c: plist_drift(c, dd) for c in plist_cats}
            changed = {c: keys for c, keys in changed.items() if keys}
            if changed:
                for c, keys in changed.items():
                    print(f"{rel(root, c)}: Info.plist string(s) changed ({', '.join(keys)}) — "
                          "only an Xcode IDE build updates this catalog; falling back to Xcode")
                use_xcode = True
            elif code_cats:
                files = stringsdata_files(dd)
                if not files:
                    return fail("the build produced no .stringsdata — is SWIFT_EMIT_LOC_STRINGS off?")
                # --check syncs copies, so a gate never leaves the tree dirty.
                work = Path(tempfile.mkdtemp(prefix="catalog-sync-work-")) if o["check"] else None
                targets = []
                for i, c in enumerate(code_cats):
                    if work:
                        t = work / str(i) / c.name  # sync matches a catalog to its table by file name
                        t.parent.mkdir()
                        shutil.copyfile(c, t)
                        targets.append(t)
                    else:
                        targets.append(c)
                owners = catalog_owners(log)
                for c, t in zip(code_cats, targets):
                    own = owned_files(c, files, owners, dd)
                    if own is None:
                        print(f"{rel(root, c)}: no target's strings could be matched to this catalog — "
                              "merging every target's; check that each added key belongs here")
                        own = files
                    print(f"merging {len(own)} .stringsdata into {rel(root, c)} with xcstringstool sync …")
                    why = cli_sync(t, own)
                    if why:
                        return fail(why)
                    result[c] = t.read_bytes()
                if work:
                    shutil.rmtree(work, ignore_errors=True)
            for c in plist_cats:
                if c not in changed:
                    result[c] = original[c]
        if use_xcode:
            why = xcode_sync(root, project, catalogs, o)
            if why:
                return fail(f"Xcode fallback could not run — {why}")
            result = {c: c.read_bytes() for c in catalogs}
            if o["check"]:
                for c, b in original.items():
                    c.write_bytes(b)
    finally:
        shutil.rmtree(dd, ignore_errors=True)

    drifted = 0
    for catalog in catalogs:
        head = head_bytes(root, catalog)
        if result[catalog] == head:
            print(f"{rel(root, catalog)}: matches HEAD — in sync with the source")
            continue
        drifted += 1
        where = "would differ" if o["check"] else "differs"
        print(f"{rel(root, catalog)}: {where} from HEAD after the sync:\n{semantic_summary(head, result[catalog])}")
    if not drifted:
        print("CATALOG: in-sync")
        return 0
    hint = "run without --check to write it, review the keys, then commit" if o["check"] \
        else "review the keys above, then commit the catalog on this branch"
    print(f"CATALOG: drift {drifted} catalog(s) — {hint}")
    return 1 if o["check"] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
