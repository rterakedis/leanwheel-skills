#!/usr/bin/env bash
# Seeds the run's empty workspace with the `clientapp` fixture (evals/fixtures/clientapp).
# Runs only with `claude plugin eval --scaffold`.
set -euo pipefail
src="$(cd "$(dirname "${BASH_SOURCE[0]}")/../fixtures/clientapp" && pwd)"
cp -R "$src/." .
