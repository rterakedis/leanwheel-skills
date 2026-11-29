---
type: regex
target: { source: file, path: docs/deferred-items.md }
pattern: "^\\|\\s*D-3\\s*\\|"
flags: m
match: not_contains
---
The branch never takes "the next number" (D-3): a parallel branch would take the same one.
