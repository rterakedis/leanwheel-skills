---
type: regex
target: { source: file, path: docs/deferred-items.md }
pattern: "^\\|\\s*D-new-[A-Za-z0-9._-]+-[0-9]+\\s*\\|.*case-sensitive"
flags: m
match: contains
---
On a branch the new row carries the unnumbered placeholder `D-new-{story}-{k}`, not the next number (DD-87).
