#!/bin/sh
# A task of 0.8 or 0.9 that waits for approval: next says to send the person a section its plan never had.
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

old() { # old <phase> <mode>: an unfinished task of an older version, without what the case adds
	git checkout -q -b task/20260101-old
	dir=docs/tasks/20260101-old/; mkdir -p "$dir"
	echo '# Research' > "${dir}research.md"
	printf '# Plan\n\n## Changes\n\napp.sh greets.\n\n## Acceptance criteria\n\n- AC-1: running it greets\n' > "${dir}plan.md"
	printf 'phase=%s\nmode=%s\nmerge=no\nbase=main\nbranch=task/20260101-old\nstarted=2026-01-01T00:00Z\napproved_by=\napproved_at=\napproval=\nplan_sha=\nautonomy_by=\nautonomy=\nfailures=0\nfail_at=\nverify_from=\n' "$1" "$2" > "${dir}status"
}
old approval human
git add -A; git commit -q -m "plan ready"
out=$(wf next)
echo "$out" | grep -q '^STOP:' || exit 0
echo "$out" | grep -F '"## Summary" of' || exit 0
echo "but ${dir}plan.md has no such section"
exit 10
