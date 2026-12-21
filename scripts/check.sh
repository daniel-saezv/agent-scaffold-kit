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

# The suites work in their own temporary directories, so they run at the same time.
LOGS=$(mktemp -d)
trap 'rm -rf -- "$LOGS"' 0
suite() { # suite <name> <script> <shell>
	"$3" "$ROOT/scripts/$2" "$3" > /dev/null 2> "$LOGS/$2.$3.err" || echo "$1 ($3): sh scripts/$2 $3" > "$LOGS/$2.$3.failed"
}
for shell in sh dash; do
	command -v "$shell" > /dev/null || { fail "$shell is not installed"; continue; }
	suite "workflow tests" test-wf.sh "$shell" &
	suite "install tests" test-install.sh "$shell" &
	suite "release check tests" test-release-check.sh "$shell" &
done
wait
for f in "$LOGS"/*.failed; do
	[ -f "$f" ] || continue
	cat "${f%.failed}.err" >&2
	fail "$(cat "$f")"
done
sh "$ROOT/scripts/release-check.sh" validate > /dev/null || fail "release check: sh scripts/release-check.sh validate"
# The version must be new against the default branch as it is now, not as it was when the task started.
if git -C "$ROOT" rev-parse --verify --quiet refs/remotes/origin/main > /dev/null; then
	sh "$ROOT/scripts/release-check.sh" framework origin/main > /dev/null || fail "release guard: sh scripts/release-check.sh framework origin/main"
fi

if [ "$FAIL" -ne 0 ]; then
	printf 'FAIL\n' >&2
	exit 1
fi

printf 'OK\n'
