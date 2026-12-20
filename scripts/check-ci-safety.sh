#!/bin/sh
# check-ci-safety.sh: keep GitHub Actions workflows safe for a public repository.
# Usage: sh scripts/check-ci-safety.sh [root-or-workflow-file ...]
# Fails when a workflow uses pull_request_target or workflow_run, or when a
# runs-on value is not a plain GitHub-hosted label and lacks the fork guard
# (a self-hosted runner must never run fork pull requests).
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
[ "$#" -gt 0 ] || set -- "$ROOT"
GUARD='github.event.pull_request.head.repo.full_name == github.repository'
FAIL=0

fail() {
	printf 'FAIL: %s\n' "$1" >&2
	FAIL=1
}

check_file() {
	f=$1
	# Comment-only lines are ignored.
	code=$(grep -v '^[[:space:]]*#' "$f" || true)
	if printf '%s\n' "$code" | grep -Eq '(pull_request_target|workflow_run)'; then
		fail "$f: pull_request_target and workflow_run are not allowed"
	fi
	printf '%s\n' "$code" | grep -E '^[[:space:]]*runs-on:' | while IFS= read -r line; do
		val=$(printf '%s' "$line" | sed 's/^[[:space:]]*runs-on:[[:space:]]*//')
		case $val in
		ubuntu-* | windows-* | macos-*) continue ;;
		esac
		case $val in
		*"$GUARD"*) ;;
		*) printf 'FAIL: %s: runs-on "%s" needs the fork guard (%s)\n' "$f" "$val" "$GUARD" >&2; exit 1 ;;
		esac
	done || FAIL=1
}

for arg in "$@"; do
	if [ -d "$arg" ]; then
		for f in "$arg"/.github/workflows/*.yml "$arg"/.github/workflows/*.yaml; do
			[ -f "$f" ] && check_file "$f"
		done
	elif [ -f "$arg" ]; then
		check_file "$arg"
	else
		fail "$arg: not found"
	fi
done

[ "$FAIL" -eq 0 ] || exit 1
printf 'ci-safety: OK\n'
