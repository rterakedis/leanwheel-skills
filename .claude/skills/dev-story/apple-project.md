# Apple / Swift projects — read only when `docs/setup/swift/` exists, or an `.xcodeproj` / `Package.swift` is present

Applied from Activation step 4, Execution, and Build & Test Gate steps 1, 3 and 5.

## Guidance routing (Activation step 4)

Read the files relevant to this story's tasks before implementing:

- Data models, services, or `@Observable` → `docs/setup/swift/state-management.md`
- Async loading, background work, or threading → `docs/setup/swift/concurrency.md`
- New features, services, or project structure → `docs/setup/swift/architecture.md`
- Views or UI components → `docs/setup/swift/ui-composition.md` and `docs/setup/swift/accessibility.md`
- Adding tests → `docs/setup/swift/testing.md`
- Project uses SwiftData and the story touches models, queries, or persistence → `docs/setup/swift/swiftdata.md`
- Project uses Core Data / `NSPersistentCloudKitContainer` and the story touches the model, persistence, or sync → `docs/setup/swift/core-data-cloudkit.md` — every schema rule there is a launch crash, and a deployed violation is a permanently wrong Production schema
- User-facing strings → `docs/setup/swift/localization.md`
- Seed/preview/demo records, or copy for a regulated or consequential surface (tax, health, legal, safety, financial) → `docs/setup/swift/demo-data-and-copy.md`
- Changes to the Xcode project itself — build settings, capabilities, targets, bundled resources, schemes → `docs/setup/swift/xcode-footguns.md` (these fail at runtime or with a misleading error, never at compile time)
- A persisted model entity added/changed, user-facing views added, or launch behavior touched → `docs/setup/swift/testability.md` (seed scenarios, launch arguments, deep-link routes, accessibility identifiers)
- The app must be *rendered* — screenshot verification, adding a flow, or stabilizing a screen → `docs/setup/swift/simulator.md` (`scripts/sim.sh`, the screenshot matrix, flow conventions)
- `docs/setup/swift/anti-patterns.md` if present
- `docs/setup/swift/iphone-duo.md` if it exists and the story touches layout, toolbars/tab bars, sheets, or any custom container
- `docs/setup/swift/ipados-specific.md` if it exists and the story touches navigation, split view, drag-and-drop, pointer, keyboard, or multi-window
- `docs/setup/swift/macos-specific.md` if it exists and the story touches menus, windows, toolbar, settings, tables, or file operations

## Keep testability current as you go (Execution)

Projects with `docs/setup/swift/testability.md` (canonical, DD-34):

- A task that adds or changes a persisted model entity updates the `SeedScenario` registry (at minimum `.typical` and `.edge`) in the same task.
- New user-facing views get the exact `.accessibilityIdentifier`s the story's Design Contract names.
- A task that adds a screen adds its deep-link route in the same task.

## Gate scope — only what this story built (Build & Test Gate step 1)

**Why.** A serial XCUITest plan grows with every screen, so any per-story step that visits the whole app gets slower with every story. You prove the screens you built; the epic's audit and the pre-release run prove the rest (DD-89; `skills/story-flywheel/final-cycle.md`). You still verify by running: what changes is how much you run, never whether.

- **While iterating:** the unit suite every time (seconds), plus only the UI flows of the screens this story built or changed (`-only-testing:{Target}/{Flow}`), on the primary device at the default appearance.
- **Before handing off:** one *story run*, green: the whole unit target plus those flows, to `story-run.log`. Then record the tree it proved: `LOG TREE=$(git add -A && git write-tree)`. A code change after that makes the log stale — re-run what the change touches and say so in `RAN`.
- **Never in a story:** the full plan, the device/layout matrix, dark mode or accessibility-size runs, iPad runs of an iPhone-first app, or a walk over many screens (a contrast or accessibility audit flow). Adding your screen to such a walk's list is your work; running the walk is not, and it never counts as a flow you "touched".
- **Shared test infrastructure or a bootstrap path changed:** add the project's 2–4 smoke flows, not the full plan.
- **Evals (step 3):** only the cases this story added or enabled — `bash scripts/evals.sh --case {epic}.{story} --quiet`. A story's cases share one filtered `run:`, never the unfiltered suite (evals → BUILD).
- **Release guard:** the final cycle's. Report it via `FINAL CYCLE NEEDS`.
- **Standalone** (no flywheel will run a final cycle): after the review, run `final-cycle.md` yourself, or tell the user it is still owed.
- **Cost accepted:** something on a screen you did not touch may break and only show later. Do not widen your run to prevent it.

## Build + test command (Build & Test Gate step 1)

Mandatory on Apple projects. Project `## Quiet commands` entries win over these.

```bash
# whole plan — only for a project with no UI-test target, or the epic close (never a story)
mkdir -p .leanwheel/logs && [ -f .leanwheel/logs/.gitignore ] || echo '*' > .leanwheel/logs/.gitignore   # self-ignoring, like .leanwheel/sim/
xcodebuild -quiet -scheme {scheme} -destination 'platform=iOS Simulator,name={device}' build test \
  2>&1 | tee .leanwheel/logs/build-test.log | tail -n 40
# or SwiftPM
swift build -q && swift test -q 2>&1 | tee .leanwheel/logs/build-test.log | tail -n 40
# story run (before handoff): the whole unit target plus this story's flows
xcodebuild -quiet -scheme {scheme} -destination 'platform=iOS Simulator,name={device}' build test \
  -only-testing:{UnitTarget} -only-testing:{UITarget}/{Flow} 2>&1 | tee .leanwheel/logs/story-run.log | tail -n 40
# targeted (while iterating)
xcodebuild -quiet -scheme {scheme} -destination 'platform=iOS Simulator,name={device}' test \
  -only-testing:{Target}/{SuiteOrFlow} 2>&1 | tee .leanwheel/logs/targeted.log | tail -n 40
```

`story-run.log` is the run the reviewer relies on: the whole unit target plus every flow of this story's screens. Iteration runs go to `targeted.log`. No UI-test target → the whole plan is the story run.

`{device}` = a simulator the installed Xcode ships — `scripts/sim.sh doctor` lists them.
