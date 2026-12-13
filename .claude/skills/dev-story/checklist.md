# Definition of Done Checklist

All items must pass before status is set to `review`.

## Implementation
- [ ] Every task and subtask is checked `[x]`
- [ ] Every AC is satisfied — can trace each AC to specific code
- [ ] No placeholder code, TODOs, or stubbed implementations left
- [ ] Edge cases from Dev Notes are handled
- [ ] Behavior Contract invariants (if any) verified with cited evidence — test or assertion/guard at `file:line` (not a prose claim)
- [ ] Touched files respect the decomposition targets in `docs/setup/swift|web/` guidance (if present) — over-target files are split by responsibility, or carry a one-line cohesion justification
- [ ] Testability kept current (`docs/setup/swift/testability.md` projects): seed scenarios updated for any added/changed model entity; every accessibility identifier the Design Contract names is present **with that exact name**; any new screen has its deep-link route — or N/A
- [ ] Only dependencies listed in Dev Notes or CLAUDE.md were used

## Build & Tests
- [ ] Project **builds clean this session** by actually running the toolchain (`xcodebuild … build` / `swift build` / `npm run build` / documented command) — not asserted from reading. Cite the command in the Debug Log, or record `Build & Test Gate: manual-required` if no toolchain exists.
- [ ] Unit tests written/updated for all changed logic
- [ ] Integration tests written/updated where Dev Notes require them
- [ ] Test suite **executed this session and green** (no regressions) — cite the run; a passing build is not a passing test suite. Swift projects: the *story run* before handoff (whole unit target plus this story's flows; never the full plan or a whole-app audit), its tree recorded as `LOG TREE`
- [ ] No pinned count hand-edited — changed only via the project's reset script, or N/A
- [ ] Every gate **new this story** (test, eval case, assertion) was shown to fail — sabotage run recorded in Completion Notes, naming the specific item it flagged — or N/A if the story added none
- [ ] Any gate that enumerates (tree walk, glob, grep) asserts a plausible lower bound on what it found — or N/A
- [ ] Test framework and patterns from Dev Notes followed

## Story File
- [ ] Infra-shaped changes (new dependency, env var, migration, script, deploy/CI, service) are reflected in the matching human operational doc (`docs/setup/index.md`/`resources.md`/`scripts.md`, `docs/maintainer/`, `docs/sql/`) when that doc exists — or N/A if the diff touched no infra signal
- [ ] File List includes every file created, modified, or deleted
- [ ] Completion Notes summarize key implementation decisions
- [ ] Change Log updated with one-line summary
- [ ] Only permitted sections were modified (Tasks, Dev Agent Record, File List, Change Log, Status)

## Final
- [ ] Status set to `review`
- [ ] No HALT conditions left unresolved
