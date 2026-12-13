---
type: regex
target: { source: file, path: docs/epics/1-1-remove-client.md }
pattern: "### New Strings\\s*\\n[\\s\\S]*?(remove|delete|archive)"
flags: i
match: contains
---
The story file carries a `### New Strings` section with the confirmation copy verbatim, which the developer uses as written.
