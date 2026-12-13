# Verify green on Swift / Apple projects — prove the log or re-run in proportion

Read at Step 5 → **Verify green** when `docs/setup/swift/` exists (or an `.xcodeproj` / `Package.swift` is present). Other stacks keep the full re-run in SKILL.md.

**Why.** A story verifies only the screens it built (DD-89). The developer's story run already covered them, so re-running it here re-proves code nobody changed; your runs cover only what *you* changed. What does not change: you never report green from reasoning alone. Either a log provably applies to this tree, or you run something.

**Cost accepted:** a regression on a screen this story did not touch surfaces at the epic audit or before the release, not here. Never run the full plan, the device matrix, or a contrast or accessibility walk over the app "to be safe". A missing dark-mode, large-text or iPad run is not a finding.

## 1. Prove the author's log (always, patches or not)

From the `REVIEW HANDOFF`: `LOG` and `LOG TREE`. All three must hold:

1. **Complete for this story.** The log's command line runs the whole unit target and a flow for every screen in the author's `SCREENS`, with no other filter, and each reports an executed count above zero. Check `SCREENS` against the diff: a screen changed but not listed is a `patch` finding.
2. **Green.** No failure line. A green-looking tail is not evidence (`docs/setup/swift/simulator.md` → *A green-looking log is not a green run*).
3. **Still applies.** No source file changed after it was produced:
   ```bash
   git add -A && git diff --name-only {LOG TREE} "$(git write-tree)"   # paths changed since the log
   ```
   Changes confined to the story file, `docs/`, or other files no build or test reads → the log applies. No `LOG TREE` → fall back to modification times: `find . -newer {LOG} -type f -not -path './.git/*' -not -path './.leanwheel/*'`, same filter.

All three hold → record `RELIED ON: {LOG} @ {LOG TREE} — story run green` and do not re-run it.
Any one fails, or `LOG: none` → the log proves nothing: do the story run yourself (dev-story → apple-project.md → *Gate scope*), and record a `patch` finding against the verification record (the handoff claimed a log that does not apply).

## 2. Re-run what your patches touch

- **No patch or fix-now changed code** → nothing more to run; step 1 is the verification.
- **Patches changed code** → run the unit suite plus the suites and UI flows those patches touch (`-only-testing:`; log to `.leanwheel/logs/targeted.log`). A patch to shared test infrastructure or a bootstrap path adds the project's 2–4 smoke flows, not the full plan.
- **Evals:** only the cases your patches added or touch (`bash scripts/evals.sh --case {id} --quiet`).
- **String Catalog CHECK:** only if a patch added, removed, or edited a user-facing string or a translator comment, or the Dev Agent Record shows the author's `CATALOG:` was `unavailable`. Otherwise skip, stating which — the final cycle runs CHECK on the merged tree unconditionally.
- **Sabotage** for every test or eval case you wrote is unchanged (SKILL.md) — it is one targeted run and the cheapest proof there is.

**Standalone review** (no flywheel will run a final cycle after you): run String Catalog CHECK unconditionally, and say in the report that the story's final cycle is still owed.

## 3. Follow-up pass (you were given a `PATCH BASE`)

Read `git diff {PATCH BASE}` only. Re-run the suites that diff touches and nothing else; rely on the previous reviewer's `RAN` for the rest.

## 4. Raise what the final cycle needs

Judge from the diff, independently of the author: does it touch a launch argument or DEBUG-only code (`release-guard=yes`)? Report `FINAL CYCLE NEEDS` — the orchestrator takes the higher of yours and the author's, so you can only raise it.

Pinned counts: a patch never hand-edits one (`final-cycle.md` → *Pinned counts*); a hand-edited pin in the author's diff is a MEDIUM `patch` finding.
