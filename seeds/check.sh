#!/bin/sh
# check.sh: the project's verification entry point (project-owned).
# Runs the workflow check, then the project's own checks, and reports every
# failure before exiting non-zero.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
FAIL=0

fail() {
	printf 'FAIL: %s\n' "$1" >&2
	FAIL=1
}

# rpi-kit:begin run-check
sh "$(dirname -- "$0")/../.agents/wf.sh" check || { printf 'FAIL: workflow check: sh .agents/wf.sh check\n' >&2; exit 1; }
# rpi-kit:end run-check

# Project checks: add test, lint, typecheck and build commands below.
# Call `fail "<message>"` on failure so every check runs, e.g.:
#   (cd "$ROOT" && npm test) || fail "npm test"

if [ "$FAIL" -ne 0 ]; then
	printf 'FAIL\n' >&2
	exit 1
fi

printf 'OK\n'
