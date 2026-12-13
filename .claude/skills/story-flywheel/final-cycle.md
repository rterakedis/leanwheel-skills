# Flywheel — the Final Cycle (Swift / Apple projects)

Read when a story's review has come back green and `swift_project = true` (story-flywheel Phase 3b, epic-flywheel Step 3b). Re-read it at that point rather than relying on memory. Other stacks skip this file: their phases still run the whole suite each time, because it costs seconds.

## Contents
- What it is, and what it is not
- Who runs it
- Procedure (steps 1–6)
- On red
- Report (`FINAL CYCLE`)
- Before a release
- Pinned counts

## What it is, and what it is not

It proves **this story** on the tree it will merge into: once per story, on the story's tree **merged with the main branch**, immediately before the PR / merge / close. Nothing merges without it.

It runs the unit suite and the UI flows of the screens this story built or changed, on the primary device at the default appearance (light, default text size). It does **not** run the full test plan, the device matrix, dark mode, accessibility text sizes, or any walk over the app's other screens (DD-89). Those have their own places:

| When | What |
|---|---|
| each story | its own screens, default appearance (this file) |
| after the epic's last story | the epic close: the full plan once, and the epic's screens in every appearance (`skills/epic-flywheel/epic-audit.md`) |
| before a release | every screen, every appearance (*Before a release* below) |

- **Why:** one project's full plan grew from 20 minutes to over four hours as screens were added. A per-story cycle that visits every screen gets slower with every story, and nearly all of it re-proves unchanged code.
- **Cost accepted, on purpose:** a regression on a screen the story did not touch surfaces at the epic close. Do not add a full plan, a matrix or an audit here "to be safe".

When a case is not covered below, decide it from those facts.

## Who runs it

The orchestrator owns it: every step is a shell command whose log is `tee`'d to `.leanwheel/logs/` and whose tail is read — zero model tokens while it runs. Wait on the PID or the log artifact (story-flywheel → wait loops). If the orchestrator's context is tight, delegate it as **its own step** — one Agent call whose prompt is this file's path, the story path, and the `FINAL CYCLE NEEDS` value — never folded into the developer's or the reviewer's spawn, whose reports would then mix "proven on the merged tree" with "proven before the merge".

## Procedure

Commands come from the project CLAUDE.md `## Quiet commands` (named entries: targeted, release guard, pin reset). A missing entry means that step falls back as noted, never that it is silently skipped.

1. **Get onto the merged tree.** `git fetch`, then merge the main branch into the story's branch (in the story's worktree if it has one).
   - Already contains main (`git rev-list --count HEAD..origin/{main}` is 0) → nothing to merge.
   - Uncommitted work and commits are not authorized for this run → pause and ask the user to commit; the cycle cannot prove a tree that does not exist yet.
   - Conflict in a **pinned count** or generated file → never resolve it by hand; take either side and regenerate (see *Pinned counts*). Conflict in a String Catalog → take either side; step 5 regenerates it. Conflict in `docs/deferred-items.md` → keep both sides' rows (numbered after the merge, deferred → NUMBER). Any other conflict is real work: spawn `lw-story-developer` with the conflict list.
2. **Story run.** Build clean, then one filtered test run: the whole unit target plus this story's UI flows (`-only-testing:{UnitTarget} -only-testing:{UITarget}/{Flow}` …), on the primary device. Green = the unit target and every named flow report an executed count above zero, and no failure line.
   - The flows are the ones in the developer's `story-run(…)` and the reviewer's `targeted(…)` lists in `RAN`, combined.
   - **A walk over many screens is never a story flow**, even when the story added its screen to the walk's list: registering the screen is the story's work, running the walk is the epic close's.
   - The story changed shared test infrastructure or a bootstrap path every flow uses → add the project's 2–4 smoke flows, not the full plan.
3. **Evals** — only this story's cases: `bash scripts/evals.sh --epic {epic} --case {epic}.{story}- --quiet`, if `docs/evals/` exists (the trailing `-` keeps `3.2` from matching `3.20`). A case of this story whose `run:` is still the unfiltered suite is given a filtered `run:` first (evals → BUILD), never run as it is.
4. **Release guard** when `FINAL CYCLE NEEDS: release-guard=yes` — the story touches a launch argument or DEBUG-only code. Run the project's release-guard command; none → a plain Release-configuration build. Skipped otherwise.
5. **String Catalog** — **CHECK** from `skills/sync-string-catalog/SKILL.md`, always (the catalog is an expected merge casualty). `drift` → SYNC and re-check. `unavailable` → blocked.
6. **Record** the merged tree (`git rev-parse HEAD`) and each log path in the `FINAL CYCLE` report below.

A step that cannot run (device, toolchain, Xcode unavailable) is `blocked` — an environment fault that pauses the flywheel (DD-80), never a pass and never a story failure.

## On red

The story is not done and is not merged, closed, or PR'd.

1. Spawn `lw-story-developer` with the story path and the failing log's path and failing line — the fix is development work, not orchestrator work.
2. A fix of more than a few lines is new, unreviewed code: send its diff through `lw-story-reviewer` (base = the tree before the fix).
3. **Re-run the step that was red**, plus the unit suite and any flow the fix touches. Steps the fix cannot affect keep their logs. A second red on the same failure → HALT and ask the user.

## Report (`FINAL CYCLE`)

Goes in the story checkpoint and gates the commit / PR / close:

```
FINAL CYCLE: green | red(<step>: <one line>) | blocked(<why>) | n/a (not a Swift project)
  tree: {merged HEAD sha} (main at {sha})
  story run: {log path} — {unit count} unit tests · flows: {names, counts}
  evals: {p}/{t} (this story's cases) | n/a
  release guard: green | not required | n/a
  catalog: {CATALOG value}
```

Anything other than `green` (or `n/a` off Swift) stops the story from advancing.

## Before a release

The full plan runs once per epic, in the epic close (`skills/epic-flywheel/epic-audit.md`), with the pin reset. Before a release, once: the epic close's run again with its audits over **every** screen (dark, accessibility sizes, each device class), every cell of the device matrix, the cumulative evals and the release guard. `/appstore-preflight` asks for it. On red: list every failure, fix them together, re-run only what failed; a fix to shared code adds the flows that use it. The full plan is not re-run after a fix.

## Pinned counts

Applies to every phase and every stack. A project that pins counts — test totals, suite lists, matrix cells, file counts a scorer or guard compares against — changes them **only by running its reset script** on a fresh log, never by hand. Hand-edited pins cause most merge conflicts between stories and most of the rework after them: two branches each bump the same number, and a hand merge of two numbers is a guess.

- Reset script exists (`## Quiet commands` → pin reset) → run it after the run that legitimately changes the counts, and commit its output.
- Pins exist and no script does → do not hand-edit to get past the gate. Report it as a finding (`pins without a reset script: {where}`) proposing a one-command reset as its own small change, and ask the user how to proceed for this story.
