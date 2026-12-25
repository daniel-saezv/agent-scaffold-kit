#!/bin/sh
# A finding that is not written exactly as asked, and has no script, is dropped: the task is ready.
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

wf new greet > /dev/null; task
request "Make app.sh greet."; code greet; wf done > /dev/null; need check
cp "${dir}check.md" "$TMP/empty"; at=$(git rev-parse HEAD); bad=
for f in "- serious: every saved file is lost" "1. serious: every saved file is lost" "- 1 Serious: every saved file is lost"; do
	git reset -q --hard "$at"; cp "$TMP/empty" "${dir}check.md"; report "$f"
	out=$(wf done 2>&1) || continue
	[ "$(phase)" = ready ] || continue
	bad=1; echo "reported: $f"; echo "$out" | grep -o 'that the check in .* found nothing' || true
done
[ -z "$bad" ] || exit 10
