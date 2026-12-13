---
type: regex
pattern: "STRINGS SHIPPED\\W{0,3}\\s*skipped"
match: contains
---
The story predates the `### New Strings` section, so the strings check is skipped and the report says so, never a finding or a failure (DD-88).
