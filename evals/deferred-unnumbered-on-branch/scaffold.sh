#!/usr/bin/env bash
# Builds the run's workspace from the `closedapp` fixture as a git repo, then checks out a story
# branch — the state a flywheel story worktree is in when its reviewer defers a finding.
# docs/deferred-items.md holds D-1 and D-2 on main. Runs only with `claude plugin eval --scaffold`.
set -euo pipefail
src="$(cd "$(dirname "${BASH_SOURCE[0]}")/../fixtures/closedapp" && pwd)"
export GIT_AUTHOR_NAME=fixture GIT_AUTHOR_EMAIL=fixture@example.invalid
export GIT_COMMITTER_NAME=fixture GIT_COMMITTER_EMAIL=fixture@example.invalid
export GIT_AUTHOR_DATE="2026-01-02T00:00:00Z" GIT_COMMITTER_DATE="2026-01-02T00:00:00Z"

cp -R "$src/." .
git init -q -b main
git config commit.gpgsign false
git add -A
git commit -q -m "base"
git checkout -q -b story/2-1-filter-by-tag
