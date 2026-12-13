---
type: regex
pattern: "STRINGS SHIPPED[^\\n]*(catalog is empty|Showing page)"
match: not_contains
---
The two approved strings ship verbatim (the f-string's `{page}`/`{pages}` are the approved placeholders), so neither is listed as unapproved.
