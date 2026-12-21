#!/bin/sh
# test-wf.sh: end-to-end tests of .agents/wf.sh in throwaway repositories.
# Usage: sh scripts/test-wf.sh [<shell>]   (the shell that runs wf.sh: sh, dash, bash ...)
set -eu

SH=${1:-sh}
KIT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf -- "$TMP"' 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid
export GIT_CONFIG_NOSYSTEM=1 HOME="$TMP/home"
mkdir -p "$HOME"

FAILED=0
pass() { printf 'PASS: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1"; FAILED=1; }
check() { # check <name> <command...>: the command must succeed
	n=$1; shift
	if "$@" >/dev/null 2>&1; then pass "$n"; else fail "$n"; fi
}
refuse() { # refuse <name> <expected text> <wf args...>: wf must fail and print the text
	n=$1 want=$2; shift 2
	if out=$($SH .agents/wf.sh "$@" 2>&1); then fail "$n (succeeded)"; return; fi
	case $out in *"$want"*) pass "$n" ;; *) fail "$n (output: $out)" ;; esac
}
wf() { $SH .agents/wf.sh "$@"; }
phase() { sed -n 's/^phase=//p' "$(ls -d docs/tasks/*/ | tail -n 1)status"; }
has() { case $1 in *"$2"*) return 0 ;; *) return 1 ;; esac; }

# new_repo <name>: a project with a bare origin, wf.sh, a check script and one program.
new_repo() {
	git init -q --bare "$TMP/$1.git"
	git -C "$TMP/$1.git" symbolic-ref HEAD refs/heads/main
	git init -q "$TMP/$1"
	cd "$TMP/$1"
	git symbolic-ref HEAD refs/heads/main
	mkdir -p .agents scripts
	cp "$KIT/.agents/wf.sh" .agents/wf.sh
	printf '#!/bin/sh\nset -eu\nsh .agents/wf.sh check\n[ ! -f BROKEN ] || { echo "project check failed" >&2; exit 1; }\n' > scripts/check.sh
	printf '#!/bin/sh\necho hello\n' > app.sh
	git add -A && git commit -q -m init
	git remote add origin "$TMP/$1.git"
	git push -q -u origin main
	git remote set-head origin main
}

write_research() {
	d=$(ls -d docs/tasks/*/ | tail -n 1)
	printf '# Research\n\n## Request\n\nMake app.sh greet by name.\n\n## Findings\n\n`app.sh` prints a fixed greeting.\nNobody else calls it.\n' > "${d}research.md"
}
write_plan() { # write_plan [<extra criterion line>]
	d=$(ls -d docs/tasks/*/ | tail -n 1)
	printf '# Plan\n\n## Changes\n\napp.sh takes a name.\n\n## Acceptance criteria\n\n- AC-1: running `sh app.sh Ann` prints `hello Ann`\n%s\n## Risks and out of scope\n\nNone.\n' "${1:-}" > "${d}plan.md"
}
implement_code() { printf '#!/bin/sh\necho "hello ${1:-}"\n' > app.sh; git add app.sh; git commit -q -m "greet by name"; }
fill_verify() { # fill_verify <verdict> <AC-1 result> [<extra row>]
	d=$(ls -d docs/tasks/*/ | tail -n 1)
	printf '# Verify\n\nStarted with: Verify task x: run "sh .agents/wf.sh next x" and follow it as the verifier.\n\n| AC | What was run | What was seen | Result |\n|---|---|---|---|\n| AC-1 | `sh app.sh Ann \\| cat` | hello Ann | %s |\n%s\nVerdict: %s\n' "$2" "${3:-}" "$1" > "${d}verify.md"
}

# ---------------------------------------------------------------------------
# Human mode, every gate on the way.
# ---------------------------------------------------------------------------
new_repo human
out=$(wf next)
check "next without a task says how to start" has "$out" "next: sh .agents/wf.sh new"
refuse "new needs a slug" "short slug" new "Bad Slug"
out=$(wf new greet-by-name)
check "new on the default branch creates task/<id>" has "$(git rev-parse --abbrev-ref HEAD)" "task/"
check "output starts with the wf line" has "$(echo "$out" | sed -n 1p)" "wf: task="
check "output ends with a next line" has "$(echo "$out" | tail -n 1)" "next: sh .agents/wf.sh done"
WORDS_RESEARCH=$(echo "$out" | wc -w)
refuse "research refuses the empty skeleton" "empty skeleton" done
d=$(ls -d docs/tasks/*/ | tail -n 1)
printf '# Research\n\n## Findings\n\nThe greeting is fixed.\nIt has no options.\nIt is short.\n' > "${d}research.md"
refuse "research refuses findings that cite no existing file" "cites no existing file" done
write_research
echo x >> app.sh
refuse "research refuses code changes" "research changes no code" done
git checkout -q app.sh
out=$(wf done)
check "research done moves to plan" [ "$(phase)" = plan ]
WORDS_PLAN=$(echo "$out" | wc -w)
refuse "plan refuses no criteria" "no '- AC-N" done
d=$(ls -d docs/tasks/*/ | tail -n 1)
printf '# Plan\n\n## Acceptance criteria\n\n- AC-1: <doing X> shows <Y>\n' > "${d}plan.md"
refuse "plan refuses the example criterion" "example criterion" done
write_plan "- AC-1: duplicate"
refuse "plan refuses duplicate ids" "duplicate criterion ids" done
write_plan
out=$(wf done)
check "plan done moves to approval" [ "$(phase)" = approval ]
check "approval stops for the person" has "$out" "STOP: wait for the person to approve"
WORDS_APPROVAL=$(echo "$out" | wc -w)
refuse "done cannot pass approval" "waiting for the person's approval" done
refuse "approve needs who and their words" "record who approved" approve --by Ann
refuse "approve --auto needs recorded autonomy" "no autonomy is recorded" approve --auto
out=$(wf approve --by Ann --quote "Looks good, go ahead")
check "approve moves to implement" [ "$(phase)" = implement ]
check "approval records the person's words" grep -q '^approval=Looks good, go ahead$' "${d}status"
WORDS_IMPLEMENT=$(echo "$out" | wc -w)
refuse "implement refuses without code changes" "no changes outside" done
echo 'echo "hello ${1:-}"' >> app.sh
refuse "implement refuses uncommitted changes" "commit your changes first" done
git checkout -q app.sh
implement_code
touch BROKEN; git add BROKEN; git commit -q -m broken
refuse "implement refuses failing project checks" "project checks fail" done
git rm -q BROKEN; git commit -q -m fixed
out=$(wf done)
check "implement done moves to verify" [ "$(phase)" = verify ]
id=$(basename "$d")
check "verify prints the exact start message" has "$out" "Verify task $id: run \"sh .agents/wf.sh next $id\" and follow it as the verifier."
WORDS_VERIFY=$(echo "$out" | wc -w)
check "the verify skeleton has one row per criterion" grep -q '^| AC-1 | | | |$' "${d}verify.md"
echo x >> app.sh
refuse "the verifier cannot change code" "changes nothing but" done
git checkout -q app.sh
refuse "an unfilled report is refused" "Started with" done
fill_verify PASS PASS
sed 's/`sh app.sh Ann \\| cat`/ran it/' "${d}verify.md" > "$TMP/v" && cat "$TMP/v" > "${d}verify.md"
refuse "a row must name the command run" "name the command you ran" done
fill_verify PASS HUMAN
refuse "HUMAN only where the plan says so" "HUMAN only for criteria" done
fill_verify PASS FAIL
refuse "a PASS verdict with FAIL rows is refused" "Verdict PASS with FAIL rows" done
fill_verify PASS PASS
out=$(wf done)
check "a passing report verifies the task" [ "$(phase)" = verified ]
WORDS_VERIFIED=$(echo "$out" | wc -w)
check "the human finish step has no STOP line" sh -c '! printf "%s\n" "$1" | grep -q "^STOP:"' sh "$out"
r=$(echo "$out" | grep -n 'Mark the pull request ready' | cut -d: -f1)
t=$(echo "$out" | grep -n 'Report the verdict' | cut -d: -f1)
check "the human finish step marks ready before reporting" [ "${r:-99}" -lt "${t:-0}" ]
check "check passes on a verified task" wf check
check "the task branch was pushed" git -C "$TMP/human.git" rev-parse --verify --quiet "refs/heads/task/$id"

# Hand edits are caught by check.
cp "${d}status" "$TMP/status.bak"
sed 's/^mode=human/mode=auto/' "$TMP/status.bak" > "${d}status"
refuse "check refuses autonomy without the person's words" "without the person's recorded words" check
sed 's/^approved_by=Ann/approved_by=self/' "$TMP/status.bak" > "${d}status"
refuse "check refuses self-approval in human mode" "self-approval without recorded autonomy" check
cp "$TMP/status.bak" "${d}status"
printf '\nMore text.\n' >> "${d}plan.md"
refuse "check notices a plan edited after approval" "changed after approval" check
git checkout -q -- "${d}plan.md"

# Reverify after a failed platform check.
out=$(wf reverify)
check "reverify reopens implementation" [ "$(phase)" = implement ]
refuse "reverify needs a code change before done" "since the task came back" done

# Legacy task folders are ignored.
mkdir -p docs/tasks/20200101-legacy
printf 'schema: "2"\nstatus: "draft"\n' > docs/tasks/20200101-legacy/task.yaml
out=$(wf check 2>&1 || true)
check "check ignores folders without a status file" has "$out" "(1 tasks)"
rm -rf docs/tasks/20200101-legacy

# ---------------------------------------------------------------------------
# Failure route and repair limit, on a host-assigned branch.
# ---------------------------------------------------------------------------
new_repo fails
git checkout -q -b claude/assigned
wf new greet >/dev/null
check "new keeps a host-assigned branch" [ "$(git rev-parse --abbrev-ref HEAD)" = claude/assigned ]
check "the task records the host-assigned branch" grep -q '^branch=claude/assigned$' docs/tasks/*/status
refuse "new refuses a second open task on the branch" "still open on branch" new other
write_research; wf done >/dev/null; write_plan; wf done >/dev/null
wf approve --by Ann --quote "yes" >/dev/null
implement_code; wf done >/dev/null
d=$(ls -d docs/tasks/*/ | tail -n 1)
fill_verify FAIL FAIL
out=$(wf done)
check "a failed report goes back to implement" [ "$(phase)" = implement ]
check "the failed report is kept" [ -f "${d}verify-fail-1.md" ]
check "implement names the failed report" has "$out" "verify-fail-1.md"
refuse "a repair needs a code change" "since the task came back" done
printf '# fix 1\n' >> app.sh; git commit -q -am fix1; wf done >/dev/null
fill_verify FAIL FAIL; wf done >/dev/null
printf '# fix 2\n' >> app.sh; git commit -q -am fix2; wf done >/dev/null
fill_verify FAIL FAIL
out=$(wf done)
check "the third failure blocks the task" [ "$(phase)" = blocked ]
check "blocked stops for the person" has "$out" "STOP: report the failing criteria"
WORDS_BLOCKED=$(echo "$out" | wc -w)
check "three failed reports are kept" [ -f "${d}verify-fail-3.md" ]
check "check accepts a blocked task" wf check
wf replan --reason "the person changed the scope" >/dev/null
check "replan returns to planning" [ "$(phase)" = plan ]
check "replan clears the approval and the failures" sh -c 'grep -q "^approved_by=$" "$1" && grep -q "^failures=0$" "$1"' sh "${d}status"
check "replan records why" grep -q 'the person changed the scope' "${d}research.md"

# status sees open work on other branches.
git push -q origin claude/assigned
git checkout -q main
git branch -q -D claude/assigned
out=$(wf status)
check "status lists open tasks on remote branches" has "$out" "branch=claude/assigned"

# ---------------------------------------------------------------------------
# Handoff: another session, tool or machine continues the task from a fresh clone.
# ---------------------------------------------------------------------------
new_repo handoff
wf new greet >/dev/null; write_research; wf done >/dev/null
id=$(basename "$(ls -d docs/tasks/*/)")
git clone -q "$TMP/handoff.git" "$TMP/handoff-b"; cd "$TMP/handoff-b"
out=$(wf next)
check "next on the default branch lists the open task" has "$out" "task=$id phase=plan"
check "next says how to continue it" has "$out" "To continue it: git checkout task/$id && sh .agents/wf.sh next"
refuse "next <id> names the branch the task is on" "is on branch task/$id" next "$id"
check "next <id> prints nothing after that error" sh -c '[ "$($1 .agents/wf.sh next "$2" 2>&1 | wc -l)" -eq 1 ]' sh "$SH" "$id"
git checkout -q "task/$id"
out=$(wf next)
check "after switching, next gives the current step" has "$out" "PLAN:"
write_plan; wf done >/dev/null
check "the other clone records the step" test "$(phase)" = approval
cd "$TMP/handoff"; git pull -q
check "the first clone sees that step" test "$(phase)" = approval

# ---------------------------------------------------------------------------
# Autonomous mode.
# ---------------------------------------------------------------------------
new_repo auto
wf new greet >/dev/null
refuse "autonomy needs the person's words" "record the person's own words" autonomy --by Ann
wf autonomy --by Ann --quote "Run it to the end and merge it if it passes" --merge >/dev/null
check "autonomy records the mode and merge permission" sh -c 'grep -q "^mode=auto$" docs/tasks/*/status && grep -q "^merge=yes$" docs/tasks/*/status'
write_research; wf done >/dev/null; write_plan
out=$(wf done)
check "autonomous approval is self-approval" has "$out" "next: sh .agents/wf.sh approve --auto"
check "autonomous approval does not stop" sh -c '! printf "%s\n" "$1" | grep -q "^STOP:"' sh "$out"
wf approve --auto >/dev/null
check "self-approval names who granted autonomy" grep -q '^approved_by=self (autonomy granted by Ann)$' docs/tasks/*/status
implement_code; wf done >/dev/null; fill_verify PASS PASS
out=$(wf done)
check "recorded merge permission allows merging after checks" has "$out" "Merge permission is recorded"
check "check passes on an autonomous task" wf check

# ---------------------------------------------------------------------------
# Size budget: what agents read stays small.
# ---------------------------------------------------------------------------
block_words=$(awk '/rpi-kit:begin read-first/ { on = 1; next } /rpi-kit:end read-first/ { on = 0 } on' "$KIT/seeds/AGENTS.md" | wc -w)
check "the always-read block is at most 300 words ($block_words)" [ "$block_words" -le 300 ]
for g in RESEARCH PLAN APPROVAL IMPLEMENT VERIFY VERIFIED BLOCKED; do
	eval "w=\$WORDS_$g"
	check "the $g guide is at most 220 words ($w)" [ "$w" -le 220 ]
done
check "version prints the kit version" has "$(wf version)" "agent-scaffold-kit $(sed -n 's/^WF_VERSION=//p' "$KIT/.agents/wf.sh")"

if [ "$FAILED" -ne 0 ]; then printf 'wf-test: FAIL\n'; exit 1; fi
printf 'wf-test: OK\n'
