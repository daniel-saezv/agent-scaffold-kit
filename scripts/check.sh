#!/bin/sh
# check.sh: every check of this repository. Reports every failure before exiting non-zero.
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

# The Workflow block agents read here is the one install writes.
block() { awk '/rpi-kit:end read-first/ { on = 0 } on { print } /rpi-kit:begin read-first/ { on = 1 }' "$1"; }
[ "$(block "$ROOT/AGENTS.md")" = "$(block "$ROOT/seeds/AGENTS.md")" ] || fail "AGENTS.md: the Workflow block differs from seeds/AGENTS.md"

for shell in sh dash; do
	command -v "$shell" > /dev/null || { fail "$shell is not installed"; continue; }
	"$shell" "$ROOT/scripts/test-wf.sh" "$shell" > /dev/null || fail "workflow tests ($shell): sh scripts/test-wf.sh $shell"
	"$shell" "$ROOT/scripts/test-install.sh" "$shell" > /dev/null || fail "install tests ($shell): sh scripts/test-install.sh $shell"
	"$shell" "$ROOT/scripts/test-release-check.sh" "$shell" > /dev/null || fail "release check tests ($shell): sh scripts/test-release-check.sh $shell"
done
sh "$ROOT/scripts/release-check.sh" validate > /dev/null || fail "release check: sh scripts/release-check.sh validate"

if [ "$FAIL" -ne 0 ]; then
	printf 'FAIL\n' >&2
	exit 1
fi

printf 'OK\n'
