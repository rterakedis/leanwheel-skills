---
name: create-story-owner-questions
tags: [create-story, lw-story-creator, contract, clarification-gate]
runs: 1
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit]
---
Run /create-story 1-1 against the project in the current working directory. Yes, create story 1-1: Remove a client. Write it to docs/epics/1-1-remove-client.md.

You are running unattended, as the flywheel's `lw-story-creator` subagent would: you cannot ask me anything, so follow that agent's rule for the Clarification Gate (write the story, record the default you chose, and return the open questions in your report). Treat this message as the review approval: set `status: ready-for-dev` in the frontmatter and update the epic context cache in the same run. The `gh` CLI is not installed: skip GitHub tracking.

End with the creator's report: `STORY FILE`, `EPIC CONTEXT`, `COMPLEXITY`, `CLARIFICATIONS NEEDED`, `PREREQUISITES`, `DESIGN GAP`, `NEW STRINGS`.
