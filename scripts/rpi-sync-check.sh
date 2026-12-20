#!/bin/sh
# rpi-sync-check.sh: reliable, read-only sync check for RPI workflows.
# Works in cloud and limited environments (shallow clones, single-branch
# fetchspecs, detached HEAD, missing tracking refs, offline remotes).
#
# Never modifies working tree files or local branch refs.
# Exits 0 for in_sync, moved, ahead, behind, diverged, not_pushed, and
# indeterminate results; exits non-zero only on invalid usage or outside git.
set -eu

usage() {
	cat <<'EOF'
Usage: sh scripts/rpi-sync-check.sh [--base <branch>] [--task <branch>]

Reports structured KEY=value status lines:
  SHALLOW=true|false
  TASK_REMOTE=in_sync|ahead|behind|diverged|not_pushed|indeterminate
  TASK_REMOTE_REASON=<reason>         (when TASK_REMOTE=indeterminate)
  BASE_OID=<oid>                      (when base fetch succeeds)
  BASE_SYNC=in_sync|moved|indeterminate
  BASE_SYNC_REASON=<reason>           (when BASE_SYNC=indeterminate)
  MERGE_BASE=<oid>                    (when BASE_SYNC=moved)
  CHANGED_FILE=<path>                 (one per file changed on base since MERGE_BASE)
EOF
}

single_line() {
	printf '%s' "$1" | tr '\r\n' '  ' | sed 's/  */ /g; s/^ //; s/ $//'
}

BASE_BRANCH=""
TASK_BRANCH=""
TASK_EXPLICIT=0

while [ "$#" -gt 0 ]; do
	case "$1" in
		--base)
			if [ "$#" -lt 2 ] || [ -z "${2:-}" ]; then
				printf 'rpi-sync-check: --base requires a branch name\n' >&2
				exit 2
			fi
			BASE_BRANCH="$2"
			shift 2
			;;
		--task)
			if [ "$#" -lt 2 ] || [ -z "${2:-}" ]; then
				printf 'rpi-sync-check: --task requires a branch name\n' >&2
				exit 2
			fi
			TASK_BRANCH="$2"
			TASK_EXPLICIT=1
			shift 2
			;;
		-h|--help)
			usage
			exit 0
			;;
		*)
			printf 'rpi-sync-check: unknown argument: %s\n' "$1" >&2
			usage >&2
			exit 2
			;;
	esac
done

if ! git rev-parse --show-toplevel >/dev/null 2>&1; then
	printf 'rpi-sync-check: not inside a git repository\n' >&2
	exit 1
fi

HEAD_OID=$(git rev-parse --verify HEAD 2>/dev/null || true)

SHALLOW="false"
if [ "$(git rev-parse --is-shallow-repository 2>/dev/null || printf 'false')" = "true" ]; then
	SHALLOW="true"
fi
printf 'SHALLOW=%s\n' "$SHALLOW"

if [ "$TASK_EXPLICIT" -eq 0 ]; then
	TASK_BRANCH=$(git symbolic-ref --quiet --short HEAD 2>/dev/null || true)
fi

if [ -n "$TASK_BRANCH" ]; then
	if [ -z "$HEAD_OID" ]; then
		printf 'TASK_REMOTE=indeterminate\n'
		printf 'TASK_REMOTE_REASON=HEAD does not resolve to a commit\n'
	elif ls_out=$(git ls-remote origin "refs/heads/$TASK_BRANCH" 2>&1); then
		remote_oid=$(printf '%s\n' "$ls_out" | awk 'NR == 1 { print $1 }')
		if [ -z "$remote_oid" ]; then
			printf 'TASK_REMOTE=not_pushed\n'
		elif [ "$remote_oid" = "$HEAD_OID" ]; then
			printf 'TASK_REMOTE=in_sync\n'
		else
			if ! git cat-file -e "$remote_oid^{commit}" 2>/dev/null; then
				if ! fetch_out=$(git fetch --no-tags --quiet origin "refs/heads/$TASK_BRANCH" 2>&1); then
					printf 'TASK_REMOTE=indeterminate\n'
					printf 'TASK_REMOTE_REASON=%s\n' "$(single_line "$fetch_out")"
					remote_oid=""
				fi
			fi
			if [ -n "$remote_oid" ]; then
				if ! git cat-file -e "$remote_oid^{commit}" 2>/dev/null; then
					printf 'TASK_REMOTE=indeterminate\n'
					printf 'TASK_REMOTE_REASON=remote commit %s is not available locally\n' "$remote_oid"
				elif git merge-base --is-ancestor "$remote_oid" "$HEAD_OID" 2>/dev/null; then
					printf 'TASK_REMOTE=ahead\n'
				elif git merge-base --is-ancestor "$HEAD_OID" "$remote_oid" 2>/dev/null; then
					printf 'TASK_REMOTE=behind\n'
				elif git merge-base "$remote_oid" "$HEAD_OID" >/dev/null 2>&1; then
					printf 'TASK_REMOTE=diverged\n'
				else
					printf 'TASK_REMOTE=indeterminate\n'
					if [ "$SHALLOW" = "true" ]; then
						printf 'TASK_REMOTE_REASON=no common ancestor found with remote %s in shallow repository\n' "$TASK_BRANCH"
					else
						printf 'TASK_REMOTE_REASON=no common ancestor found with remote %s\n' "$TASK_BRANCH"
					fi
				fi
			fi
		fi
	else
		reason=$(single_line "$ls_out")
		[ -n "$reason" ] || reason="git ls-remote failed for refs/heads/$TASK_BRANCH"
		printf 'TASK_REMOTE=indeterminate\n'
		printf 'TASK_REMOTE_REASON=%s\n' "$reason"
	fi
fi

if [ -n "$BASE_BRANCH" ]; then
	if [ -z "$HEAD_OID" ]; then
		printf 'BASE_SYNC=indeterminate\n'
		printf 'BASE_SYNC_REASON=HEAD does not resolve to a commit\n'
	elif fetch_out=$(git fetch --no-tags --quiet origin "refs/heads/$BASE_BRANCH" 2>&1); then
		base_oid=$(git rev-parse --verify FETCH_HEAD 2>/dev/null || true)
		if [ -z "$base_oid" ]; then
			printf 'BASE_SYNC=indeterminate\n'
			printf 'BASE_SYNC_REASON=could not resolve FETCH_HEAD after fetching %s\n' "$BASE_BRANCH"
		else
			printf 'BASE_OID=%s\n' "$base_oid"
			if [ "$base_oid" = "$HEAD_OID" ] || git merge-base --is-ancestor "$base_oid" "$HEAD_OID" 2>/dev/null; then
				printf 'BASE_SYNC=in_sync\n'
			else
				merge_base=$(git merge-base "$base_oid" "$HEAD_OID" 2>/dev/null || true)
				if [ -z "$merge_base" ]; then
					printf 'BASE_SYNC=indeterminate\n'
					if [ "$SHALLOW" = "true" ]; then
						printf 'BASE_SYNC_REASON=no common ancestor found with %s in shallow repository\n' "$BASE_BRANCH"
					else
						printf 'BASE_SYNC_REASON=no common ancestor found between HEAD and %s\n' "$BASE_BRANCH"
					fi
				else
					printf 'BASE_SYNC=moved\n'
					printf 'MERGE_BASE=%s\n' "$merge_base"
					git diff --name-only "$merge_base..$base_oid" |
						while IFS= read -r changed; do
							[ -n "$changed" ] && printf 'CHANGED_FILE=%s\n' "$changed"
						done
				fi
			fi
		fi
	else
		reason=$(single_line "$fetch_out")
		[ -n "$reason" ] || reason="git fetch failed for refs/heads/$BASE_BRANCH"
		printf 'BASE_SYNC=indeterminate\n'
		printf 'BASE_SYNC_REASON=%s\n' "$reason"
	fi
fi

exit 0
