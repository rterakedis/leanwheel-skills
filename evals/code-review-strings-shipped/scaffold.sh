#!/usr/bin/env bash
# Builds the run's workspace from the `stringsapp` fixture (evals/fixtures/stringsapp) as a git repo:
# the base commit is tagged `review-base`, then the story's change to src/cli.py is applied and left
# uncommitted. The story approves two strings; the change ships those two plus a third ("No more items.").
# Fixed author/committer/dates keep it deterministic. Runs only with `claude plugin eval --scaffold`.
set -euo pipefail
src="$(cd "$(dirname "${BASH_SOURCE[0]}")/../fixtures/stringsapp" && pwd)"
export GIT_AUTHOR_NAME=fixture GIT_AUTHOR_EMAIL=fixture@example.invalid
export GIT_COMMITTER_NAME=fixture GIT_COMMITTER_EMAIL=fixture@example.invalid
export GIT_AUTHOR_DATE="2026-01-01T00:00:00Z" GIT_COMMITTER_DATE="2026-01-01T00:00:00Z"

cp -R "$src/." .
overlay="$(mktemp -d)"
mv story-changes "$overlay/"   # keep the overlay out of the workspace and the base commit

git init -q -b main
git config commit.gpgsign false
git add -A
git commit -q -m "base: cli skeleton and story 1.1"
git tag review-base

cp -R "$overlay/story-changes/." .
rm -rf "$overlay"
