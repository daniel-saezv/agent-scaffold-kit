#!/bin/sh
# perf.sh: run time and process starts of one rpi-check.sh.
# Usage: sh docs/tasks/20261221-simple-workflow/perf.sh [--ref <git-ref> | <checker-file>]
#   --ref REF     time scripts/rpi-check.sh as committed at REF (for example origin/main)
#   checker-file  time this file (default: scripts/rpi-check.sh in the working tree)
# The data is fixed: an export of DATA_REF (default 5ecb6a2, 27 task folders
# including _template) plus 100 copies of one verified task folder with new
# IDs, 127 task folders in total. Reports the median wall time of RUNS runs
# (default 5) on that copy, and execve counts (successful calls only) with
# strace where available, on the copy and on the repository working tree.
# Task-local; needs git and GNU date. Time both checkers back to back on an
# otherwise idle machine: concurrent load moves the times.
set -eu
REPO=$(git rev-parse --show-toplevel)
DATA_REF=${DATA_REF:-5ecb6a2}
COPY_SRC=docs/tasks/20261221-template-without-verify
RUNS=${RUNS:-5}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

if [ "${1:-}" = --ref ]; then
	[ -n "${2:-}" ] || { echo "usage: perf.sh [--ref <git-ref> | <checker-file>]" >&2; exit 2; }
	git -C "$REPO" show "$2:scripts/rpi-check.sh" > "$TMP/rpi-check.sh"
	LABEL="$2 ($(git -C "$REPO" rev-parse --short=7 "$2"))"
	CHECKER=$TMP/rpi-check.sh
else
	CHECKER=${1:-$REPO/scripts/rpi-check.sh}
	LABEL=$CHECKER
fi

DATA=$TMP/data
mkdir "$DATA"
git -C "$REPO" archive "$DATA_REF" | tar -x -C "$DATA"
i=1
while [ "$i" -le 100 ]; do
	id=$(printf '20261221-perf-copy-%03d' "$i")
	cp -R "$DATA/$COPY_SRC" "$DATA/docs/tasks/$id"
	sed -i "s/^id: .*/id: \"$id\"/" "$DATA/docs/tasks/$id/task.yaml"
	i=$((i + 1))
done
FOLDERS=$(find "$DATA/docs/tasks" -mindepth 1 -maxdepth 1 -type d | wc -l)

rc=0
sh "$CHECKER" "$DATA" > /dev/null 2>&1 || rc=$?
times=
i=1
while [ "$i" -le "$RUNS" ]; do
	t0=$(date +%s%N)
	sh "$CHECKER" "$DATA" > /dev/null 2>&1 || :
	t1=$(date +%s%N)
	times="$times $(( (t1 - t0) / 1000000 ))"
	i=$((i + 1))
done
MEDIAN=$(printf '%s\n' $times | sort -n | awk '{a[NR] = $1} END {print (NR % 2) ? a[(NR + 1) / 2] : (a[NR / 2] + a[NR / 2 + 1]) / 2}')

printf 'checker: %s\n' "$LABEL"
printf 'data: %s task folders (export of %s plus 100 copies)\n' "$FOLDERS" "$DATA_REF"
printf 'exit status on data: %s\n' "$rc"
printf 'runs (ms):%s\n' "$times"
printf 'median time (ms): %s\n' "$MEDIAN"
if command -v strace > /dev/null 2>&1; then
	for target in "$DATA" "$REPO"; do
		n=$(strace -f -e trace=execve -o "$TMP/strace" sh "$CHECKER" "$target" > /dev/null 2>&1; grep 'execve(' "$TMP/strace" | grep -vc ' = -1 ')
		case $target in "$DATA") name=data ;; *) name=repository ;; esac
		printf 'execve (%s): %s\n' "$name" "$n"
	done
else
	printf 'execve: strace not available\n'
fi
