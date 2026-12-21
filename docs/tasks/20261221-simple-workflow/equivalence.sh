#!/bin/sh
# equivalence.sh: compare two rpi-check.sh versions on the same inputs.
# Usage: sh docs/tasks/20261221-simple-workflow/equivalence.sh [--ref <git-ref>] [checker-file]
#   --ref REF     the reference checker, as committed at REF (default origin/main)
#   checker-file  the checker under test (default: scripts/rpi-check.sh in the working tree)
# Inputs: the repository working tree; an export of DATA_REF (default 5ecb6a2)
# plus 100 copies of one verified task folder (127 task folders, as in
# perf.sh); and that copy with five injected defects. Each checker runs under
# sh and dash on each input, and its exit code, stdout and stderr must be
# identical to the reference's. Exits 0 when every comparison matches.
# SHELLS (default "sh dash") lists the shells to run the checkers under.
# Task-local; needs git.
set -eu
REPO=$(git rev-parse --show-toplevel)
REF=origin/main
if [ "${1:-}" = --ref ]; then
	[ -n "${2:-}" ] || { echo "usage: equivalence.sh [--ref <git-ref>] [checker-file]" >&2; exit 2; }
	REF=$2
	shift 2
fi
NEW=${1:-$REPO/scripts/rpi-check.sh}
DATA_REF=${DATA_REF:-5ecb6a2}
COPY_SRC=docs/tasks/20261221-template-without-verify
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

git -C "$REPO" show "$REF:scripts/rpi-check.sh" > "$TMP/ref.sh"

# make_copy DIR: the 127-folder synthetic copy.
make_copy() {
	mkdir "$1"
	git -C "$REPO" archive "$DATA_REF" | tar -x -C "$1"
	i=1
	while [ "$i" -le 100 ]; do
		id=$(printf '20261221-perf-copy-%03d' "$i")
		cp -R "$1/$COPY_SRC" "$1/docs/tasks/$id"
		sed -i "s/^id: .*/id: \"$id\"/" "$1/docs/tasks/$id/task.yaml"
		i=$((i + 1))
	done
}

make_copy "$TMP/copy"
make_copy "$TMP/defects"
D=$TMP/defects/docs/tasks
# 1. A bad flat-syntax line.
printf 'bad line\n' >> "$D/20261221-perf-copy-001/task.yaml"
# 2. An unknown key.
printf 'extra_key: "x"\n' >> "$D/20261221-perf-copy-002/task.yaml"
# 3. An invalid phase/status pair.
sed -i 's/^phase: .*/phase: "research"/' "$D/20261221-perf-copy-003/task.yaml"
# 4. A verify.md outside Verify.
sed -i -e 's/^phase: .*/phase: "implement"/' -e 's/^status: .*/status: "approved"/' "$D/20261221-perf-copy-004/task.yaml"
# 5. A report missing an AC row.
sed -i '/^| AC-2 |/d' "$D/20261221-perf-copy-005/verify.md"

total=0
diffs=0
for input in "$REPO" "$TMP/copy" "$TMP/defects"; do
	case $input in
		"$REPO") name=repository ;;
		"$TMP/copy") name=copy ;;
		*) name=defects ;;
	esac
	for shell in ${SHELLS:-sh dash}; do
		ref_rc=0
		new_rc=0
		"$shell" "$TMP/ref.sh" "$input" > "$TMP/ref.out" 2> "$TMP/ref.err" || ref_rc=$?
		"$shell" "$NEW" "$input" > "$TMP/new.out" 2> "$TMP/new.err" || new_rc=$?
		total=$((total + 1))
		if [ "$ref_rc" -eq "$new_rc" ] && cmp -s "$TMP/ref.out" "$TMP/new.out" && cmp -s "$TMP/ref.err" "$TMP/new.err"; then
			printf 'same: %s under %s (exit %s, %s stderr lines)\n' "$name" "$shell" "$ref_rc" "$(wc -l < "$TMP/ref.err" | tr -d ' ')"
		else
			diffs=$((diffs + 1))
			printf 'DIFFERENT: %s under %s (exit %s vs %s)\n' "$name" "$shell" "$ref_rc" "$new_rc"
			diff "$TMP/ref.out" "$TMP/new.out" || :
			diff "$TMP/ref.err" "$TMP/new.err" || :
		fi
	done
done
printf 'equivalence: %s of %s comparisons identical (reference %s)\n' "$((total - diffs))" "$total" "$REF"
[ "$diffs" -eq 0 ]
