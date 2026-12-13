# Epic close: one run, then fix and re-check only what failed

Read once per epic, when its last story is done and merged: epic-flywheel → boundary Gate 1, story-flywheel → epic-boundary.md. All stacks with a UI. It runs **before** the owner's test plan is written. No story changed a screen → the full plan in step 2 still runs once on Apple; the audit is `n/a`.

**Why here (DD-89, DD-90).** Stories verify only the screens they built, at the default appearance, so they finish fast. Everything else is checked here, once per epic: the whole test plan, and dark mode, accessibility text sizes, accessibility audits and the other device classes for the screens this epic built. Running any of it per story re-proves unchanged screens for hours. Running it again after each fix does the same.

## Procedure

0. **A project command wins.** If the project CLAUDE.md `## Quiet commands` names an *Epic close* (and a *re-check*) command, run those and read their summary; the steps below describe what they must cover.
1. **List the screens.** The union of the stories' `SCREENS:` fields (epic-flywheel stashes them in `docs/epics/.epic-{N}-test-plans.md`; otherwise read each story's Dev Agent Record). The audit in 2b covers only these.
2. **One run, to the end,** on a tree that holds every story of the epic and main. Do not stop at the first failure and do not fix anything yet.
   - **a. The full plan, once.** Apple: clean, unfiltered, primary device, default appearance, scored with the project's log scorer (`docs/setup/swift/simulator.md` → *A green-looking log is not a green run*); then the device matrix if the project has one. Other stacks: the project's unfiltered build + test.
   - **b. The audit of the epic's screens.** Apple: `scripts/sim.sh shots {screen} --route {route} --seed {seed} --devices {each device class that ships}` (its defaults cover light/dark × default/accessibility text size), judged per design-verify → Step 3. A project with automated audit walks (contrast, accessibility tree) runs them filtered to these screens, in the appearances and on the devices the full plan did not already cover. Web: each page at mobile and desktop width, in light and dark, and at 200% zoom.
   - **c. The epic's evals:** `bash scripts/evals.sh --epic {N} --quiet`.
   - A walk that cannot be filtered to named screens and is not already part of the full plan → report it as a tooling gap and use the captures. Do not run it over the whole app.
3. **Write down every breakage** in one list: failing test (flow and test name) or screen and setting (dark / text size / device), what is wrong, log or capture path.
4. **Fix them all at once**, in one story, `{N}.{last+1}`. Spawn `lw-story-creator` with the list (one AC per breakage) and create its issue as for any story; then dev → review → final cycle. Its final cycle runs the flows that failed, by name. **This story does not re-enter the epic boundary:** when its final cycle is green, come back to step 5. No breakage → skip to 6.
5. **Re-check only what failed:** the failing flows by name, and the broken screens at the settings that broke. **The full plan is not run a second time for this epic**, whatever the fix touched; a fix to a shared component adds the flows and this epic's screens that use it, by name. Still broken → fix and re-check those once more; a third failure on the same test or screen → HALT and ask the user.
6. **Report, then the test plan is written** (epic-flywheel step 5; never before this report):

```
EPIC CLOSE: green | halted(<test or screen>: <why>)
  full plan: {log path} — {scorer token or counts} · {f} failed
  audit: {n} screens · {b} broke | n/a (no UI)
  evals: {p}/{t} (epic {N})
  fixed in: {N}.{x} | none · re-checked: {flows and screens, or none}
  captures: {kept path, per design-verify → Step 4}
```

**HALT only for:** a red build (nothing can run), an environment fault (`blocked`, DD-80), or step 5's third failure. A failing test or a broken screen is an item for the list, not a HALT.

**Cost accepted:** an older screen that breaks only in dark mode, at an accessibility size or on another device class is not seen until the run before a release (`skills/story-flywheel/final-cycle.md` → *Before a release*). Do not widen 2b to prevent that.
