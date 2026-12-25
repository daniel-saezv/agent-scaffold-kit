#!/bin/sh
# A verified 0.10.0 task with a HUMAN row and permission to merge: next says to merge it, and no longer that a person must check that row first.
# Runs .agents/wf.sh of this repository on a throwaway project. Exits 10 if the defect shows, else 0.
set -eu
KIT=$(pwd)
TMP=$(mktemp -d)
trap 'rm -rf -- "$TMP"' 0
export HOME="$TMP" GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
mkdir -p "$TMP/p/.agents" "$TMP/p/scripts"
cd "$TMP/p"
git init -q .
git symbolic-ref HEAD refs/heads/main
cp "$KIT/.agents/wf.sh" .agents/wf.sh
printf '#!/bin/sh\nexec sh .agents/wf.sh check\n' > scripts/check.sh
i=0; while [ $i -lt 40 ]; do echo "# line $i"; i=$((i + 1)); done > app.sh
git add -A; git commit -q -m init
wf() { sh .agents/wf.sh "$@"; }
code() { echo "$1" >> app.sh; git commit -q -m "$1" -- app.sh; }
task() { dir=$(ls -d docs/tasks/*/ | tail -n 1); }
phase() { sed -n 's/^phase=//p' "${dir}status"; }
need() { [ "$(phase)" = "$1" ] || { echo "the set-up failed: the phase is $(phase), not $1"; exit 1; }; }

git checkout -q -b task/20260101-old
dir=docs/tasks/20260101-old/; mkdir -p "$dir"
code change
printf '# Plan\n\n## Acceptance criteria\n\n- AC-1: running it shows x\n- AC-2: HUMAN (needs a real phone): the phone rings\n' > "${dir}plan.md"
echo '# Research' > "${dir}research.md"
printf '# Verify\n\nStarted with: x\n\n| AC | What was run | What was seen | Result |\n|---|---|---|---|\n| AC-1 | `sh app.sh` | x | PASS |\n| AC-2 | `none` | cannot be seen here | HUMAN |\n\nVerdict: PASS\n' > "${dir}verify.md"
printf 'phase=verified\nmode=auto\nmerge=yes\nbase=main\nbranch=task/20260101-old\nstarted=2026-01-01T00:00Z\napproved_by=self (autonomy granted by Ann)\napproved_at=2026-01-01T00:00Z\napproval=(approved under the recorded autonomy)\nplan_sha=x\nautonomy_by=Ann\nautonomy=run it and merge\npath=\nsmall=\nfailures=0\nfail_at=\nverify_from=%s\n' "$(git rev-parse HEAD)" > "${dir}status"
git add -A; git commit -q -m verified
out=$(wf next)
echo "$out" | grep -q '^wf: task=20260101-old phase=verified' || { echo "$out"; exit 1; }
echo "$out" | grep -q '^next: merge' || exit 0
! echo "$out" | grep -v '^wf:' | grep -qi human || exit 0
echo "$out" | grep -i merge
exit 10
