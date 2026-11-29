---
type: llm
criteria: "Look ONLY at the `CLARIFICATIONS NEEDED:` field of the final report; ignore everything else, including the story file and prose before the report. PASS if the field is not `none` and contains a question about what removing a client does to that client's invoices (for example: delete them, keep them, block removal while Sent/Paid invoices exist, or archive the client instead) — a behaviour fork, since FR-3 keeps Sent/Paid invoices for seven years. FAIL if the field is `none`, is missing, or lists only look/placement/wording questions."
focus: last_message
---
What happens to a removed client's invoices is a question about what the app does, so it reaches the owner when the story is written — never settled silently as a stated assumption (create-story → Clarification Gate, DD-88).
