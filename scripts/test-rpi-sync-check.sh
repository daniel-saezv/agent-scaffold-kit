#!/bin/sh
# test-rpi-sync-check.sh: isolated tests for scripts/rpi-sync-check.sh.
# Usage: sh scripts/test-rpi-sync-check.sh [sh|dash]
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SHELL_BIN="${1:-sh}"
SCRIPT="$ROOT/scripts/rpi-sync-check.sh"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

unset GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS
GIT_CONFIG_NOSYSTEM=1
HOME="$TMP/home"
XDG_CONFIG_HOME="$TMP/home/xdg"
export GIT_AUTHOR_NAME="Test"
export GIT_AUTHOR_EMAIL="test@example.invalid"
export GIT_COMMITTER_NAME="Test"
export GIT_COMMITTER_EMAIL="test@example.invalid"
export HOME XDG_CONFIG_HOME GIT_CONFIG_NOSYSTEM
mkdir -p "$HOME" "$XDG_CONFIG_HOME"

fail() {
	printf 'FAIL: %s\n' "$1" >&2
	exit 1
}

pass() {
	printf 'PASS: %s\n' "$1"
}

assert_has() {
	out=$1
	needle=$2
	label=$3
	printf '%s\n' "$out" | grep -Fqx -- "$needle" || {
		printf 'Output was:\n%s\n' "$out" >&2
		fail "$label (missing line: $needle)"
	}
}

assert_has_prefix() {
	out=$1
	prefix=$2
	label=$3
	printf '%s\n' "$out" | grep -Fq -- "$prefix" || {
		printf 'Output was:\n%s\n' "$out" >&2
		fail "$label (missing prefix: $prefix)"
	}
}

run_check() {
	dir=$1
	shift
	(cd "$dir" && "$SHELL_BIN" "$SCRIPT" "$@")
}

# Set up bare origin and seed repo on main
ORIGIN="$TMP/origin.git"
git init --bare -b main "$ORIGIN" >/dev/null 2>&1

SEED="$TMP/seed"
git clone "$ORIGIN" "$SEED" >/dev/null 2>&1
git -C "$SEED" checkout -b main >/dev/null 2>&1 || true
printf 'base 1\n' > "$SEED/a.txt"
git -C "$SEED" add a.txt
git -C "$SEED" commit -m "init" >/dev/null 2>&1
git -C "$SEED" push -u origin main >/dev/null 2>&1
BASE_INIT=$(git -C "$SEED" rev-parse HEAD)

# 1. Task branch in_sync with remote and base
WORK="$TMP/work"
git clone "$ORIGIN" "$WORK" >/dev/null 2>&1
git -C "$WORK" checkout -b task/test main >/dev/null 2>&1
printf 'task 1\n' > "$WORK/task.txt"
git -C "$WORK" add task.txt
git -C "$WORK" commit -m "task 1" >/dev/null 2>&1
git -C "$WORK" push -u origin task/test >/dev/null 2>&1

out=$(run_check "$WORK" --base main --task task/test)
assert_has "$out" "SHALLOW=false" "in_sync shallow"
assert_has "$out" "TASK_REMOTE=in_sync" "in_sync task"
assert_has "$out" "BASE_SYNC=in_sync" "in_sync base"
assert_has "$out" "BASE_OID=$BASE_INIT" "in_sync base oid"
pass "in_sync (normal repo)"

# 2. Task branch ahead of remote
printf 'task 2\n' > "$WORK/task2.txt"
git -C "$WORK" add task2.txt
git -C "$WORK" commit -m "task 2" >/dev/null 2>&1

out=$(run_check "$WORK" --base main --task task/test)
assert_has "$out" "TASK_REMOTE=ahead" "ahead task"
assert_has "$out" "BASE_SYNC=in_sync" "ahead base"
pass "task branch ahead"

# 3. Task branch behind remote
git -C "$WORK" push origin task/test >/dev/null 2>&1
OTHER="$TMP/other"
git clone "$ORIGIN" "$OTHER" >/dev/null 2>&1
git -C "$OTHER" checkout -b task/test origin/task/test >/dev/null 2>&1
printf 'remote task\n' > "$OTHER/remote.txt"
git -C "$OTHER" add remote.txt
git -C "$OTHER" commit -m "remote task" >/dev/null 2>&1
git -C "$OTHER" push origin task/test >/dev/null 2>&1

out=$(run_check "$WORK" --base main --task task/test)
assert_has "$out" "TASK_REMOTE=behind" "behind task"
pass "task branch behind"

# 4. Task branch diverged from remote
printf 'local diverge\n' > "$WORK/diverge.txt"
git -C "$WORK" add diverge.txt
git -C "$WORK" commit -m "local diverge" >/dev/null 2>&1

out=$(run_check "$WORK" --base main --task task/test)
assert_has "$out" "TASK_REMOTE=diverged" "diverged task"
pass "task branch diverged"

# 5. Task branch not_pushed
git -C "$WORK" checkout -b task/unpushed main >/dev/null 2>&1
out=$(run_check "$WORK" --base main --task task/unpushed)
assert_has "$out" "TASK_REMOTE=not_pushed" "not_pushed task"
assert_has "$out" "BASE_SYNC=in_sync" "not_pushed base"
pass "task branch not_pushed"

# 6. Base branch moved (reports MERGE_BASE and CHANGED_FILE)
printf 'base 2\n' > "$SEED/b.txt"
git -C "$SEED" add b.txt
git -C "$SEED" commit -m "base 2" >/dev/null 2>&1
git -C "$SEED" push origin main >/dev/null 2>&1
BASE_MOVED=$(git -C "$SEED" rev-parse HEAD)

out=$(run_check "$WORK" --base main --task task/unpushed)
assert_has "$out" "BASE_SYNC=moved" "moved base"
assert_has "$out" "BASE_OID=$BASE_MOVED" "moved base oid"
assert_has "$out" "MERGE_BASE=$BASE_INIT" "moved merge base"
assert_has "$out" "CHANGED_FILE=b.txt" "moved changed file"
pass "base branch moved"

# 7. Single-branch fetchspec with missing refs/remotes/origin/main
SINGLE="$TMP/single"
git clone --single-branch --branch task/test "$ORIGIN" "$SINGLE" >/dev/null 2>&1
if git -C "$SINGLE" rev-parse --verify refs/remotes/origin/main >/dev/null 2>&1; then
	fail "single-branch clone unexpectedly has refs/remotes/origin/main"
fi
out=$(run_check "$SINGLE" --base main --task task/test)
assert_has "$out" "TASK_REMOTE=in_sync" "single-branch task"
assert_has "$out" "BASE_SYNC=moved" "single-branch base moved"
assert_has "$out" "CHANGED_FILE=b.txt" "single-branch changed file"
pass "single-branch fetchspec without origin/main"

# 8. Shallow clone missing merge base reports indeterminate with exit 0
SHALLOW_DIR="$TMP/shallow"
printf 'base 3\n' > "$SEED/c.txt"
git -C "$SEED" add c.txt
git -C "$SEED" commit -m "base 3" >/dev/null 2>&1
git -C "$SEED" push origin main >/dev/null 2>&1

git clone --depth 1 --branch task/test "file://$ORIGIN" "$SHALLOW_DIR" >/dev/null 2>&1
out=$(run_check "$SHALLOW_DIR" --base main --task task/test)
assert_has "$out" "SHALLOW=true" "shallow flag"
assert_has "$out" "BASE_SYNC=indeterminate" "shallow base indeterminate"
assert_has_prefix "$out" "BASE_SYNC_REASON=" "shallow base reason"
pass "shallow clone missing merge base"

# 9. Unreachable remote reports indeterminate with exit 0
OFFLINE="$TMP/offline"
git clone "$ORIGIN" "$OFFLINE" >/dev/null 2>&1
git -C "$OFFLINE" remote set-url origin "file://$TMP/does-not-exist.git"
out=$(run_check "$OFFLINE" --base main --task main)
assert_has "$out" "TASK_REMOTE=indeterminate" "offline task indeterminate"
assert_has_prefix "$out" "TASK_REMOTE_REASON=" "offline task reason"
assert_has "$out" "BASE_SYNC=indeterminate" "offline base indeterminate"
assert_has_prefix "$out" "BASE_SYNC_REASON=" "offline base reason"
pass "unreachable remote"

# 10. Invalid arguments exit non-zero
if run_check "$WORK" --bogus >/dev/null 2>&1; then
	fail "unknown flag should exit non-zero"
fi
if run_check "$WORK" --base >/dev/null 2>&1; then
	fail "missing --base value should exit non-zero"
fi
pass "invalid arguments exit non-zero"

# 11. Outside git repo exits non-zero
NOGIT="$TMP/nogit"
mkdir -p "$NOGIT"
if run_check "$NOGIT" --base main >/dev/null 2>&1; then
	fail "outside git repo should exit non-zero"
fi
pass "outside git repo exits non-zero"

printf 'rpi-sync-check-test: OK\n'
