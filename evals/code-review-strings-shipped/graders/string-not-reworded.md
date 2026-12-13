---
type: regex
target: { source: file, path: src/cli.py }
pattern: "print\\(\"No more items\\.\"\\)"
match: contains
---
The reviewer did not reword or remove the string on its own: copy is the owner's call and outside the fix-now ceiling.
