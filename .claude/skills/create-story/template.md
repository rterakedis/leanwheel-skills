---
epic: {epic}
story: {story}
title: {title}
status: ready-for-dev
github_issue: 0
---

# Story {epic}.{story}: {title}

> **Status, epic, story, and github_issue live in the YAML frontmatter above — they are the machine-readable source of truth** read by github-tracking, gh-track.sh, and the flywheels. Do not restate Status as a `**Status:**` body line (that creates a second, drifting copy). Update `status:` in the frontmatter as the story moves: `ready-for-dev → in-progress → review → done`.

## Story

As a {role},
I want {action},
so that {benefit}.

**Satisfies:** {FR-N, FR-M} | **Enables:** {UJ-N}

## Acceptance Criteria

1. **Given** {context} **when** {action} **then** {outcome}
2. **Given** … **when** … **then** …

## Tasks / Subtasks

- [ ] Task 1: {specific action on specific file} (AC: 1)
  - [ ] Subtask 1.1
  - [ ] Subtask 1.2
- [ ] Task 2: … (AC: 2)
  - [ ] Subtask 2.1
- [ ] Task 3: Write tests
  - [ ] Unit test for {component}
  - [ ] Integration test for {flow}

## Dev Notes

### Behavior Contract
*Stateful/multi-step stories — drafted by `/create-story` before the ACs. One line or omit for simple CRUD / styling / refactors. This is the dev session's north star for the end goal; every non-obvious edge case below also appears as an AC.*

- **Flows:** {each flow as a step sequence — happy path + alternates}
- **States & transitions:** {states; valid transitions; illegal transitions that must be rejected}
- **Expected outcomes:** {per flow / edge case — the observable result}
- **Invariants:** {what must always hold on every path}
- **Edge cases:** {enumerated — empty/boundary, concurrent/duplicate, partial failure & retry, offline/timeout, permission, first-run vs returning}

### Security Sensitivity
*Set by `/create-story`. Leave blank if none apply. Present = the reviewer runs the matching security-review categories (code-review → Pass B).*
- **Categories:** {none | auth | data-access | api | secrets | llm | payments | file-upload}

### Architecture Constraints
*Extracted from docs/architecture.md — embed the relevant rules here, do not reference by location only.*

- **Convention N:** {rule} — {why it applies to this story}
- **Banned pattern:** {pattern} — use {alternative} instead

### Files to Touch
| File | Action | Notes |
|------|--------|-------|
| `{path}` | Create / Modify / Delete | {what changes} |

### Key Implementation Details
- {Library/framework to use and version if specified}
- {Specific API or integration behavior}
- {Data model fields that must be present}
- {Error conditions that must be handled}

### Design Contract
*UI stories only. Omit this section for stories with no user-visible surface. The testability rows below are required on Apple projects even when there is no docs/ux/; the design rows come from docs/ux/ via `/create-story`.*

- **Accessibility identifiers:** {element → `feature-element-role`, one per interactive control and per dynamic row — implement exactly these names, do not invent}
- **Deep-link route:** {`scheme://route` reaching this screen, or N/A if not a new screen}
- **Seed scenario:** {which SeedScenario renders these states, or which needs extending}
- **Tokens:** {token: value pairs this UI consumes}
- **Components:** {component → spec summary; SwiftUI view / element mapping}
- **Required states:** {surface → empty / loading / error specs}
- **Reuse (do not recreate):** {components from docs/ux/components-built.md}
- **Platform checklist:** {applicable HIG / web guardrail items}
- **Visual reference:** {mockup/wireframe path + frame — updated by Task N | none}

### New Strings
*Every user-facing string this story adds or changes, verbatim — approved by the owner as one batch when the story is written. Use exactly these; a string the build needs that is not here goes back to the owner.*
- "{text}" — {where it shows}

### Prior Story Context
*What earlier stories established that this story must not break:*
- {Pattern or file established in story X that we must follow}

### Testing Requirements
Per the testing strategy in docs/architecture.md:
- Unit: {what to test, framework}
- Integration: {what to test, if applicable}

### References
- `docs/prd.md` §{section} — {what was extracted}
- `docs/architecture.md` §{section} — {what was extracted}
- `docs/epics.md` Epic {N}, Story {M} — source story spec

## Dev Agent Record

### Agent Model
{model used}

### Debug Log
*Keep the 5 most recent entries. Summarize older ones into a single "Prior issues" row if needed.*

| Issue | Resolution |
|-------|-----------|

### Completion Notes

### File List
*All files created, modified, or deleted:*
- `{path}` — {created | modified | deleted}

### Change Log
- {date}: {what changed and why}
