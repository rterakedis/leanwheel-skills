# Epic audit: one pass over the epic's screens

Read once per epic, when its last story is done and merged: epic-flywheel → boundary Gate 1b, story-flywheel → epic-boundary.md. All stacks with a UI. No story changed a screen → `EPIC AUDIT: n/a`.

**Why here.** Stories verify only the screens they built, at the default appearance (DD-89). Dark mode, accessibility text sizes, accessibility audits and the other device classes are checked here, once, for every screen the epic built. Running them per story re-audits unchanged screens for hours.

## Procedure

1. **List the screens.** The union of the stories' `SCREENS:` fields (epic-flywheel stashes them in `docs/epics/.epic-{N}-test-plans.md`; otherwise read each story's Dev Agent Record). Only these are audited, never the rest of the app.
2. **Audit every one, to the end.** Do not stop at the first failure and do not fix anything yet.
   - Apple: `scripts/sim.sh shots {screen} --route {route} --seed {seed} --devices {each device class that ships}` (its defaults cover light/dark × default/accessibility text size), judged per design-verify → Step 3. A project with automated audit walks (contrast, accessibility tree) runs them too, filtered to these screens.
   - Web: each page at mobile and desktop width, in light and dark, and at 200% zoom.
   - A walk that cannot be filtered to named screens → report it as a tooling gap and use the captures. Do not run the whole-app walk instead.
3. **Write down every breakage** in one list: screen, setting (dark / text size / device), what is wrong, capture path.
4. **Fix them all at once**, in one story, `{N}.{last+1}`, one AC per breakage, through the normal dev → review → final-cycle loop. No breakage → skip to 6.
5. **Re-audit only the screens that broke**, at the settings that broke. Unbroken screens are not re-run. A shared component the fix changed adds only this epic's screens that show it. Still broken → fix and re-check those once more; a third failure on the same screen → HALT and ask the user.
6. **Report and move on:**

```
EPIC AUDIT: green | halted(<screen>: <why>) | n/a (no UI)
  screens: {n} audited · {b} broke · fixed in {N}.{x} | none
  captures: {kept path, per design-verify → Step 4}
```

**Cost accepted:** a screen the epic did not touch can break unnoticed until the whole-app run before a release (`skills/story-flywheel/final-cycle.md` → *Whole-app run*). Do not widen this pass to prevent that.
