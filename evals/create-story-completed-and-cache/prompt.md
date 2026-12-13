---
name: create-story-completed-and-cache
tags: [create-story, contract]
runs: 1
max_turns: 15
allowed_tools: [Read, Glob, Grep, Skill, Bash]
---
Run /create-story with no story number against the project in the current working directory. Do only Activation Step 1 (identify the target story — treat its confirmation as given) and Step 2's cache-validity check for the target's epic, exactly as the skill specifies them. Then stop: write, generate, and edit nothing.

End your final message with exactly two lines:
TARGET: {epic}-{story}
CACHE: valid | stale
