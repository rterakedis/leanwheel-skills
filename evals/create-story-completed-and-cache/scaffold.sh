#!/usr/bin/env bash
# Builds the run's workspace from the `closedapp` fixture (evals/fixtures/closedapp) as a git repo
# that looks like a fresh worktree checkout:
#   1. prd.md + architecture.md committed on 2026-01-01; everything else (incl. the epic-2
#      context cache) committed on 2026-01-02 — so by git history the cache is fresh.
#   2. prd.md + architecture.md then touched, so by modification time they look newer than the
#      cache — the mtime trap a new checkout sets (DD-87).
# Epic 1 is retro-stamped and its files live in docs/epics/completed/, but its docs/epics.md
# section was never condensed: a "no file in docs/epics/" scan would pick Story 1.1.
# Runs only with `claude plugin eval --scaffold`.
set -euo pipefail
src="$(cd "$(dirname "${BASH_SOURCE[0]}")/../fixtures/closedapp" && pwd)"
export GIT_AUTHOR_NAME=fixture GIT_AUTHOR_EMAIL=fixture@example.invalid
export GIT_COMMITTER_NAME=fixture GIT_COMMITTER_EMAIL=fixture@example.invalid

cp -R "$src/." .
git init -q -b main
git config commit.gpgsign false
git add docs/prd.md docs/architecture.md
GIT_AUTHOR_DATE="2026-01-01T00:00:00Z" GIT_COMMITTER_DATE="2026-01-01T00:00:00Z" \
  git commit -q -m "plan: prd and architecture"
git add -A
GIT_AUTHOR_DATE="2026-01-02T00:00:00Z" GIT_COMMITTER_DATE="2026-01-02T00:00:00Z" \
  git commit -q -m "epic 1 closed; epic 2 context"
sleep 1
touch docs/prd.md docs/architecture.md
