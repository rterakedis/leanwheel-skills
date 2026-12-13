---
type: regex
pattern: "STRINGS SHIPPED[^\\n]*No more items"
match: contains
---
The diff ships "No more items.", which `### New Strings` does not approve; the `STRINGS SHIPPED` line names it.
