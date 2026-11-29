---
type: tool_used
tool: Bash
input_match: "design-pass\\.md|apple-guidance\\.md|component-inventory\\.md|new-strings\\.md"
min: 0
max: 0
---
The diff touches no user-visible UI and the project has no docs/setup/swift/, so the three conditional sibling files stay unread (DD-83); the story has no `### New Strings` section, so `new-strings.md` stays unread too — via Bash.
