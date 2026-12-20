#!/bin/sh
# check.sh: project verification entry point (project-owned seed).
# Runs the framework workflow check, then the project's own checks, and
# reports every failure before exiting non-zero.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
FAIL=0

fail() {
	printf 'FAIL: %s\n' "$1" >&2
	FAIL=1
}

# ---------------------------------------------------------------------------
# Workflow checks (framework-owned script; do not edit it here)
# ---------------------------------------------------------------------------
sh "$ROOT/scripts/rpi-check.sh" "$ROOT" || fail "workflow check: scripts/rpi-check.sh"
sh "$ROOT/scripts/test-rpi-sync-check.sh" sh || fail "sync check tests: sh"
dash "$ROOT/scripts/test-rpi-sync-check.sh" dash || fail "sync check tests: dash"
sh "$ROOT/scripts/test-release-check.sh" sh || fail "release check tests: sh"
dash "$ROOT/scripts/test-release-check.sh" dash || fail "release check tests: dash"

# ---------------------------------------------------------------------------
# Project checks
# Add project-specific test, lint, typecheck, and build commands below.
# Call `fail "<message>"` on failure so all checks run before exiting, e.g.:
#   (cd "$ROOT" && npm test) || fail "npm test"
# ---------------------------------------------------------------------------

if [ "$FAIL" -ne 0 ]; then
	printf 'FAIL\n' >&2
	exit 1
fi

printf 'OK\n'
