# String Catalog sync — notes behind `scripts/xcode-catalog-sync.py`

<!-- FIELD: trial-and-error knowledge — the Xcode MCP notes measured on Xcode 27.0 (2026-10-30),
     the command-line notes on Xcode 27.2 (2026-11-29). Not in Apple's docs.
     Retire a line only when a citation shows the mechanism changed — see stubs/swift/PROVENANCE.md. -->

Read only when changing the script or debugging a `CATALOG: unavailable` result.

## Command-line sync — the default path (DD-86)

1. **The merge is `xcrun xcstringstool sync <catalog> --stringsdata <files…>`**, fed from a
   plain `xcodebuild build`. On a SwiftUI project's branch with 15 added keys, 1 removed and
   1 comment change, the result was byte-identical to Xcode's own sync, key order included. On
   a clean tree it leaves the catalog byte-identical, so "in sync" is a real answer.
2. **Clean DerivedData every run.** A reused one keeps the `.stringsdata` of deleted sources,
   which keeps their keys alive. A generic simulator destination needs no booted device.
3. **One copy per `.stringsdata`.** A universal simulator build writes each file once per
   architecture; feeding both gave the same output. Dedupe by name, preferring `arm64` — one
   (empty) file existed for `x86_64` only. Including `GeneratedStringSymbols_*` changed nothing.
   **Only the owning target's files.** Xcode gives a catalog the strings of the target that
   compiles it, so a widget extension's key does not belong in the app's catalog. The build log's
   `CompileXCStrings … (in target 'X' …)` line names the owner. When none matches, or the owner
   extracted nothing (a Swift package compiles its catalog in a resource-bundle target), the
   script merges every target's strings and says so: syncing against none deletes every key.
4. **Never pass `InfoPlist.xcstrings` to `xcstringstool sync`.** No `.stringsdata` carries the
   Info.plist keys, so sync deleted every key in it. That catalog follows the built Info.plist
   and is updated only by an Xcode IDE build — the one case that falls back to Xcode.
5. **Removed keys:** untranslated → deleted; translated → kept with `extractionState: stale`;
   restored to code → stale mark cleared. `extractionState: manual` keys are kept. Matches
   Xcode for untranslated keys (measured); Xcode's own output for a translated removed key was
   not observed (it needs the approval prompt).
6. **`--skip-marking-strings-stale` is not used.** With it, a removed untranslated key stays
   (Xcode deletes it — the next IDE build would produce the surprise diff) and a removed
   translated key is not flagged stale, hiding the signal SYNC reviews.

## Xcode MCP server — the fallback path

- Xcode 26.3+ ships an MCP server, started with `xcrun mcpbridge`. It speaks JSON-RPC 2.0 over
  stdio (protocol `2025-06-18`). It needs **Xcode running** with MCP enabled in
  Settings → Intelligence; `mcpbridge` is only a bridge to the live IDE.
- The driver's sequence: `initialize` → `notifications/initialized` → `XcodeOpenWorkspace`
  (path to **this checkout's** `.xcodeproj`/`.xcworkspace`) → `BuildProject` (repeat) →
  `XcodeCloseWorkspace` if the driver opened it (`XcodeListWorkspaces` first, to know).

## Xcode MCP footguns, each found the hard way

1. **Approval gate.** Every tool except `XcodeOpenWorkspace` / `XcodeNewProject` fails with
   "This agent isn't approved" until a project has been opened by that agent. Opening is what
   raises Xcode's approval prompt. The driver therefore tolerates a failing
   `XcodeListWorkspaces` and goes straight to open; an unanswered prompt ends in the
   `--timeout` (default 900 s), never a hang.
2. **`structuredContent` may be empty.** mcpbridge fills `content[].text` reliably and
   `structuredContent` sometimes; parse the text as JSON when the structured field is absent.
3. **One build is not always enough.** After a source revert, the catalog kept the old value
   through the build that compiled the revert and only caught up on the next. Build until two
   consecutive builds leave every catalog byte-identical, capped at 4; an in-sync tree pays one
   extra no-op build.
4. **Xcode re-sorts keys.** A key hand-inserted out of order is moved on the next IDE build,
   inflating the line diff. The driver diffs HEAD vs working file as **parsed JSON** and reports
   `+` / `-` / `~` keys, or "key order only".
5. **"In sync" is a real answer.** Xcode rewrites a catalog only when the extracted strings
   differ from it; a clean build of an in-sync tree leaves the file byte-identical.
6. **Open the checkout's own project.** Opening `main`'s project builds `main`'s strings and
   rewrites `main`'s catalog — the drift you were trying to prevent, created on purpose.
7. **Never hand-edit keys into the catalog.** That is the origin of every observed drift; the
   catalog is build output, and the fix for a missing key is a source change plus this sync.

## `BuildProject` result shape used

`buildResult` (string), `elapsedTime` (seconds), `errors[]` with `classification`
(`error` / `warning`), `filePath`, `lineNumber`, `message`. Only `classification == "error"`
fails the sync (exit 2: "build failed — catalog not trusted").

## Other mcpbridge tools seen (untested — do not build on yet)

`RenderPreview`, `RunSomeTests`, `GetBuildLog`, and others. `RenderPreview` might later serve
`/design-verify` for SwiftUI previews without a simulator; `GetBuildLog` could replace tailing
`.leanwheel/logs/build-test.log`. None has been exercised; treat the names as a lead, not a
capability.
