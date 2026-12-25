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
q() { "$@" >/dev/null 2>&1 || true; } # a step whose effect a later check tests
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
	cp "${WF_SRC:-$KIT/.agents/wf.sh}" .agents/wf.sh
	printf '#!/bin/sh\nset -eu\nsh .agents/wf.sh check\n[ ! -f BROKEN ] || { echo "project check failed" >&2; exit 1; }\n' > scripts/check.sh
	printf '#!/bin/sh\necho hello\n' > app.sh
	git add -A && git commit -q -m init
	git remote add origin "$TMP/$1.git"
	git push -q -u origin main
	git remote set-head origin main
}

last() { ls -d docs/tasks/*/ | tail -n 1; }
write_request() { printf '# Request\n\n## Request\n\nMake `app.sh` greet by name.\n' > "$(last)request.md"; }
write_proposal() { printf '\n## Proposal\n\nWill change: the greeting names the person.\nWill not change: nothing else.\nYou decide: is "hello" right? I propose yes.\n' >> "$(last)request.md"; }
implement_code() { printf '#!/bin/sh\necho "hello ${1:-}"\n# %s\n' "${1:-}" > app.sh; git add app.sh; git commit -q -m "greet by name"; }
fixed_message() { t=$(basename "$(last)"); echo "Check task $t: run \"sh .agents/wf.sh next $t\" and follow it as the checker."; }
fill_check() { # fill_check [<number> <severity> <what>]: a checker's report, with one finding or none
	sed -e 's/^<what you ran.*/`sh app.sh Ann` with odd names/' -e "s/^<one line for each script.*/${1:+- $1 $2: $3}/" "$(last)check.md" > "$TMP/c"
	[ $# -gt 0 ] || echo none >> "$TMP/c"
	cat "$TMP/c" > "$(last)check.md"
}
finding() { # finding <number> [<severity>]: the greeting lacks "!", with its script
	mkdir -p "$(last)check"
	printf '#!/bin/sh\n[ "$(sh app.sh Ann | tail -c 2)" = "!" ] || { echo "no !"; exit 10; }\n' > "$(last)check/$1.sh"
	fill_check "$1" "${2:-serious}" "the greeting has no exclamation mark, and should"
}
fix_code() { printf '#!/bin/sh\necho "hello ${1:-}!"\n# %s\n' "${1:-}" > app.sh; git add app.sh; git commit -q -m "exclaim"; }
advance() { # advance <phase>: take the task of this clone there, one honest step at a time
	for step in 1 2 3 4; do
		case $(phase) in
		"$1") return 0 ;;
		build) write_request
			if [ "$1" = ask ]; then write_proposal; q wf ask; else implement_code "$step $1"; q wf done; fi ;;
		research|plan|implement|verify)
			[ -f "$(last)request.md" ] || printf '# Request\n\n## Request\n\nMake it greet.\n' > "$(last)request.md"
			grep -q 'by name' "$(last)request.md" || write_request
			implement_code "$step $1"; q wf done ;;
		ask|approval|blocked) q wf approve --by Ann --quote yes ;;
		check) if [ "$1" = fix ]; then finding 1; else fill_check; fi; q wf done ;;
		fix) fix_code "$step"; q wf done ;;
		esac
	done
	[ "$(phase)" = "$1" ]
}

# The steps of 0.10.0 and older, for tasks that an upgrade finds halfway.
advance_old() { # advance_old <phase>
	for step in 1 2 3 4 5 6; do
		d=$(last)
		case $(phase) in
		"$1") return 0 ;;
		research) printf '# Research\n\n## Request\n\nMake app.sh greet by name.\n\n## Why not small\n\nIn doubt about a.\n\n## Findings\n\n`app.sh` prints a fixed greeting.\nNobody else calls it.\n' > "${d}research.md"; q wf done ;;
		plan) printf '# Plan\n\n## Summary\n\nWill change: the greeting names the person.\nWill not change: nothing else.\nYou decide: nothing.\n\n## Changes\n\napp.sh takes a name.\n\n## Acceptance criteria\n\n- AC-1: running `sh app.sh Ann` prints `hello Ann`\n\n## Risks and out of scope\n\nNone.\n' > "${d}plan.md"; q wf done ;;
		approval) q wf approve --by Ann --quote yes ;;
		implement) implement_code "$step $1"; q wf done ;;
		verify) fill_verify "$([ "$1" = blocked ] && echo FAIL || echo PASS)"; q wf done ;;
		esac
	done
	[ "$(phase)" = "$1" ]
}
fill_verify() { # fill_verify <PASS or FAIL>
	t=$(basename "$(last)")
	printf '# Verify\n\nStarted with: %s\n\n| AC | What was run | What was seen | Result |\n|---|---|---|---|\n| AC-1 | `sh app.sh Ann` | hello Ann | %s |\n\nVerdict: %s\n' "Verify task $t: run \"sh .agents/wf.sh next $t\" and follow it as the verifier." "$1" "$1" > "$(last)verify.md"
}
at() { # at <phase> <name>: a repository <name> whose only task waits in <phase>
	src=$TMP/at-$1${WF_SRC:+-$(basename "$WF_SRC")}
	if [ ! -d "$src" ]; then
		new_repo "${src##*/}"; wf new greet >/dev/null; git push -q -u origin HEAD; q advance${WF_SRC:+_old} "$1"
	fi
	cp -R "$src" "$TMP/$2"; cp -R "$src.git" "$TMP/$2.git"
	cd "$TMP/$2"; git remote set-url origin "file://$TMP/$2.git"; id=$(basename "$(ls -d docs/tasks/*/)")
}
clone() { # clone <repository> <name> [<git clone options>]: another clone, on the task's branch if it can be found
	src=$1 dst=$TMP/$2; shift 2
	git clone -q "$@" "file://$TMP/$src.git" "$dst" 2>/dev/null; cd "$dst"
	q git checkout -q "task/$id"
}
unchanged() { # unchanged <branch> <commit>: neither this clone nor the remote moved it
	[ "$(git rev-parse "refs/heads/$1")" = "$2" ] && [ "$(git ls-remote origin "refs/heads/$1" | cut -f1)" = "$2" ]
}

# ---------------------------------------------------------------------------
# From the request to a ready task, every gate on the way.
# ---------------------------------------------------------------------------
new_repo human
out=$(wf next)
check "next without a task says how to start" has "$out" "next: sh .agents/wf.sh new"
refuse "new needs a slug" "short slug" new "Bad Slug"
out=$(wf new greet-by-name)
check "new on the default branch creates task/<id>" has "$(git rev-parse --abbrev-ref HEAD)" "task/"
check "a task starts with Build" [ "$(phase)" = build ]
check "output starts with the wf line" has "$(echo "$out" | sed -n 1p)" "wf: task="
check "output ends with a next line" has "$(echo "$out" | tail -n 1)" "next: sh .agents/wf.sh done"
WORDS_BUILD=$(echo "$out" | wc -w)
d=$(last) id=$(basename "$(last)")
refuse "build refuses without code changes" "no changes outside" done
echo 'echo "hello ${1:-}"' >> app.sh
refuse "build refuses uncommitted changes" "commit your changes first" done
git checkout -q app.sh; implement_code
refuse "build refuses an empty request" "word for word under '## Request'" done
printf '# Request\n\n## Request \n\n打招呼\n' > "${d}request.md"; touch BROKEN; git add BROKEN; git commit -q -m broken
refuse "build refuses failing project checks" "project checks fail" done
git rm -q BROKEN; git commit -q -m fixed
write_request; out=$(wf done)
check "build done moves to check" [ "$(phase)" = check ]
check "it prints the exact start message" has "$out" "$(fixed_message)"
check "it asks for a fresh agent" has "$out" "start a fresh agent (a subagent; else the person opens a new session). Give it only this message, exactly:"
check "the checker is told that older defects are no findings" has "$out" "older defects it does not mention are none"
check "the checker is told to read no plans" has "$out" "Read no plans, commit messages or pull requests"
cmd=$(echo "$out" | sed -n "s/.*Read the change: \(git diff .*'\)\..*/\1/p")
check "the diff it gives shows the code and not the record" sh -c 'o=$(eval "$1"); case $o in *"+++ b/app.sh"*) ;; *) exit 1 ;; esac; case $o in *request.md*) exit 1 ;; esac' sh "$cmd"
WORDS_CHECK=$(echo "$out" | wc -w)
refuse "an unfilled report is refused" "replace the lines in <angle brackets>" done
fill_check; echo x >> app.sh
refuse "the checker cannot change code" "changes nothing but" done
git checkout -q app.sh; implement_code tampered
refuse "nor commit code" "changes nothing but" done
git reset -q --hard HEAD~1
fill_check; cp "${d}check.md" "$TMP/none"
for line in '- serious: it breaks' '1. serious: it breaks' '- 1 Serious: it breaks' 'It breaks.' ''; do
	sed "s/^none\$/$line/" "$TMP/none" > "${d}check.md"
	refuse "a finding in another form is not dropped ($line)" "every line under '## Findings'" done
done
git checkout -q -- docs; fill_check 1 serious "something breaks"
refuse "a finding needs its script" "every finding needs one line" done
mkdir -p "${d}check"; echo 'exit 0' > "${d}check/1.sh"
refuse "a script must show its defect" "does not show its defect" done
echo 'exit 1' > "${d}check/1.sh"
refuse "a script that crashes shows nothing" "and exits 1" done
echo "echo x >> $TMP/runs; [ \$(wc -l < $TMP/runs) -ne 3 ] || exit 0; exit 10" > "${d}check/1.sh"
refuse "a script must show it every time" "(run 3 of 3)" done
echo 'touch left-over; exit 10' > "${d}check/1.sh"
refuse "a script leaves nothing in the repository" "left changes in the repository" done
rm left-over; echo 'cat; exit 10' > "${d}check/2.sh"
refuse "a script needs its finding" "every finding needs one line" done
rm "${d}check/2.sh"; finding 1; printf '%s\n' '- 1 minor: the same number again' >> "${d}check.md"
refuse "a number is used once" "more than one finding has the number 1" done
grep -v 'same number again' "${d}check.md" > "$TMP/c"; cp "$TMP/c" "${d}check.md"
printf '%s\n' '- 1 serious: the greeting has no exclamation mark, and should' '- 2 minor: Ann is not greeted twice' '- 10 minor: Ann is not greeted ten times' > "$TMP/f"
awk -v f="$TMP/f" '/^- 1 serious/ { while ((getline l < f) > 0) print l; next } { print }' "${d}check.md" > "$TMP/c"; cp "$TMP/c" "${d}check.md"
echo 'exit 10' | tee "${d}check/2.sh" > "${d}check/10.sh"
out=$(wf done)
check "a report with findings moves to fix" [ "$(phase)" = fix ]
check "fix lists the findings" has "$out" "- 2 minor: Ann is not greeted twice"
check "and says that fixes can break things" has "$out" "A fix can break what is near it"
WORDS_FIX=$(echo "$out" | wc -w)
refuse "fix refuses while a script shows its defect" "check/1.sh does not pass (exit status 10)" done
fix_code Ann
refuse "every finding counts" "check/2.sh does not pass" done
echo 'exit 0' > "${d}check/2.sh"
refuse "the scripts stay as the checker wrote them" "the checker's scripts in" done
git commit -q -am "make it pass"
refuse "also when the change is committed" "the checker's scripts in" done
git revert --no-edit HEAD >/dev/null
sed 's/^- 2 minor.*/- 2 minor: nothing/' "${d}check.md" > "$TMP/c"; cp "$TMP/c" "${d}check.md"
refuse "so do its findings" "only add lines to" done
git checkout -q -- docs; printf '%s\n' '- 2 not a defect:' '- 10 not a defect: once is enough' >> "${d}check.md"
refuse "a rejected finding needs its reason" "check/2.sh does not pass" done
printf '%s\n' '- 2 not a defect: the request asks for one greeting' >> "${d}check.md"
check "next no longer lists what was rejected" sh -c '! printf "%s\n" "$1" | grep -q "^- 2 minor"' sh "$(wf next)"
touch BROKEN; git add BROKEN; git commit -q -m broken
refuse "the project checks judge the fix" "project checks fail" done
git rm -q BROKEN; git commit -q -m fixed; out=$(wf done)
check "a fixed task is ready" [ "$(phase)" = ready ]
check "its pull request says what became of the findings" has "$out" "every finding in ${d}check.md with what became of it"
WORDS_READY=$(echo "$out" | wc -w)
check "the finish step has no STOP line" sh -c '! printf "%s\n" "$1" | grep -q "^STOP:"' sh "$out"
r=$(echo "$out" | grep -n 'Mark the pull request ready' | cut -d: -f1); t=$(echo "$out" | grep -n 'Report what you changed' | cut -d: -f1)
check "it marks the pull request ready before reporting" [ "${r:-99}" -lt "${t:-0}" ]
check "merging stays with the person" has "$out" "Merging is theirs"
check "check passes on a ready task" wf check
check "the task branch was pushed whole" [ "$(git rev-parse HEAD)" = "$(git ls-remote origin "refs/heads/task/$id" | cut -f1)" ]
at check clean-check; fill_check; sed 's/^none$/- None./' "$(last)check.md" > "$TMP/c"; cp "$TMP/c" "$(last)check.md"; out=$(wf done)
check "a check that finds nothing makes the task ready" [ "$(phase)" = ready ]
check "and its pull request says so" has "$out" "found nothing"

# Hand edits are caught by check.
at ready edits; d=$(last)
edit() { sed "$1" "$d$2" > "$TMP/e"; cp "$TMP/e" "$d$2"; } # edit <sed command> <file>
restore() { git checkout -q -- docs; }
edit 's/^mode=human/mode=auto/' status; refuse "check refuses autonomy without the person's words" "without the person's recorded words" check; restore
edit 's/^merge=no/merge=yes/' status; refuse "check refuses merging outside autonomous mode" "outside autonomous mode" check; restore
edit 's/^phase=ready/phase=done/' status; refuse "check refuses an unknown phase" "unknown phase" check; restore
rm "${d}check.md"; refuse "check refuses a ready task without its check" "check.md: missing" check; restore
printf '# Request\n' > "${d}request.md"; refuse "check refuses a ready task without its request" "word for word" check; restore
write_proposal; edit 's/^proposal_sha=.*/proposal_sha=open/' status; refuse "check refuses a proposal nobody agreed to" "has not agreed" check; restore

# ---------------------------------------------------------------------------
# Asking the person first.
# ---------------------------------------------------------------------------
new_repo asks; q wf new greet; d=$(last)
refuse "ask needs the request" "word for word" ask
write_request; out=$(wf ask)
check "ask adds the headings to fill in" grep -q '^You decide:$' "${d}request.md"
check "and stays in build" [ "$(phase)" = build ]
WORDS_PROPOSE=$(echo "$out" | wc -w)
refuse "ask refuses an empty proposal" "says nothing after 'Will change:', 'Will not change:', 'You decide:'" ask
write_request; write_proposal; cp "${d}request.md" "$TMP/proposal"
grep -v '^Will not change:' "$TMP/proposal" > "${d}request.md"
refuse "ask refuses a proposal without what will not change" "says nothing after 'Will not change:'" ask
awk '{ print } /^You decide:/ { for (i = 0; i < 150; i++) printf "word "; print "" }' "$TMP/proposal" > "${d}request.md"
refuse "ask refuses a proposal that is too long" "it may have at most 160" ask
cp "$TMP/proposal" "${d}request.md"; implement_code
refuse "a proposal nobody agreed to stops build" "run sh .agents/wf.sh ask" done
out=$(wf ask)
check "ask moves to ask" [ "$(phase)" = ask ]
check "and stops for the person" has "$out" "STOP: wait for the person's answer"
WORDS_ASK=$(echo "$out" | wc -w)
refuse "done cannot pass it" "waits for the person's answer" done
refuse "the answer needs who and their words" "record who answered" approve --by Ann
q wf ask; check "a changed proposal can be asked again" [ "$(phase)" = ask ]
out=$(wf approve --by Ann --quote "Yes, but say hi")
check "the answer goes back to build" [ "$(phase)" = build ]
check "it is recorded" grep -q '^approval=Yes, but say hi$' "${d}status"
check "the checker can read it" grep -q '^Yes, but say hi$' "${d}request.md"
check "build no longer offers to ask" sh -c '! printf "%s" "$1" | grep -q "wf.sh ask"' sh "$out"
refuse "nothing is asked twice by accident" "nothing was asked" approve --by Ann --quote yes
out=$(wf reopen --reason "Ann wants it faster too")
check "new work after an answer can ask again" has "$out" "run sh .agents/wf.sh ask"
wf ask >/dev/null; check "with a new proposal" [ "$(grep -c '^## Proposal$' "${d}request.md")-$(grep -c '^## Earlier proposal$' "${d}request.md")" = 1-1 ]
git reset -q --hard HEAD~1; git push -q -f origin HEAD
cp "${d}request.md" "$TMP/agreed"; sed 's/^Will not change:.*/Will not change: little./' "$TMP/agreed" > "${d}request.md"
refuse "a proposal changed after the answer needs a new one" "as it is now" done
cp "$TMP/agreed" "${d}request.md"; q wf done
check "what was agreed goes on to the check" [ "$(phase)" = check ]
at ask granted; refuse "a waiting task cannot be reopened past the person" "waits for the person's answer" reopen --reason "never mind"
out=$(wf autonomy --by Ann --quote "decide it all yourself")
check "granting autonomy answers what was asked" has "$out" "BUILD:"
implement_code; q wf done; check "and the task goes on" [ "$(phase)" = check ]
at build headings; printf '# Request\n\n## Request\n\n## Problem\n\nIt does not greet.\n\n## Proposal\n\nGreet by name.\n' > "$(last)request.md"
q wf ask; check "the person's own headings are not taken for a proposal" [ "$(grep -c '^Will change:$' "$(last)request.md")-$(phase)" = 1-build ]
at build headings-2; printf '# Request\n\n## Request\n\n## Problem\n\nIt does not greet.\n\n## Proposal\n\nGreet by name.\n' > "$(last)request.md"
implement_code; q wf done; check "nor do they stop Build" [ "$(phase)" = check ]
cd "$TMP/asks"
refuse "after building it is too late to ask" "ask before you build" ask

# ---------------------------------------------------------------------------
# A host-assigned branch, more work, and a second check.
# ---------------------------------------------------------------------------
new_repo assigned
git checkout -q -b host/assigned; wf new greet >/dev/null
check "new keeps a host-assigned branch" [ "$(git rev-parse --abbrev-ref HEAD)" = host/assigned ]
check "the task records the host-assigned branch" grep -q '^branch=host/assigned$' docs/tasks/*/status
refuse "new refuses a second open task on the branch" "still open on branch" new other
q advance fix; fix_code; q wf done; d=$(last)
check "the first round is ready" [ "$(phase)" = ready ]
refuse "reopen needs a reason" "say why" reopen
out=$(wf reopen --reason "Ann also wants a farewell")
check "reopen goes back to build" [ "$(phase)" = build ]
check "it records why, where the checker reads it" grep -q 'also wants a farewell' "${d}request.md"
check "a reopened task is not offered the small path" sh -c '! printf "%s" "$1" | grep -q "small --reason"' sh "$out"
refuse "nor can it take it" "turned out not to be small" small --reason "tiny"
fix_code more; out=$(wf done)
check "it gets a new check" [ "$(phase)" = check ]
check "whose numbers go on" has "$out" "Numbers go on after 1"
WORDS_RECHECK=$(wf next | wc -w)
mkdir -p "${d}check"; echo '[ -f farewell ] || exit 10' > "${d}check/2.sh"; fill_check 2 serious "there is no farewell"; q wf done
check "an old finding that is fixed does not stop the new check" [ "$(phase)" = fix ]
implement_code undone; echo bye > farewell; git add farewell; git commit -q -m farewell
refuse "a fix must keep the old findings fixed" "check/1.sh does not pass" done
fix_code again; q wf done
check "then it is ready again" [ "$(phase)" = ready ]
at fix unfixed; out=$(wf reopen --reason "more")
check "a reopened task is told that old findings count" has "$out" "What an earlier check found counts"
implement_code more; q wf done; fill_check; q wf done
check "a finding that was never fixed is not lost" [ "$(phase)" = fix ]
fix_code; q wf done; check "until it is fixed" [ "$(phase)" = ready ]
cd "$TMP/assigned"

# status sees open work on other branches.
git checkout -q main; git branch -q -D host/assigned
check "status lists open tasks on remote branches" has "$(wf status)" "branch=host/assigned"

# Legacy task folders are ignored.
mkdir -p docs/tasks/20200101-legacy
printf 'schema: "2"\nstatus: "draft"\n' > docs/tasks/20200101-legacy/task.yaml
check "check ignores folders without a status file" has "$(wf check 2>&1 || true)" "(0 tasks)"
rm -rf docs/tasks/20200101-legacy

# ---------------------------------------------------------------------------
# Handoff: another session, tool or machine continues the task from a fresh clone.
# ---------------------------------------------------------------------------
new_repo handoff
wf new greet >/dev/null; id=$(basename "$(last)")
git clone -q "$TMP/handoff.git" "$TMP/handoff-b"; cd "$TMP/handoff-b"
out=$(wf next)
check "next on the default branch lists the open task" has "$out" "task=$id phase=build"
check "next says how to continue it" has "$out" "To continue it: git checkout task/$id && sh .agents/wf.sh next"
refuse "next <id> names the branch the task is on" "is on branch task/$id" next "$id"
check "next <id> prints nothing after that error" sh -c '[ "$($1 .agents/wf.sh next "$2" 2>&1 | wc -l)" -eq 1 ]' sh "$SH" "$id"
git checkout -q "task/$id"
check "after switching, next gives the current step" has "$(wf next)" "BUILD:"
write_request; implement_code; q wf done
check "the other clone records the step" test "$(phase)" = check
cd "$TMP/handoff"; git pull -q
check "the first clone sees that step" test "$(phase)" = check

# ---------------------------------------------------------------------------
# Autonomous mode.
# ---------------------------------------------------------------------------
new_repo auto
wf new greet >/dev/null
refuse "autonomy needs the person's words" "record the person's own words" autonomy --by Ann
out=$(wf autonomy --by Ann --quote "Run it to the end and merge it if it passes" --merge)
check "autonomy records the mode and merge permission" sh -c 'grep -q "^mode=auto$" docs/tasks/*/status && grep -q "^merge=yes$" docs/tasks/*/status'
check "the agent decides what is open, and writes it down" has "$out" 'under "## Decided"'
WORDS_AUTO=$(echo "$out" | wc -w)
write_request; implement_code; out=$(wf done)
check "the check stays independent" has "$out" "$(fixed_message)"
fill_check; out=$(wf done)
check "recorded merge permission allows merging after checks" has "$out" "Merge permission is recorded. When the checks pass, run"
check "check passes on an autonomous task" wf check

# ---------------------------------------------------------------------------
# A small change: only the code, its tests, the project checks and a pull request.
# ---------------------------------------------------------------------------
new_repo small; out=$(wf new greet); id=$(basename "$(last)")
check "the first step offers the small path" has "$out" "sh .agents/wf.sh small --reason"
refuse "the small path needs a reason" "say why the change is small and clear" small
out=$(wf small --reason "one line, and the request says the output")
check "small stays in build" [ "$(phase)" = build ]
check "the wf line names the small path" has "$out" "mode=human path=small"
check "it has its own guide" has "$out" "BUILD: make a small, clear change"
WORDS_SMALL=$(echo "$out" | wc -w)
check "its record is the status alone" [ "$(ls "docs/tasks/$id")" = status ]
check "check accepts it" wf check
check "its step is pushed" [ "$(git rev-parse HEAD)" = "$(git ls-remote origin "refs/heads/task/$id" | cut -f1)" ]
refuse "a small change needs a change" "no changes outside" done
refuse "and has nothing to ask" "leaves nothing to ask" ask
implement_code Ann; echo x > notes
refuse "and a committed one" "commit your changes first" done
rm notes; touch BROKEN; git add BROKEN; git commit -q -m broken
refuse "the project checks judge a small change" "project checks fail" done
check "a refused one stays in build" [ "$(phase)" = build ]
git rm -q BROKEN; git commit -q -m fixed; out=$(wf done)
check "a small change ends without a check" [ "$(phase)" = ready ]
check "its pull request says so and why" has "$out" "that nobody else checked it, because: one line, and the request says the output"
WORDS_SMALLREADY=$(echo "$out" | wc -w)
check "check accepts it at the end" wf check
check "the end is pushed" [ "$(git rev-parse HEAD)" = "$(git ls-remote origin "refs/heads/task/$id" | cut -f1)" ]
was=$(git rev-parse HEAD); q wf done
check "done again changes nothing" [ "$(git rev-parse HEAD)" = "$was" ]
touch BROKEN; git add BROKEN; git commit -q -m "one more"
check "code after the end asks for the checks again" has "$(wf next)" "READY, but this branch has changed since"
refuse "which it must pass" "project checks fail" done
git rm -q BROKEN; git commit -q -m fixed; out=$(wf done)
check "then it is ready again" has "$out" "READY: finish the pull request"
i=0; while [ $i -lt 201 ]; do echo "# line $i"; i=$((i + 1)); done >> app.sh; git commit -q -am "much more"
refuse "it cannot grow after the end" "a small one has at most 200" done
git reset -q --hard HEAD~1
git clone -q "$TMP/small.git" "$TMP/smallother"; cd "$TMP/smallother"; echo other > other; git add other; git commit -q -m other; git push -q origin main; cd "$TMP/small"
check "it notices that main has moved" has "$(wf next)" "READY, but origin/main has moved since"
out=$(wf done); check "done brings main in" [ -f other ]
check "and it is ready with it" has "$out" "READY: finish the pull request"
sed 's/^small=.*/small=/' "docs/tasks/$id/status" > "$TMP/s"; cp "$TMP/s" "docs/tasks/$id/status"
refuse "check refuses a small path without its reason" "small path without its reason" check
sed 's/^phase=.*/phase=check/' "docs/tasks/$id/status" > "$TMP/s"; cp "$TMP/s" "docs/tasks/$id/status"
refuse "check refuses a small change in another step" "a small change cannot be in check" check
git checkout -q -- docs/tasks; check "it is still an open task" has "$(wf status)" "phase=ready"
git push -q origin HEAD:main
check "next says when it has landed" has "$(wf next)" "LANDED"
check "then it is no open task" has "$(wf status)" "no open tasks"
q wf new another; check "and the branch can take the next one" [ "$(ls docs/tasks | wc -l)" -eq 2 ]

at build outgrown; q wf small --reason "looks small"
i=0; while [ $i -lt 201 ]; do echo "# line $i"; i=$((i + 1)); done >> app.sh; git commit -q -am "much more"
refuse "a change of more than 200 lines needs its request" "word for word" done
write_request; out=$(wf done)
check "and gets a check" [ "$(phase)" = check ]
check "and says why" has "$out" "so it gets a check"
check "check accepts it" wf check
at build unclear; q wf small --reason "looks small"; out=$(wf reopen --reason "it is not clear")
check "a small task that turns out unclear can ask" has "$out" "run sh .agents/wf.sh ask"
at check late; refuse "after building there is no small path" "only a task in Build" small --reason "small after all"
new_repo smallauto; q wf new greet; q wf autonomy --by Ann --quote "do it all and merge" --merge; q wf small --reason "one line"; implement_code Ann; out=$(wf done)
check "the small path works in autonomous mode" [ "$(phase)" = ready ]
check "with the merge permission the person gave" has "$out" "Merge permission is recorded. When the checks pass, run"
lines() { i=0; while [ $i -lt "$1" ]; do echo "line $i"; i=$((i + 1)); done; }
new_repo smallsecond; git checkout -q -b host/two; lines 300 > big; git add big; git commit -q -m big
q wf new greet; q wf small --reason "one line"; implement_code Ann; q wf done
check "work the branch had before does not count for its size" [ "$(phase)" = ready ]
git clone -q "$TMP/smallsecond.git" "$TMP/smallthird"; cd "$TMP/smallthird"; lines 300 > other; git add other; git commit -q -m other; git push -q origin main; cd "$TMP/smallsecond"
check "nor does what main brings in" has "$(wf done)" "READY: finish the pull request"

# ---------------------------------------------------------------------------
# A task behaves the same in every clone, and missing data refuses a step.
# ---------------------------------------------------------------------------
at check clones; first=$TMP/clones
check "the step that starts the check is pushed whole" [ "$(git rev-list --count "origin/task/$id..HEAD")" = 0 ]
clone clones clones-b
implement_code tampered; fill_check
refuse "a checker in a fresh clone cannot change code" "changes nothing but" done
check "a refused check stays in check" [ "$(phase)" = check ]
at check hidden
implement_code tampered; git push -q origin HEAD
clone hidden hidden-b --depth 1 --branch "task/$id"
fill_check
refuse "a checker in a shallow clone cannot change code" "changes nothing but" done
clone hidden hidden-c --depth 1 --branch "task/$id"; fill_check; git remote set-url origin "file://$TMP/nowhere.git"
refuse "a shallow clone that cannot fetch its history refuses the step" "git fetch --unshallow" done
at check nodiff; fill_check
mkdir "$TMP/bin"; printf '#!/bin/sh\n[ "$1 $2" != "diff --name-only" ] || { echo "fatal: bad object" >&2; exit 128; }\nexec %s "$@"\n' "$(command -v git)" > "$TMP/bin/git"; chmod +x "$TMP/bin/git"
path=$PATH; PATH=$TMP/bin:$PATH
refuse "a comparison git cannot make refuses the step" "cannot compare" done
PATH=$path
at check rewritten
git reset -q --soft HEAD~2; echo x >> app.sh; git add -A; git commit -q -m squashed; git push -q -f origin HEAD
fill_check
refuse "the check refuses rewritten history" "no longer has the commit" done

cd "$TMP/clones"; clone clones clones-c
finding 1; q wf done
check "an honest checker in a fresh clone records its findings" [ "$(phase)" = fix ]
cd "$first"
out=$(wf next 2>&1 || true)
check "the first clone sees them without a pull" has "$out" "FIX: the checker found"
check "the first clone has nothing of its own" [ "$(git rev-list --count "origin/task/$id..HEAD")" = 0 ]
clone clones clones-d; fix_code; q wf done
check "another clone can fix them" [ "$(phase)" = ready ]
at ask split; clone split split-b; q wf approve --by Ann --quote yes
cd "$TMP/split"; echo x >> "docs/tasks/$id/request.md"; git commit -q -am mine
refuse "clones that diverged are told how to join" "git pull --no-rebase origin task/$id" next
at fix deep; clone deep deep-b --depth 1 --branch "task/$id"; echo 'exit 0' > "docs/tasks/$id/check/1.sh"; git commit -q -am "make it pass"
refuse "a changed script is noticed in a shallow clone" "the checker's scripts in" done

at build alone; clone alone alone-b --single-branch --branch "task/$id"
write_request; implement_code Ann; q wf done
check "a single-branch clone can build" [ "$(phase)" = check ]
cmd=$(wf next | sed -n "s/.*Read the change: \(git diff .*'\)\..*/\1/p")
check "the checker's git diff works in a single-branch clone" sh -c 'eval "$1" | grep -q "^+++ b/app.sh"' sh "$cmd"
clone alone alone-c --depth 1
out=$(wf next)
check "a clone of only the default branch lists the open task" has "$out" "task=$id"
cmd=$(echo "$out" | sed -n 's/^To continue it: \(.*\) && sh .agents.*/\1/p')
q eval "$cmd"
check "the command it prints switches to the task" [ "$(git rev-parse --abbrev-ref HEAD)" = "task/$id" ]
new_repo second; git checkout -q -b host/second
q wf new greet; q advance ready; q wf new later; q advance ready
check "a second task on the same branch can be finished" [ "$(phase)" = ready ]

# ---------------------------------------------------------------------------
# Nothing is ever committed on the default branch.
# ---------------------------------------------------------------------------
merged() { # merged <phase> <name>: that task, merged into the default branch, which is checked out
	at "$1" "$2"; git checkout -q main; git merge -q --no-ff -m "merge task" "task/$id"; git push -q origin main; main=$(git rev-parse main)
}
merged ready on-main
refuse "autonomy refuses the default branch" "git checkout task/$id" autonomy "$id" --by Ann --quote yes
refuse "reopen refuses the default branch" "git checkout task/$id" reopen "$id" --reason "again"
check "refused commands leave the default branch alone" unchanged main "$main"
git checkout -q "task/$id"; q wf reopen "$id" --reason "again"
check "the same command works on the task's branch" [ "$(phase)" = build ]
merged ready deleted; git push -q origin ":task/$id"; git branch -q -D "task/$id"
refuse "a deleted task branch is made again" "git checkout -b task/$id" reopen "$id" --reason "again"
merged ask on-main-2
refuse "approve refuses the default branch" "git checkout task/$id" approve "$id" --by Ann --quote yes
check "a refused answer leaves the default branch alone" unchanged main "$main"
merged build on-main-3
refuse "done refuses the default branch" "git checkout task/$id" done "$id"
check "a refused step leaves the default branch alone" unchanged main "$main"

starts_apart() { # starts_apart <case> <default branch>: new must leave that branch alone
	was=$(git rev-parse "refs/heads/$2"); q wf new greet; write_request; implement_code; q wf done
	check "new makes a branch when $1" has "$(git symbolic-ref HEAD)" "refs/heads/task/"
	check "the default branch is unchanged when $1" [ "$(git rev-parse "refs/heads/$2")" = "$was" ]
}
new_repo renamed; git checkout -q -b trunk; git push -q origin trunk; git -C "$TMP/renamed.git" symbolic-ref HEAD refs/heads/trunk
starts_apart "the default branch was renamed" trunk
new_repo tagged; git tag main
starts_apart "a tag has its name" main
new_repo offline; git branch -q -m main trunk; git branch -q main; git remote set-head origin -d; git remote set-url origin "$TMP/nowhere.git"
starts_apart "it cannot be known" trunk
new_repo local; git branch -q -m main trunk; git remote remove origin
starts_apart "there is no remote and it is called trunk" trunk

# ---------------------------------------------------------------------------
# Detached HEAD.
# ---------------------------------------------------------------------------
new_repo detached; git checkout -q --detach
q wf new greet; id=$(basename "$(ls -d docs/tasks/*/)")
check "new on a detached HEAD makes task/<id>" [ "$(git rev-parse --abbrev-ref HEAD)" = "task/$id" ]
check "the task records that branch" grep -q "^branch=task/$id\$" "docs/tasks/$id/status"
write_request; implement_code; out=$(wf done 2>&1 || true)
check "its steps are pushed" has "$out" "push: ok (task/$id)"
at build loose; write_request; git add docs; git commit -q -m request; git push -q origin HEAD; clone loose loose-b; git checkout -q --detach; git branch -q -D "task/$id"; implement_code Ann
out=$(wf done "$id" 2>&1 || true)
check "a step on a detached HEAD is refused" has "$out" "never recorded on a detached HEAD"
check "a refused step changes nothing" [ "$(phase)" = build ]
cmd=$(echo "$out" | sed -n "s/.*branch first: //p")
q eval "$cmd"; out=$(wf done "$id" 2>&1 || true)
check "after the printed command the step is pushed" has "$out" "push: ok (task/$id)"
check "commits made on the detached HEAD are kept" git merge-base --is-ancestor "$(git log -1 --format=%H --grep='greet by name')" "origin/task/$id"

# ---------------------------------------------------------------------------
# Tasks in parallel: what is checked is what lands.
# ---------------------------------------------------------------------------
on_main() { # on_main <file> <content>: another clone changes a file on the default branch
	c=$TMP/other-$(basename "$PWD"); [ -d "$c" ] || git clone -q "$(git remote get-url origin)" "$c"
	(cd "$c" && git checkout -q main && git pull -q && printf '%s\n' "$2" > "$1" && git add -A && git commit -q -m "change $1" && git push -q origin main)
}
land() { # land <merge options>: the platform merges the task of this clone
	c=$TMP/platform-$(basename "$PWD"); git clone -q "$(git remote get-url origin)" "$c"
	(cd "$c" && git merge -q "$@" -m land "origin/task/$id" >/dev/null && { git diff --cached --quiet || git commit -q -m land; } && git push -q origin main)
}
LONG='#!/bin/sh
# a
# b
# c
# d
# e
echo hello'
clean() { [ -z "$(git status --porcelain)" ]; }

at build quiet; write_request; implement_code Ann; q wf done
check "nothing new on the default branch adds no merge" [ "$(git rev-list --merges --count HEAD)" = 0 ]
at build fresh; write_request; implement_code Ann; on_main other new
out=$(wf done)
check "done brings in what landed while building" [ "$(phase)-$(cat other)" = check-new ]
check "done says so" has "$out" "origin/main had moved"
check "the merged branch is pushed" has "$out" "push: ok"
at build broken; write_request; implement_code Ann; on_main BROKEN x
refuse "the project checks judge the merged result" "project checks fail" done
at build clash; write_request; implement_code Ann; on_main app.sh "echo other"
refuse "a conflict stops done and names the file" "app.sh" done
refuse "a conflict names the command" "git merge origin/main" done
check "a refused merge leaves everything as it was" sh -c '[ "$1" = build ] && [ -z "$2" ]' sh "$(phase)" "$(git status --porcelain)"
q git merge origin/main; implement_code Both; q wf done
check "after resolving it, done goes on" [ "$(phase)" = check ]
at fix fresh-fix; fix_code; on_main other new; q wf done
check "so does the end of the fix" [ "$(phase)-$(cat other)" = ready-new ]
at build fix-shared; on_main app.sh "$LONG"; git pull -q --no-rebase --no-edit origin main
write_request; printf '%s\n# task\n' "$LONG" > app.sh; git commit -q -am "task"; q wf done
mkdir -p "$(last)check"; echo 'grep -q "^# fixed" app.sh || exit 10' > "$(last)check/1.sh"; fill_check 1 serious "it is not fixed"; q wf done
echo '# fixed' >> app.sh; git commit -q -am "fix"; on_main app.sh "$(printf '%s\n' "$LONG" | sed 's/# a/# A/')"; out=$(wf done)
check "a file of the task that changed there meanwhile needs a new check" [ "$(phase)" = check ]
check "which is told why" has "$out" "so it needs a new one: app.sh"

at ready apart; on_main other new
out=$(wf next)
check "next on a ready task says the default branch moved" has "$out" "origin/main has moved since"
WORDS_MOVED=$(echo "$out" | wc -w)
out=$(wf done)
check "a change in other files keeps it ready" [ "$(phase)-$(cat other)" = ready-new ]
check "the updated branch is pushed" [ "$(git rev-parse HEAD)" = "$(git ls-remote origin "refs/heads/task/$id" | cut -f1)" ]
check "it can then be finished" has "$out" "Mark the pull request ready"
check "check accepts it" wf check
was=$(git rev-parse HEAD); q wf done
check "done again changes nothing" [ "$(git rev-parse HEAD)" = "$was" ]

at build shared; on_main app.sh "$LONG"; git pull -q --no-rebase --no-edit origin main
write_request; printf '%s\n# task\n' "$LONG" > app.sh; git commit -q -am "task"; q wf done; fill_check; q wf done
check "the task on a longer file is ready" [ "$(phase)" = ready ]
on_main app.sh "$(printf '%s\n' "$LONG" | sed 's/# a/# A/')"
out=$(wf done)
check "a change in a file of the task needs a new check" [ "$(phase)" = check ]
check "it names the file" has "$out" "so it needs a new one: app.sh"
refuse "whose report starts empty" "replace the lines in <angle brackets>" done
fill_check; q wf done
check "the new check makes it ready" [ "$(phase)" = ready ]

at build twice; write_request; implement_code Ann; echo 1.1 > VERSION; git add VERSION; git commit -q -m version; on_main VERSION 1.1
out=$(wf done)
check "the same new version on both sides is pointed out" has "$out" "made the same change in: VERSION."

at ready clash-late; on_main app.sh "echo other"
refuse "a late conflict stops done" "git merge origin/main" done
check "it leaves the branch as it was" clean
q git merge origin/main; implement_code Both; q wf done
check "resolving it leads to a new check" [ "$(phase)" = check ]
at ready broken-late; on_main BROKEN x
refuse "a clean merge that fails the project checks stops done" "project checks fail" done
refuse "running done again does not get past it" "project checks fail" done
git rm -q BROKEN; git commit -q -m "fix"; q wf done
check "after the fix it is ready again" [ "$(phase)" = ready ]
at ready sneaky; implement_code tampered
check "next notices code committed after the check" has "$(wf next)" "this branch has changed since"
q wf done
check "that code needs a new check" [ "$(phase)" = check ]
at ready undone; git checkout -q origin/main -- app.sh; git commit -q -m "undo"; q wf done
check "so does undoing the checked change" [ "$(phase)" = check ]
at fix late-break; fix_code; q wf done; implement_code broken
refuse "code after the end must keep the findings fixed" "check/1.sh does not pass" done
at ready update-button; on_main other new; q git pull -q --no-rebase --no-edit origin main; git push -q origin HEAD; q wf done
check "a default branch merged in by the platform keeps it ready" [ "$(phase)" = ready ]
check "and is then up to date" has "$(wf next)" "Mark the pull request ready"

at ready shallow-land; on_main other new; clone shallow-land shallow-land-b --depth 1 --branch "task/$id"; q wf done
check "a shallow clone can bring the default branch in" [ "$(phase)-$(cat other)" = ready-new ]
check "a shallow clone that is up to date is told so" has "$(git clone -q --depth 1 --branch "task/$id" "file://$TMP/shallow-land.git" "$TMP/shallow-land-c" && cd "$TMP/shallow-land-c" && wf next)" "Mark the pull request ready"
newer=$(sed 's/^WF_VERSION=.*/WF_VERSION=99.0.0/' .agents/wf.sh)
for p in build ready; do
	at "$p" "upgraded-$p"; [ "$p" = ready ] || { write_request; implement_code Ann; }; on_main .agents/wf.sh "$newer"; q wf done
	check "a kit upgrade that landed is brought in ($p)" [ "$(wf version)-$(phase)" = "agent-scaffold-kit 99.0.0-$([ "$p" = ready ] && echo ready || echo check)" ]
	check "and the task goes on with it ($p)" advance ready
done

# Without a connection or a remote.
at build cut; write_request; implement_code Ann; git remote set-url origin "$TMP/nowhere.git"
out=$(wf done 2>&1 || true)
check "without a connection done goes on" [ "$(phase)" = check ]
check "and says what it used" has "$out" "could not be fetched from origin"
new_repo solo; git remote remove origin; q wf new greet; write_request; implement_code Ann; git add docs; git commit -q -m request
b=$(git rev-parse --abbrev-ref HEAD); git checkout -q main; echo new > other; git add other; git commit -q -m other; git checkout -q "$b"
q wf done; check "without a remote the local default branch is used" [ "$(phase)-$(cat other)" = check-new ]
fill_check; q wf done
check "without a remote a task can be finished" [ "$(phase)" = ready ]

# What other sessions see.
for how in --no-ff --squash; do
	at ready "seen$how"; clone "seen$how" "seen$how-b"; git checkout -q main
	check "status lists a ready task that has not landed ($how)" has "$(wf status)" "task=$id phase=ready"
	land "$how"
	check "status drops it once it landed ($how)" [ "$(wf status)" = "no open tasks" ]
	cd "$TMP/seen$how"
	check "next says it landed ($how)" has "$(wf next)" "LANDED:"
	was=$(git rev-parse HEAD); q wf done
	check "done on a landed task changes nothing ($how)" [ "$(git rev-parse HEAD)" = "$was" ]
	q wf reopen --reason more
	check "a landed task that is reopened is listed again ($how)" has "$(wf status)" "phase=build"
done
at ask gone; clone gone gone-b; q wf status; git push -q origin ":task/$id"
check "a task whose branch was deleted is not listed" [ "$(wf status)" = "no open tasks" ]
cd "$TMP/gone"; git checkout -q main
check "nor in the clone that made it" [ "$(wf status)" = "no open tasks" ]
check "pruning keeps origin/HEAD" git rev-parse --verify --quiet refs/remotes/origin/HEAD
at check stacked; git push -q origin HEAD:refs/heads/stacked; fill_check; q wf done; land --no-ff; git push -q origin ":task/$id"
git checkout -q main; check "an old copy on another branch does not bring a landed task back" [ "$(wf status)" = "no open tasks" ]
check "status shows when a task last moved" sh -c 'cd "$1" && sh .agents/wf.sh status | grep -Eq " last=20[0-9-]*T[0-9:]*Z branch="' sh "$TMP/at-check"

# Tasks that touch the same files.
new_repo pair; q wf new first; q advance check; first=$(basename "$(ls -d docs/tasks/*-first)")
clone pair pair-b; q wf new second
check "a task that names no file yet is told nothing" sh -c '! printf "%s" "$1" | grep -q Overlap' sh "$(wf next)"
write_request; git add docs; git commit -q -m request; out=$(wf next)
check "the build step names the task on the same file" has "$out" "Overlap: open task $first (check, branch task/$first) also touches app.sh."
WORDS_BUILDOVER=$(echo "$out" | wc -w)
q advance ready; out=$(wf next)
check "so does the last step" has "$out" "Overlap: open task $first"
WORDS_READYOVER=$(echo "$out" | wc -w)
clone pair pair-c; echo x > notes.txt; git add notes.txt; git commit -q -m notes; git push -q origin main; q wf new third
printf '# R\n\n## Request\n\n`notes.txt` should say and/or x.\n' > "$(last)request.md"; git add docs; git commit -q -m request
check "different files are not an overlap" sh -c '! printf "%s" "$1" | grep -q Overlap' sh "$(wf next)"

# Starting.
at build taken; clone taken taken-b; git checkout -q main; git branch -q -D "task/$id"; q wf new greet
check "new does not reuse the id of a task on another branch" [ "$(git rev-parse --abbrev-ref HEAD)" = "task/$id-2" ]
check "new pushes the task" [ "$(git ls-remote origin "refs/heads/task/$id-2" | cut -f1)" = "$(git rev-parse HEAD)" ]
new_repo behind; git checkout -q -b host/behind; on_main other new; q wf new greet
check "new brings an assigned branch without commits up to date" [ -f other ]
new_repo ahead; git checkout -q -b host/ahead; echo mine > mine; git add mine; git commit -q -m mine; on_main other new; q wf new greet
check "new leaves an assigned branch with commits as it is" [ ! -f other ]

# ---------------------------------------------------------------------------
# Names, output and refused commits that a step must survive.
# ---------------------------------------------------------------------------
at ready records; git branch -q "fix/don't-crash"; git branch -q 'fix/a"b'
mkdir docs/tasks/20200101-bad; echo phase=nonsense > docs/tasks/20200101-bad/status
refuse "check fails on a broken record that is not the last one" "wf check: FAIL" check
rm -r docs/tasks/20200101-bad; cp -R "docs/tasks/$id" docs/tasks/20200101-copy
check "check counts every task" has "$(wf check)" "(2 tasks)"
rm -r docs/tasks/20200101-copy
check "quotes in other branch names do not hide a task" has "$(wf status 2>&1)" "task=$id"

at build output; write_request; implement_code Ann
printf '%s\n' '#!/bin/sh' "printf '%s\\n' 'C:\\new\\code' 'real reason'" 'exit 1' > scripts/check.sh; git commit -q -am "failing check"
refuse "the output of a failing check is shown as it is" 'C:\new\code
real reason' done

hook() { mkdir -p .git/hooks; printf '#!/bin/sh\nexit 1\n' > .git/hooks/pre-commit; chmod +x .git/hooks/pre-commit; }
new_repo hooked; hook; was=$(git for-each-ref)
refuse "new fails when git refuses its commit" "git refused the commit" new greet
check "and leaves nothing behind" [ "$(git for-each-ref)$(git symbolic-ref HEAD)$(git status --porcelain)$(ls docs/tasks 2>/dev/null)" = "${was}refs/heads/main" ]
rm .git/hooks/pre-commit; q wf new greet
check "and works once git accepts it" [ "$(phase)" = build ]
at check hooked-check; finding 1; hook; was=$(cat "docs/tasks/$id"/*.md "docs/tasks/$id/status" "docs/tasks/$id"/check/*)
refuse "done fails when git refuses its commit" "git refused the commit" done
check "and puts the task back as it was" [ "$(cat "docs/tasks/$id"/*.md "docs/tasks/$id/status" "docs/tasks/$id"/check/*)" = "$was" ]
rm .git/hooks/pre-commit; q wf done
check "and records the step once git accepts it" [ "$(phase)" = fix ]

at build names; write_request; implement_code; echo x > "docs/tasks/$id/my notes.txt"; echo x > "docs/tasks/$id/notas-ñ.txt"; q wf done
check "files of the task may have spaces and accents" [ "$(phase)" = check ]
at build accents; write_request; implement_code Ann; echo x > señal.txt; git add .; git commit -q -m "add"; on_main other new; out=$(wf done)
check "a file with an accent is not taken for the same change" sh -c '! printf "%s" "$1" | grep -q "same change"' sh "$out"
at build staged; write_request; implement_code Ann; echo x > notes.md; git add notes.md; git commit -q -m notes; git mv notes.md "docs/tasks/$id/notes.md"
refuse "a file moved into the task folder must be committed" "commit your changes first" done
new_repo prefix; git checkout -q -b fix/one; q wf new greet; git checkout -q main; git merge -q fix/one; git branch -q -D fix/one; git checkout -q -b fix
check "a branch does not take the task of fix/one" has "$(wf next)" "no task on branch fix"
refuse "a slug is one line" "short slug" new "$(printf 'good\nBad Slug')"

# ---------------------------------------------------------------------------
# Tasks of older versions, made by their own scripts, go on after an upgrade.
# ---------------------------------------------------------------------------
upgrade() { cp "$KIT/.agents/wf.sh" .agents/wf.sh; q git commit -am "upgrade the kit"; }
for v in 0.8.0 0.8.1 0.10.0; do
	if ! git -C "$KIT" show "v$v:.agents/wf.sh" > "$TMP/wf-$v.sh" 2>/dev/null; then
		printf 'skip: tag v%s is not in this clone (git fetch --tags)\n' "$v"; continue
	fi
	WF_SRC=$TMP/wf-$v.sh
	for p in research plan approval implement verify blocked; do
		if [ "$p" = blocked ]; then
			at verify "old-$v-$p"; for i in 1 2 3; do fill_verify FAIL; q wf done; echo "# $i" >> app.sh; git commit -q -am "try $i"; q wf done; done; git push -q origin HEAD
		else at "$p" "old-$v-$p"; fi
		check "$v leaves a task in $p" [ "$(phase)" = "$p" ]
		clone "old-$v-$p" "old-$v-$p-b"; upgrade; out=$(wf next)
		case $p in
		approval) check "a $v task still waits for the person ($p)" has "$out" "STOP: wait for the person's answer"
			check "and sends them the summary of its plan" has "$out" 'the "## Summary" of'
			grep -v '^## Summary' "$(last)plan.md" > "$TMP/p"; cat "$TMP/p" > "$(last)plan.md"
			check "or, without one, what the plan will change" has "$(wf next)" "plan.md will change and each decision"
			git checkout -q -- docs ;;
		blocked) check "a $v task still waits for the person ($p)" has "$out" "what docs/tasks/$id/verify-fail-*.md marks FAIL"
			sed -e 's/^mode=.*/mode=auto/' -e 's/^autonomy=.*/autonomy=go/' "$(last)status" > "$TMP/s"; cat "$TMP/s" > "$(last)status"
			check "in autonomous mode too" has "$(wf next)" "STOP: wait for the person's answer"
			git checkout -q -- docs ;;
		*) check "a $v task in $p goes on with Build" has "$out" "BUILD:" ;;
		esac
		check "a $v task in $p is still valid" wf check
		check "a $v task in $p can be finished in another clone" advance ready
	done
	at verified "old-$v-done"; upgrade; check "a finished $v task stays valid" wf check
	sed -e 's/^mode=.*/mode=auto/' -e 's/^merge=.*/merge=yes/' -e 's/^autonomy=.*/autonomy=go/' "$(last)status" > "$TMP/s"; cat "$TMP/s" > "$(last)status"
	check "it can be merged with that permission" has "$(wf next)" "next: merge when the checks pass"
	echo '| AC-2 | `none` | a person must look | HUMAN |' >> "$(last)verify.md"; out=$(wf next)
	check "but not before a person did what it leaves to them" has "$out" "which they must check first"
	check "so it is not merged" has "$out" "next: report to the person"; git checkout -q -- docs
	on_main other new; q wf done
	check "a finished $v task is brought up to date" [ "$(phase)-$(cat other)" = verified-new ]
	check "and its record still holds" wf check
done
if [ -f "$TMP/wf-0.8.0.sh" ]; then
	WF_SRC=$TMP/wf-0.8.0.sh
	new_repo old-detached; git checkout -q --detach; wf new greet >/dev/null; upgrade; id=$(basename "$(last)")
	check "a 0.8.0 task on a detached HEAD is still found" has "$(wf next)" "task=$id"
	write_request; implement_code; cmd=$(wf done 2>&1 | sed -n "s/.*branch first: //p"); q eval "$cmd"; out=$(wf done "$id" 2>&1 || true)
	check "it gets a branch that is pushed" has "$out" "push: ok (task/$id)"
	check "it can then be finished" advance ready
fi
if [ -s "$TMP/wf-0.10.0.sh" ]; then
	WF_SRC=$TMP/wf-0.10.0.sh; new_repo old-small; q wf new greet; q wf small --reason "one line"; on_main .agents/wf.sh "$(cat "$KIT/.agents/wf.sh")"; git pull -q --no-rebase --no-edit origin main; implement_code
	check "a small 0.10.0 task goes on as a small one" has "$(wf next)" "BUILD: make a small, clear change"
	q wf done; check "and ends without a check" [ "$(phase)" = ready ]
fi
WF_SRC=

# ---------------------------------------------------------------------------
# Size budget: what agents read stays small, and is agnostic about providers and models.
# ---------------------------------------------------------------------------
block_words=$(awk '/rpi-kit:begin read-first/ { on = 1; next } /rpi-kit:end read-first/ { on = 0 } on' "$KIT/seeds/AGENTS.md" | wc -w)
check "the always-read block is at most 300 words ($block_words)" [ "$block_words" -le 300 ]
for g in BUILD BUILDOVER AUTO SMALL PROPOSE ASK CHECK RECHECK FIX READY READYOVER SMALLREADY MOVED; do
	eval "w=\$WORDS_$g"
	check "the $g guide is at most 220 words ($w)" [ "$w" -le 220 ]
done
check "nothing that is installed says which model to use" sh -c '! grep -ni "model" "$1/.agents/wf.sh" "$1"/seeds/*' sh "$KIT"
check "nothing that is installed names a provider or model" sh -c '! grep -niE "claude|anthropic|opus|sonnet|haiku|openai|gpt|codex|gemini|mistral|llama" "$1/.agents/wf.sh" "$1"/seeds/*' sh "$KIT"
check "version prints the kit version" has "$(wf version)" "agent-scaffold-kit $(sed -n 's/^WF_VERSION=//p' "$KIT/.agents/wf.sh")"

if [ "$FAILED" -ne 0 ]; then printf 'wf-test: FAIL\n'; exit 1; fi
printf 'wf-test: OK\n'
