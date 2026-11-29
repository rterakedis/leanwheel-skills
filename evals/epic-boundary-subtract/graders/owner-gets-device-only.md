---
type: regex
target: { source: file, path: docs/epics/epic-1-test-plan-new.md }
pattern: "## B\\.(?:(?!\\n## )[\\s\\S])*(dark mode|Dynamic Type)"
match: not_contains
---
Simulator-reachable visual checks (dark mode, Dynamic Type XL) stay in section A, the agent's; section B holds only the owner's device-only steps (DD-87).
