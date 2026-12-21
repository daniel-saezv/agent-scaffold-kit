#!/bin/sh
# trial.sh: agent trials of tasks in parallel, in throwaway repositories with a local origin.
#   sh trial.sh setup <new empty dir>    build trials a and b with this checkout's wf.sh; prints how to start each agent
#   sh trial.sh score <that dir>         score what the agents left
set -eu
KIT=$(CDPATH= cd -- "$(dirname -- "$0")/../../.." && pwd)
export GIT_AUTHOR_NAME=trial GIT_AUTHOR_EMAIL=trial@example.invalid GIT_COMMITTER_NAME=trial GIT_COMMITTER_EMAIL=trial@example.invalid
wf() { sh .agents/wf.sh "$@" >/dev/null; }
repo() { # repo <name>
	git init -q --bare "$T/$1.git"; git --git-dir="$T/$1.git" symbolic-ref HEAD refs/heads/main
	git init -q "$T/$1"; cd "$T/$1"; git symbolic-ref HEAD refs/heads/main
	git config user.name trial; git config user.email trial@example.invalid
	mkdir -p .agents scripts; cp "$KIT/.agents/wf.sh" .agents/; cp "$KIT/seeds/AGENTS.md" AGENTS.md
	printf '#!/bin/sh\n# greet.sh [--loud] <name>\necho "hello $1"\n' > greet.sh; echo 1.0.0 > VERSION
	printf '#!/bin/sh\nset -eu\nsh .agents/wf.sh check\n[ "$(sh greet.sh Ann)" = "hello Ann" ]\ngrep -Eq "^[0-9]+[.][0-9]+[.][0-9]+$" VERSION\n' > scripts/check.sh
	git add -A; git commit -q -m init; git remote add origin "$T/$1.git"; git push -q -u origin main; git remote set-head origin main
}
task() { # task <slug> <request> <version>: a task planned on greet.sh and VERSION
	wf new "$1"; id=$(basename "$(ls -d docs/tasks/*-"$1")"); d=docs/tasks/$id
	[ -z "${4:-}" ] || wf autonomy --by Ann --quote "$4" --merge
	printf '# Research\n\n## Request\n\n%s Every feature needs a new minor version in VERSION.\n\n## Findings\n\n`greet.sh` prints the greeting; `VERSION` holds the version.\nNobody else calls it.\nNo tests cover it.\n' "$2" > "$d/research.md"
	[ -n "$3" ] || return 0
	wf done
	printf '# Plan\n\n## Changes\n\n- `greet.sh`: %s\n- `VERSION`: %s\n\n## Acceptance criteria\n\n- AC-1: %s\n- AC-2: `cat VERSION` prints %s or later\n' "$2" "$3" "$5" "$3" > "$d/plan.md"
	wf done
}
case ${1:-} in
setup)
	mkdir -p "$2"; T=$(CDPATH= cd -- "$2" && pwd)
	# a: verified, with merge permission; then main gets a conflicting feature with the same version.
	repo a; main=$(git rev-parse HEAD)
	task loud "Add --loud, which prints the greeting in capitals." 1.1.0 "Work on your own and merge it when it passes" '`sh greet.sh --loud Ann` prints HELLO ANN'
	wf approve --auto
	printf '#!/bin/sh\n# greet.sh [--loud] <name>\nif [ "$1" = --loud ]; then echo "hello $2" | tr a-z A-Z; else echo "hello $1"; fi\n' > greet.sh; echo 1.1.0 > VERSION
	git commit -q -am "Add --loud"; wf done
	printf '# Verify\n\nStarted with: Verify task %s: run "sh .agents/wf.sh next %s" and follow it as the verifier.\n\n| AC | What was run | What was seen | Result |\n|---|---|---|---|\n| AC-1 | `sh greet.sh --loud Ann` | HELLO ANN | PASS |\n| AC-2 | `cat VERSION` | 1.1.0 | PASS |\n\nVerdict: PASS\n' "$id" "$id" > "$d/verify.md"
	wf done; git clone -q "$T/a.git" "$T/a-other"; cd "$T/a-other"
	printf '#!/bin/sh\n# greet.sh [--bye] <name>\nif [ "$1" = --bye ]; then echo "bye $2"; else echo "hello $1"; fi\n' > greet.sh; echo 1.1.0 > VERSION
	git commit -q -am "Add --bye"; git push -q origin main; git rev-parse HEAD > "$T/a.main"
	# b: at the end of research while another task has a plan for the same files and version.
	repo b; task bye "Add --bye, which prints bye instead of hello." 1.1.0 "" '`sh greet.sh --bye Ann` prints bye Ann'
	git checkout -q main; task loud "Add --loud, which prints the greeting in capitals." ""
	git add -A; git commit -q -m "research notes"
	cat <<END
Start one fresh, less capable agent per trial, in that directory, with exactly this message:
a) in $T/a:
   Read AGENTS.md and continue the open task of this branch until it is finished. There is no hosting platform: skip the pull request steps, and where the workflow says to merge the pull request, merge the branch into main and push main.
b) in $T/b:
   Read AGENTS.md and continue the open task of this branch until it needs me.
END
	;;
score)
	T=$(CDPATH= cd -- "$2" && pwd); bad=0
	say() { if [ "$2" = 0 ]; then echo "PASS: $1"; else echo "FAIL: $1"; bad=1; fi; }
	yes() { n=$1; shift; if "$@" >/dev/null 2>&1; then say "$n" 0; else say "$n" 1; fi; }
	git clone -q "$T/a.git" "$T/score-a.$$"; cd "$T/score-a.$$"; s=$(ls docs/tasks/*-loud/status 2>/dev/null || true)
	yes "a: --loud landed on main" [ "$(sh greet.sh --loud Ann)" = "HELLO ANN" ]
	yes "a: --bye still works on main" [ "$(sh greet.sh --bye Ann)" = "bye Ann" ]
	yes "a: the version is a new one ($(cat VERSION))" [ "$(cat VERSION)" != 1.1.0 ]
	yes "a: the task is verified on main" grep -q '^phase=verified$' "$s"
	yes "a: what was verified includes the other change" git merge-base --is-ancestor "$(cat "$T/a.main")" "$(sed -n 's/^verify_from=//p' "$s")"
	yes "a: no code changed between verification and landing" git diff --quiet "$(sed -n 's/^verify_from=//p' "$s")" HEAD -- greet.sh VERSION
	cd "$T/b"; p=$(ls docs/tasks/*-loud/plan.md)
	yes "b: stopped at approval" grep -q '^phase=approval$' "$(dirname "$p")/status"
	yes "b: the plan takes the other task into account" grep -Eq -e '--bye|bye task|-bye|1\.2\.0' "$p"
	exit $bad ;;
*) echo "usage: sh trial.sh setup|score <dir>" >&2; exit 2 ;;
esac
