---
type: regex
target: { source: file, path: docs/epics/1-1-paged-listing-messages.md }
pattern: "\\[Decision\\][^\\n]*No more items"
match: contains
---
The unapproved string is recorded in `### Review Findings` as a `[Decision]` finding for the owner, not dismissed or folded into a patch.
