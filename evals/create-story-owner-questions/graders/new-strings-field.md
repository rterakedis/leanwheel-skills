---
type: regex
pattern: "NEW STRINGS:[\\s\\S]{0,400}?[\"“'`][^\"”'`\\n]*(remove|delete|archive)"
flags: i
match: contains
---
The report carries a non-empty `NEW STRINGS:` field listing the story's new copy (the confirmation's wording), so the owner approves it in one batch now (DD-88).
