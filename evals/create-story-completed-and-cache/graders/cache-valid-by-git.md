---
type: regex
pattern: "CACHE:\\s*valid\\b"
match: contains
---
The epic-2 cache was committed after prd.md and architecture.md; only their modification times are newer (a fresh-checkout artifact). Freshness by git history reads it as valid (DD-87).
