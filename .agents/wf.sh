#!/bin/sh
# wf.sh: the agent-scaffold-kit workflow tool. POSIX sh and git only.
# Agents: you never need to read this file. Run "sh .agents/wf.sh next".
#
#   sh .agents/wf.sh new <slug>                     start a task (Build)
#   sh .agents/wf.sh next [<id>]                    what the current step needs
#   sh .agents/wf.sh done [<id>]                    check the step, record it, move on
#                                                   (ready: check again before landing)
#   sh .agents/wf.sh small [<id>] --reason <why>    a small, clear change: it gets no Check
#   sh .agents/wf.sh ask [<id>]                     the request leaves something open: ask the person first
#   sh .agents/wf.sh approve [<id>] --by <who> --quote <words>
#   sh .agents/wf.sh autonomy [<id>] --by <who> --quote <words> [--merge]
#   sh .agents/wf.sh reopen [<id>] --reason <why>   back to Build, for more or other work
#   sh .agents/wf.sh status                         tasks not yet on the default branch
#   sh .agents/wf.sh check                          validate every task record (for CI)
#   sh .agents/wf.sh version
#
# Steps: Build, Check by a fresh agent, Fix, then ready. Ask comes before Build
# only when the person has something to decide.
# Output: the first line is "wf: task=<id> phase=<phase> mode=<mode>", with
# "path=small" for a small change; a line starting with "STOP:" means report to
# the person and wait; the last line is "next: <action>". Errors go to standard
# error, with exit status 1.
# Task records live in docs/tasks/<id>/; "status" is written only by this tool.
# Folders without a "status" file (for example older task.yaml tasks) are ignored.
#
# MIT License. The full notice is at the end of this file.
set -eu

WF_VERSION=0.11.0
TASKS=docs/tasks
WF="sh .agents/wf.sh"
SMALL_LINES=200 # a small change has at most this many added and removed lines, tests and docs included
PROPOSAL_WORDS=160 # what the person reads before deciding
DEFECT=10 # what a checker's script exits with when the defect shows; not 1, which a script that crashes gives too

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

is_over() { case $1 in verified|ready) return 0 ;; esac; return 1; } # is_over <phase>: verified is the end of a task of 0.10.0 or older
phase_of() { # phase_of <status file>: an unfinished step of 0.10.0 or older counts as the one that replaced it
	p=$(get "$1" phase)
	case $p in
	blocked) echo ask ;; # it waits for the person, in autonomous mode too
	approval) if [ "$(get "$1" mode)" = auto ]; then echo build; else echo ask; fi ;;
	research|plan|implement|verify) echo build ;;
	*) echo "$p" ;;
	esac
}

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

section() { # section <file> <heading>: the text under "## <heading>"
	[ ! -f "$1" ] || awk -v h="## $2" '/^## / { sub(/[ \t\r]+$/, ""); on = ($0 == h); next } on' "$1"
}
proposal() { # proposal <dir>: the last "## Proposal"; the person's own words may have one too
	[ ! -f "$1/request.md" ] || awk '/^## / { on = ($0 ~ /^## Proposal[ \t\r]*$/); if (on) t = ""; next } on { t = t $0 "\n" } END { printf "%s", t }' "$1/request.md"
}
proposal_sha() { proposal "$1" | awk 'NF' | git hash-object --stdin; }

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

find_checked() { # sets from: the commit the checker judged, or for a small change the project checks
	from=$(git show "HEAD:$s" | sed -n 's/^verify_from=//p')
	[ -n "$from" ] || from=$(entered "$(get "$s" phase)") # 0.8.0 did not push it
	if [ "$(git rev-parse --is-shallow-repository)" = true ] && ! git merge-base --is-ancestor "$from" HEAD 2>/dev/null; then
		git fetch -q --unshallow origin >/dev/null 2>&1 || die "this shallow clone lacks the commit that was checked; run: git fetch --unshallow origin"
	fi
	git merge-base --is-ancestor "$from" HEAD 2>/dev/null || die "this branch no longer has the commit that was checked ($from); restore its history, or run $WF reopen --reason \"<why>\""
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

request_skeleton() { printf '# Request: %s\n\n## Request\n\n' "$1"; }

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

check_proposal() { # what the person reads before deciding: complete and short
	n=$(proposal "$dir" | wc -w)
	[ "$n" -le "$PROPOSAL_WORDS" ] || die "the '## Proposal' of $dir/request.md has $((n)) words; it may have at most $PROPOSAL_WORDS"
	missing=$(proposal "$dir" | awk '
		BEGIN { split("Will change:|Will not change:|You decide:", want, "|") }
		{ gsub(/[*_#>]/, ""); sub(/^[- ]+/, "")
		  for (i = 1; i <= 3; i++) if (index($0, want[i]) == 1) { cur = i; $0 = substr($0, length(want[i]) + 1) }
		  if (cur && $0 ~ /[^ \t\r.-]/) full[cur] = 1 }
		END { for (i = 1; i <= 3; i++) if (!full[i]) { printf "%s\047%s\047", s, want[i]; s = ", " } }')
	[ -z "$missing" ] || die "the '## Proposal' of $dir/request.md says nothing after $missing"
}
need_request() { # the person's words may have headings of their own
	[ -f "$dir/request.md" ] && awk '
		/^## Request[ \t\r]*$/ { on = 1; next }
		/^## (Answer of|Reopened|Decided)/ || /^Will change:/ { on = 0 }
		on && NF && !/^## Proposal[ \t\r]*$/ { full = 1 }
		END { exit !full }' "$dir/request.md" || die "write the person's request word for word under '## Request' in $dir/request.md"
}
need_answer() { # what was proposed is what the person agreed to
	agreed=$(get "$s" proposal_sha)
	[ -n "$agreed" ] || return 0 # nothing was proposed
	if [ "$(get "$s" mode)" = auto ] && [ -z "$(get "$s" approved_by)" ]; then return 0; fi
	[ "$agreed" = "$(proposal_sha "$dir")" ] || die "the person has not agreed to the '## Proposal' of $dir/request.md as it is now: run $WF ask"
}

project_checks() { # sets out; fails when they fail
	[ ! -f scripts/check.sh ] || out=$(sh scripts/check.sh 2>&1)
}
need_checks() {
	project_checks || die "the project checks fail (sh scripts/check.sh):
$(printf '%s\n' "$out" | tail -n 20)"
}

finish() { # finish <commit message>: the project checks and every script of the checker pass; the task is ready
	need_checks
	need_fixed
	[ "$(get "$s" phase)" = verified ] || put "$s" phase ready # a task that 0.10.0 or older verified stays so
	put "$s" verify_from "$(git rev-parse HEAD)"
	commit_push "$1"
}

findings() { # findings <dir>: the numbers of the findings in check.md
	[ ! -f "$1/check.md" ] || awk '/^- [1-9][0-9]* (serious|minor): *[^ ]/ { print $2 }' "$1/check.md" | sort -n
}
rejected() { grep -q "^- $2 not a defect: *[^ ]" "$1/check.md"; } # rejected <dir> <number>
scripts_of() { for f in "$1"/check/*.sh; do [ ! -f "$f" ] || basename "$f" .sh; done | sort -n; }
report_problems() { # report_problems <dir>: what is missing in a checker's report
	[ -f "$1/check.md" ] || { echo "$1/check.md: missing"; return; }
	! grep -q '^<' "$1/check.md" || echo "$1/check.md: replace the lines in <angle brackets>"
	dup=$(findings "$1" | uniq -d)
	[ -z "$dup" ] || echo "$1/check.md: more than one finding has the number" $dup
	[ "$(findings "$1" | uniq)" = "$(scripts_of "$1")" ] ||
		echo "$1/check.md: every finding needs one line '- <number> serious: <what happens, and what should>' (or minor) and its script $1/check/<number>.sh"
}
stray_lines() { # stray_lines <dir>: what the last "## Findings" says that is no finding
	awk '/^## Findings/ { t = ""; on = 1; n = 0; next }
		on && !NF { next }
		on && (/^- [1-9][0-9]* (serious|minor): *[^ ]/ || tolower($0) ~ /^(- )?none\.?[ \t\r]*$/) { n++; next }
		on && n && /^[ \t]/ { next }
		on { t = t $0 "\n" }
		END { if (!n && t == "") t = "(nothing; write none if there is nothing)\n"; printf "%s", t }' "$1/check.md"
}
run_script() { # run_script <number>: sets out and code
	out=$(sh "$dir/check/$1.sh" 2>&1 < /dev/null) && code=0 || code=$?
	left=$(git status --porcelain --no-renames | grep -Ev "^.. \"?$dir/" || true)
	[ -z "$left" ] || die "$dir/check/$1.sh left changes in the repository; undo them, and make it work in a temporary directory:
$left"
}
need_fixed() { # every finding is fixed, or rejected with a reason
	for n in $(findings "$dir"); do
		if rejected "$dir" "$n"; then continue; fi
		run_script "$n"
		[ "$code" = 0 ] || die "$dir/check/$n.sh does not pass (exit status $code). Fix the defect, or say why it is none with a line in $dir/check.md: - $n not a defect: <why>
$(printf '%s\n' "$out" | tail -n 20)"
	done
}

start_message() { echo "Check task $1: run \"$WF next $1\" and follow it as the checker."; }
start_check() { # start_check <message>: commit what is pending, then a report to fill in and where it starts
	commit "$1"
	mkdir -p "$dir/check"
	[ -f "$dir/check.md" ] || printf '# Check: %s\n' "$id" > "$dir/check.md"
	printf '\n## Tried %s\n\n<what you ran to break the change, one line each>\n\n## Findings\n\n<one line for each script: "- <number> serious: <what happens, and what should>", or minor; or: none>\n' "$(now)" >> "$dir/check.md"
	put "$s" phase check; put "$s" verify_from "$(git rev-parse HEAD)"
	commit_push "wf: $id ready for its check"
}

header() { echo "wf: task=$1 phase=$(phase_of "$TASKS/$1/status") mode=$(get "$TASKS/$1/status" mode)$(! is_small "$TASKS/$1" || echo " path=small")"; }

guide() { # guide <id>
	id=$1 dir=$TASKS/$1 s=$TASKS/$1/status
	phase=$(phase_of "$s") mode=$(get "$s" mode) base=$(get "$s" base) was=$(get "$s" phase)
	header "$id"
	case $phase in build|verified|ready) find_tip ;; esac
	case $phase in
	build)
		overlaps
		[ -f "$dir/request.md" ] || is_small "$dir" || echo "This task was started by an older version. Its steps are now Build, Check and Fix; what its other files say still helps you."
		if is_small "$dir"; then cat <<EOF
BUILD: make a small, clear change. Nobody checks it, so you make sure that it works.
- Make the change, with tests, and only what the request needs. Then run the program as a user would, and see that it does what was asked.
- If it turns out to be unclear, larger or riskier than you thought, commit and run $WF reopen --reason "<why>".
- Commit your changes, then run $WF done: it runs the project checks.
next: $WF done
EOF
			return
		fi
		cat <<EOF
BUILD: make what the person asked for, and only that.
- If the person's own message grants autonomy (or merging), record it first: $WF autonomy --by "<who>" --quote "<their words>" [--merge]
- In $dir/request.md, write under "## Request" the person's exact words and later answers. A checker judges your work by this file and the code alone.
- Read the code, tests and docs it touches. Run the program; reproduce a defect.
EOF
		if [ "$mode" = auto ]; then cat <<EOF
- What the request leaves open you decide: write what, and why, under "## Decided" in request.md.
EOF
		elif [ -z "$(get "$s" approved_by)" ]; then cat <<EOF
- If the request, the docs and the program leave open something the person would want to decide, build nothing yet: run $WF ask. A wish such as "faster" or "better" always does.
EOF
		fi
		[ -f "$dir/check.md" ] || cat <<EOF
- If it is one clear change of under 100 lines, tests included, and leaves alone stored data, security, simultaneous use, dependencies, releases and what users or programs rely on, run $WF small --reason "<why>": it then gets no check. A new command or option is fine. In doubt, do not.
EOF
		[ ! -f "$dir/check.md" ] || echo "- What an earlier check found counts until it is fixed or rejected: every script in $dir/check must pass in the end."
		cat <<EOF
- Make the change, with tests. Run the program as a user would and see it work.
- Commit, then run $WF done: it runs the project checks and starts the check.
next: $WF done
EOF
	;;
	ask)
		exact=" word for word, and nothing else: no introduction, notes or details"
		if [ "$was" = blocked ]; then what="what $dir/verify-fail-*.md marks FAIL, in your own words" exact=
		elif [ "$was" = ask ]; then what="the \"## Proposal\" of $dir/request.md"
		elif [ -n "$(section "$dir/plan.md" Summary)" ]; then what="the \"## Summary\" of $dir/plan.md"
		else what="what $dir/plan.md will change and each decision that needs their answer, in your own words, and where the plan is" exact=; fi
		cat <<EOF
ASK: the person decides before you build. Send them $what$exact.
STOP: wait for the person's answer in their own message. Build nothing before that.
When they agree, record it: $WF approve --by "<their name>" --quote "<their words>"
If they want something else, change the proposal and run $WF ask again.
next: wait for the person's answer
EOF
	;;
	check)
		mb=$(git rev-parse --short "$(merge_base)") last=$(findings "$dir" | tail -n 1)
		cat <<EOF
CHECK: a fresh agent tries to break the change.
- If you worked on this change, start a fresh agent (a subagent; else the person opens a new session) on the strongest model you have, even if it is your own. Give it only this message, exactly:
    $(start_message "$id")
  After its result, run $WF next.
- As that checker:
  1. Judge by $dir/request.md and by what worked before (commit $mb). Read the change: git diff $mb HEAD -- . ':!$TASKS'. Read no plans, commit messages or pull requests.
  2. Run it, try to break it: old data and files; several processes at once; errors halfway (refused input, failed write, killed process); odd input; new and old together. Stop when nothing new breaks.
  3. A finding contradicts the request, breaks what worked, or gives wrong or lost results. Style, choices the request leaves open and older defects it does not mention are none.
  4. For each, write $dir/check/<number>.sh: from the repository root it exits $DEFECT while the defect is there, else 0, within a minute, and leaves nothing behind. Fill in $dir/check.md.$([ -z "$last" ] || echo " Numbers go on after $last.")
  5. Change nothing else. Run $WF done; report its output.
next: $WF done (checker only)
EOF
	;;
	fix) cat <<EOF
FIX: the checker found:
$(for n in $(findings "$dir"); do rejected "$dir" "$n" || grep "^- $n [sm]" "$dir/check.md"; done)
- Each has a script: sh $dir/check/<number>.sh exits $DEFECT while the defect shows and 0 once it is gone. Leave the scripts as they are.
- Fix what is a defect by the request or by what worked before, with a test for each and as little other change as possible.
- If one is not a defect, leave the code and add a line to $dir/check.md: - <number> not a defect: <why>
- A fix can break what is near it, old data above all. Run the program on that too.
- Commit, then run $WF done: it runs the scripts and the project checks.
next: $WF done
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
		elif ! (find_checked && [ -z "$(changed "$from" "^$dir/")" ]) 2>/dev/null; then news="this branch has changed since"
		fi
		if [ -n "$news" ]; then
			echo "READY, but $news. Before anything else, run $WF done: it brings $name in, repeats the project checks and says whether the change needs a new check."
			echo "next: $WF done (if you are the checker, report this instead)"
			return
		fi
		overlaps
		human=
		if is_small "$dir"; then how="that nobody else checked it, because: $(get "$s" small)"
		elif [ "$phase" = verified ]; then
			how="the table from $dir/verify.md"
			! grep -q '| *HUMAN *|' "$dir/verify.md" || human=", with the HUMAN rows of $dir/verify.md, which they must check first"
		elif [ -z "$(findings "$dir")" ]; then how="that the check in $dir/check.md found nothing"
		else how="every finding in $dir/check.md with what became of it, those you rejected first"; fi
		cat <<EOF
READY: finish the pull request, in this order:
1. Open it if there is none. Its description says what changed, what you ran to see it work and what you saw, and $how.
2. Mark the pull request ready for review.
3. Read what the hosting platform reports for it (checks, merge blockers). If a check fails because of this change, fix the code, commit, and run $WF done. If the person wants more or something else, run $WF reopen --reason "<why>".
EOF
		if [ "$mode" = auto ] && [ "$(get "$s" merge)" = yes ] && [ -z "$human" ]; then
			echo "4. Merge permission is recorded. When the checks pass, run $WF next again, since $base may have moved: if it prints this same list, merge the pull request at once. Otherwise report to the person and wait."
			echo "next: merge when the checks pass"
		else
			echo "4. Report what you changed and the pull request to the person$human. Merging is theirs; right before it, $WF next says whether $base has moved."
			echo "next: report to the person"
		fi
	;;
	*) die "unknown phase '$phase' in $s" ;;
	esac
}

check_task() { # check_task <id>: print problems; return 1 if any
	id=$1 dir=$TASKS/$1 s=$TASKS/$1/status bad=0
	phase=$(get "$s" phase) mode=$(get "$s" mode) merge=$(get "$s" merge) by=$(get "$s" approved_by)
	case $mode in human) ;; auto) [ -n "$(get "$s" autonomy)" ] || { echo "$s: autonomous mode without the person's recorded words"; bad=1; } ;; *) echo "$s: unknown mode '$mode'"; bad=1 ;; esac
	case $merge in no) ;; yes) [ "$mode" = auto ] || { echo "$s: merge permission outside autonomous mode"; bad=1; } ;; *) echo "$s: merge must be yes or no"; bad=1 ;; esac
	if is_small "$dir"; then # it has nothing but its code, and says why
		[ -n "$(get "$s" small)" ] || { echo "$s: small path without its reason"; bad=1; }
		case $phase in build|implement|ready) ;; *) echo "$s: a small change cannot be in $phase"; bad=1 ;; esac
		return $bad
	fi
	case $phase in
	build|ask) ;;
	check|fix|ready)
		problems=$( (need_request; need_answer) 2>&1) || { echo "${problems#error: }"; bad=1; }
		[ "$phase" != check ] || return $bad
		problems=$(report_problems "$dir")
		[ -z "$problems" ] || { echo "$problems"; bad=1; } ;;
	# The steps of 0.10.0 and older. Their finished tasks stay as they are.
	research|plan|approval) ;;
	implement|verify|verified|blocked)
		[ -n "$by" ] && [ -n "$(get "$s" approval)" ] || { echo "$s: no approval recorded"; bad=1; }
		case $by in self*) [ "$mode" = auto ] || { echo "$s: self-approval without recorded autonomy"; bad=1; } ;; esac
		[ "$phase" != verified ] || [ -s "$dir/verify.md" ] || { echo "$dir/verify.md: missing"; bad=1; } ;;
	*) echo "$s: unknown phase '$phase'"; bad=1 ;;
	esac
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
	printf 'phase=build\nmode=human\nmerge=no\nbase=%s\nbranch=%s\nstarted=%s\napproved_by=\napproved_at=\napproval=\nproposal_sha=\nautonomy_by=\nautonomy=\npath=\nsmall=\nverify_from=\n' "$base" "$branch" "$(now)" > "$dir/status"
	request_skeleton "$id" > "$dir/request.md"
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
	case $(phase_of "$s") in
	build)
		no_pending
		from=$(merge_base)
		[ -n "$(changed "$from" "^$dir/")" ] || die "no changes outside $dir yet"
		if is_small "$dir"; then
			n=$(small_size)
			if [ "$n" -le "$SMALL_LINES" ]; then find_tip; bring_in; finish "wf: $id ready"; guide "$id"; return; fi
			need_request # before the task changes
			echo "This change has $n added and removed lines; a small one has at most $SMALL_LINES, so it gets a check."
			put "$s" path ""; put "$s" small ""
		fi
		need_request; need_answer
		# What is checked is what will land.
		find_tip; bring_in
		need_checks
		start_check "wf: $id built" ;;
	ask) die "the task waits for the person's answer; record it with: $WF approve --by \"<name>\" --quote \"<their words>\"" ;;
	check)
		find_checked
		other=$(changed "$from" "^$dir/check\.md$|^$dir/check/|^$s$")
		[ -z "$other" ] || die "the checker changes nothing but $dir/check.md and $dir/check/; changed:
$other"
		problems=$(report_problems "$dir")
		[ -z "$problems" ] || die "$problems"
		stray=$(stray_lines "$dir")
		[ -z "$stray" ] || die "every line under '## Findings' in $dir/check.md is '- <number> serious: <what happens, and what should>' (or minor) with its script, or none; not:
$stray"
		found=
		for n in $(findings "$dir"); do
			if git cat-file -e "$from:$dir/check/$n.sh" 2>/dev/null; then # an earlier check found it
				if rejected "$dir" "$n"; then continue; fi
				run_script "$n"
				[ "$code" = 0 ] || found=1
				continue
			fi
			for i in 1 2 3; do # one that shows it only now and then would call it fixed by chance
				run_script "$n"
				[ "$code" = "$DEFECT" ] || die "$dir/check/$n.sh does not show its defect every time: it must exit $DEFECT while the defect is there, and exits $code (run $i of 3). Correct it, or drop the finding
$(printf '%s\n' "$out" | tail -n 20)"
			done
			found=1
		done
		if [ -n "$found" ]; then put "$s" phase fix; else put "$s" phase ready; fi
		commit_push "wf: $id checked" ;;
	fix)
		no_pending
		from=$(entered fix)
		{ git diff --quiet "$from" -- "$dir/check" && [ -z "$(git status --porcelain -- "$dir/check")" ]; } || die "the checker's scripts in $dir/check changed; put them back: git checkout $(git rev-parse --short "$from") -- $dir/check"
		lost=$(git show "$from:$dir/check.md" | grep -Fxv -f "$dir/check.md" || true)
		[ -z "$lost" ] || die "only add lines to $dir/check.md; put back:
$lost"
		find_tip; bring_in
		find_checked
		theirs= # what others changed since the check, in the files of the task
		[ -z "$tip" ] || theirs=$(git diff --name-only --no-renames "$(git merge-base "$from" "$tip")" "$tip" | grep -Fx -e "$(changed "$(merge_base)" "^$dir/" | grep .)" || true)
		if [ -n "$theirs" ]; then recheck "$theirs"; else finish "wf: $id ready"; fi ;;
	verified|ready)
		find_tip; find_checked
		if ! landed; then check_again; fi ;;
	*) die "unknown phase '$(get "$s" phase)' in $s" ;;
	esac
	guide "$id"
}

recheck() { # recheck <files>: a new checker sees the task together with what changed
	need_request
	need_checks
	need_fixed
	start_check "wf: $id up to date with $name"
	echo "These files of the task changed since its check, so it needs a new one: $(some_of "$1")"
}
check_again() { # before a finished task lands: judge it together with what the default branch has now
	no_pending
	was=$(git rev-parse HEAD)
	# The files of the task: as checked, and as they are now.
	ours=$(git diff --name-only --no-renames "$(git merge-base "$from" "${tip:-$from}" || echo "$from")" "$from")
	bring_in
	since=$(changed "$from" "^$dir/")
	if [ -z "$since" ] && [ "$(git rev-parse HEAD)" = "$was" ]; then return 0; fi
	if is_small "$dir"; then
		n=$(small_size)
		[ "$n" -le "$SMALL_LINES" ] || die "this change now has $n added and removed lines; a small one has at most $SMALL_LINES. Run $WF reopen --reason \"<why>\": it then gets a check"
		finish "wf: $id up to date with $name"; return
	fi
	ours=$(echo "$ours"; changed "$(merge_base)" "^$dir/")
	both=$(echo "$since" | grep -Fx -e "$(echo "$ours" | grep .)" || true)
	if [ -z "$both" ]; then finish "wf: $id up to date with $name"; return; fi
	recheck "$both"
}

cmd_ask() {
	load "${1:-}"
	case $(phase_of "$s") in build|ask) ;; *) die "ask before you build; to change what was built, run $WF reopen --reason \"<why>\" first" ;; esac
	! is_small "$dir" || die "a small, clear change leaves nothing to ask; run $WF reopen --reason \"<why>\" first"
	need_request
	if ! proposal "$dir" | grep -q 'Will change:'; then
		put "$s" proposal_sha open
		printf '\n## Proposal\n\nWill change:\n\nWill not change:\n\nYou decide:\n\n' >> "$dir/request.md"
		header "$id"
		echo "Fill in the \"## Proposal\" in $dir/request.md. It is all the person reads: at most $PROPOSAL_WORDS words, no code terms. Say what will change for them, what will not, and each decision that needs their answer, with what you propose and why."
		echo "next: $WF ask"
		return
	fi
	check_proposal
	for k in approved_by approved_at approval; do put "$s" "$k" ""; done
	put "$s" proposal_sha open; put "$s" phase ask
	commit_push "wf: $id asks the person"
	guide "$id"
}

answered() { # answered <who> <words>: the person agreed to what was asked
	put "$s" approved_by "$1"; put "$s" approval "$2"; put "$s" approved_at "$(now)"
	[ -z "$(get "$s" proposal_sha)" ] || put "$s" proposal_sha "$(proposal_sha "$dir")"
	put "$s" phase build
	[ ! -f "$dir/request.md" ] || printf '\n## Answer of %s\n\n%s\n' "$1" "$2" >> "$dir/request.md"
}
cmd_approve() {
	id= by= quote=
	while [ $# -gt 0 ]; do case $1 in
		--by) [ $# -ge 2 ] || die "--by needs a value"; by=$2; shift 2 ;;
		--quote) [ $# -ge 2 ] || die "--quote needs a value"; quote=$2; shift 2 ;;
		-*) die "unknown option $1" ;; *) id=$1; shift ;; esac; done
	load "$id"
	[ "$(phase_of "$s")" = ask ] || die "nothing was asked: the phase is $(phase_of "$s") (run $WF next)"
	[ -n "$by" ] && [ -n "$quote" ] || die "record who answered and their words: --by \"<name>\" --quote \"<their words>\""
	answered "$by" "$quote"
	commit_push "wf: $id answered"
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
	[ "$(phase_of "$s")" != ask ] || answered "$by" "$quote" # what was asked is now the agent's to decide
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
	[ "$(phase_of "$s")" = build ] || die "only a task in Build can be called small; the phase is $(phase_of "$s")"
	[ "$(get "$s" path)" != full ] || die "this task turned out not to be small; it gets a check ($WF next)"
	[ "$(request_skeleton "$id")" != "$(cat "$dir/request.md" 2>/dev/null)" ] || rm -f "$dir/request.md"
	put "$s" path small; put "$s" small "$reason"; put "$s" phase build
	commit_push "wf: $id is a small change"
	guide "$id"
}

cmd_reopen() {
	id= reason=
	while [ $# -gt 0 ]; do case $1 in
		--reason) [ $# -ge 2 ] || die "--reason needs a value"; reason=$2; shift 2 ;;
		-*) die "unknown option $1" ;; *) id=$1; shift ;; esac; done
	[ -n "$reason" ] || die "say why: --reason \"<why>\""
	load "$id"
	[ "$(phase_of "$s")" != ask ] || die "the task waits for the person's answer; to ask something else, change the proposal and run $WF ask again"
	put "$s" phase build; put "$s" path full
	if [ -n "$(get "$s" proposal_sha)" ]; then # what they agreed to was the earlier work
		awk 'NR == FNR { if (/^## Proposal[ \t\r]*$/) last = FNR; next } FNR == last { $0 = "## Earlier proposal" } { print }' "$dir/request.md" "$dir/request.md" > "$dir/request.tmp"
		mv "$dir/request.tmp" "$dir/request.md"
	fi
	for k in small verify_from approved_by approved_at approval proposal_sha; do put "$s" "$k" ""; done
	[ -f "$dir/request.md" ] || request_skeleton "$id" > "$dir/request.md"
	printf '\n## Reopened %s\n\n%s\n' "$(now)" "$reason" >> "$dir/request.md"
	commit_push "wf: $id back to Build"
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

touches() { # touches <ref> <task>: files the task changed on that ref, or its request names
	git diff --name-only --no-renames "$tip...$1" 2>/dev/null || true
	git show "$1:$TASKS/$2/request.md" 2>/dev/null | cited_paths -
}
some_of() { # some_of <lines>: the first four, on one line
	echo "$1" | awk 'NR <= 4 { l = l (NR > 1 ? ", " : "") $0 } END { print l (NR > 4 ? " and " NR - 4 " more" : "") }'
}
overlaps() { # other open tasks that touch the same files as this one; nothing when there are none
	[ -n "$tip" ] || return 0
	fetch_all || true
	ours=$(touches HEAD "$id" | sort -u | while read -r p; do
		# A path, not just a word with a slash or a dot. The bash of macOS needs the opening parentheses here.
		case $p in ("$TASKS"/*) ;; (*/*.*) echo "$p" ;; (*) [ ! -f "$p" ] || echo "$p" ;; esac
	done)
	[ -n "$ours" ] || return 0
	records | { n=0
		while read -r t ph md at br ref; do
			[ "$t" != "$id" ] || continue
			both=$(touches "$ref" "$t" | sort -u | grep -Fx -e "$ours") || continue
			n=$((n + 1)); [ "$n" -le 3 ] || continue
			echo "Overlap: open task $t ($ph, branch $br) also touches $(some_of "$both")."
		done
		[ "$n" -le 3 ] || echo "$((n - 3)) more open tasks overlap."
		[ "$n" = 0 ] || echo "Overlap is allowed: whichever lands second brings the other in."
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
done) cmd_done "$@" ;;
small) cmd_small "$@" ;;
ask) cmd_ask "$@" ;;
approve) cmd_approve "$@" ;;
autonomy) cmd_autonomy "$@" ;;
reopen) cmd_reopen "$@" ;;
status) cmd_status ;;
check) cmd_check ;;
version) echo "agent-scaffold-kit $WF_VERSION" ;;
help|-h|--help) sed -n -e '1d' -e '/^# MIT License/q' -e 's/^# \{0,1\}//p' "$SELF" ;;
*) die "unknown command '$cmd' (new, next, done, small, ask, approve, autonomy, reopen, status, check, version)" ;;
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
