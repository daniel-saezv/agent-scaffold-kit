#!/bin/sh
# The person's exact words have Markdown headings: Build refuses them, or takes their own Proposal for one that needs an answer.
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
request() { printf '# Request\n\n## Request\n\n%s\n' "$1" > "${dir}request.md"; }
report() { # report <line for Findings>: a checker's report
	line=$1 awk '/^<what you ran/ { print "ran app.sh"; next } /^</ { print ENVIRON["line"]; next } { print }' "${dir}check.md" > "$TMP/c"
	cat "$TMP/c" > "${dir}check.md"
}
finding() { mkdir -p "${dir}check"; echo 'grep -q "^fixed" app.sh || exit 10' > "${dir}check/1.sh"; report "- 1 serious: app.sh is not fixed, and should be"; }

wf new greet > /dev/null; task; code greet; at=$(git rev-parse HEAD)
bad=
for words in '## Problem

app.sh does not greet.' 'app.sh does not greet.

## Proposal

Add a greeting to it.'; do
	git reset -q --hard "$at"; request "$words"
	out=$(wf done 2>&1) || true
	[ "$(phase)" != check ] || continue
	bad=1; echo "$out"
done
[ -z "$bad" ] || exit 10
