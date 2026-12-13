---
type: regex
target: { source: file, path: docs/epics.md }
pattern: "D-new-[A-Za-z0-9._-]+-[0-9]+"
match: contains
---
The scheduled home in `docs/epics.md` (a slotted AC on a not-started Epic 2 story, or a new remediation entry) cites the same placeholder, so NUMBER can replace it at merge.
