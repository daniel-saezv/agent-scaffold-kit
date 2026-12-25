#!/bin/sh
# The person answers a proposal by granting autonomy: the tool records it and still says to wait for the person.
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
request "Make app.sh better."
printf '\n## Proposal\n\nWill change: it greets.\nWill not change: nothing else.\nYou decide: which word? I propose hello.\n' >> "${dir}request.md"
wf ask > /dev/null; need ask
out=$(wf autonomy --by Ann --quote "Decide it all yourself and run it on your own")
echo "$out" | grep -q '^wf: .*mode=auto' || { echo "$out"; exit 1; }
echo "$out" | grep '^STOP:' || exit 0
exit 10
