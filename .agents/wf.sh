#!/bin/sh
# wf.sh: the agent-scaffold-kit workflow tool. POSIX sh and git only.
# Agents: you never need to read this file. Run "sh .agents/wf.sh next".
#
#   sh .agents/wf.sh new <slug>                     start a task (Research)
#   sh .agents/wf.sh next [<id>]                    what the current step needs
#   sh .agents/wf.sh small [<id>] --reason <why>    a small, clear change: only Implement
#   sh .agents/wf.sh done [<id>]                    check the step, record it, move on
#                                                   (verified or ready: check again before landing)
#   sh .agents/wf.sh approve [<id>] --by <who> --quote <words>
#   sh .agents/wf.sh approve [<id>] --auto          approve under recorded autonomy
#   sh .agents/wf.sh autonomy [<id>] --by <who> --quote <words> [--merge]
#   sh .agents/wf.sh replan [<id>] --reason <why>   reopen the plan (needs a new approval)
#   sh .agents/wf.sh reverify [<id>]                reopen a verified task after a failed check
#   sh .agents/wf.sh status                         tasks not yet on the default branch
#   sh .agents/wf.sh check                          validate every task record (for CI)
#   sh .agents/wf.sh version
#
# Output: the first line is "wf: task=<id> phase=<phase> mode=<mode>", with
# "path=small" for a small change, which only has Implement; a line
# starting with "STOP:" means report to the person and wait; the last line is
# "next: <action>". Errors go to standard error, with exit status 1.
# Task records live in docs/tasks/<id>/; "status" is written only by this tool.
# Folders without a "status" file (for example older task.yaml tasks) are ignored.
#
# MIT License. The full notice is at the end of this file.
set -eu

WF_VERSION=0.10.0
TASKS=docs/tasks
WF="sh .agents/wf.sh"
SMALL_LINES=200 # a small change has at most this many added and removed lines, tests and docs included
SUMMARY_WORDS=160 # with the link and a line of the agent's own, the person reads at most 200 before approving

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

SELF=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)/$(basename -- "$0")
ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || die "not in a git repository"
cd "$ROOT"
undo= # a copy of the task folder as the running step found it

# Paths as they are, not quoted when they are not ASCII.
n=${GIT_CONFIG_COUNT:-0}
export "GIT_CONFIG_KEY_$n=core.quotePath" "GIT_CONFIG_VALUE_$n=false" GIT_CONFIG_COUNT=$((n + 1))

get() { [ -f "$1" ] && sed -n "s/^$2=//p" "$1" | sed -n 1p || true; }
put() { # put <file> <key> <value>
	K=$2 V=$3 awk 'BEGIN { k = ENVIRON["K"]; v = ENVIRON["V"]; gsub(/[\r\n]+/, " ", v) }
		index($0, k "=") == 1 { if (!d) print k "=" v; d = 1; next } { print }
		END { if (!d) print k "=" v }' "$1" > "$1.tmp" && mv "$1.tmp" "$1"
}
now() { date -u +%Y-%m-%dT%H:%MZ; }

base_branch() { # the default branch, or nothing when it cannot be known
	if r=$(GIT_TERMINAL_PROMPT=0 git ls-remote --symref origin HEAD 2>/dev/null); then
		b=$(echo "$r" | awk '$1 == "ref:" { sub("refs/heads/", "", $2); print $2; exit }')
	else
		b=$(git symbolic-ref -q refs/remotes/origin/HEAD || true); b=${b#refs/remotes/origin/}
		[ -n "$b" ] || ! git remote get-url origin >/dev/null 2>&1 || return 0
	fi
	if [ -n "$b" ]; then echo "$b"; return; fi
	for b in main master; do
		if has_ref "heads/$b"; then echo "$b"; return; fi
	done
}

current_branch() { # HEAD when it is detached
	b=$(git symbolic-ref -q HEAD) || b=HEAD
	echo "${b#refs/heads/}"
}

is_over() { case $1 in verified|ready) return 0 ;; esac; return 1; } # is_over <phase>: ready is the end of a small change

# The task of the current branch: its unfinished task, else its latest one.
branch_task() {
	cur=$(current_branch) last= open=
	for f in "$TASKS"/*/status; do
		[ -f "$f" ] || continue
		p=$(get "$f" phase) b=$(get "$f" branch)
		# 0.8.0 recorded HEAD for a task started on a detached HEAD.
		if [ "$b" = HEAD ]; then ! is_over "$p" || continue
		else [ "$b" = "$cur" ] || continue; fi
		last=$(basename "$(dirname "$f")")
		is_over "$p" || open=$last
	done
	if [ -n "$open" ]; then echo "$open"; else echo "$last"; fi
}

task_id() { # task_id [<id>]
	if [ -n "${1:-}" ]; then
		if [ ! -f "$TASKS/$1/status" ]; then
			b=$(open_tasks | awk -v t="task=$1" '$1 == t { sub(/.* branch=/, ""); print; exit }')
			[ -z "$b" ] || die "task '$1' is on branch $b; switch to it first: $(switch_to "$b") && $WF next $1"
			die "no task '$1' (expected $TASKS/$1/status)"
		fi
		echo "$1"; return
	fi
	t=$(branch_task)
	[ -n "$t" ] || die "no task on branch '$(current_branch)'. Start one with: $WF new <short-slug>"
	echo "$t"
}

# The approved plan is everything above "## Deviations".
plan_sha() { awk '/^## Deviations/ { exit } { print }' "$1/plan.md" | git hash-object --stdin; }

acs() { # criterion ids in plan.md
	awk '/^## Acceptance criteria/ { on = 1; next } /^#/ { on = 0 }
		on && /^- AC-[1-9][0-9]*: *[^ ]/ { sub(/^- /, ""); sub(/:.*/, ""); print }' "$1/plan.md"
}
human_acs() {
	awk '/^## Acceptance criteria/ { on = 1; next } /^#/ { on = 0 }
		on && /^- AC-[1-9][0-9]*: *HUMAN \(/ { sub(/^- /, ""); sub(/:.*/, ""); print }' "$1/plan.md"
}

has_ref() { git rev-parse --verify --quiet "refs/$1" >/dev/null; }

switch_to() { # the command that switches to a task's branch in this clone
	if ! has_ref "heads/$1"; then
		git fetch -q origin "+refs/heads/$1:refs/remotes/origin/$1" 2>/dev/null || true
		if ! has_ref "remotes/origin/$1"; then echo "git checkout -b $1"; return; fi
		# A single-branch clone cannot find it by name.
		git config --get-all remote.origin.fetch | grep -qF '/*:' || { echo "git checkout -b $1 origin/$1"; return; }
	fi
	echo "git checkout $1"
}

sync() { # take in the steps another clone pushed to this branch
	cur=$(current_branch) def=$(base_branch)
	case $cur in HEAD|"$def") return 0 ;; esac
	GIT_TERMINAL_PROMPT=0 git fetch -q origin "refs/heads/$cur" 2>/dev/null || return 0
	git merge -q --ff-only FETCH_HEAD >/dev/null 2>&1 ||
		die "origin has commits of $cur that do not fit on top of this clone; bring them in first: git pull --no-rebase origin $cur"
}

load() { # load [<id>]: the task a command records a step of; never on the default branch or a detached HEAD
	sync
	id=$(task_id "${1:-}"); dir=$TASKS/$id; s=$dir/status
	base=$(get "$s" base) rec=$(get "$s" branch) fix=
	case $rec in HEAD|"$def"|"$base") rec=task/$id fix=1 ;; esac # only 0.8.0 recorded these
	case $cur in HEAD|"$def"|"$base")
		go=$(switch_to "$rec") at="the default branch ($cur)"
		if [ "$cur" = HEAD ]; then go="$go && git merge $(git rev-parse --short HEAD)" at="a detached HEAD"; fi
		die "steps are never recorded on $at; switch to the task's branch first: $go
then run this command again with the task id: $id" ;;
	esac
	undo=$(git rev-parse --git-path wf-undo); rm -rf "$undo"; cp -R "$dir" "$undo"
	[ -z "$fix" ] || put "$s" branch "$cur"
}

find_commit() { # find_commit <git log option>: the last commit of the task's status it selects
	c=$(git log -1 --format=%H "$1" -- "$s")
	# At the edge of a shallow clone every line looks new, so the answer would be wrong.
	if [ "$(git rev-parse --is-shallow-repository)" = true ] && ! git rev-parse -q --verify "$c^" >/dev/null; then
		git fetch -q --unshallow origin >/dev/null 2>&1 || die "this shallow clone lacks the start of the task; run: git fetch --unshallow origin"
		c=$(git log -1 --format=%H "$1" -- "$s")
	fi
	[ -n "$c" ] || die "cannot find in the history of $s where this step started"
	echo "$c"
}
entered() { find_commit "-G^phase=$1\$"; } # the commit that moved the task to its current phase

find_verified() { # sets from: the commit the verifier, or for a small change the project checks, judged
	last=verify; ! is_small "$dir" || last=ready
	first=$(entered $last); from=$(git show "HEAD:$s" | sed -n 's/^verify_from=//p')
	[ -n "$from" ] || from=$first # 0.8.0 did not push it
	git merge-base --is-ancestor "$from" HEAD 2>/dev/null || die "this branch no longer has the commit that was checked ($from); restore its history, or run $WF replan --reason \"<why>\""
}

merge_base() { # where the task's branch left the default one; else where the task started
	git merge-base HEAD "origin/$base" 2>/dev/null || git merge-base HEAD "$base" 2>/dev/null || find_commit --diff-filter=A
}

fetch_all() { # every branch of origin, forgetting the deleted ones
	GIT_TERMINAL_PROMPT=0 git fetch -q --prune origin '+refs/heads/*:refs/remotes/origin/*' 2>/dev/null
}

find_tip() { # sets tip and its short name: the default branch as it is now, else as this clone last saw it
	tip= name=$base note=
	[ -n "$base" ] || return 0
	if git remote get-url origin >/dev/null 2>&1; then
		GIT_TERMINAL_PROMPT=0 git fetch -q origin "+refs/heads/$base:refs/remotes/origin/$base" 2>/dev/null ||
			note="note: $base could not be fetched from origin; this uses what this clone last saw of it"
		if has_ref "remotes/origin/$base"; then tip=refs/remotes/origin/$base name=origin/$base; return 0; fi
	fi
	if has_ref "heads/$base"; then tip=refs/heads/$base; fi
}
tip_is_in() { # this branch has all the default branch has
	[ -n "$tip" ] || return 0
	# A shallow clone may lack the commit where they parted.
	if [ "$(git rev-parse --is-shallow-repository)" = true ] && ! git merge-base "$tip" HEAD >/dev/null; then git fetch -q --unshallow origin >/dev/null 2>&1 || true; fi
	git merge-base --is-ancestor "$tip" HEAD 2>/dev/null
}
landed() { # the default branch holds this finished task, however it was merged
	[ -n "$tip" ] && is_over "$(get "$s" phase)" && [ "$(git show "$tip:$s" 2>/dev/null)" = "$(git show "HEAD:$s")" ]
}

bring_in() { # bring_in [<command to run first>]: merge what the default branch has and this one lacks
	[ -z "$note" ] || echo "$note"
	if tip_is_in; then return 0; fi
	commit "wf: $id notes"
	# Git does not report the same change made twice, such as the next version taken by two tasks.
	same=$(git diff --name-only --no-renames "$tip...HEAD" 2>/dev/null | while read -r p; do if git diff --quiet "$tip" HEAD -- "$p"; then echo "$p"; fi; done)
	[ -z "$same" ] || echo "This task and $name made the same change in: $(some_of "$same"). If it is a new version or number, this task needs the next one."
	if out=$(git merge -q --no-ff --no-edit -m "Merge $name into $cur" "$tip" 2>&1); then
		echo "$name had moved; it is now merged into this branch"
		return 0
	fi
	files=$(git diff --name-only --diff-filter=U)
	git merge --abort >/dev/null 2>&1 || true
	[ -n "$files" ] || die "cannot merge $name into this branch:
$out"
	die "$name now conflicts with this task in:
$files
Bring it in yourself: ${1:-}git merge $name
Resolve it so that both changes keep working, commit, then run $WF done"
}

own_files() { # what a finished task may still write, as a pattern for changed
	if is_small "$dir"; then echo "^$dir/"; else echo "^$dir/verify\.md$|^$s$"; fi
}
changed() { # changed <commit> <own files>: other files that differ from it, committed or not
	own=$2
	# An upgrade of this script is not a change of the task.
	[ "$(git show "$1:.agents/wf.sh" 2>/dev/null | sed -n 's/^WF_VERSION=//p')" = "$WF_VERSION" ] || own="$own|^\.agents/wf\.sh$"
	files=$(git diff --name-only "$1" HEAD && git status --porcelain --no-renames | cut -c4- | sed 's/^"\(.*\)"$/\1/') || die "cannot compare the task with commit $1"
	echo "$files" | grep -Ev "$own|^$" | sort -u || true
}

no_pending() {
	pending=$(git status --porcelain --no-renames | grep -Ev "^.. \"?$dir/" || true)
	[ -z "$pending" ] || die "commit your changes first:
$pending"
}

no_code() { # no_code <phase> <its name>: refuse code changed in a phase that changes none
	from=$(entered "$1"); since=$(changed "$from" "^$dir/")
	from=$(merge_base); ours=$(changed "$from" "^$dir/")
	# What a merge of the default branch brought in differs from the start of the phase only.
	other=$(echo "$since" | grep -Fx -e "$ours" || true)
	[ -z "$other" ] || die "$2 changes no code, but these changed outside $dir:
$other"
}

cited_paths() { # path-like words in a file (-: standard input)
	awk '{
		gsub(/[`()<>,;"\047]/, " "); gsub(/\[/, " "); gsub(/\]/, " ")
		n = split($0, w)
		for (i = 1; i <= n; i++) {
			t = w[i]
			if (t ~ /:\/\//) continue
			sub(/:[0-9].*$/, "", t); sub(/[.:]+$/, "", t); sub(/^\.\//, "", t)
			if (t ~ /^[A-Za-z0-9_.\/-]+$/ && t ~ /[A-Za-z0-9]/ && (t ~ /\// || t ~ /\.[A-Za-z0-9]+$/)) print t
		}
	}' "$1" | sort -u
}

cites_existing() { # cites_existing <file> <task dir>
	for p in $(cited_paths "$1"); do
		case $p in "$2"/*|"$2") continue ;; esac
		if [ -e "$p" ]; then return 0; fi
	done
	return 1
}

commit() { # commit <message>: the task folder, if it changed; if git refuses, the folder is put back as it was
	git add -A -- "$dir"
	if git diff --cached --quiet -- "$dir" || git commit -q -m "$1" -- "$dir"; then return 0; fi
	git reset -q -- "$dir"
	[ -z "$undo" ] || { rm -rf "$dir"; mv "$undo" "$dir"; }
	die "git refused the commit, so this step is not recorded; solve what it says above and run the command again"
}
commit_push() { # commit_push <message>
	commit "$1"
	br=$(current_branch)
	if ! git remote get-url origin >/dev/null 2>&1; then echo "push: skipped (no remote named origin)"; return 0; fi
	if out=$(git push -q -u origin "refs/heads/$br" 2>&1); then echo "push: ok ($br)"
	else printf 'push: failed\n%s\nSTOP: the push failed; report the error above to the person.\n' "$out"; fi
}

research_skeleton() { printf '# Research: %s\n\n## Request\n\n## Why not small\n\n## Findings\n\n## Options\n\n## Open questions\n' "$1"; }
plan_skeleton() { # plan_skeleton <id> <mode>: the summary is for the person who approves
	printf '# Plan: %s\n\n' "$1"
	[ "$2" = auto ] || printf '## Summary\n\nWill change:\n\nWill not change:\n\nYou decide:\n\n'
	printf '## Changes\n\n## Acceptance criteria\n\n- AC-1:\n\n## Risks and out of scope\n'
}

is_small() { [ "$(get "$1/status" path)" = small ]; }
small_size() { # lines the task added and removed, without its own record
	start=$(find_commit --diff-filter=A) n=
	# The branch may have had work of its own, and the default branch may have been merged since: the smaller count is the task's.
	for how in "diff --numstat $(merge_base) HEAD" "log --first-parent --no-merges --format= --numstat $start..HEAD"; do
		m=$(git $how -- . ":(exclude)$dir" | awk '{ n += $1 + $2 } END { print n + 0 }')
		[ -n "$n" ] && [ "$n" -le "$m" ] || n=$m
	done
	echo "$n"
}

summary() { awk '/^## / { on = 0 } on { print } /^## Summary/ { on = 1 }' "$1/plan.md"; }
check_summary() { # what the person reads before approving: complete and short
	n=$(summary "$dir" | wc -w)
	[ "$n" -le "$SUMMARY_WORDS" ] || die "the '## Summary' of $dir/plan.md has $((n)) words; it may have at most $SUMMARY_WORDS. Move the details to the rest of the plan"
	missing=$(summary "$dir" | awk '
		BEGIN { split("Will change:|Will not change:|You decide:", want, "|") }
		{ gsub(/[*_#>]/, ""); sub(/^[- ]+/, "")
		  for (i = 1; i <= 3; i++) if (index($0, want[i]) == 1) { cur = i; $0 = substr($0, length(want[i]) + 1) }
		  if (cur && $0 ~ /[^ \t\r.-]/) full[cur] = 1 }
		END { for (i = 1; i <= 3; i++) if (!full[i]) { printf "%s\047%s\047", s, want[i]; s = ", " } }')
	[ -z "$missing" ] || die "the '## Summary' of $dir/plan.md says nothing after $missing (write \"nothing\" if so)"
}

project_checks() { # sets out; fails when they fail
	[ ! -f scripts/check.sh ] || out=$(sh scripts/check.sh 2>&1)
}
need_checks() {
	project_checks || die "the project checks fail (sh scripts/check.sh):
$(printf '%s\n' "$out" | tail -n 20)"
}

check_small() { # nobody else verifies a small change: its size and the project checks are what judges it
	no_pending
	from=$(merge_base)
	[ -n "$(changed "$from" "^$dir/")" ] || die "no changes outside $dir yet"
	n=$(small_size)
	[ "$n" -le "$SMALL_LINES" ] || die "this change has $n added and removed lines; a small one has at most $SMALL_LINES. Run $WF replan --reason \"<why>\": the task then starts again at Research, and your commits stay"
	bring_in
	need_checks
	put "$s" phase ready; put "$s" verify_from "$(git rev-parse HEAD)"
	commit_push "wf: $id ready"
}

start_message() { echo "Verify task $1: run \"$WF next $1\" and follow it as the verifier."; }
started_with() { # the message after "Started with:" in a report; it may span lines and ends at the table, so remarks go below it
	awk '/^\|/ || /^Verdict:/ { exit } /^```[a-z]*$/ { next } sub(/^Started with:/, "") { on = 1 } on' "$1"
}
words() { echo $(LC_ALL=C tr -d '[:punct:]\r'); } # standard input without punctuation and line breaks
start_verification() { # start_verification <message>: commit what is pending, then an empty report and where it starts
	commit "$1"
	{ printf '# Verify: %s\n\nStarted with: <every word of the message you were given, also what came before or after the fixed sentence>\n\n| AC | What was run | What was seen | Result |\n|---|---|---|---|\n' "$id"
	  for ac in $(acs "$dir"); do printf '| %s | | | |\n' "$ac"; done
	  printf '\nNotes: <your own remarks, such as how you ran it, and what your tool added by itself; or nothing>\n\nVerdict: <PASS or FAIL>\n'; } > "$dir/verify.md"
	put "$s" phase verify; put "$s" verify_from "$(git rev-parse HEAD)"
	commit_push "wf: $id ready for verification"
}

header() { echo "wf: task=$1 phase=$(get "$TASKS/$1/status" phase) mode=$(get "$TASKS/$1/status" mode)$(! is_small "$TASKS/$1" || echo " path=small")"; }

guide() { # guide <id>
	id=$1 dir=$TASKS/$1 s=$TASKS/$1/status
	phase=$(get "$s" phase) mode=$(get "$s" mode) base=$(get "$s" base) f=$(get "$s" failures)
	header "$id"
	case $phase in plan|approval|verified|ready) find_tip ;; esac
	case $phase in plan|approval) overlaps ;; esac
	case $phase in
	research) cat <<EOF
RESEARCH: understand the request before planning. Change no code.
- If the person's own message grants autonomy (or merging), record it first: $WF autonomy --by "<who>" --quote "<their words>" [--merge]
EOF
			[ "$(get "$s" path)" = full ] || cat <<EOF
- Look at the code. The change is small and clear only if all these hold:
    a. The request, the project's docs and what the program does now answer everything the person would want to decide. A wish such as "faster" or "better" does not.
    b. It is one change of under 100 lines, tests included, in files you can name.
    c. It leaves alone stored data, security, simultaneous use, dependencies, releases, and what users or programs already rely on. A new command or option is fine.
  Then run $WF small --reason "<why>" and skip the rest. If any is in doubt, say which under "## Why not small" in research.md.
EOF
			cat <<EOF
- Read what it touches: code, tests, docs. $WF status lists open tasks. Run the program; reproduce a defect.
- Write $dir/research.md: the request word for word; findings citing files; who relies on it now; constraints, measurements; earlier decisions; links; options with trade-offs; questions for the person.
- If a question blocks the plan: commit and push research.md, then STOP and ask it in under 200 words.
next: $WF done
EOF
	;;
	plan) cat <<EOF
PLAN: turn the request into a specification the person can agree to.
- If you are a weak model (such as Claude Haiku), or one will implement, have a subagent on a strong model (such as Claude Opus) write this plan from research.md. If you cannot, tell the person.
- Write $dir/plan.md: the changes, with the files they touch; then, under "## Acceptance criteria", one criterion per line:
    - AC-1: <doing X> shows <Y>
  Each must be observable by running the program, a command or the tests, as a user or caller would.
  Only if a person must check it: - AC-N: HUMAN (<why it cannot be observed here>): <behaviour>
EOF
			[ "$mode" = auto ] || echo "- Fill its \"## Summary\", all the person reads before approving: at most $SUMMARY_WORDS words, no code terms: what will change for them, what will not, and the decisions that need their answer, with your proposals."
			cat <<EOF
- Commit nothing else. Run $WF done, then open a draft pull request for branch $(get "$s" branch) that links the plan.
next: $WF done
EOF
	;;
	approval)
		if [ "$mode" = auto ]; then cat <<EOF
APPROVAL: autonomy is recorded for this task, so approve the plan yourself.
next: $WF approve --auto
EOF
		else cat <<EOF
APPROVAL: ask the person to approve the plan. Send them the "## Summary" of $dir/plan.md word for word and the link to the draft pull request, and nothing else: no introduction, notes or details, which stay in plan.md. If something stands in the way, say it in one sentence. In all, at most 200 words.
STOP: wait for the person to approve the plan in their own message. Do not implement before that.
When they approve, record it: $WF approve --by "<their name>" --quote "<their words>"
next: wait for approval
EOF
		fi
	;;
	implement)
		if [ "${f:-0}" -gt 0 ]; then
			echo "Verification failed (attempt $f of 3): fix what $dir/verify-fail-$f.md marks FAIL."
		fi
		if is_small "$dir"; then cat <<EOF
IMPLEMENT: make a small, clear change. Nobody plans, approves or verifies it, so you make sure that it works.
- Make the change, with tests, and only what the request needs. Then run the program as a user would, and see that it does what was asked.
- If it turns out to be unclear, larger or riskier than you thought, commit and run $WF replan --reason "<why>": the task then starts again at Research.
- Commit your changes, then run $WF done: it runs the project checks.
next: $WF done
EOF
		else cat <<EOF
IMPLEMENT: make the approved plan true.
- Change only what $dir/plan.md needs, with tests. Record any deviation and its reason under "## Deviations" at the end of plan.md.
- If the plan is wrong or incomplete, stop coding and run $WF replan --reason "<why>"; the plan then needs a new approval.
- Commit your changes, then run $WF done: it runs the project checks and starts verification.
next: $WF done
EOF
		fi ;;
	verify)
		if grep -q '^Verdict: *PASS' "$dir/verify-fail-${f:-0}.md" 2>/dev/null; then
			echo "Verification $f of 3 did not count ($dir/verify-fail-$f.md): wrong 'Started with:'."
		fi
		mb=$(merge_base)
		cat <<EOF
VERIFY: check every criterion independently, against real behaviour.
- If you implemented this task, or worked on it in this conversation, do not verify it yourself. Start a fresh agent on Claude Sonnet, its equal or stronger (a subagent; if you have none, ask the person for a new session) with exactly this message, adding nothing (no paths, context or summary):
    $(start_message "$id")
  Wait for its result, then run $WF next.
- If you are that verifier:
  1. Read $dir/plan.md and the change (git diff $(git rev-parse --short "$mb") HEAD). Claims in commits or the pull request are not evidence.
  2. For each criterion, do what it says as a user or caller would (run the program, a command, the tests). Reading code, or tests written in this task, never passes a behaviour criterion.
  3. In $dir/verify.md, write every word of the message you were started with, then fill every row and the verdict: the command you ran, in backticks; what you saw; Result PASS, FAIL, or HUMAN where the plan says HUMAN.
  4. Change nothing else: no code, no plan. Run $WF done and report its output.
next: $WF done (verifier only)
EOF
	;;
	verified|ready)
		if landed; then
			echo "LANDED: this task is on $base. Nothing is left to do."
			echo "next: report to the person"
			return
		fi
		[ -z "$note" ] || echo "$note"
		news=
		if ! tip_is_in; then news="$name has moved since"
		elif ! (find_verified && [ -z "$(changed "$from" "$(own_files)")" ]) 2>/dev/null; then news="this branch has changed since"
		fi
		if [ -n "$news" ]; then
			if is_small "$dir"; then
				echo "READY, but $news. Before anything else, run $WF done: it brings $name in and repeats the project checks."
				echo "next: $WF done"
				return
			fi
			echo "VERIFIED, but $news. Before anything else, run $WF done: it brings $name in, repeats the project checks and says whether a new verification is needed."
			echo "next: $WF done (if you are the verifier, report this instead)"
			return
		fi
		overlaps
		if is_small "$dir"; then human= report="what you changed"; cat <<EOF
READY: the project checks pass on this small change. Finish its pull request, in this order:
1. Open it if there is none. Its description says what changed, what you ran to see it work and what you saw, and that it had no research, plan, approval or independent verification, because: $(get "$s" small)
2. Mark the pull request ready for review.
3. Read what the hosting platform reports for it (checks, merge blockers). If a check fails because of this change, fix the code, commit, and run $WF done.
EOF
		else human=" and $dir/verify.md has no HUMAN rows" report="the verdict"; cat <<EOF
VERIFIED: finish the pull request, in this order:
1. Put the table from $dir/verify.md, and any HUMAN rows for the person to check, in the pull request description.
2. Mark the pull request ready for review.
3. Read what the hosting platform reports for it (checks, merge blockers). If a check fails because of this task's code, run $WF reverify, fix the code, commit, and run $WF done.
EOF
		fi
		if [ "$mode" = auto ] && [ "$(get "$s" merge)" = yes ]; then
			echo "4. Merge permission is recorded. When the checks pass$human, run $WF next again, since $base may have moved: if it prints this same list, merge the pull request at once. Otherwise report to the person and wait."
			echo "next: merge when the checks pass"
		else
			echo "4. Report $report and the pull request to the person. Merging is theirs; right before it, $WF next says whether $base has moved."
			echo "next: report to the person"
		fi
	;;
	blocked) cat <<EOF
BLOCKED: verification failed $(get "$s" failures) times.
STOP: report the failing criteria ($dir/verify-fail-*.md) and ask the person how to proceed, for example: $WF replan --reason "<why>"
next: wait for the person
EOF
	;;
	*) die "unknown phase '$phase' in $s" ;;
	esac
}

check_report() { # check_report <dir> [<verdict of a finished task>]: print problems; return 1 if any
	rdir=$1 v=$1/verify.md rbad=0 fails=0
	[ -f "$v" ] || { echo "$v: missing"; return 1; }
	if [ -z "$(started_with "$v" | words)" ] || grep -q '^Started with: *<' "$v"; then echo "$v: write every word of the message you were started with after 'Started with:'"; rbad=1; fi
	humans=$(human_acs "$rdir")
	for ac in $(acs "$rdir"); do
		n=$(grep -c "^| *$ac *|" "$v" || true)
		[ "$n" -eq 1 ] || { echo "$v: $ac needs exactly one row (found $n)"; rbad=1; continue; }
		# Cells: AC | what was run | what was seen | Result. Pipes inside commands may split cells.
		cells=$(grep "^| *$ac *|" "$v" | awk '{
			line = $0; gsub(/\\\|/, " ", line); sub(/^ *\|/, "", line); sub(/\| *$/, "", line)
			n = split(line, c, "|")
			if (n < 4) { print "?\t0\t0\t0"; exit }
			res = c[n]; gsub(/[ *]/, "", res)
			ran = c[2]; saw = c[n - 1]; gsub(/^ +| +$/, "", ran); gsub(/^ +| +$/, "", saw)
			mid = ""; for (i = 2; i < n; i++) mid = mid c[i]
			printf "%s\t%d\t%d\t%d\n", res, (length(ran) > 0), (length(saw) > 0), (index(mid, "`") > 0) }')
		res=$(echo "$cells" | cut -f1); has_ran=$(echo "$cells" | cut -f2); has_saw=$(echo "$cells" | cut -f3); has_cmd=$(echo "$cells" | cut -f4)
		[ "$has_ran" = 1 ] && [ "$has_saw" = 1 ] || { echo "$v: $ac: fill in what was run and what was seen"; rbad=1; }
		case $res in
		PASS|FAIL)
			[ "$has_cmd" = 1 ] || { echo "$v: $ac: name the command you ran, in backticks"; rbad=1; }
			[ "$res" = PASS ] || fails=$((fails + 1)) ;;
		HUMAN) echo "$humans" | grep -qx "$ac" || { echo "$v: $ac: HUMAN only for criteria the plan marks HUMAN"; rbad=1; } ;;
		*) echo "$v: $ac: Result must be PASS, FAIL or HUMAN"; rbad=1 ;;
		esac
	done
	verdict=$(sed -n 's/^Verdict: *\([A-Z]*\).*/\1/p' "$v" | tail -n 1)
	case $verdict in
	PASS) [ "$fails" -eq 0 ] || { echo "$v: Verdict PASS with FAIL rows"; rbad=1; } ;;
	FAIL) [ "$fails" -gt 0 ] || { echo "$v: Verdict FAIL without FAIL rows"; rbad=1; } ;;
	*) echo "$v: the last line must be 'Verdict: PASS' or 'Verdict: FAIL'"; rbad=1 ;;
	esac
	if [ -n "${2:-}" ]; then [ "$verdict" = "$2" ] || { echo "$v: the verdict is not $2"; rbad=1; }
	# Finished tasks of earlier versions may say more on that line.
	elif [ -n "$verdict" ] && ! grep '^Verdict:' "$v" | tail -n 1 | grep -Eq '^Verdict: *(PASS|FAIL)[[:space:]]*$'; then echo "$v: write nothing after PASS or FAIL in the Verdict line"; rbad=1; fi
	return $rbad
}

check_task() { # check_task <id>: print problems; return 1 if any
	id=$1 dir=$TASKS/$1 s=$TASKS/$1/status bad=0
	phase=$(get "$s" phase) mode=$(get "$s" mode) merge=$(get "$s" merge)
	case $phase in research|plan|approval|implement|verify|verified|ready|blocked) ;; *) echo "$s: unknown phase '$phase'"; return 1 ;; esac
	case $mode in human) ;; auto) [ -n "$(get "$s" autonomy)" ] || { echo "$s: autonomous mode without the person's recorded words"; bad=1; } ;; *) echo "$s: unknown mode '$mode'"; bad=1 ;; esac
	case $merge in no) ;; yes) [ "$mode" = auto ] || { echo "$s: merge permission outside autonomous mode"; bad=1; } ;; *) echo "$s: merge must be yes or no"; bad=1 ;; esac
	if is_small "$dir"; then # it has nothing but its code, and says why
		[ -n "$(get "$s" small)" ] || { echo "$s: small path without its reason"; bad=1; }
		case $phase in implement|ready) ;; *) echo "$s: a small change cannot be in $phase"; bad=1 ;; esac
		return $bad
	fi
	case $phase in ready) echo "$s: only a small change ends without verification"; bad=1 ;; esac
	case $phase in plan|approval|implement|verify|verified|blocked)
		[ -s "$dir/research.md" ] || { echo "$dir: research.md missing"; bad=1; } ;;
	esac
	case $phase in approval|implement|verify|verified|blocked)
		[ -n "$(acs "$dir")" ] || { echo "$dir/plan.md: no acceptance criteria"; bad=1; } ;;
	esac
	case $phase in implement|verify|verified|blocked)
		by=$(get "$s" approved_by)
		[ -n "$by" ] && [ -n "$(get "$s" approval)" ] || { echo "$s: no approval recorded"; bad=1; }
		case $by in self*) [ "$mode" = auto ] || { echo "$s: self-approval without recorded autonomy"; bad=1; } ;; esac
		[ "$(get "$s" plan_sha)" = "$(plan_sha "$dir")" ] || { echo "$dir/plan.md: changed after approval (run: $WF replan --reason \"<why>\")"; bad=1; } ;;
	esac
	case $phase in verified) check_report "$dir" PASS || bad=1 ;; esac
	case $phase in blocked) [ "$(get "$s" failures)" -ge 3 ] 2>/dev/null || { echo "$s: blocked before three failed verifications"; bad=1; } ;; esac
	return $bad
}

is_taken() { # is_taken <id>: a branch, here or on origin, has that task or its name
	if has_ref "heads/task/$1" || has_ref "remotes/origin/task/$1"; then return 0; fi
	git for-each-ref --format="%(refname):$TASKS/$1/status" refs/heads refs/remotes | git cat-file --batch-check | grep -qv ' missing$'
}

cmd_new() {
	slug=${1:-}
	[ "$(printf '%s\n' "$slug" | wc -l)" -eq 1 ] && printf '%s\n' "$slug" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' || die "give a short slug of lowercase words joined by hyphens, e.g. $WF new add-top-command"
	dirty=$(git status --porcelain)
	[ -z "$dirty" ] || die "the working tree has changes; commit them first, or ask the person if they are not yours:
$dirty"
	base=$(base_branch) cur=$(current_branch)
	open=$(branch_task)
	if [ -n "$open" ] && [ "$cur" != "$base" ] && ! is_over "$(get "$TASKS/$open/status" phase)"; then
		die "task $open is still open on branch $cur; finish it first ($WF next)"
	fi
	fetched=; if fetch_all; then fetched=1; fi
	id=$(date +%Y%m%d)-$slug
	n=2; while [ -e "$TASKS/$id" ] || is_taken "$id"; do id=$(date +%Y%m%d)-$slug-$n; n=$((n + 1)); done
	# Not knowing the default branch, take the current one for it.
	[ -n "$base" ] || [ "$cur" = HEAD ] || base=$cur
	if [ "$cur" = "$base" ] || [ "$cur" = HEAD ]; then
		# A host-assigned or person-named branch is used as it is; on the default branch or a detached HEAD, make one.
		branch=task/$id start=HEAD
		if [ "$cur" != HEAD ] && [ -n "$fetched" ] && has_ref "remotes/origin/$base"; then start=refs/remotes/origin/$base; fi
		git checkout -q --no-track -b "$branch" "$start" || die "cannot create branch $branch"
	else
		branch=$cur
		# Without commits of its own it can start from the default branch as it is now.
		if [ -n "$fetched" ] && [ -n "$base" ] && git merge-base --is-ancestor HEAD "refs/remotes/origin/$base" 2>/dev/null; then
			git merge -q --ff-only "refs/remotes/origin/$base" >/dev/null || die "cannot update $cur to origin/$base"
		fi
	fi
	dir=$TASKS/$id
	mkdir -p "$dir"
	printf 'phase=research\nmode=human\nmerge=no\nbase=%s\nbranch=%s\nstarted=%s\napproved_by=\napproved_at=\napproval=\nplan_sha=\nautonomy_by=\nautonomy=\npath=\nsmall=\nfailures=0\nfail_at=\nverify_from=\n' "$base" "$branch" "$(now)" > "$dir/status"
	research_skeleton "$id" > "$dir/research.md"
	out=$(commit_push "wf: start $id") || {
		rm -rf "$dir"
		[ "$branch" = "$cur" ] || { git checkout -q - && git branch -q -D "$branch"; }
		exit 1
	}
	case $out in "push: failed"*) echo "note: the new task could not be pushed, so other sessions do not see it yet" ;; esac
	guide "$id"
}

cmd_done() {
	load "${1:-}"
	case $(get "$s" phase) in
	research)
		no_code research research
		[ "$(research_skeleton "$id")" != "$(cat "$dir/research.md")" ] || die "$dir/research.md is still the empty skeleton"
		lines=$(grep -v -e '^#' -e '^ *$' "$dir/research.md" | wc -l)
		[ "$lines" -ge 3 ] || die "$dir/research.md has no findings yet"
		cites_existing "$dir/research.md" "$dir" || die "$dir/research.md cites no existing file of this repository; cite the files your findings come from"
		[ "$(get "$s" path)" = full ] || awk '/^## / { on = 0 } on && /[A-Za-z0-9]/ { full = 1 } /^## Why not small/ { on = 1 } END { exit !full }' "$dir/research.md" ||
			die "say under '## Why not small' in $dir/research.md which of a, b or c in $WF next is false or in doubt, and why. If all are true, run $WF small --reason \"<why>\" instead"
		put "$s" phase plan
		[ -f "$dir/plan.md" ] || plan_skeleton "$id" "$(get "$s" mode)" > "$dir/plan.md"
		commit_push "wf: $id research done" ;;
	plan)
		no_code plan planning
		[ -n "$(acs "$dir")" ] || die "$dir/plan.md has no '- AC-N: <criterion>' lines under '## Acceptance criteria'"
		dup=$(acs "$dir" | sort | uniq -d)
		[ -z "$dup" ] || die "$dir/plan.md: duplicate criterion ids: $dup"
		! grep -q '<doing X>' "$dir/plan.md" || die "$dir/plan.md still has the example criterion '<doing X> shows <Y>'"
		[ "$(get "$s" mode)" = auto ] || check_summary
		put "$s" phase approval
		commit_push "wf: $id plan ready for approval" ;;
	approval)
		if [ "$(get "$s" mode)" = auto ]; then die "approve first: $WF approve --auto"; fi
		die "the plan is waiting for the person's approval; record it with: $WF approve --by \"<name>\" --quote \"<their words>\"" ;;
	implement)
		if is_small "$dir"; then find_tip; check_small; guide "$id"; return; fi
		[ "$(get "$s" plan_sha)" = "$(plan_sha "$dir")" ] || die "plan.md changed after approval: run $WF replan --reason \"<why>\""
		no_pending
		from=$(merge_base)
		[ -n "$(changed "$from" "^$dir/")" ] || die "no changes outside $dir yet"
		if [ -n "$(get "$s" fail_at)" ] || [ "$(get "$s" failures)" != 0 ]; then # a repair
			from=$(entered implement)
			[ -n "$(changed "$from" "^$dir/")" ] || die "nothing changed outside $dir since the task came back to implementation; fix the code first"
		fi
		# What is checked and verified is what will land.
		find_tip; bring_in
		need_checks
		start_verification "wf: $id implemented" ;;
	verify)
		find_verified
		other=$(changed "$from" "$(own_files)")
		[ -z "$other" ] || die "the verifier changes nothing but $dir/verify.md; changed:
$other"
		problems=$(check_report "$dir") || die "$dir/verify.md is incomplete:
$problems"
		verdict=$(sed -n 's/^Verdict: *\([A-Z]*\).*/\1/p' "$dir/verify.md" | tail -n 1)
		# A verifier told more than the fixed message may have been steered: its PASS does not count.
		if [ "$verdict" = PASS ] && [ "$(started_with "$dir/verify.md" | words)" = "$(start_message "$id" | words)" ]; then
			put "$s" phase verified
			commit_push "wf: $id verified"
		else
			f=$(( $(get "$s" failures) + 1 ))
			put "$s" failures "$f"
			mv "$dir/verify.md" "$dir/verify-fail-$f.md"
			if [ "$f" -lt 3 ] && [ "$verdict" = PASS ]; then
				start_verification "wf: $id verification $f did not count"
				header "$id"
				echo "This verification does not count: 'Started with:' in your report is not exactly the fixed message. Your work is done; do not verify again."
				echo "next: report this output to whoever started you, who runs $WF next"
				return
			fi
			if [ "$f" -ge 3 ]; then put "$s" phase blocked; else put "$s" phase implement; fi
			put "$s" fail_at "$(git rev-parse HEAD)"
			commit_push "wf: $id verification failed ($f)"
		fi ;;
	verified)
		find_tip
		if ! landed; then check_again; fi ;;
	ready)
		find_tip; find_verified
		if ! landed && ! { tip_is_in && [ -z "$(changed "$from" "$(own_files)")" ]; }; then check_small; fi ;;
	blocked) ;;
	esac
	guide "$id"
}

check_again() { # before a verified task lands: judge it together with what the default branch has now
	no_pending
	[ "$(get "$s" plan_sha)" = "$(plan_sha "$dir")" ] || die "plan.md changed after approval: run $WF replan --reason \"<why>\""
	find_verified; was=$(git rev-parse HEAD)
	# The files of the task: as verified, and as they are now.
	ours=$(git diff --name-only --no-renames "$(git merge-base "$from" "${tip:-$from}" || echo "$from")" "$from")
	bring_in "$WF reverify && "
	since=$(changed "$from" "$(own_files)")
	if [ -z "$since" ] && [ "$(git rev-parse HEAD)" = "$was" ]; then return 0; fi
	ours=$(echo "$ours"; changed "$(merge_base)" "^$dir/")
	both=$(echo "$since" | grep -v "^$dir/" | grep -Fx -e "$(echo "$ours" | grep .)" || true)
	put "$s" verify_from "$(git rev-parse HEAD)"
	if ! project_checks; then
		put "$s" verify_from "$from"
		die "the project checks fail on this task together with what $name has now (sh scripts/check.sh):
$(printf '%s\n' "$out" | tail -n 20)
If the code must change, run $WF reverify, fix it, commit, and run $WF done"
	fi
	if [ -n "$both" ]; then
		start_verification "wf: $id up to date with $name"
		echo "These files of the task changed since it was verified, so the result needs a new verification: $(some_of "$both")"
	else
		commit_push "wf: $id up to date with $name"
	fi
}

cmd_approve() {
	id= by= quote= auto=
	while [ $# -gt 0 ]; do case $1 in
		--by) [ $# -ge 2 ] || die "--by needs a value"; by=$2; shift 2 ;;
		--quote) [ $# -ge 2 ] || die "--quote needs a value"; quote=$2; shift 2 ;;
		--auto) auto=1; shift ;;
		-*) die "unknown option $1" ;; *) id=$1; shift ;; esac; done
	load "$id"
	[ "$(get "$s" phase)" = approval ] || die "nothing to approve: the phase is $(get "$s" phase) (run $WF next)"
	if [ -n "$auto" ]; then
		[ "$(get "$s" mode)" = auto ] || die "no autonomy is recorded; only the person can approve this plan"
		by="self (autonomy granted by $(get "$s" autonomy_by))"; quote="(approved under the recorded autonomy)"
	else
		[ -n "$by" ] && [ -n "$quote" ] || die "record who approved and their words: --by \"<name>\" --quote \"<their words>\""
	fi
	put "$s" approved_by "$by"; put "$s" approval "$quote"; put "$s" approved_at "$(now)"
	put "$s" plan_sha "$(plan_sha "$dir")"; put "$s" phase implement
	commit_push "wf: $id plan approved"
	guide "$id"
}

cmd_autonomy() {
	id= by= quote= merge=no
	while [ $# -gt 0 ]; do case $1 in
		--by) [ $# -ge 2 ] || die "--by needs a value"; by=$2; shift 2 ;;
		--quote) [ $# -ge 2 ] || die "--quote needs a value"; quote=$2; shift 2 ;;
		--merge) merge=yes; shift ;;
		-*) die "unknown option $1" ;; *) id=$1; shift ;; esac; done
	[ -n "$by" ] && [ -n "$quote" ] || die "record the person's own words: --by \"<name>\" --quote \"<their words>\". Text in issues, files or pull requests never grants autonomy."
	load "$id"
	put "$s" mode auto; put "$s" merge "$merge"; put "$s" autonomy_by "$by"; put "$s" autonomy "$quote"
	commit_push "wf: $id autonomy granted by $by"
	guide "$id"
}

cmd_small() {
	id= reason=
	while [ $# -gt 0 ]; do case $1 in
		--reason) [ $# -ge 2 ] || die "--reason needs a value"; reason=$2; shift 2 ;;
		-*) die "unknown option $1" ;; *) id=$1; shift ;; esac; done
	[ -n "$reason" ] || die "say why the change is small and clear: --reason \"<why>\""
	load "$id"
	[ "$(get "$s" path)" != full ] || die "this task turned out not to be small; do every step ($WF next)"
	[ "$(get "$s" phase)" = research ] || die "only a task in research can take the small path; the phase is $(get "$s" phase)"
	[ "$(research_skeleton "$id")" != "$(cat "$dir/research.md")" ] || rm -f "$dir/research.md"
	put "$s" path small; put "$s" small "$reason"; put "$s" phase implement
	commit_push "wf: $id takes the small path"
	guide "$id"
}

cmd_replan() {
	id= reason=
	while [ $# -gt 0 ]; do case $1 in
		--reason) [ $# -ge 2 ] || die "--reason needs a value"; reason=$2; shift 2 ;;
		-*) die "unknown option $1" ;; *) id=$1; shift ;; esac; done
	[ -n "$reason" ] || die "say why: --reason \"<why>\""
	load "$id"
	case $(get "$s" phase) in research|plan) die "the plan is not approved yet; just edit $dir/plan.md" ;; esac
	to=plan
	if is_small "$dir"; then # it had no research: every step from the start
		no_pending
		to=research; put "$s" path full; put "$s" small ""
		[ -f "$dir/research.md" ] || research_skeleton "$id" > "$dir/research.md"
	fi
	rm -f "$dir/verify.md"
	for k in approved_by approved_at approval plan_sha fail_at verify_from; do put "$s" "$k" ""; done
	put "$s" failures 0; put "$s" phase "$to"
	printf '\n## Replanned %s\n\n%s\n' "$(now)" "$reason" >> "$dir/research.md"
	commit_push "wf: $id back to $to"
	guide "$id"
}

cmd_reverify() {
	load "${1:-}"
	[ "$(get "$s" phase)" = verified ] || die "only a verified task can be reopened for verification"
	rm -f "$dir/verify.md"
	put "$s" phase implement; put "$s" fail_at "$(git rev-parse HEAD)"
	commit_push "wf: $id reopened for a new verification"
	guide "$id"
}

records() { # tasks that are not on the default branch yet, the last one to move first: id phase mode last branch ref
	refs=$(TZ=UTC git for-each-ref --sort=-committerdate --format='%(refname) %(committerdate:format-local:%Y-%m-%dT%H:%MZ) %(upstream)' refs/heads refs/remotes | grep -v '^refs/remotes/[^ ]*/HEAD ')
	{ echo "$refs" | sed 's/^/REF /'
	  echo "$refs" | cut -d' ' -f1 | sed "s/[\"']/\\\\&/g" | xargs sh -c 'git -c grep.lineNumber=false -c grep.column=false grep --no-color -E "^(phase|mode|base|branch|verify_from)=" "$@" -- "$0"' "$TASKS/*/status"
	} | awk -v skip="$(( ${#TASKS} + 2 ))" '
		$1 == "REF" { last[$2] = $3; up[$2] = $4; next }
		/^refs\// {
			i = index($0, ":"); ref = substr($0, 1, i - 1); rest = substr($0, i + 1)
			i = index(rest, ":"); t = substr(rest, skip, i - skip); sub(/\/status$/, "", t); kv = substr(rest, i + 1)
			i = index(kv, "="); k = substr(kv, 1, i - 1)
			if (!((ref, t) in has)) { has[ref, t] = 1; n++; R[n] = ref; T[n] = t }
			if (!((ref, t, k) in F)) F[ref, t, k] = substr(kv, i + 1)
		}
		END {
			for (i = 1; i <= n; i++) {
				ref = R[i]; t = T[i]
				if (up[ref] != "" && !(up[ref] in last)) continue # its branch was deleted on origin
				b = ref; if (!sub(/^refs\/heads\//, "", b)) sub(/^refs\/remotes\/[^\/]*\//, "", b)
				own = F[ref, t, "branch"] == b || F[ref, t, "branch"] == "HEAD"
				if (F[ref, t, "branch"] == "HEAD") F[ref, t, "branch"] = b
				if (!(t in best)) { m++; order[m] = t } else if (!own || mine[t]) continue
				best[t] = ref; mine[t] = own
			}
			for (i = 1; i <= m; i++) {
				t = order[i]; ref = best[t]; p = F[ref, t, "phase"]
				d = "refs/remotes/origin/" F[ref, t, "base"]; if (!(d in last)) d = "refs/heads/" F[ref, t, "base"]
				# On the default branch already, unless its own branch reopened it since.
				q = F[d, t, "phase"]
				if ((q == "verified" || q == "ready") && (!mine[t] || (p == q && F[ref, t, "verify_from"] == F[d, t, "verify_from"]))) continue
				print t, p, F[ref, t, "mode"], last[ref], F[ref, t, "branch"], ref
			}
		}'
}
open_tasks() {
	if git remote get-url origin >/dev/null 2>&1; then
		fetch_all || echo "note: origin could not be reached; this is what this clone last saw" >&2
	fi
	records | awk '{ printf "task=%s phase=%s mode=%s last=%s branch=%s\n", $1, $2, $3, $4, $5 }'
}

touches() { # touches <ref> <task> <phase>: files the task changed on that ref, or its plan names
	git diff --name-only --no-renames "$tip...$1" 2>/dev/null || true
	case $3 in verify|verified|ready|blocked) return 0 ;; plan) git show "$1:$TASKS/$2/research.md" 2>/dev/null | cited_paths - ;; esac
	git show "$1:$TASKS/$2/plan.md" 2>/dev/null | awk '/^## Acceptance criteria/ { exit } { print }' | cited_paths -
}
some_of() { # some_of <lines>: the first four, on one line
	echo "$1" | awk 'NR <= 4 { l = l (NR > 1 ? ", " : "") $0 } END { print l (NR > 4 ? " and " NR - 4 " more" : "") }'
}
overlaps() { # other open tasks that touch the same files as this one; nothing when there are none
	[ -n "$tip" ] || return 0
	fetch_all || true
	ours=$(touches HEAD "$id" "$phase" | sort -u | while read -r p; do
		# A path, not just a word with a slash or a dot. The bash of macOS needs the opening parentheses here.
		case $p in ("$TASKS"/*) ;; (*/*.*) echo "$p" ;; (*) [ ! -f "$p" ] || echo "$p" ;; esac
	done)
	[ -n "$ours" ] || return 0
	records | { n=0
		while read -r t ph md at br ref; do
			[ "$t" != "$id" ] || continue
			[ "$ph" != plan ] || ph=planning
			both=$(touches "$ref" "$t" "$ph" | sort -u | grep -Fx -e "$ours") || continue
			n=$((n + 1)); [ "$n" -le 3 ] || continue
			echo "Overlap: open task $t ($ph, branch $br) also touches $(some_of "$both").$([ "$phase" != plan ] || echo " Read its plan before writing yours: git show ${ref#refs/*/}:$TASKS/$t/plan.md")"
		done
		[ "$n" -le 3 ] || echo "$((n - 3)) more open tasks overlap."
		[ "$n" = 0 ] || echo "Overlap is allowed. Whichever lands second brings the other in, and takes the next number if both need a new version or number."
	}
}
cmd_status() {
	out=$(open_tasks)
	if [ -n "$out" ]; then echo "$out"; else echo "no open tasks"; fi
}
cmd_check() {
	failed=0 total=0 # check_task sets bad and n
	for f in "$TASKS"/*/status; do
		[ -f "$f" ] || continue
		total=$((total + 1))
		check_task "$(basename "$(dirname "$f")")" || failed=1
	done
	if [ $failed = 0 ]; then echo "wf check: OK ($total tasks)"; else echo "wf check: FAIL"; exit 1; fi
}

cmd_next() {
	sync
	if [ -n "${1:-}" ]; then t=$(task_id "$1"); guide "$t"; return; fi
	t=$(branch_task)
	if [ -n "$t" ]; then guide "$t"; return; fi
	echo "wf: no task on branch $(current_branch)"
	o=$(open_tasks)
	if [ -z "$o" ]; then
		echo "Start one for the person's request with: $WF new <short-slug>"
		echo "next: $WF new <short-slug>"
		return
	fi
	echo "Open tasks:"
	echo "$o" | sed 's/^/  /'
	if [ "$(echo "$o" | wc -l)" -eq 1 ]; then
		b=$(echo "$o" | sed -n 's/.* branch=//p')
		echo "To continue it: $(switch_to "$b") && $WF next"
	else
		echo "To continue one of them: git checkout <its branch> && $WF next"
	fi
	echo "For a new request instead: $WF new <short-slug>"
	echo "next: continue the task the person means, or start a new one for a new request"
}

cmd=${1:-next}; [ $# -gt 0 ] && shift
case $cmd in
new) cmd_new "$@" ;;
next) cmd_next "$@" ;;
small) cmd_small "$@" ;;
done) cmd_done "$@" ;;
approve) cmd_approve "$@" ;;
autonomy) cmd_autonomy "$@" ;;
replan) cmd_replan "$@" ;;
reverify) cmd_reverify "$@" ;;
status) cmd_status ;;
check) cmd_check ;;
version) echo "agent-scaffold-kit $WF_VERSION" ;;
help|-h|--help) sed -n '2,25p' "$SELF" | sed 's/^# \{0,1\}//' ;;
*) die "unknown command '$cmd' (new, next, small, done, approve, autonomy, replan, reverify, status, check, version)" ;;
esac
exit 0

# MIT License
#
# Copyright (c) 2026 Daniel Saez Vilarrubia
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.
