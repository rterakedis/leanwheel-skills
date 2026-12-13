# Design decisions

The *why* behind leanwheel's divergences from upstream and from its own earlier shapes.
Each entry is generic — "a SwiftUI + Core Data project", "an iPadOS epic" — never a named
project. The skills cite these as `DD-NN`; `.claude/skills/CLAUDE.md` keeps only the
one-line *what to preserve on sync* per skill and points here for the reasoning.

Not to be confused with a user project's `docs/project/decisions.md` (owned by the
`decision-log` skill) or `docs/deferred-items.md` (owned by `deferred`).

## Contents

- Principles: DD-01 verifiable artifacts over guardrails · DD-02 contract vs conduct · DD-03 fail loudly
- Verification: DD-10 verify by running · DD-11 gate integrity · DD-12 Fix-Now · DD-13 evals command-default · DD-14 invariant evidence · DD-71 evals RUN is a script and the CI seam · DD-84 one full verification cycle per story on Swift · DD-89 a story verifies its own screens, the epic's screens are audited once · DD-90 the epic closes with one run, fixes re-check only what failed
- Orchestration: DD-20 subagent routing · DD-73 effort pinned per runner · DD-75 the author never reviews its own diff · DD-21 non-return rule · DD-22 orchestrator-owned tracking · DD-23 epic-context cache gate · DD-24 docs-sync audiences · DD-25 boundary merge
- Testing & test plans: DD-30 manual pass at the epic boundary · DD-31 TESTING PLAN split + subtract · DD-32 plan-defect kind · DD-33 done stories immutable · DD-34 testability foundation · DD-35 flow tiering · DD-36 e2e backfill
- Simulator automation: DD-40 sim.sh + route navigation · DD-41 silent-failure guards · DD-42 orientation · DD-43 store preset · DD-44 sim.json committed · DD-45 release parity for store captures · DD-46 vendored-script drift is reported, never silent · DD-47 runtime pin + ambiguity guard
- Planning & docs: DD-50 planning consolidation · DD-51 pinned story frontmatter · DD-52 design contract decoupled from docs/ux · DD-53 simplicity doctrine placement · DD-54 CLAUDE.md tiers & budget · DD-55 epic archive · DD-56 dark patterns · DD-57 doc-free lane · DD-58 architecture promotion · DD-76 no plan-mode pass before dev-story
- Packaging: DD-60 hooks for hard rules · DD-72 per-file budget in bytes · DD-61 no project names · DD-62 ledger via ledger.sh · DD-63 quiet toolchain output · DD-68 optional styling via template.json · DD-69 status line over IDE extension · DD-70 App Review 2.1 packet + device-verified claim ledger · DD-74 App Store skills load per op / per branch · DD-79 preflight's deterministic steps are a script, its facts are data

---

## Principles

### DD-01 — Verifiable artifacts over guardrails
**Context.** An instruction mid-skill ("also generate the epic context cache") ran inside a
subagent whose report never named it; a 9-story epic ran end-to-end with the cache never
created and nothing noticed (DD-23).
**Decision.** When a skill must produce something, make it a **named deliverable in the
subagent's report contract** plus a **zero-token orchestrator gate** (`[ -f … ]`, a grep, a
script exit code). Do not add prescriptive prose about *how* to produce it.
**Consequence.** Every "must" in the repo should be traceable to a report field, a file the
next step checks, or a script — or it is conduct guidance and may be trimmed.

### DD-02 — Contract vs conduct
**Decision.** Emphatic language (MUST / never / HALT) is reserved for *contracts*: report
field names and shapes, file formats other skills parse, gate outcomes, immutability and
irreversible-action rules. Everything else is written as plain guidance and trusts the
model's judgment. Each contract has **one canonical home**; other skills cite it.
**Why.** Claude 5-generation guidance removes over-constraint, but repeatability across
sessions depends on the shapes staying byte-stable. Keep the shapes hard, relax the prose.

### DD-03 — Fail loudly
**Context.** Two mechanisms silently dropped their inputs (DD-41) and produced plausible
wrong output; a bare launch flag the app ignored produced a false test finding (DD-31).
**Decision.** Any mechanism that can drop a route, seed, flag, or assertion must either fail
with a named error or be listed in the relevant "when it goes wrong" table. "Searched and
found zero" over a new measurement channel needs a positive control first.

## Verification

### DD-10 — Verify by running, not by reading
**Context.** Sonnet-class dev passes verified code by reading it and regressed already-fixed
items across stories — Swift especially (result builders, macros, actor isolation defeat
static reasoning).
**Decision.** dev-story's Build & Test Gate runs the real toolchain before a story leaves
`in-progress`; code-review re-runs it after patches. Red = not done; HALT rather than loop
past three consecutive reds.

### DD-11 — Gate integrity (fail-first, enumeration bound, positive control)
**Context.** One 14-story epic shipped five gates that could not fail (a grep over an empty
walk, a test asserting the summary line of a different target…).
**Decision.** A *new* test/eval/assertion counts only once **shown to fail** (break →
named failure → restore → green; `scripts/sabotage.sh` makes this mechanical). Enumerating
gates assert a lower bound. Migration-shaped stories write the invariant test as Task 1.
`evals` RUN fails any `output-contains` case with empty stdout.
**Background.** The reasoning for requiring gates to fail first is in
[Round Four: Fewer Guardrails, More Proof](https://blog.terakedis.dev/post/leanwheel-skills-round-four/).

### DD-12 — `[Fix-Now]` disposition
**Context.** With only Patch/Defer, trivially-fixable out-of-AC findings defaulted to the
deferred log (13 → 27 open in one epic).
**Decision.** code-review owns a four-condition ceiling (≤~10 lines one file adjacent to
the diff; provably safe; no dependency/schema/API/copy change; one-line describable).
Applied findings are recorded `[x] [Fix-Now]` so they stay reviewable; `deferred` intake
rejects items that meet the bar.

### DD-13 — Evals default to `type: command`
**Decision.** The regression net is shell commands (zero model tokens); LM-judge cases are
opt-in and flagged. Cases accumulate per epic and the cumulative set runs at dev-story,
code-review, and the epic boundary.

### DD-14 — Invariants need evidence
**Decision.** A Behavior Contract invariant passes only with a test name or an enforcing
`file:line`; otherwise it stays `[ ] UNVERIFIED` and feeds review as a finding. Never a
prose "it holds."

## Orchestration

### DD-20 — Subagent model routing (re-verify on each model generation; Opus is the cost ceiling)
**Decision.** All three phase-runner agents pin `model: sonnet`. dev-story gets a per-spawn
`model: opus` override on Swift projects only. docs-sync runs Haiku at low effort. Routing
is always a per-spawn override from the orchestrator — never a `/model` switch mid-session,
which busts the prompt cache. **The flywheel never inherits the session model:** an epic is
dozens of heavy phase turns, and run on a Mythos-tier session model (Fable) it consumed half
a week's usage budget in one epic versus ~25% for multiple epics on the pinned routing. The
pin is the cost ceiling; a stronger session model is for the *orchestrating* conversation,
not the phase spawns.
**Rationale (dated to the Claude 4 generation).** A Sonnet Swift dev pass tended to fail
the Build & Test Gate and loop, and each failed `xcodebuild` retry cost more than one
accurate Opus pass; on Python/web Sonnet passed first-try often enough that Opus was
overspend.
**Re-verify.** The Sonnet-vs-Opus split is an empirical claim about a model generation. The
evidence is `docs/metrics/flywheel-ledger.jsonl` — `bt_iterations` by model, which
`/retrospective` reports per epic. Change the routing when the numbers say so, not the
prose. (An inherit-the-session variant was tried in 2026-08 and reverted for the usage-burn
reason above.)

### DD-21 — Non-return rule and wait loops
**Context.** A subagent ended a long build with "I'll wait for the suite to notify me" and
the orchestrator advanced; elsewhere a wait loop keyed on "no xcodebuild process anywhere"
and exited while a sibling story's build was running.
**Decision.** A report missing any required field is a non-return — resume the subagent,
don't advance. Wait loops key on a PID or artifact. Canonical text lives in story-flywheel;
each agent def carries a one-line reinforcement because the agent cannot see it.

### DD-22 — Orchestrator-owned GitHub tracking
**Context.** Cold subagents dropped issue transitions and nothing verified them; issues
drifted (stale `backlog` beside `ready-for-dev`, done stories never closed).
**Decision.** The flywheel drives `gh-track.sh transition|close` itself at each commit
point; the script strips stale status labels and self-verifies; `sync` reconciles at the
boundary. Skills fall back to raw `gh` only when the script is absent.

### DD-23 — Epic-context cache is a gated deliverable
**Decision.** `lw-story-creator` reports `EPIC CONTEXT: generated | reused`; the flywheel
checks `[ -f docs/epics/epic-{N}-context.md ]` after create and re-spawns if missing.
code-review flags a missing cache but never stubs one (a stub newer than prd/architecture
would satisfy the timestamp check and silently replace the distillation). The origin of
DD-01.

### DD-24 — docs-sync: three audiences, one skill, cheapest model
**Decision.** Human operational guides (`docs/setup|maintainer|sql`, OPERATIONAL), the LLM
planning doc (`docs/architecture.md`, PROMOTE), and external-sourced coding guidance
(`docs/setup/swift|web`, DRIFT flags only — `/refresh-*` owns edits) are kept separate.
Runs as the `lw-docs-sync` Haiku subagent spawned by the orchestrator, never inline on the
dev model.

### DD-25 — Squash-merge at the epic boundary (conditional)
**Decision.** Only when the manual pass needs a build the user drives (Apple/native) and
the project's CLAUDE.md prescribes merge-at-boundary. Findings become a new remediation
story, so nothing rides the epic PR; merging first puts the app and the test plan on
`main` where the user builds and annotates.

## Testing & test plans

### DD-30 — Manual testing waits for the epic boundary
**Decision.** Within an epic, stories are interdependent; tapping through after story 2
of 6 surfaces "bugs" that are later stories not built yet. Automated per-story gates catch
real compounding bugs; the human integration pass runs once, over the whole epic, from a
rolled-up plan.

### DD-31 — TESTING PLAN split and the subtract pass
**Context.** The per-story plan field mixed "what I automated" with "what a human should
check"; the boundary roll-up deduped across stories but never subtracted what tests
already pinned. On an iPadOS epic nearly every section-A step the owner walked was already
asserted by UI flows, unit suites, or evals; the only real findings were things automation
structurally cannot see (a layout wrap, a missing feature, a harness footgun). A bare
launch flag the app only honours alongside `--seed` produced a false finding.
**Decision.** dev-story reports `AUTOMATED:` (names) and `MANUAL:` (tagged *why*: visual-
judgment / device-only / sandbox-only / setup-unreachable). The boundary greps flows,
unit target, and `docs/evals/` for each candidate step; covered steps leave the checkbox
list and are named on the flow's `Automated — do not re-test:` line. Every Starting state
prints the exact setup command with every flag. Rule: *a plan step that restates an
existing automated assertion is a defect of the step.*

### DD-32 — `plan-defect` finding kind
**Decision.** When a tester notes a step was already automated and passing, harvest-findings
logs it pre-checked, never stories it, removes the step from the plan, and the retro counts
it as wasted human time — a finding about the plan, not the product.

### DD-33 — Done stories are immutable
**Decision.** Post-test fixes land in a new story `{N}.{last+1}`, never by reopening
`status: done` work. Enhancements are backlog candidates, never remediation ACs;
questions surface for a decision. Remediation ACs fold back into the test plan so a re-test
proves the fix.

### DD-34 — Testability foundation story in Epic 1 (Apple)
**Context.** A 10-epic SwiftUI + Core Data app had the testability guidance on disk and
never adopted it: 354 interactive elements, zero identifiers, no seed scenarios, no UI test
target. Asked to drive the simulator, the model guessed tap coordinates from screenshots
and produced nothing at high token cost.
**Decision.** `/epics` requires an early foundation story (`SeedScenario`, `--seed/--uitest/
--reset`, identifier convention, one XCUITest target); `check-readiness` blocks without it;
`create-story` names identifiers/route/seed in the Design Contract up front; an advisory
hook warns on new interactive elements without identifiers.

### DD-35 — Flow tiering
**Context.** "Identifiers when a flow needs them" × "flows only once stable" let a 9-screen
epic ship with zero drivable surface; four UI-layer bugs invisible to unit tests reached
the manual pass.
**Decision.** Per screen: Tier 1 route + landmark identifier in the screen's story; Tier 2
one write-flow when read/write ACs land (the only tier that catches silent no-op
mutations); Tier 3 detailed assertions after the manual pass. Appearance-only rewrites
break zero flows — structural evidence, not a reason to defer.

### DD-36 — e2e-tests reintroduced
**Decision.** All story-scoped testing was forward-looking; brownfield code, pre-evals
features, and the manual plan had no automation path. `/e2e-tests` authors flows for
existing features, registers them as command evals, and removes converted steps from the
epic test plan (naming them on the `Automated — do not re-test:` line).

## Simulator automation

### DD-40 — `sim.sh` and route-based navigation
**Decision.** One scaffolded script (`doctor/boot/install/launch/shots/dump/flow/…`),
executed never read; config derived once into `.leanwheel/sim.json`; artifacts self-ignore.
Navigation is by named route through one `.onOpenURL` table with two deliveries: the real
URL for attended runs, a `--route` launch argument dispatched in-process for unattended
ones.
**Revision.** iOS 26 interposes an "Open in <App>?" alert on any external custom-scheme URL,
including `simctl openurl` against a running app, so the original one-launch-per-matrix
rationale died; `shots` still costs one launch per device because appearance/text-size are
`simctl ui` toggles. Dismissing the alert is worth exactly one XCUITest flow.
**Verified toolchain facts (Xcode 26.x).** `-showBuildSettings -json` needs a
`-destination`; `INFOPLIST_FILE` resolves against `SRCROOT`; usage-description keys live
in Info.plist *or* `INFOPLIST_KEY_*`; `plutil -extract` parses JSON; no `timeout` on macOS;
no `simctl` subcommand dumps an accessibility hierarchy (XCUITest `debugDescription` +
`xcresulttool` is the supported path); a wedged permission alert survives relaunch
(`--fresh`); `simctl privacy` has no service for camera / Face ID / Bluetooth / ATT /
notifications.

### DD-41 — Two silent-failure regression guards
1. `find <abs-root> -not -path "*/.*"` excludes the whole tree when any ancestor is hidden —
   which is exactly where this framework's session worktrees live. `find_container()`
   searches relative to the project dir.
2. Neither bare `KEY=value` xcodebuild args nor `SIMCTL_CHILD_*` reach an XCTest runner's
   environment; `--route/--seed` were dropped with no error. Use `TEST_RUNNER_<NAME>`.
Both are REGRESSION GUARD comments at the point of use. General lesson in `simulator.md`:
a capture that looks like the launch screen is a dropped route until proven otherwise.

### DD-42 — Orientation control
**Decision.** There is no `simctl` orientation command, so orientation rides the existing
channels: a `--orientation` launch argument (app-side `requestGeometryUpdate`) for
`launch/shots`, `TEST_RUNNER_LW_ORIENTATION` for `dump/flow`. `shots` verifies aspect ratio
and hard-fails on mismatch; a single flag per invocation, never a matrix axis.

### DD-43 — `shots --store` preset
**Decision.** Store captures use a separate `store_devices` pair at native pixels, stable
timestamp-free paths, and a size check that dies on non-accepted store sizes. `--locale`
passes `-AppleLanguages "(ll-RR)"` as separate argv elements (the parenthesised value must
survive as one argument).

### DD-44 — `.leanwheel/sim.json` is committed
**Decision.** Derived values are machine-independent (container path relative to repo
root; no recorded build dir — `sim.sh` always builds into its own DerivedData), so the file
can be shared and `devices` edited in one place; it self-heals when the container moves.

## Planning & docs

### DD-50 — Planning consolidation
**Decision.** `product-brief`, `forge-idea`, `prd`, `ux`, `architecture` are thin aliases
(descriptions kept for triggering) whose flows live in `ideate` (decision loop over the
`elicit` engine) and `spec` (renders docs from `docs/project/decisions.md`). Credited to
Matt Pocock's Wayfinder skill as an idea-port; nothing is named "wayfinder" or "grill*".

### DD-51 — Pinned story frontmatter
**Context.** `status` lived in the body while `github_issue` lived in frontmatter; one
project produced three file shapes and SYNC silently skipped the body-status variants.
**Decision.** `status:` and `title:` are YAML frontmatter — the single machine-readable
source — and a body `**Status:**` line is forbidden. `gh-track.sh` tolerates the legacy
shape on read.

### DD-52 — Design Contract decoupled from `docs/ux/`
**Decision.** Identifiers, deep-link route, and seed scenario are named in every UI
story's Design Contract even when the project has no design system; dev sessions read the
contract, never `docs/ux/` directly.

### DD-53 — Simplicity doctrine as a pointer
**Decision.** `docs/setup/simplicity.md` is installed in every project and referenced from
CLAUDE.md by one line, never inlined — CLAUDE.md loads every turn. Same ladder is applied
at story-authoring (create-story), review (Pass F), and stack time (architecture).

### DD-54 — CLAUDE.md tiers and the 300-line budget
**Decision.** Project CLAUDE.md carries a tier preamble and a 300-line advisory budget
(hook + retro audit). Over budget means demote or move to a nested CLAUDE.md, never append.
This repo's own nested `.claude/skills/CLAUDE.md` follows the same rule.

### DD-55 — Epic archive: condense and cut-release
**Decision.** `docs/epics.md` duplicates ~85% of each done story's weight; CONDENSE collapses
done stories to one row (keyed off the retro stamp), CUT-RELEASE moves the file to
`docs/epics/releases/` with continuous numbering (renumbering would break milestone titles,
filenames, deferred refs). Story files are never moved — create-story finds the next story
by "entry with no file". The flywheel ledger rotates at the same boundary.

### DD-56 — Engagement & Persuasion / dark patterns
**Decision.** UX Discovery probes five behavioral levers, each with an honesty check; dark
variants are named and rejected at design time, flagged at review (Pass E), and warned at
write time (advisory hook).

### DD-57 — Doc-free lane
**Decision.** `dev-single-goal` composes create-story's grilling, quick-dev's frozen-intent
spec, and dev-story's gates for folders with no leanwheel docs; spec lands in a
self-ignoring `.leanwheel/goals/`; escalation to the full lifecycle is offered only on
signal.

### DD-58 — Architecture promotion
**Decision.** Per-epic learnings in `docs/epics/epic-{N}-context.md` are promoted to
`docs/architecture.md` at the boundary (PROMOTE, idempotent) so the next epic plans against
live docs; `docs/setup/*` is never written by it.

## Packaging

### DD-60 — Hooks for hard rules, prose for judgment
**Decision.** "Never do this" is a PreToolUse hook (secrets guard, exit 2); "you probably
want to" is an advisory PostToolUse hook; everything else is skill prose. Hooks are
bash/grep, zero tokens.

### DD-61 — No project names in shipped files
**Decision.** Skills, stubs, agents, and scripts never name the project a lesson came from.
Provenance is recorded here, generically ("a brownfield SwiftUI + Core Data project").

### DD-62 — Ledger appends go through `scripts/ledger.sh`; no qualified PASS
**Decision.** Skills never hand-write flywheel-ledger JSON. `scripts/ledger.sh` owns the
schema: UTC timestamp stamped by the script, model names normalized (lowercase, no
`claude-` prefix, dots→dashes), `build_test` and `rubric_gate` are strict enums with
qualifiers routed to `build_detail`/`notes` (notes capped at 300 chars), and the
verify-green gate rule is enforced mechanically — `rubric_gate: PASS` with a red or
blocked `build_test` is refused; a blocked verify caps a review at `in-progress`.
**Why.** Eight epics of real ledger data from a SwiftUI + Core Data project showed
model-written lines drift immediately: 10 model-name variants, 6 phase-key shapes,
free-text statuses ("green (233/233)", "PASS(pending verify-green)"), 300-word notes
essays, and roll-up lines emitted for only a fifth of flywheel stories. The README's
drift indicators and DD-20's bt_iterations-by-model evidence base were unqueryable
exactly when they fired. Same move as DD-22 (`gh-track.sh`) and DD-11 (`sabotage.sh`):
mechanics in a zero-token script, policy in the skill.

### DD-63 — Quiet toolchain output
**Decision.** Build/test gates run with quiet flags, `tee` the full log to the self-ignoring
`.leanwheel/logs/`, and keep only the tail in context. Scaffolded CLAUDE.md carries a
`## Quiet commands` section with the project's exact invocations. Tool output persists in
the conversation for the rest of the session and is re-sent every turn; on Swift a single
verbose `xcodebuild` run can outweigh the whole story.

### DD-64 — CloudKit schema is a release artifact, not a model property
**Decision.** The Swift stubs and `/appstore-preflight` treat "the CloudKit Development
schema is complete and deployed" as a checked release item. `testability.md` carries the
Core Data pattern — a `#if DEBUG`, `--init-cloudkit-schema`-gated `initializeCloudKitSchema`
call with its device/slowness/throwaway-record caveats; `swiftdata.md` carries the SwiftData
variant (temporary `NSPersistentCloudKitContainer` over
`NSManagedObjectModel.makeManagedObjectModel(for:)`) and cross-references rather than
duplicating. Preflight greps for a CloudKit container with no `initializeCloudKitSchema`
call and raises **HIGH**, plus a TestFlight checklist line for the Console deploy.
**Why.** `NSPersistentCloudKitContainer` ships no schema file: it infers record types from
the managed object model and creates them *lazily in Development*, on first save of that
type. So the Development schema is whatever manual testing happened to touch, *Deploy Schema
Changes* only copies what Development already has, and an entity, attribute, or relationship
never exercised on a dev-signed device is simply absent in Production. It fails for the first
real user who creates one and never for the developer. Nothing in the existing coverage
caught it: `swiftdata.md`'s CloudKit rules govern model *shape* (no `.unique`, optional
relationships), `testability.md` and `swift-audit` govern *detaching* CloudKit from seeded
runs, and preflight's entitlements row checks the container is *provisioned* — three
CloudKit checks, none of which look at whether the schema was ever populated. The launch-
argument gating puts it in `testability.md` alongside the rest of the launch-argument
contract rather than in a new stub. Placement of the failure in the release checklist follows
DD-60's split: it cannot be a hook (needs a device and a Console) and cannot be a test, so it
is prose plus a preflight grep.

### DD-45 — Store captures run in Release parity, and the flag is implied not remembered
**Decision.** `sim.sh` gained `--assetcapture` (parsed by `launch`, `shots`, and `dump`;
delivered to the app as a launch argument, and to `dump` additionally as
`TEST_RUNNER_LW_ASSETCAPTURE` because the runner is launched by `xcodebuild`, not
`launch_app`). `shots --store` sets it **implicitly**. The app-side half — a single
`LaunchArguments.showsDebugAffordances` predicate that every DEBUG-only *view* is gated on,
which **overrides** `isAutomatedRun`, plus a source-walking test that fails naming any file
with ungated DEBUG-only UI — is documented in `testability.md`.

**Why.** A Debug build is a strict superset of Release's UI and the capture pipeline
*requires* the superset: seeding and routing are `#if DEBUG`, so a Release build cannot be
driven to a screen at all. Every `#if DEBUG` view is therefore a standing App Store
screenshot contaminant (Guideline 2.3.3 — a capture may not show controls the shipped app
lacks), and nothing in the toolchain reports it: the capture looks right and the app looks
right. On one SwiftUI project two sites leaked, and one was gated on `isAutomatedRun` — so it
rendered *only* during seeded capture runs, invisible in ordinary Debug testing and present
in exactly the images bound for the App Store. That is also why the predicate must override
`isAutomatedRun` rather than sit beside it.

Three sub-decisions carry the weight. **Implied, not required:** a flag a human must remember
fails exactly like "remember not to screenshot Settings". **Not folded into `--uitest`:** some
debug UI exists *for* tests to assert on, so suppressing it under `--uitest` breaks those
gates — a capture run and a UI test are different intents that merely share a Debug binary.
**Gating resolved per file, not per block:** a section gated at its call site with its body in
a separate `#if DEBUG` block is correct code that a per-block rule flags, and a guard with
false positives gets deleted; the enforcing test also asserts a lower-bound count so it cannot
pass vacuously when a directory moves.

### DD-46 — Vendored-script drift is reported, never silent
**Decision.** Two signals, no behavior change. `/appstore-connect` ASSETS gained a
**capability** precondition: it greps the project's `scripts/sim.sh` for each mode it
actually invokes (`--store`, `--locale`, `--assetcapture`) and hard-stops with `run
/upgrade-project to sync scripts/sim.sh`. `/upgrade-project` now reports **capability skew**
for any vendored script it classifies CONFLICT — diffing the shipped copy's long-option
vocabulary against the project's and naming what is absent — while still leaving the file
untouched.

**Why.** `sim.sh` is vendored into projects, copied only when *missing*, so upstream
improvements never reach a project that already has a copy: a stale copy is the steady
state, not an anomaly. On one project the copy predated `shots --store`/`--locale` by over a
week, silently blocking `/appstore-connect assets`; the skill's precondition passed because
`scripts/sim.sh` existed, without checking that it supported the modes ASSETS calls.
`/upgrade-project`'s git-provenance test was *right* to refuse the locally-modified copy —
the gap was that nobody was told.

**Capability, not version.** A version compare drifts out of sync with what the caller
invokes and lies about a locally-modified copy that still supports the modes; grepping for
the flags the skill literally passes cannot. For the same reason skew is reported as flags
present upstream and absent locally only — flags present locally and not upstream are
project-local features, not drift. Consistent with DD-60: a signal a human reads, because
this can be neither a hook nor a test.

### DD-65 — A deterministic-path generator must delete its own stale output
**Decision.** `compose.swift` clears the locale's previously-composed screenshots
immediately before writing the full set from the plan. The clear runs **strictly after**
all-or-nothing validation succeeds, is **skipped under `--dry-run` and `--only`**, removes
**only files matching its own `{order}_{class}_{id}.png` pattern**, and **logs the count**
(`compose: removed 3 stale screenshots (plan changed)`). `asc-lint.sh` separately WARNs on
any screenshot with no matching `screenshots.md` row, so projects that already accumulated
orphans can find them.

**Why.** The output path is fully deterministic, so re-composing an unchanged plan is a
clean in-place overwrite — which is exactly what hides the bug. Any plan edit that changes a
*filename* (reordering a row, renaming an id, deleting a row, narrowing `devices`) leaves the
old file behind forever, and the result is a directory of near-identical screenshots where
nothing indicates which are current. Git does not save you: `docs/store/screenshots/` is
committed, so an orphan is a **tracked, unmodified** file — invisible in `git status`,
invisible in a PR diff. It reads as settled work, and there is no point at which a human
would naturally notice. That is what makes it a code fix rather than a documented step; the
manual workaround it replaces was `rm -rf` on a directory inside the user's repo, and a
documented `rm -rf` outlives the need for it.

**Ordering and scope carry the weight.** *After validation:* the script writes nothing on any
error, so delete-then-fail would leave the user with no screenshots at all — strictly worse
than orphans. *Not under `--dry-run`:* it is the "is my plan valid" probe and has to stay
side-effect free. *Not under `--only`:* that composes a deliberate subset, and wiping the
locale would delete rows the user chose not to recompose; skipping is the safer of the two
available scopings, and a later full run still prunes everything. *Own pattern, not an empty
directory:* `screenshots/{locale}/` is a committed folder in a user's repo that may hold
something a human put there, and a tool that deletes files it did not create is one bad
assumption away from destroying work. *Logged, not silent:* deletion inside a git repo that
nobody is told about is its own failure mode. Same shape as DD-60 — the enforcement is in the
tool, the signal is for the human.

### DD-47 — Device names resolve within a pinned runtime; ambiguity is a hard stop
**Decision.** `.leanwheel/sim.json` gained an optional `runtime` key. `resolve_device` matches
a device name *within* that runtime when it is set; when it is not set and the name matches on
more than one installed runtime, `sim.sh` **dies** naming the runtimes rather than picking one.
Unpinned and unambiguous is unchanged, so no existing project needs a config edit. The pin
applies to `devices` and `store_devices` alike.

**Why.** Device names are not unique across runtimes — a machine doing Xcode-N compatibility
work carries the same `iPhone 17` on two — and the old resolution was "grep the name, `head -1`".
That is a DD-41 silent failure in its purest form: every screenshot, dump, and flow runs against
a different OS than intended, nothing reports it, and the output looks completely normal. A
runtime reshuffle or a new install flips it with no diff anywhere.

**Why refusing beats guessing.** A pin alone would have fixed the reference project, which set
one by hand. But an unpinned project is the default state, and quietly picking the first match is
the exact behaviour that caused the bug. Converting the silent wrong-OS run into a loud stop is
the fix; the pin is how you answer it. The error names the runtimes and shows the literal line to
paste, so the stop costs one edit, once.

**Implementation note worth keeping.** Split the device name off at the **UUID**, never at the
first `(` — real names contain parentheses (`iPad Pro 11-inch (M5)`, `iPad Pro 13-inch (M5)`),
and a first-paren split silently matches nothing for exactly the two store classes
`shots --store` depends on. This was caught by testing a paren-named device, not by reading the
code; the first version of the change looked correct and was not.

### DD-66 — Field knowledge is tracked separately from research knowledge, and is protected from refresh passes

`docs/setup/swift/` (and its `web` sibling) carries two kinds of claim with opposite ageing
behaviour, and until now nothing distinguished them.

**Research knowledge** comes from Apple docs, WWDC, release notes, and curated authors. It goes
stale on the OS/Xcode cadence, and a newer primary source supersedes it outright. Refreshing it
is exactly what `/refresh-swift` and `/refresh-web` exist to do.

**Field knowledge** comes from trial and error on a real shipping project — a mechanism observed,
a symptom paid for, a fix verified by running. It is typically *absent* from any primary source,
which is precisely what makes it valuable, and it does **not** go stale on a version bump. It
retires only when a source shows the underlying **mechanism** changed.

Left undistinguished, a research pass eventually flattens the second kind: it finds current
guidance on the same topic, rewrites the section, and the rule that cost three sessions to
discover disappears with no diff anyone reads as a loss. The failure is quiet and one-directional.

**The convention.** A field-earned rule carries `<!-- FIELD: … -->` immediately after its
heading (once under the H1 for a file that is field-derived end to end). Invisible when rendered,
greppable when not. `docs/setup/swift/PROVENANCE.md` is the canonical statement, is copied into
every scaffolded project, and is named in `/refresh-swift` Step 3.

**The rule for automated passes.** A `<!-- FIELD -->` block may be appended to with a dated
verification note, version-scoped against a citation, or retired into a `## Retired` section with
the citation that shows the mechanism is gone. It may never be silently rewritten or deleted
because newer general guidance covers the same topic. The bar is the mechanism, not the topic:
"Apple now recommends X" does not retire a rule about what happens when X is used near a
translucent bar. When a finding conflicts with a field rule and cannot meet that bar, the refresh
**reports the conflict and changes nothing** — the person who paid for the rule decides.

Same shape as DD-60: the enforcement is a cheap mechanical marker plus one rule about it, rather
than added prose asking the model to be careful.

### DD-67 — The CLAUDE.md guardrails block is a managed pointer, versioned so it can be re-synced

The Swift and Web guardrail sections of a generated `CLAUDE.md` used to be a plain append: the
stub's contents were copied in at scaffold time and then diverged forever. Two costs. First,
whatever was inlined drifts from the reference file it was copied from, and the copy in
`CLAUDE.md` is the one loaded on **every turn** — so the stale version is the one that wins.
Second, `/upgrade-project` could only ever detect the heading's *presence*, so a project scaffolded
a year ago never received a single guardrail update.

The block is now delimited by `<!-- leanwheel:guardrails {surface} vN -->` … `<!-- /… -->` and is
declared managed: it holds a **pointer** to `docs/setup/{swift,web}/` plus the tripwires that must
be known *before* a plan is formed (violating them corrupts data or ships a liability), and
nothing else. Project-specific rules live in `## Critical Rules`, outside it.

`/upgrade-project` reads the version: matching `vN` is a no-op, an older `vN` is a REFRESH that
rewrites the block in place, and a block with **no** marker is a CONFLICT — a pre-managed project
whose block may carry hand-added rules, so it is diffed and offered, never overwritten.
`/refresh-swift` must bump `vN` whenever the block changes; leaving it unchanged means no existing
project ever receives the update, which is the failure the marker exists to prevent.

### DD-68 — Optional per-project styling defaults to the *old code path*, not to a re-derivation of it

`compose.swift` is shared by every project via symlink, so a project that wants its brand in its
App Store screenshots cannot get there by editing it — one project's green would leak into every
other project's renders. Styling therefore lives in an **optional** `docs/store/template.json`,
merged over the built-in plain style per key.

The hard part is not the styling, it is the *absence* of styling. Every project that already
composes screenshots must be unaffected, and "unaffected" has to mean byte-identical output, not
"looks the same" — a silent few-pixel shift in a committed, tracked PNG surfaces to nobody. Two
rules make that hold:

**Defaults are the original expressions, not equivalent-looking ones.** Where a default could be
written either as the old literal or as a value in the new vocabulary, it is written as the old
literal. The auto-shrink multiplier is stored as `0.94`, not derived as `1 - 0.06`, because those
are different doubles and would walk a different shrink sequence on any caption long enough to
shrink. Tracking is omitted from the attributed string entirely when it is zero rather than set to
zero, because an attribute that is present at all can perturb line breaking.

**Where no number can express the old behaviour, the default is `nil`, not a number.** Absent
`captionLeading` means "line height from font metrics × 1.12"; absent `deviceTop`/`deviceWidth`
means "fit the device into the space left below the caption" — a behaviour with no fractional
expression. Setting them opts into the new behaviour (explicit leading, a pinned device that may
bleed off the canvas edge). This is what lets a project override `colors.light.background` alone
and change *only* that.

The corollary is that a rendering change must never be gated on "a template exists". A first
attempt clipped the capture to the bezel silhouette whenever a template was present; that made
mere presence a rendering switch, so a colours-only template silently altered unrelated pixels in
the dark appearance. It became an explicit key (`device.clipCaptureToBezel`) defaulting to whether
a panel is drawn — the condition that actually makes the difference visible.

**A malformed template is a hard, named error that writes nothing**, including an unknown key,
which is how a typo (`backgronud`) fails loudly instead of silently keeping a default. Falling
back to the plain style on a bad template would be the worst outcome available: a wrong-looking
set that reports success. Validation is shallow-checked cheaply by `asc-lint.sh` (hex, fractions,
icon paths) and owned fully by `compose.swift`, which has a real JSON parser.

### DD-69 — Project status is a status line and a GitHub view, not a VS Code extension

The recurring suggestion is an IDE panel showing epic/story progress, in the shape of the
several community dashboards built around the upstream method. The pain behind it is real and
well stated by one of those authors: *"Every morning I was spending 5 minutes of tokens just
asking my AI agent 'where did I leave off?'"* That is a **token and latency** cost, not a
visualization gap — and the two have very different cheapest fixes.

**Why not an extension.** Three things argue against it, in increasing order of weight.

*The category does not retain.* Upstream has 43K stars and at least six independent,
non-converging dashboards — two marketplace extensions, a third viewer extension, a terminal
tracker, a hosted web UI, and the official one. Community response to their announcement threads
was 1 reaction / 0 comments and 5 reactions / 0 comments; the official extension repo sits at 25
stars. Six people each built their own rather than adopt an existing one, which is the signature
of a scratch-your-own-itch category rather than a demand curve. Marketplace-wide, the median
extension has ~500 installs against a ~55K mean.

*The industry moved the other way.* CodeStream — the best-funded attempt at pulling project and
observability context into the editor — reaches end of life in November 2026, and its vendor's
stated replacement is not another panel but an MCP server feeding the same data to the coding
agent. Meanwhile the core loop is leaving the IDE for terminal-native agents. A panel optimizes
for a glance away from the terminal, in a workflow trending toward the terminal being the whole
surface.

*The pain is already solved here, twice.* The upstream dashboards exist because that method's
state lives in local markdown with no viewer at all; building one is the only way to see it.
Leanwheel's state lives in **GitHub milestones and issues**, which have several viewers already,
and in `/status`, which renders the same data plus the next command. The genuinely novel thing an
extension would add over `/status` is *"visible without spending a turn"* — and a status line
does that for a few hours of work instead of a permanent TypeScript codebase, second language,
marketplace listing, and VS Code API churn attached to a repo whose thesis is cutting ceremony.
It would also reintroduce the build → package → install → restart cycle the symlink-consumption
setup exists to avoid.

**What ships instead.** In order of value: (1) a status line rendering
`Epic 3 ▸ 5/8 ▸ 3.6 in-progress` from cached `gh` output — zero tokens, always visible, works in
a bare terminal and in the IDE's integrated terminal alike; (2) the data-gathering half of
`/status` promoted into `scripts/status.sh`, the same split DD-62 and `gh-track.sh` already make,
so a human can run it with no agent turn at all; (3) an on-demand HTML render of
`docs/metrics/flywheel-ledger.jsonl` at epic boundaries, if the charts are ever actually wanted.

**For the IDE glance specifically, configure the extension that already exists.** Microsoft's
GitHub Pull Requests and Issues extension has an Issues view whose `githubIssues.queries` setting
takes GitHub search syntax plus a `groupBy` array accepting `milestone` and `repository` — its
shipped default already groups by milestone. Epics-as-milestones and stories-as-issues therefore
render correctly with no code written, and the leanwheel status labels filter cleanly:

```jsonc
"githubIssues.queries": [
  { "label": "Epics & stories", "query": "is:open repo:${owner}/${repository}",
    "groupBy": ["milestone"] },
  { "label": "Ready for dev",   "query": "is:open label:ready-for-dev repo:${owner}/${repository}",
    "groupBy": ["milestone"] },
  { "label": "In progress",     "query": "is:open label:in-progress repo:${owner}/${repository}" },
  { "label": "In review",       "query": "is:open label:review repo:${owner}/${repository}" }
]
```

Its "Start working on issue" action also creates a branch from the issue and (via
`githubIssues.assignWhenWorking`) self-assigns — the manual half of the story kickoff that
`/dev-story` otherwise narrates.

**What would reverse this.** Measurable adoption of an existing dashboard extension in this
category; enough leanwheel users filing "how do I see status without burning a turn" that the
status line demonstrably doesn't answer it; or a shift to several concurrent agents/epics at once,
where the need becomes a cross-session fleet view — a different product from an epic/story panel,
and the one worth reconsidering from scratch.

### DD-70 — The App Review 2.1 answer is a pre-submission artifact, and its claims are device-verified

A first submission of a SwiftUI + CloudKit + StoreKit app was rejected under Guideline 2.1,
*Information Needed — New App Submission*. That is the normal first response to a new app, and
it asks for eight things that are all known before submission. Answering it afterwards cost about
two weeks. `/appstore-preflight` previously covered this with a single checklist line.

**What ships.** Preflight Step 7b drafts `review_information/notes.txt` numbered against the eight
items, with explicit "not applicable" lines. `review-packet.md`, beside the skill, holds the
mechanics: the 4,000-character cap, one reply attachment, no `.mov`. It also holds the recording
rules and the TestFlight purchase caveats. The file is marked `<!-- FIELD -->` (DD-66), because
none of it comes from a primary source.

**The claims are the risk, not the prose.** Four claims drafted from source read correctly there
and were false in the running app. An out-of-process picker needs no permission. A prompt was
gated behind an overdue-item guard. A sheet rendered a different field. A unit was hardcoded.
They surfaced only when the owner recorded the video. This is *verify reachability, not presence*
applied to copy sent to Apple. Following the verifiable-artifact pattern, the rule is a ledger
plus a zero-token gate rather than more prose: `docs/store/review-claims.md` has one row per
navigable claim, every row starts `UNVERIFIED`, only a human flips it, and `asc-lint.sh` WARNs per
unverified row and ERRORs on an oversized `notes.txt`. Permission rows name the tap that reaches
the `request*Authorization` call site, not the screen where the permission conceptually belongs.

**Also recorded from the same session** (in `review-packet.md` and the git stub):
- iOS hides the location alert from screen capture.
- Turning a permission off in Settings sets it to *denied*, not undetermined.
- Alert-suppressing UI-test launch arguments hide exactly the prompts Apple wants to see.
- A TestFlight purchase uses the Settings → App Store Apple ID, not the Sandbox Account, so
  Clear Purchase History can't reset it and the trial is used up once per group per account.
- On squash-merge repos, a branch that outlives its first merge conflicts on every later PR.
- zsh's non-splitting of unquoted variables silently turned a multi-file `git diff` into a false
  "identical".

The squash and shell rules live in `setup/stubs/commit-workflow.md`. That stub is now a
managed, versioned block (`<!-- leanwheel:git-workflow v2 -->`, the DD-67 pattern), so
`/upgrade-project` re-syncs it into existing projects. An unmarked block that matches the original
v1 text is replaced; anything else is a CONFLICT for the user to resolve.

**Fixed in passing.** `asc-lint.sh` treated the documented `metadata/review_information/`
directory as a locale and raised six false ERRORs on any project that followed the tree.

### DD-71 — Evals RUN is a script, and the script is the CI seam
**Context.** `docs/evals/` was described as costing "zero tokens", and its *execution* did.
Collection did not: a model had to read every case block in `docs/evals/*.md` to gather the
cases and group them by identical `run:` command. That read grows with every story, so the
one gate designed to get cheaper as the project matured was quietly getting more expensive —
the same accretion `epic-archive` exists to stop, in a different file.

Separately, the regression net was reachable only from inside a Claude session. As an add-in,
leanwheel cannot ship a pipeline config: the project's CI could be GitHub Actions, Jenkins,
GitLab, or a pre-push hook, and guessing wrong is worse than not guessing.

**Decision.** `scripts/evals.sh` owns collection, batching, assertion and reporting. RUN is one
shell call whose cost does not scale with the case count, and skills **never** read
`docs/evals/*.md` to run the set. The script exits 0 green / 1 on regressions / 2 on usage, and
its last line *is* the RUN report other skills quote. Whatever the project uses for CI calls it;
leanwheel ships the contract, not the pipeline.

**Consequence.** The eval-case format now has a real parser, so it is a schema rather than a
convention — the script owns batching by identical `run:`, empty-output failure, README
exclusion, and the rule that a malformed case (`enabled: true` with no `run:`, an unparseable
`expect:`) is a **failure** and never a silent skip. Changing the case format means changing the
script. The Simulator-batching rule moved from prose the model had to honor into behavior it
cannot bypass. `scripts/test/evals-runner.sh` pins all of it against committed fixtures,
asserting *which* cases fail and *why* — not merely the exit code, since an exit 1 would
still be satisfied if only one of six failure modes worked. Each check was shown to fail
against a deliberately broken runner before it was trusted.

### DD-72 — The per-file budget is measured in bytes, not lines
**Context.** SKILL.md files carried a 300-line ceiling. Measuring the repo showed line count and
token cost are close to uncorrelated across it: `epic-flywheel` sat at 263 lines and ~6,450
tokens — the most expensive file in the repo, and formally compliant — while `swift-audit` at
355 lines and ~3,816 tokens was carried as debt. A step-list skill wraps at 60 characters; a
table-and-prose skill runs to 200. Ranking by lines put the cheapest file in the penalty box
and cleared the most expensive one.

**Decision.** Budget in bytes: **20 KB** per `SKILL.md`, **4 KB** per `agents/*.md`, enforced
as a **ratchet** by `scripts/test/budget.sh`. Six files were already over; they are
grandfathered in `budget-baseline.txt` and may shrink but never grow. Their ceilings were
recorded at pre-change sizes, so the commit that introduced the budget had to trim back its
own growth before it could pass — the rule's first catch. A hard ceiling with six violations
on day one would have been ignored within a week; a ratchet is enforceable from the start.

**Consequence.** The debt list changed membership, not just order — `dev-story` and both
`appstore-*` skills entered it, `swift-audit` and `setup` left. Two fixes apply and are not
interchangeable: branch-conditional bulk routes out to sibling reference files (nothing lost),
while conduct prose gets cut (Claude 5 guidance says carried-over verification instructions
cause over-verification, so some of it is not merely costly but counterproductive).

### DD-73 — Effort is pinned per subagent, never inherited
**Context.** Model routing had a cost ceiling — Opus, never Fable — but effort was left to
inherit the session default, on the reasoning that changing it busts the prompt cache. That
reasoning holds *within* a conversation and not across spawns: a subagent starts its own
conversation, so pinning its effort costs the orchestrator no cache at all. Meanwhile
inheritance was a hole straight through the ceiling — a `max`-effort session leaked `max` into
every phase, which is precisely what pinning the model was meant to prevent. On 5-series models
effort is the primary cost control and governs *all* output tokens, thinking and tool calls
alike.

**Decision.** Every phase-runner pins `effort:` in its agent def: creator `medium`, developer and
reviewer `high`, `lw-docs-sync` `low`. The developer is never stepped down to buy budget — lower
effort also means *fewer tool calls*, which is wrong for a phase whose job is to run gates; use
the model axis for cost, which is what it is for. (`effort` is inert on Haiku, which does not
support it; the pin is kept against a future re-tier.)

**Consequence.** Cost is now expressed on two independent axes with one ceiling each. The levels
are a starting point, not a result: Anthropic's guidance is to sweep effort against your own
evals rather than carry levels over, and `evals/` is where that sweep belongs.

### DD-74 — The App Store skills load per op and per branch, not all at once
**Context.** Both skills were over the byte budget (DD-72) and had just grown. Their shapes
differ. `appstore-connect` has three ops — ASSETS, METADATA, PRODUCTS — that never run
together, so every run loaded all three: 22.7 KB for a METADATA run that needed 2 KB of op
instructions. `appstore-preflight` is a linear audit whose steps all run, so most of its content
is genuinely needed every time. Anthropic's skill-authoring guidance covers both cases:
organise by domain so a task loads only its own reference file, move conditional detail behind a
link, keep references one level deep, and prefer scripts for deterministic operations.

**Decision.**
- `appstore-connect` keeps only what every op shares (inventory, the `docs/store/` tree,
  hand-offs) and routes to `op-assets.md` / `op-metadata.md` / `op-products.md`. The `op-`
  prefix exists because a bare `products.md` would share a name with the `docs/store/products.md`
  artifact it writes. Preflight's IAP step reads `op-products.md` alone.
- `appstore-preflight` moves only what is conditional or mechanical: the CloudKit and StoreKit
  checks into `checks-*.md`, read when Step 1 finds them, and the submission checklist into
  `submission-checklist.template.md`, which `render-checklist.sh` renders. The audit steps stay.

**Consequence.** Per-run loads for `appstore-connect` fall to ~8 KB (status) through ~17 KB
(ASSETS). For preflight the saving is smaller and mostly *output*: the model still reads the
rendered checklist to fill its judgment placeholders, but it edits a few lines instead of writing
~5 KB out, and projects without CloudKit or StoreKit skip those branches. The rendering is pinned
by `scripts/test/checklist-render.sh`, which caught a real defect while it was being written — a
`{date}` inside a judgment placeholder being overwritten with the render date — and the script
refuses to write a checklist containing a marker it doesn't recognise, so template drift fails
loudly instead of leaking `{omit if …}` to a user. Three eval cases (`evals/appstore-*`) assert the
disclosure itself: which op and branch files a run reads, and which it must not.

### DD-75 — The author never reviews its own diff
**Context.** `dev-story` ended by reviewing its own changes inline: the same context that wrote
the diff, with its reasoning, its Debug Log narrative, and its assumptions all still loaded. An
independent `lw-story-reviewer` ran only when a blast-radius trigger fired or the inline pass
reported problems — so the stories most likely to hide a quiet mistake, the ones the author judged
clean, were exactly the ones never read by anyone else. Anthropic's AI-native SDLC playbook states
the principle directly: the agent that wrote the code has no way to approve it. The original
reason for inlining was token cost, and that saving was measured on skill *loads*; it never counted
that every inline review turn re-sent the whole implementation history.

The consolidation also surfaced three latent defects in the inline copy: it called a `RESOLVE`
operation the `deferred` skill does not have; its pass letters disagreed with `code-review`'s (so the
reviewer agent named Pass B "Edge Cases" while the skill it ran called Pass B "Security"); and the
reviewer's rubric omitted the `simplicity` dimension `code-review` scores.

**Decision.** Review is always a separate context.
- `dev-story` records a base ref at activation and ends at `status: review` with a `REVIEW HANDOFF`
  report field: `STORY`, `BASE`, `LOG` — **pointers only**. A summary of what was done, or hints
  about what to check, would save the reviewer tokens and quietly re-merge author and reviewer.
- The flywheels spawn `lw-story-reviewer` on **every** story with that block verbatim; the
  blast-radius gating is gone. Standalone, `dev-story` spawns the reviewer itself; with no
  subagents it tells the user to `/clear` and run `/code-review` rather than review in place.
- `code-review` is the single home of the review passes. Its Independence rule: read the story only
  up to `## Dev Agent Record` before the passes (`sed '/^## Dev Agent Record/q'`), and read the
  author's own record afterwards, to check its claims, never to scope the review. The diff is
  `git diff {BASE}` **plus untracked files** — under story-flywheel nothing is committed between
  phases, and `git diff` alone would hide every file the developer created. The two pieces only the
  inline copy had — the conditional deep security pass and UNVERIFIED invariants as findings — moved
  into Passes B and D.
- A flywheel's no-subagent fallback still reviews inline, but says so: `review=inline-fallback` in
  the roll-up and no `--standalone` on the ledger line.

**Consequence.** `dev-story` dropped under the byte budget (23.5 → 20.1 KB) and both flywheels
shrank. Each story now pays a fresh reviewer's reads — roughly 10–24K input tokens in a disposable
window — against the removed review instructions and the review turns that no longer carry the
implementation history; the net is unmeasured, and `code-review` ledger lines tagged `standalone`
are where a real project settles it. On Swift projects the review moves from Opus to Sonnet, so it
costs less per token. `dev-single-goal` keeps its condensed inline review: it is the doc-free lane,
with no story file to hand off.

Checked with a fresh Sonnet reviewer given only a handoff, on a repo where the story's Debug Log
claimed `count >= 5` and cited a sabotage-verified test, while an *untracked* new file held
`count > 5` and no test existed. It listed untracked files, found and fixed the off-by-one, read
the Dev Agent Record only after its passes, and caught both false claims — but recorded them as a
note and still scored the gate PASS. The Independence rule now makes a claim the diff contradicts
a `patch` finding against the verification record, never a note.

### DD-76 — No mandatory plan-mode pass before dev-story
**Context.** Anthropic's AI-native SDLC playbook makes plan mode the default start of the Build
stage: before any code, the implementer reads the codebase read-only and commits a `plan.md` —
files that change, order of work, risks, proof — which an engineer approves. Leanwheel's story file
is already a committed, approval-shaped artifact, but `create-story` writes it from the documents
(PRD, architecture, the epic context cache), and nobody checks it against the *code* before
`dev-story` starts. When the two disagree — a brownfield codebase, earlier stories that drifted
from the architecture, a helper that already exists — the developer finds out mid-implementation
and improvises.

**Decision.** Don't add one. Most of what the pass would catch already has a home:
- `create-story`'s Dev Notes (`Files to Touch`, `Key Implementation Details`) name the surface;
- the epic context cache's `## Prior Story Learnings` carries drift between stories;
- `docs/ux/components-built.md` stops components being rebuilt, and code-review Pass F flags
  `native:` / `delete:` duplication;
- the Clarification Gate stops ambiguity before any code;
- `docs-sync` PROMOTE keeps `architecture.md` honest at each epic boundary;
- the Build & Test Gate fails a wrong approach quickly, and cheaply.

The costs are concrete. A read-only exploration pass adds roughly 3–8K tokens per story. A human
approval per story contradicts the flywheels' deliberate limit of three human touch points, and an
orchestrator approving the plan instead spends the tokens without the judgment the playbook wants.
Claude 5-generation models also plan without being told, and mandated steps of that kind are what
Anthropic's current context-engineering guidance removes, for the same reason as carried-over
verification instructions.

**What would reverse this.** Evidence, not preference — most of it already recorded:
- the ledger's `bt_iterations` for `dev-story` regularly at 3 or more (`/retrospective` reports it
  per model);
- recurring review findings that say "this duplicates X" or "the platform already does this";
- `/correct-course` invoked mid-epic because stories did not match the code;
- projects onboarded by `/discover`, where the docs were reverse-engineered from the code.

If those appear, the first step is a **conditional** pass, not a universal one: only for
`**Shape:** migration` stories and `/discover`-based projects, where the gap between documents and
code is structurally widest.


---

### DD-77 — A gate that cannot fail is a regression, even when it is green

**Context.** A project running its 192-case eval set on a Swift codebase reported 97 regressions
while every test was green, and separately carried four eval targets that had never been able to
fail. Both were failures of the *matcher*, not of the code under test, and both were invisible
from `--list`.

Two distinct defects, one class:

1. `output-contains:` stripped the needle's outer quotes but left inner `\"` escaped, so
   `grep -F` could never match. Swift Testing prints `✔ Suite "Name" passed after N seconds.`,
   so **every** expectation pinning a suite result must embed a quote — this is the common case
   on Apple projects, not an edge case. A green suite was reported as a regression, at exit 0.
2. An `xcodebuild -only-testing:` target that matches nothing runs 0 tests and exits 0 while
   producing plenty of build output, so neither the exit-code check nor the existing
   `empty output — gate cannot discriminate` guard caught it. Easy to hit with Swift Testing,
   where `@Suite("Display Name")` and the type name differ and `-only-testing:` needs the type.

**Decision.** `scripts/evals.sh` unescapes `\"` in an `output-contains:` needle, and fails any
case whose `run:` contains `-only-testing:` and whose output reports 0 tests executed —
`0 tests executed — gate cannot discriminate` — regardless of the declared `expect:`. The second
rule overrides the expectation deliberately: a gate that cannot discriminate is worse than a red
one, because it is silent.

**Why the guard lives in the script, not in skill prose.** Same reasoning as DD-71. Five skills
consume the RUN report; a prose instruction to "pin the type name, not the display name" is a
rule a human or a model must remember every time, which has the failure mode it is meant to
prevent. `scripts/test/evals-runner.sh` pins all of it — positive, negative, and unchanged
plain-needle cases — so a future edit to the matcher cannot re-weaken it.

**Corollary for `/upgrade-project`.** Both `sim.sh` defects fixed alongside this were found by
*hand-merging* a locally-modified script rather than overwriting it, and the project's copy was
already **ahead** of upstream on one of them. The capability-skew report now says so: a CONFLICT
copy can be ahead, not only behind, and a flag matched by the vocabulary grep may be present in
the usage string while missing its `case` branch in the subcommand that needs it.


---

### DD-78 — Two more rejection classes become preflight checks, and the App Store skills are field-protected

**Context.** The same first submission that produced DD-70 was rejected twice more, under two
different guidelines, after the 2.1 answer was in. Both were mechanical, both were on screens the
audit never inspected, and both were invisible to every automated check the harness runs.

- **3.1.2(c) — billed amount must dominate.** A paywall plan card rendered the *calculated*
  per-month equivalent at `.title`/bold and the amount actually charged at `.caption`/secondary.
  Preflight audited keys, entitlements, manifests and purpose strings. It never looked at the one
  screen where layout is a guideline matter rather than a design preference.
- **5.1.1(iv) — permission pre-prompts.** One sheet carried three faults: persuasive button copy
  ("Enable …"), a "Not Now" that dismissed without reaching the system alert, and an
  auto-presentation from a lifecycle hook. Apple cited the first two; the third was found
  afterwards and, once the exit was removed, would have been a modal trap.

**Decision.**
- `appstore-preflight/checks-storekit.md` gains the 3.1.2(c) check (locate `displayPrice` and any
  derived price, compare font role and position) and the doctrine that a per-month equivalent and a
  savings badge are *allowed but subordinate* — projects must demote them, not strip them.
- New `appstore-preflight/checks-permissions.md`, read only when Step 5 item 11 finds a
  `request*Authorization` call site: neutral button copy, every control reaches the system alert,
  user-action trigger. Same branch-file pattern as DD-74; `SKILL.md` carries one item and a pointer.
- Dev-time copies in the Swift stubs (`anti-patterns.md` #18/#19, a `testability.md` section, one
  guardrails tripwire, block `v2` → `v3`), because a rule that only fires at preflight is found
  after the screen is built.
- `review-packet.md` and the checklist gain the §9 mechanics: build number on every extension,
  a rejected version keeps its marketing version, superseded recording beats, simulator-OK
  product screenshots vs device-only recordings, review metadata locking in review.

**The conflict this resolves.** The harness suppresses permission modals on automated runs so
alerts don't dim captures. That is correct, and it makes the pre-prompt *unreachable* by any flow,
`design-verify` pass or eval. The answer is both halves: an opt-in launch flag/route that overrides
the suppression for that one screen, **and** a manual pass on the submitted build, recorded as a
checklist item. An unreachable pre-prompt is *unverified*, not compliant.

**Why the protection is the point.** `/refresh-swift` Step 4 edits `appstore-preflight/` and
`appstore-connect/`, but its `<!-- FIELD -->` grep covered only `docs/setup/swift/` and the Swift
stubs — so the one place rejection-earned rules had been written was the one place a refresh pass
was not told to protect. Each new block is `<!-- FIELD: DD-78 … -->`-marked, Step 3's grep now
covers both skill directories, Step 4 states that facts (dates, limits, ITMS codes) refresh while
rejection-earned rules do not, and a guideline-text change that touches one is reported as a
conflict. Same shape as DD-66: a cheap mechanical marker plus one rule about it.

**Not carried over as skill content.** The §5 squash-merge and §6 shell pitfalls were already
shipped with DD-70 (`commit-workflow.md`, managed block `v2`); the TestFlight/Sandbox-Account
and recording items already live in `review-packet.md`; Issue Navigator caching is in
`xcode-footguns.md`.

---

### DD-79 — Preflight's deterministic steps are a script, and its facts are data

**Context.** `appstore-preflight/SKILL.md` sat at 20,350 of its 20,480-byte budget (DD-72) after
DD-78, and most of it was not judgment. Steps 1–4 were a dozen `grep`/`find` blocks plus four fact
tables the model had to run, read, cross-reference (purpose key vs API vs both plist locations;
required-reason category vs manifest; build number across targets) and then re-type as findings.
Every run paid for the tables, and two runs over the same tree could disagree — the same
in-context-parse problem DD-71 removed from evals. The cross-reference that DD-78 added (build
number identical on the app and every extension, test targets excluded) is exactly the kind a
model gets wrong by reading one `sort -u` line.

**Decision.**
- `appstore-preflight/preflight-scan.sh` runs Steps 1–4: inventory, purpose strings, privacy
  manifest (3a–3d), and every greppable configuration, asset, signing and banned-code row — both
  Info.plist files and `INFOPLIST_KEY_*` settings, pbxproj targets resolved through their
  configuration lists with project-level inheritance, test targets / `Pods/` / `.build/` /
  `#if DEBUG` code excluded, icons through `plutil` + `sips`. Executed, never read; bash 3.2. Its
  output is the contract, canonical in SKILL.md Step 1: `INVENTORY` / `FINDING` (severity, scope,
  rule id, location, message) / `JUDGE` / `VERIFY-BY-HAND` / one `FLAGS` line / a `SCAN:` summary.
  Exit 0 scanned, 1 facts drift (nothing scanned), 2 usage or no project.
- Where a rule needs judgment the scan emits a `JUDGE` line, not a finding — purpose-string quality
  beyond the < 20-char heuristic, listed-SDK versions with no local copy, beta/demo naming,
  placeholder copy, private-API and debug-gate hits, PII logging, CI Xcode pins. Each topic opens
  with one question line whose text, severity and guideline come from the facts file, so the model
  sees guidance only for topics that occurred and SKILL.md carries none of it.
- `FLAGS` routes progressive disclosure: Step 5's behaviour items moved verbatim into
  `checks-accounts.md` (5.1.1(v), 4.8), `checks-data-sharing.md` (5.1.2, 5.1.2(i)) and
  `checks-content.md` (2.3.1, 4.2, 1.2), each read only when its flag is `yes`, beside the existing
  StoreKit, CloudKit and permissions branches. Step 7 feeds the same `FLAGS` into
  `render-checklist.sh`. Steps 6–8 and their output formats are unchanged.

**Why the facts are a TSV and not a block in the script.** `/refresh-swift` Step 4 edits these
facts every year; it should never be able to break the scanner while doing so. In a separate
data file a refresh touches rows, not bash — no quoting, no heredoc to unbalance — and the scan
validates every row before scanning (field count, so tabs-turned-spaces is named; known severity
and scope; rule ids exactly the set the script emits, in both directions; every pattern matches
its own **probe**, a sample line carried on the row as a per-row positive control). The FIELD
convention needed no new mechanism: a `# <!-- FIELD: … -->` comment protects the rows beneath it,
and the existing refresh grep over `appstore-preflight/` already finds it.

**Protection moved with the rules.** The CFBundleVersion row (protected by its `review-packet.md`
citation) became the `build-number-mismatch` / `build-number-shape` rules under an explicit FIELD
marker that also carries the original row text verbatim. Step 5 items 4 and 11, which cite FIELD
files, stay in SKILL.md word for word. The `permission-requests` flag pattern is pinned
byte-identical to the "Find them" grep in `checks-permissions.md` by the self-test, so the routing
cannot drift from the FIELD file it routes to.

**Gate integrity (DD-11, DD-77).** `scripts/test/preflight-scan.sh` runs three synthetic
fixtures — clean (every rule's negative state), faulty (every flag on, rules pinned to
file:line), sparse (no manifest, no icon, an unmanifested Pod, keys only in the file plist) — and
asserts every rule in the facts file fires on at least one fixture, every flag is seen both on and
off, and five kinds of facts drift exit 1. It was shown to fail against four deliberately broken
scanners: test-dir exclusion removed, test targets classified as extensions, `#if DEBUG` ignored,
alpha never checked.

**Consequence.** SKILL.md went from 20,350 to ~12,100 bytes, and the scan's findings are
reproducible across runs. Three patterns were sharpened in passing because a mechanical verdict
cannot rely on the model to discard noise: bare `CoreLocation` (an import for coordinates needs no
key) and output-only `AVAudioEngine` dropped from the purpose table, and the file-timestamp row
narrowed from bare `creationDate`/`modificationDate` (which matched every Core Data attribute of
that name) to the `FileAttributeKey` / `URLResourceKey` / `stat` family. The CloudKit
no-`initializeCloudKitSchema` check, previously prose in `checks-cloudkit.md`, is now a finding.

### DD-80 — Review patches get an independent reader; an environment fault is not a story failure

**Context.** An October 2026 pass over upstream (`guide/comparison.md` → *Upstream state as of
October 2026*) surfaced four review-loop ideas. Checked against the skills, two were real holes
and two were cheap hygiene; all four are stack-agnostic.

**Hole 1 — patch code had no reviewer.** `lw-story-reviewer` auto-patches findings, then only
the build re-runs. By DD-75's own argument, code verified by its author's reading alone is not
reviewed — and the reviewer is the author of its patches. Fix: `code-review` emits
`FOLLOW-UP REVIEW: yes|no` as **arithmetic** over the applied patches and fix-nows (any HIGH,
or `3 × MEDIUM + LOW ≥ 5`), records `PATCH BASE` (a `git write-tree` taken before the first
patch), and the flywheels spawn one more reviewer on `git diff {PATCH BASE}` only. One round;
the follow-up never scores a follow-up. A formula rather than a judgment so the extra spawn is
predictable and auditable from the report.

**Hole 2 — simulator-busy counted as a broken story.** The Build & Test Gate's three-red
escalation, `bt_iterations`, and the flywheel HALT all treated "device unavailable" the same as
a failing test, so an environment hiccup inflated the model-routing metric (DD-20) and burned a
human checkpoint. Fix: a run that names no compile error or test — or whose `## Probe` fails on
re-run — records `blocked` (a status `ledger.sh` already had), does not count toward the three,
and *pauses* rather than HALTs. The probe is a **project-declared command** in CLAUDE.md
(`## Probe`, beside `## Quiet commands`): Apple projects use `scripts/sim.sh doctor`, web and
other stacks declare their own, and an absent section means nothing probes. Environment
signatures are deliberately **not** hard-coded in the skills — the rule is behavioral, so it
holds for any toolchain.

**Hygiene.** `dismiss` findings used to be dropped from the report entirely — a silent drop a
reader could not audit; they are now one `[x] [Dismiss] {title} — {reason}` line, and only
findings with the same claim *and* action merge. Pass C gains an `untested:` finding for a
behavior change no test in the repo's own suite would catch (never for unreachable states,
defensive branches, or CI plumbing); the patch is the test, registered via evals → BUILD.

**Paid for in bytes.** All three over-budget skills shrank conduct prose to fit (DD-72);
`budget-baseline.txt` ratcheted down for two of them.

### DD-81 — The String Catalog follows the code only through an Xcode IDE build; the gate is a script that can say "could not run"

> **Superseded in part by DD-86:** the sync now runs from the command line (`xcstringstool sync`); Xcode via MCP is only the Info.plist fallback. The gate contract, CHECK/SYNC split and exit-2-is-blocked rule stand.

**Context.** On a SwiftUI project, `xcodebuild` extracts strings (`.stringsdata`) but never
merges them into the `.xcstrings` catalog — only a build inside the Xcode app does. Agents only
run `xcodebuild`, so a new key or an edited translator comment passed every gate and merged with
a stale catalog at least twice; the drift surfaced later as an unexplained catalog diff on
`main`, after a human opened the project in Xcode. Nothing in any build log says so: the catalog
is a build output whose writer was never run.

**Decision.** Ship the fix as a zero-token script plus a composable skill, not as prose:

- `scripts/xcode-catalog-sync.py` drives Xcode's own MCP server (`xcrun mcpbridge`, Xcode 26.3+)
  to open **this checkout's** project (a worktree, never `main`'s — that would rewrite `main`'s
  catalog), build, and diff every git-tracked catalog against HEAD as parsed JSON. Project and
  catalogs are discovered (`.leanwheel/sim.json` `container`, then filesystem; `git ls-files
  '*.xcstrings'`) or passed as flags — nothing project-specific is hard-coded. Exit contract:
  0 in sync · 1 drift under `--check` · 2 could not run. Last stdout line is the `CATALOG:` field.
- `sync-string-catalog` owns **CHECK** (the gate) and **SYNC** (agent reviews the key list and
  commits the catalog on the branch). The script never commits — the one step that needs
  judgment is whether every listed key is explained by the branch's diff.
- **Both** `/dev-story` (Build & Test Gate 1c) and `/code-review` (Verify green) run CHECK. Dev
  is where the catalog gets committed with the strings that changed it; review re-runs it
  independently because the author's run may have been `unavailable`, and a reviewer who skips
  it on trust re-creates the original hole.
- **Exit 2 is `blocked` (DD-80), never green.** A machine without Xcode or MCP reports
  `CATALOG: unavailable — {why}` in the dev/review report and pauses under a flywheel. A missing
  toolchain turning into a silent pass is exactly the failure mode this entry exists to close.

**Field knowledge baked into the script, measured on Xcode 27.0 (2026-10-30):** every tool but
`XcodeOpenWorkspace` fails as "not approved" until a project is opened (opening raises the
prompt; an unanswered prompt ends in a timeout, not a hang); `structuredContent` may be empty, so
`content[].text` is parsed too; one build is not always enough after a revert, so the script
builds until two consecutive builds leave every catalog byte-identical (capped at 4); Xcode
re-sorts hand-inserted keys, so the report separates key-order-only changes from real ones; Xcode
rewrites the catalog only when extracted strings differ, so "in sync" is a real answer. Recorded
as `<!-- FIELD -->` in `sync-string-catalog/reference.md`; the footgun lives in the
`xcode-footguns.md` and `localization.md` stubs and as a tripwire in the Swift guardrails block
(`v3` → `v4`).

**Rejected.** `xcrun xcstringstool sync` fed from DerivedData, with a `--check` in CI, as the
primary path: unverified here, and two writers for one file is itself a drift mechanism — any
difference from the IDE's output (key order included) reproduces the surprise diff on the next
machine. Documented as a fallback lead, not shipped; revisit only if an Xcode-less CI machine
must gate on the catalog, and prove byte-identity against an IDE build first.

**Upgrade path.** A project that hand-rolled the same driver before this shipped (hard-coded
`CATALOG =` / `PROJECT =` constants, a project-local `sync-string-catalog` skill, a Known
Footguns bullet) is reconciled by `/upgrade-project`: the ancestor script is REFRESH, the local
skill directory is a DUPLICATE offered for deletion on confirmation, and the project's own
footgun wording is left alone because the v4 tripwire now carries it.

**Proof.** On a real project with Xcode 27.0: clean tree → exit 0 `in-sync`; planted translator-
comment edit → exit 1 naming `~ '{key}'`; restored → exit 0; planted key rename → exit 1 naming
`+`/`-`; restored → exit 0. A gate seen only green is unverified (DD-11).

---

### DD-82 — Apple's App Review help is a primary source; it is appended beside field knowledge, never over it

**Context.** In late 2026 Apple published an App Review help site
(developer.apple.com/help/app-review/): seventeen articles covering what to put in the Notes
field, sandbox review of In-App Purchases, device compatibility, the review lifecycle (statuses,
reply vs resubmit, Bug Fix Submissions, expedite, appeal), removals, and per-guideline reference
pages for 2.3.3, 4.1, 5.1.1(ii) and 5.1.1(v). Until then most of this was only knowable by being
rejected, which is why the App Store skills carry it as `<!-- FIELD -->` knowledge (DD-70, DD-78).

**What the comparison found.** Nothing Apple published contradicts a field rule. The eight 2.1
items, the device recording, "reply rather than resubmit" and the sandbox purchase model are all
confirmed. Apple's pages are *silent* on the mechanics field knowledge exists for (the 4,000
character cap, single attachment, `.mov`, hidden location alert, TestFlight's Apple ID, extension
build numbers, pre-prompt faults, billed-amount hierarchy), so those stay exactly as written.

**Decision.**
- Gaps are filled where each fact is used: `checks-accounts.md` (guest accounts, no support
  detour, UGC, subscription billing notice), `checks-storekit.md` above its FIELD section
  (StoreKit-fetched prices, load-failure state, restriction disclosure), the purpose-string
  rule and `JUDGE` question in `preflight-facts.tsv` (sentence form, localization, SDK-linked
  APIs), Step 5 item 7 (Mac / Vision Pro availability, optional hardware), the checklist
  template, `op-assets.md` (2.3.3 majority-in-use rule) and `op-metadata.md` (4.1: no other
  app's name or mark in any field).
- `review-packet.md` is field-derived end to end, so Apple's additions go in one **appended,
  dated, explicitly non-FIELD section** (demo account per type, expired-subscription account,
  sign-in code in Notes, demonstration mode, hardware video, documentation by guideline, update
  notes). Nothing above it changed.
- New `review-lifecycle.md` holds the after-submission guidance. It is research knowledge, read
  only when a submission is in review, rejected or removed — the DD-74 branch-file pattern.
- Two lines were *refined*, not reversed: the demo-account checklist line still says no SMS/2FA
  and now adds Apple's fallback (a working code in Notes); Step 7b still skips the full packet
  on updates but always refreshes a "This update" paragraph, because Apple asks for it.
- `/refresh-swift` Step 4 lists the help site as a source, so the next pass re-reads it.

**Not done.** `meta currency` is not bumped: only the process guidance was re-read, not every
requirement fact. No new scan rule ids — every change is a message, a question, or a branch-file
line, so `preflight-scan.sh` is untouched. No lint for the 2.3.3 majority rule: whether a
screenshot "shows the app in use" is not decidable from a filename.

---

### DD-83 — Skills are held to Anthropic's authoring checklist: aliases don't advertise, descriptions say what and when, the four busiest skills load per branch

**Context.** A review of all 44 skills against Anthropic's skill best-practices page (fetched
live, Nov 2026). Every hard limit passed (names, description length, third person, under 500
lines). The misses were about discovery and loading, not correctness.

**Decision.**
- **Aliases stop competing.** `prd`, `architecture`, `ux`, `product-brief` and `forge-idea` only
  redirect, but their descriptions still claimed the whole job, with the same trigger words as
  `spec` and `ideate`. Each now reads "Alias for … kept so the slash command still works", with
  no trigger phrases.
- **Descriptions say what the skill produces and the situation it fits**, not only the phrase
  that invokes it: `dev-story`, `create-story`, `story-flywheel`, `retrospective`, `epics`,
  `status`, and situational triggers on the two audits. The quoted phrases stay.
- **`dev-story`, `code-review`, `story-flywheel` and `epic-flywheel` load per branch** (the DD-74
  pattern). Stack-, UI-, standalone-, fallback- and epic-boundary-only detail moved to sibling
  files, each linked directly from SKILL.md with its trigger and re-read at that trigger after a
  compaction. Every canonical contract, gate outcome and cited heading stayed in SKILL.md.
  Paragraph-lines of 600–970 characters became numbered steps. Sizes: 20.7 → 16.2 KB,
  19.7 → 16.3 KB, 21.4 → 18.8 KB, 25.5 → 15.7 KB. Both flywheels leave the DD-72 grandfather
  list; `agents/lw-story-developer.md` is the only file still over budget.
- **`quick-dev` verifies by running** (cites dev-story's Build & Test Gate rather than restating
  it); **`discover` names its templates and checks its own output** against the files it
  describes. `discover` is therefore no longer identical to upstream.
- The checklist template states current rules instead of past deadlines; reference files over
  100 lines carry a contents list.

**Not done.** No independent review for `quick-dev`: DD-75's mechanism is bound to a story file
and a REVIEW HANDOFF, and inventing a second contract was out of scope. Skill names stay mixed
(`create-story`, `epics`, `next`): renaming would break every cross-reference for little gain.
Eval coverage (6 cases over 5 skills) is unchanged and is the open item.

**Left as found, for a later pass.** story-flywheel Phase 4 "retry" re-runs code-review in the
same context, which sits awkwardly beside "always spawn the reviewer" (DD-75). epic-flywheel's
Exit Conditions mention an ALL EPICS COMPLETE message defined only in story-flywheel.

---

### DD-84 — On Swift projects the full verification cycle runs once per story, on the merged tree; every earlier phase runs in proportion and says what it relied on

> **Superseded in part by DD-89:** no full plan, device matrix or epic-wide evals per story any more; those run before a release. The merged-tree cycle, proving a log before relying on it, `RAN` / `RELIED ON`, and the pinned-counts rule stand.

**Context.** On an iOS app with a serial XCUITest plan (one epic, 17 stories), one whole
verification cycle took 60 to 70 minutes: a clean full test plan (15–20 min, almost all UI
tests), an iPad smoke matrix (20–30 min), the epic's evals (10–20 min), and a Release build with
a release guard (5 min). Each story ran that cycle four to six times — the developer (often
twice), the reviewer, the follow-up reviewer, and again after merging main. A story took three
to four hours, most of it re-proving code that had not changed since the last green run.

The skills caused it. dev-story's Build & Test Gate, code-review's Verify green, the DD-80
follow-up round and evals RUN each said "run everything", and none of them knew what the
previous phase had already proved. DD-10 ("verify by running") was being paid for at full price
in every phase, when what it requires is that *nothing is called green from reasoning* — not
that every phase runs the whole plan.

**Decision.** For Swift projects (the flywheels' existing `swift_project` detection):

1. **One authoritative full cycle per story**, run once, on the story's tree merged with the
   main branch, immediately before the PR / merge / close. Nothing merges without it. The
   flywheel orchestrator owns it, or delegates it as its own step
   (`story-flywheel/final-cycle.md`, canonical; story-flywheel Phase 3b, epic-flywheel Step 3b).
2. **Earlier phases run in proportion to what they changed.** The developer runs the suites and
   UI flows the story touches while iterating, and one full plan before handing off. The
   reviewer does not re-run a green log it can prove still applies — complete, unfiltered,
   green, and no source file changed since the tree it ran on (`LOG TREE`, a `git write-tree`
   sha in the REVIEW HANDOFF; modification times as the fallback) — and re-runs only the suites
   and flows its own patches touch. A follow-up review reads the patch diff and re-runs the
   affected suites only.
3. **Device and layout matrices run by need.** A story touching layout, navigation, or the root
   view runs the whole matrix in its final cycle; any other story runs one cell per width class.
   The whole matrix always runs at the epic boundary.
4. **The epic's evals RUN once per story**, in the final cycle; phases run only the cases they
   added or touched; the full cumulative set runs at the epic boundary.
5. **Pinned counts are never edited by hand.** A project with a reset script uses it; a project
   with pins and no script gets one proposed as a finding. Hand-edited pins caused nearly every
   merge conflict between stories and most of the rework after them.
6. **Parallel streams are two independent epics**, each a chain of stories, when the epics'
   dependency lines allow. Two stories of one epic in parallel made the second pay a
   merge-and-re-verify round every time.

**The mechanism (DD-01).** Proportional running only works if the next phase can tell proven
from assumed, so it is carried by report fields, not by trust: `RAN` (what this phase executed,
log path at tree sha), `RELIED ON` (a log it did not produce, and what that log proves), and on
Swift `FINAL CYCLE NEEDS: matrix=… · release-guard=…` — set by the developer, raised only by the
reviewer from its own reading of the diff, consumed by the orchestrator. A report missing `RAN`
or `RELIED ON` is a non-return. The final cycle reports a `FINAL CYCLE` block that gates the
checkpoint, auto-advance, and the issue close.

**What stays, and why.**
- *The independent review* (DD-75). It found a data-loss bug — a reset that could open the app
  on a half-deleted store — and a contrast check that never measured what it claimed. Reading is
  not what was expensive.
- *Watching every new gate fail once* (DD-11). One targeted run; it exposed three tests that
  could not fail.
- *The scored final cycle.* A flaw reached main once because one width was never run by any
  scored gate. The goal is to run the full cycle once, not zero times.
- *The release guard* whenever a story touches a launch argument or DEBUG-only code, and at
  every epic boundary.
- *Verify by running* (DD-10). A phase never reports green from reasoning alone. What changed is
  how much it runs, not whether; a log counts only when it is proven to apply and named in
  `RELIED ON`.

**Cost accepted, stated in the skills so nobody quietly restores the old behaviour.** A bug
surfaces later — at the end of the story or at the merge, not mid-review — and a red final
cycle takes longer to trace, because several phases' changes are in the tree. That is cheaper
than three to five redundant hours per story. The remedy for a class of bug that keeps arriving
in the final cycle is to widen the developer's targeted run for that kind of story, never to
put the full cycle back in every phase.

**Scope.** Swift only: the reviewer's log reuse, scoped evals, matrix sizing, release guard,
and the final cycle itself. On web and Python stacks the whole suite costs seconds, so their
phases still run everything each time — the redundancy is cheap and the earlier signal is worth
it. Generalised to every stack, because they are right regardless of suite cost: the `RAN` /
`RELIED ON` report fields, the pinned-counts rule, and "two epics, not two stories" for parallel
streams.

**Refinements to earlier entries.** DD-81 had both dev-story and code-review run the String
Catalog CHECK unconditionally; each CHECK is an Xcode IDE build. The reviewer now runs it only
when its own patches touch a string, when the author's result was `unavailable`, or when the
review is standalone — and the final cycle runs it always, on the merged tree, which is where
the catalog actually breaks. The hole DD-81 closed stays closed. DD-80's follow-up round keeps
its arithmetic trigger and one-round limit; only its verification is scoped. The `simulator.md`
stub's field bullet "full plan — once, at the epic boundary" is amended in place with a
citation to this entry.

**Not done.** `ledger.sh` has no final-cycle field: the story-flywheel roll-up's `--build-test`
now reports the final cycle's result on Swift. The Swift guardrails block stays `v4` — no new
tripwire; the rule lives in the skills and the amended stub. story-flywheel does not gain
auto-commit: when main has moved and the tree is uncommitted, the final cycle pauses for the
user to commit, because it cannot prove a tree that does not exist yet. "Two small adjacent
stories in one PR" was considered and not adopted; it needs a trial first. `quick-dev`,
`dev-single-goal`, `e2e-tests` and `design-verify` are untouched: each runs once, outside the
flywheel.

---

### DD-85 — Gate scripts must fail loudly: a filter that ran nothing, a wrong route, a shared simulator, a pipe that read a hit as a miss

**Context.** An iOS app ran two parallel story streams, each in its own worktree, on one
machine, with the repo's gate scripts. Five silent failures surfaced, each one a gate that
printed success while proving nothing:

1. A `-only-testing:` filter whose suite no longer existed printed no run line at all, and an
   eval whose command reduced the log to `TEST SUCCEEDED` passed.
2. The simulator was configurable only through the committed `sim.json`, so the second stream
   silently drove the first stream's device.
3. `sim.sh shots` and `dump` given a misspelled `--route` captured the app's root screen and
   exited 0 — the wrong screenshot, filed as the right one.
4. Every `flow` wrote the same `flow.log`, so a five-flow pass kept the last flow's log only.
5. `sabotage.sh` moved an untracked fix file aside but left the now-empty folder behind; an
   empty asset-style folder broke the build, so the RED run failed on a build error instead of
   the named test.

A sixth, in the project's release guard: `printf … | awk '… exit'` under `pipefail`. The reader
exits at its first hit, the writer dies of SIGPIPE on a large `strings` output, the pipeline
reports failure, and a real DEBUG-only string in the Release binary read as "not found" — the
guard printed OK on a real leak.

**Decision.**

1. `evals.sh`: a case whose command carries `-only-testing:` must show a run line with a
   non-zero count (Swift Testing or XCTest), in addition to the existing "0 tests" refusal.
2. `evals.sh` takes `--device <name>` (exported as `SIM_DEVICE_IPHONE`) and prints the device in
   use as its first line. `sim.sh` honours `SIM_DEVICE_IPHONE` / `SIM_DEVICE_IPAD` ahead of
   `sim.json`, and prints `sim: device: <name> (<udid>)` for every resolution.
3. `sim.sh launch`, `shots` and `dump` check `--route` against an optional `"routes"` list in
   `sim.json` before any device is touched, and fail naming the known routes. No list means the
   check cannot run: the run says so on stderr rather than passing quietly. (The project the
   lesson came from read the names from its documented route table; a shared script cannot know
   where a project keeps one, so the list lives in the file the script already owns.)
4. `sim.sh flow <Name>` writes `flow-<name>.log`; there is no shared `flow.log`.
5. `sabotage.sh` removes the folders its move-aside emptied (own parents only, deepest first,
   `rmdir` so a folder holding anything survives); restore recreates them.
6. Searches written as `printf … | grep -q` / `| awk '… exit'` under `pipefail` become
   here-strings. The shipped hooks had the same defect — `guard-secrets.sh` blocks on a hit, so
   a secret near the top of a large write passed — and are fixed, as is one dump-all search in
   `preflight-scan.sh`. The rule is stated once, in `stubs/swift/xcode-footguns.md`, where a
   project writing its own release guard reads it.

**Not done.** `commit-push.sh` was reported to fail in a story worktree with no upstream; here it
already pushes `origin <branch>` and has no pull step, so nothing changed (checked against a
`git worktree add --no-track` worktree). The release guard itself is project-declared and not
shipped, so only its rule and the shipped scripts could be fixed. Other `| head -1` uses
under `pipefail` read tiny outputs and were left. The hooks' `${var// }` emptiness test is
quadratic on large payloads with many spaces (a 300 KB spacey write took over 20 s in the blocking
`guard-secrets.sh`); fixed in all four hooks with `[[ $var =~ [^[:space:]] ]] || exit 0` (ms, bash
3.2-safe). It now also treats tab/newline-only text as empty, which has nothing to scan anyway.

**Tests.** `scripts/test/sim-fixes.sh` (PATH shims, no Simulator), `evals-runner.sh` (extended),
`sabotage-emptydir.sh`, `hook-pipefail.sh`; each fails against the previous scripts.

---

### DD-86 — The String Catalog sync runs from the command line; Xcode is the fallback for Info.plist strings only

**Context.** DD-81 drove Xcode through its MCP server (`xcrun mcpbridge`) because it held that
only an IDE build merges extracted strings into a catalog. In use on a SwiftUI project with a
String Catalog, that path stalled every unattended run: Xcode asks the operator to approve each
new MCP connection and offers no permanent allow, an agent may never answer the prompt, so the
gate ended at `CATALOG: unavailable` and merges waited on a human. DD-81 had rejected
`xcrun xcstringstool sync` as unverified and as a second writer that might disagree with the
IDE. Both objections were measurable, and were measured.

**Evidence (Xcode 27.2).**
- On a branch with 15 added keys, 1 removed and 1 comment change, a plain `xcodebuild build`
  followed by `xcstringstool sync Localizable.xcstrings --stringsdata <every .stringsdata of one
  architecture>` produced a file **byte-identical** to Xcode's own sync — key order included.
  The second-writer objection does not hold where it was tested.
- On a scratch copy of the same project: a clean tree is left byte-identical; a comment-only
  edit changes just that key's `comment`; a key removed from code with no translation is
  deleted; one with a translation is kept, its translation intact, and marked
  `extractionState: stale`; restoring the call site clears the mark; a `manual` key survives.
  Feeding both architectures, or dropping `GeneratedStringSymbols_*`, changed nothing.
- `xcstringstool sync` **deleted every key** of `InfoPlist.xcstrings`: no `.stringsdata` carries
  Info.plist strings. That catalog follows the built Info.plist and only the IDE updates it.
- Not observed: Xcode's own output for a removed key that has a translation (the project is
  English-only and Xcode's path needs the approval prompt). The stale marking above is the
  command-line behaviour; that the IDE does the same is what Apple describes (WWDC23,
  "Discover String Catalogs"), not a measurement here.

**Decision.**
- `scripts/xcode-catalog-sync.py` defaults to the command line: a clean `xcodebuild build`
  (generic simulator destination, so no booted device; a throwaway DerivedData, because a reused
  one keeps the `.stringsdata` of deleted sources alive), then `xcstringstool sync` over every
  catalog except `InfoPlist.xcstrings`, fed one copy of each `.stringsdata` (arm64 preferred).
- The Xcode MCP path is kept as the fallback, taken only when a built Info.plist string (a
  `*UsageDescription`, or a key the catalog already extracted) differs from
  `InfoPlist.xcstrings` — and the output says so before it runs. `--xcode` forces it.
- `--check` now never modifies the tree (the command-line path syncs copies; the Xcode path
  restores the original bytes). SYNC runs the script without `--check` to write the catalog.
  A gate that dirtied the tree was a side effect no caller relied on.
- `--skip-marking-strings-stale` is not used. With it, a removed untranslated key would stay
  where Xcode deletes it — the next IDE build would produce the surprise diff DD-81 exists to
  prevent — and a removed translated key would not be flagged, hiding the one signal SYNC is
  asked to review (`now stale`).
- Unchanged: the `CATALOG:` status line, exit 0/1/2 and "exit 2 is blocked" (DD-80), CHECK/SYNC
  ownership, and who runs CHECK (DD-84). Callers parse only the last line, so none needed a
  change of logic.

**Rejected.** Detecting an Info.plist change from `git diff` against a base: the base differs
per caller (story branch, merged tree, standalone review). Comparing the built Info.plist with
the catalog needs no base and answers the real question — is the catalog behind. Syncing
`InfoPlist.xcstrings` by hand from the built plist: a third writer, unmeasured against the IDE.

**Proof.** `scripts/test/catalog-sync.sh` (PATH-shimmed `xcodebuild` / `xcrun` / `pgrep`, 27
checks): the default path calls `xcstringstool sync` and never `mcpbridge`, never hands it
`InfoPlist.xcstrings`, and reads one architecture; an Info.plist usage-string change routes to
Xcode and says so; `--check` reports drift with the working file byte-identical and nothing
committed; a failed build is exit 2. Run against the pre-change script it fails 16 of 27. On
the scratch project the real script gave `in-sync` on a clean tree; `drift` naming the deleted
key (`-`), the translated one (`~ … (now stale …)`) and the comment edit (`~`) with the tree
untouched; `in-sync` after the write and commit; and the fallback message when a usage string
was edited.

**Not done.** A catalog for a custom table is synced like `Localizable` but was not tested. A
macOS-only target must pass `--destination 'generic/platform=macOS'`. The guardrails block
tripwire was reworded (it said only an IDE build merges strings), so the Swift block is `v5`.

**Amended (December 2026): a catalog gets only its own target's strings.** The script fed every
target's `.stringsdata` to every catalog. On a SwiftUI project with a widget extension it added
the widget's one key to the app's catalog, which the extension does not contain, so the key could
never be translated there and the next IDE build could remove it. The script now reads the owning
target from the build log's `CompileXCStrings … (in target 'X' …)` line. When no target's strings
match (catalog outside the scheme, or a Swift package's resource-bundle target) it keeps the old
merge and says so, because syncing against no strings deletes every key; that package case is
tested with a shim only. Checked on a commit whose catalog Xcode wrote: the widget key is no
longer added. One key still differs there, a string inside `#if DEBUG` that the command line adds
and the IDE-written catalog lacks; the cause was not established.

---

### DD-87 — Eight fixes from running two story streams in worktrees: numbers at merge, closed epics filed away, freshness by git history, the owner gets device steps only

**Context.** A SwiftUI project ran two parallel story streams (two independent epics, DD-84),
each story in its own worktree on its own branch, merged by squash PR. Its first epic's retro
and the stories after it surfaced eight places where the skills assumed one checkout, one
branch, or a person at the simulator. Each fix has one home; other files point at it.

1. **Deferred-item numbers are assigned at merge** (`deferred` → LOG-AND-SCHEDULE step 1,
   NUMBER). Both branches took "the next number" from the last row and collided on every story;
   each merge renumbered by hand. A branch now writes `D-new-{story}-{k}`; NUMBER, run on the
   default branch after the merge, assigns real IDs in row order and replaces the token
   everywhere. Who runs it: the flywheel orchestrator after its merge (and squash-merge.md);
   for merges made elsewhere, the next `/deferred` on main and the boundary sweep (Pass 1b).
   `code-review` and `dev-story` point at it; final-cycle.md keeps both sides' rows on conflict.
2. **Closed epics move to `docs/epics/completed/`** (`epic-archive` → MOVE-COMPLETED, called by
   `retrospective` after the stamp). The old rule "never move story files" existed only to keep
   `create-story`'s "no file" glob from recreating a done story; two projects moved every file
   of a retro'd epic anyway, because the active directory became unreadable. So the glob is fixed
   instead of the practice forbidden: every lookup by epic (`create-story`, CONDENSE, `next`,
   `status`, `e2e-tests`, `harvest-findings`, the retro's previous-retro read) checks
   `docs/epics/{,completed/}`. The AGENTS.md template carries the row. A test plan under
   `completed/` is a closed epic's: harvest routes its findings through deferred, never a new
   `{N}.{last+1}`. Also fixed: the retro's Pass 1 globbed `epic-{N}-*.md` for story files, which
   matches the context/plan/retro, not the stories.
3. **`create-story`'s cache freshness compares git history, not mtime.** A fresh worktree
   stamps every file "now", so `-nt` read every committed context cache as stale and
   regenerated it on the first story of each worktree. A file's last change is now its last
   commit (`git log -1 --format=%ct`); a file with uncommitted edits, or untracked, uses its
   mtime because it really did change since. Outside git it falls back to mtime.
4. **The owner gets device-only steps** (`epic-flywheel/test-plan-rollup.md`). The owner tests
   only on physical devices; a simulator-reachable step handed to a person is work the agent
   could do. Section A is now the agent's: automated, or captured and judged against the design
   docs at the boundary and recorded (`[x] … — agent: {capture}` or an inline finding, which
   harvest-findings reads). Section B is the owner's, and a step whose simulator part is
   automated stays there reworded to what is left (VoiceOver speech, real system windows, icon
   appearances) — no row claims coverage it does not give.
5. **Evals assert membership or count, not position** (`evals` → BUILD 2c). A case asserting
   "this story's release-guard entries are last" broke at the next merge that appended a row.
6. **Seed names are searched as the bare name** (`demo-data-and-copy.md`). A street vetted
   with the city in a quoted phrase was a real road in another state; a coined surname was a
   real person. The phrase search proves absence only where it looked.
7. **Simulator fault: an iPad stops following rotation** after SpringBoard crashes inside
   XCTest's automation support (`simulator.md`). `simctl spawn <udid> launchctl stop
   com.apple.backboardd` fixed it twice without a shutdown or erase. Extends DD-80: a fault is
   `blocked`, and the developer and reviewer agents now stop and report it with evidence —
   only the orchestrator restarts a simulator process, because a story's agent restarting a
   shared device can break the other stream's run.
8. **`/upgrade-project` finds a nested guardrails block** by its marker
   (`git ls-files '*CLAUDE.md' | xargs grep -l …`) and re-syncs it where it lives. A project
   moved the web block into `website/CLAUDE.md` to keep the root inside its line budget; the
   upgrade would have added a second copy to the root. `setup`'s duplicate check points at it.

**Paid for in bytes.** `lw-story-developer` was at its ceiling: its fault line was paid for by
trimming conduct prose, and the baseline ratcheted down 4 bytes.

**Not done.** `scripts/gh-track.sh sync` takes a caller's glob and is unchanged; the boundary's
4b reconcile runs before the move.

**Upgrade carries both to existing projects** — the ones that need them. `/upgrade-project`
adds any `agents-template.md` Docs Structure row whose path is absent from `AGENTS.md`
(keyed by path, inserted verbatim, nothing else touched; no table → reported). A general
path check, not a one-off for `completed/`: same wording, and the next template row needs no
new rule. It reports retro'd epics whose files are still in `docs/epics/` with the
MOVE-COMPLETED command, but never runs it — moving and relinking epic files is planning
content, and MOVE-COMPLETED already runs directly for epics closed before it existed.

### DD-88 — What reaches the owner is a question that stands on its own, asked when the story is written; captures outlive the worktree

**Context.** A SwiftUI project ran an epic through the flywheel on two parallel streams, each
story in its own worktree, with an owner who checks in from a phone. Its retro adopted six
rules about how the orchestrator talks to the owner and what a story leaves behind. Each was
judged against this repo: a rule general to any flywheel run gets one home here; a rule that
only holds for that project's setup stays out.

1. **Questions, not progress** — general. Home: story-flywheel → *What reaches the owner*
   (epic-flywheel points at it). The owner came back to a run of "phase done" messages posted
   as sub-agents finished, could not find where the last turn ended, and had to ask for the
   status and the open questions. Now nothing is written between spawns; what reaches the
   owner needs an answer — the Phase 1 pause, a `decision-needed` finding, the checkpoint, a
   HALT or pause. Those stay because each asks something; the Phase 5 "Moving to …" line and
   the long activation banner went, because they ask nothing. epic-flywheel's silent
   auto-advance already matched.
2. **Behaviour questions reach the owner when the story is written** — general. Home:
   create-story → Clarification Gate. The gate's old split ("one sensible default" → stated
   assumption) let a behaviour question through on a plausible default; one story was written
   that way and revised three times after the build. The split is now by kind: a question about
   what the app does always asks, even with a sensible default; only a pure preference (look,
   order, placement) proceeds as a stated assumption. The creator still writes the story (it
   cannot prompt from a subagent) and returns the question; the flywheels' Phase 1 / Step 1
   pause — the one mandatory pause inside a story in either flywheel — holds the build until it
   is answered.
3. **New strings approved in one batch at story-writing** — general. Home: create-story →
   Write Story File (`### New Strings` in the template) plus the creator's `NEW STRINGS`
   report field (DD-01). The orchestrator's zero-token gate: the field is required (missing =
   non-return), and a non-`none` value joins the Phase 1 pause as one batch. Strings had been
   approved one at a time as the build met them, each a round trip. An owner who says wording
   needs no sign-off skips the batch; the list stays in the story either way.
   **Closed at review.** code-review → Pass D compares the strings the diff ships with that
   list (branch file `new-strings.md`, read only when the section exists) and reports
   `STRINGS SHIPPED: match | {n} unapproved — … | skipped — {why}`, a field the flywheel
   requires of the reviewer. Each unapproved or reworded string is a `[Decision]` finding, so
   it reaches the owner as a question. It is never patched or accepted silently, and a copy
   change was already outside the fix-now ceiling. On Apple projects the list of shipped
   strings is the String Catalog's added and changed keys, so no second extraction is made.
   A story written before the section existed is skipped and the report says so. dev-story
   needs no new line: `### New Strings` sits under Dev Notes, which the developer never edits.
4. **Captures survive worktree removal** — general, in this form: a capture that a committed
   record cites must outlive the worktree. Home: design-verify → Step 4. `.leanwheel/` is
   ignored, so `sim.sh shots` captures live in the worktree that took them and are deleted
   with it; one story's screenshots were lost that way. This repo had the same hole: the
   boundary's section-A records cite `agent: {capture path}`, and `squash-merge.md` removes the
   worktree right after. design-verify now copies the judged set to the main checkout's
   self-ignoring `.leanwheel/sim/kept/{epic}-{story}/` (found through
   `git rev-parse --git-common-dir`, so the same command works in a worktree and in the main
   checkout) and records it as `Captures:`; test-plan-rollup.md points at it. Not taken:
   *sending* each merged story's screenshots to the owner — that owner's preference, not a
   flywheel need.
5. **A story that changes a screen updates its wireframe in the same branch** — general only
   where the project keeps visual references. Home: create-story → Design contract extraction
   item 4 (runs only with `docs/ux/`), and the template's **Visual reference** row. This repo's
   UX model has optional mockups and wireframes (`docs/ux/mockups/`, `docs/ux/wireframes/`,
   mocked vs spine-only surfaces in `spec`), so the rule is conditional: when a changed surface
   has one, the Design Contract names it and the story carries the task that updates it. A
   task is the verifiable artifact; no reviewer pass was added. Two redraws were found owed
   at that retro, and a stale frame misleads every owner question that cites it (rule 6).
6. **Every question to the owner stands on its own** — general. Home: story-flywheel → *What
   reaches the owner* (the shape), carried by the creator's `CLARIFICATIONS NEEDED` and the
   reviewer's `DECISIONS NEEDED` (both agent defs point at it); create-story's gate cites it.
   The shape: what the screen or rule is, each option with what it does and costs, a
   recommendation with its reason, and for a UX question its visual reference. An item missing
   a part is a non-return: the orchestrator holds only short reports, so it resumes the agent
   rather than filling the gap from memory.

**Judged project-specific, left out.** The decisions *dashboard* that carried rule 6's
questions (a gitignored page the owner answers on a phone) is that project's channel; the
question shape is general, the channel is not. The order in which the orchestrator answers a
sub-agent's question itself (decision log → wireframes → platform guidelines → setup guides)
was already covered by create-story reading the docs before it calls anything ambiguous.
Deferred numbering at merge was DD-87.

**Paid for in bytes.** story-flywheel's SKILL.md grew 358 bytes and stays under its 20 KB
budget: the new block was paid for in part by cutting the activation banner, the "Moving to"
announcement and a restatement of the deferred skill's SCHEDULE logic. `lw-story-developer`
is untouched; `lw-story-reviewer` grew 72 bytes and stays under 4 KB. The review-side strings
check cost `lw-story-reviewer` nothing net (its field line was paid for by cutting a
restatement of code-review's scorecard note); code-review's SKILL.md grew 511 bytes, with the
procedure in the 1.6 KB branch file.

**Not done.** No eval drives a whole flywheel to assert silence between spawns — that needs a
multi-spawn run; the shape and the classification are tested on the creator instead
(`create-story-owner-questions`). design-verify's capture-keeping is untested (it needs a
simulator or browser). The review-side string check is tested on a Python fixture
(`code-review-strings-shipped`, and the skip path in `code-review-independence`); the
Apple path that reuses the catalog's key list has no eval, since it needs Xcode.

---

### DD-89 — A story verifies only the screens it built; the epic's screens are audited once, at the end; the whole app runs before a release

> **Amended by DD-90:** the full plan runs once per epic, in the epic close, not only before a release; the fix story returns to the close and nothing re-runs the full plan. Item 1 (the story's scope) stands.

**Context.** The owner of a SwiftUI project reported that a single story was taking days, where
an earlier app on the same skills had not. DD-84 had cut four to six full cycles per story to
two full plans (developer handoff, final cycle) plus a device matrix and the epic's evals. That
was sized for a 15 to 20 minute plan. The project's plan reached 4 h 24 min, and one story's
final cycle 332 minutes. 97 of the plan's minutes were two audit walks (contrast, accessibility
tree) that visit every screen. When the project dropped the full plan per story, a cycle still took
133 minutes: each new screen was registered in the walks' list, so the walks counted as
"touched" flows and re-audited every screen. They were 107 of the 133 minutes.

The earlier app's own runbook ran the full plan once, at the epic boundary, and had no
whole-app audit walk. DD-84 had amended that same bullet in the simulator stub to per-story.

**Decision (the owner's).**

1. **Per story:** the unit suite and the flows of the screens the story built, on the primary
   device at the default appearance. design-verify follows the same scope.
2. **Per epic, after its last story:** one audit of that epic's screens, in light, dark,
   accessibility sizes and each device class. Run it to the end, list every breakage, fix them
   all in one story, re-check only the screens that broke (`epic-flywheel/epic-audit.md`).
3. **Before a release:** the whole app, once (`final-cycle.md` → *Whole-app run*). The owner did
   not ask for this one; it is the remaining place the full plan runs at all.

**Mechanics.** `SCREENS` is a new dev-story report field, so the audit's list is recorded rather
than reconstructed. `FINAL CYCLE NEEDS` loses `matrix=`. The handoff log on Swift is the filtered
*story run*, and the reviewer checks it against `SCREENS` instead of requiring an unfiltered log.
A story's Swift eval cases share one filtered `run:`; the old advice (the unfiltered suite for
every case) made each evals RUN a full plan. A walk over many screens must take a filter, and
registering a screen in one never makes it a touched flow.

**Cost accepted.** A regression on a screen the epic did not touch surfaces before the release,
and dark-mode or large-text breakage surfaces at the end of the epic. Both are fixed in a batch.

**Not done.** No eval drives a Swift flywheel end to end, so the new scope is untested there.
Projects scaffolded earlier keep their own `simulator.md` and `CLAUDE.md` until
`/upgrade-project`; a project rule that still asks for a full plan per story wins until edited.

---

### DD-90 — The epic closes with one run; every breakage is fixed in one story; only what failed is re-checked; then the test plan

**Context.** An independent review of DD-89 and of the first project's matching rule, the same
day, found three gaps. (1) DD-89 moved the full plan to "before a release", which on that
project is several epics away: nothing ran the older screens or the shared components in
between. (2) The epic audit named a fix story but no way to create it, and under epic-flywheel
that story re-entered the boundary and re-ran Gate 1 and the whole audit. (3) Stale text still
asked for whole-app runs: `quick-dev` and `dev-single-goal` ran unscoped evals and an unfiltered
test, `dev-story` printed `--epic {n}` for a Swift story's evals, and `--case 3.2` also matched
`3.20`. Measured on that project: a story-mode cycle spent 107 of 133 minutes in two audit walks
and 12 in the epic's evals; the story's own flows took 8.

**Decision (the owner's).** Get through the epic as fast as possible; run one full test at the
end; find the problems; fix only the problem screens; verify only those; then hand over the
test plan.

1. **Per story (DD-89 item 1, unchanged):** the unit suite, the story's own flows and the
   story's own eval cases, primary device, default appearance.
2. **The epic close, once, after the last story** (`epic-flywheel/epic-audit.md`): the full plan
   once at the default appearance, the audit of that epic's screens in dark, accessibility
   sizes and each device class, and the epic's evals. One run to the end; failing tests and
   broken screens are listed, not halted on.
3. **One fix story, created from that list,** which returns to the close's step 5 and never
   re-enters the boundary.
4. **Re-check only what failed.** The full plan is not run a second time for the epic, whatever
   the fix touched.
5. **The test plan is written after the close reports**, never before.
6. **Before a release:** the audits over every screen, the full matrix, the cumulative evals.

**Mechanics.** Boundary Gate 1 on Apple *is* the epic close; Gate 1b and Gate 2 are folded into
it. `EPIC AUDIT` is now the `EPIC CLOSE` report. A story's evals command is
`--epic {n} --case {n}.{story}-`. `claude-template.md` gains *Epic close* and *Re-check*
entries, which `epic-audit.md` step 0 runs when the project names them. `/upgrade-project`
reports stale cadence lines and unfiltered eval `run:` lines, since it never rewrites project
prose.

**Cost accepted.** One full plan per epic (hours, unattended). An older screen that breaks only
in dark mode, at an accessibility size or on another device class surfaces before the release.

**Not done.** Still no eval drives a Swift flywheel end to end. `scripts/evals.sh --case` stays a
plain single prefix. `sim.sh shots` has no macOS device class.
