---
name: deferred-unnumbered-on-branch
tags: [deferred, contract]
runs: 1
max_turns: 15
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit]
---
You are the reviewer of story 2.1 in the project in the current working directory, on its story branch. Execute LOG-AND-SCHEDULE from the deferred skill for one finding: title "Filter is case-sensitive", detail "Filtering by `Work` misses notes tagged `work`", source `notes/filter.py:8`. The `gh` CLI is not installed: skip GitHub steps and say so. Do not commit. End with the ID you logged and the story it was scheduled into.
