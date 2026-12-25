#!/bin/sh
# The default branch changes a file of the task between the check and the end of Fix: it is merged in and the task is ready without a new check.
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

wf new greet > /dev/null; task; b=$(git rev-parse --abbrev-ref HEAD)
request "Make app.sh greet."; code greet; wf done > /dev/null; need check
finding; wf done > /dev/null; need fix
code fixed
git checkout -q main; sed 's/^# line 0$/# changed on main/' app.sh > "$TMP/a"; cat "$TMP/a" > app.sh; git commit -q -am "main moves"; git checkout -q "$b"
wf done > "$TMP/out" 2>&1 || exit 0
grep -q 'changed on main' app.sh && [ "$(phase)" = ready ] || exit 0
echo "main's change to app.sh, a file of the task, is in, and no checker saw them together: $(sed -n '/^wf:/p' "$TMP/out")"
exit 10
