#!/bin/sh
# rpi-check.sh: offline structural checks for the RPI workflow.
# Framework-owned; see .agents/rpi/CHECKER.md. POSIX sh and utilities only.
#
# Usage: sh scripts/rpi-check.sh [ROOT]
#   ROOT defaults to the parent of this script's directory.
#
# Exit 0 when every check passes, 1 otherwise. Diagnostics go to stderr as
# "FAIL: [<rule ID>] <diagnostic>". See .agents/rpi/CHECKER.md for rule IDs.
# The diagnostic is usually "<path>[:<line>]: <message>" (a few scaffold
# diagnostics name the path last). Every check runs before exiting.

set -eu

LC_ALL=C
export LC_ALL

if [ "$#" -gt 1 ]; then
	printf 'usage: sh scripts/rpi-check.sh [ROOT]\n' >&2
	exit 2
fi
if [ "$#" -eq 1 ]; then
	ROOT=$(CDPATH= cd -- "$1" && pwd)
else
	ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
fi

FAIL=0
TAB=$(printf '\t')

# fail RULE_ID MESSAGE
fail() {
	printf 'FAIL: [%s] %s\n' "$1" "$2" >&2
	FAIL=1
}

# ---------------------------------------------------------------------------
# Awk modules. Each module is a set of functions that read one line at a
# time, so the same code serves a single-purpose run on one file and the one
# pass that check_task makes over a whole task folder. Output records are
# tab-separated, and their first field is a tag that no other module uses.
# ---------------------------------------------------------------------------

# Shared: strip(line, n) removes a BOM from line 1 and a trailing CR.
# valid_date(d) is 1 for a real calendar date written YYYY-MM-DD.
COMMON_FN='
function strip(s, n) {
	if (n == 1 && substr(s, 1, 3) == sprintf("%c%c%c", 239, 187, 191)) s = substr(s, 4)
	sub(/\r$/, "", s)
	return s
}
function valid_date(d,    y, m, dd, len, max) {
	if (d !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/) return 0
	y = substr(d, 1, 4) + 0; m = substr(d, 6, 2) + 0; dd = substr(d, 9, 2) + 0
	if (y < 1 || m < 1 || m > 12 || dd < 1) return 0
	split("31 28 31 30 31 30 31 31 30 31 30 31", len, " ")
	max = len[m]
	if (m == 2 && ((y % 4 == 0 && y % 100 != 0) || y % 400 == 0)) max = 29
	return (dd <= max)
}
'

# Flat parser.
# Mode "task": the whole file is a flat map. Mode "skill": the map sits
# between a leading "---" line and a closing "---" line.
# Prints "K<TAB>key<TAB>line<TAB>value" per mapping and
# "E<TAB>line<TAB>rule ID<TAB>message" per syntax error. flat_line returns 1
# when a skill's frontmatter has ended and reading should stop.
FLAT_FN='
function flat_init(    i) {
	syn = "RPI-FLAT-SYNTAX"
	fm = "RPI-SKILL-FRONTMATTER"
	ctl = "["
	for (i = 1; i < 32; i++) ctl = ctl sprintf("%c", i)
	ctl = ctl sprintf("%c", 127) "]"
}
function out(s) { if (mode == "skill") buf[++nbuf] = s; else print s }
function err(n, msg, id) { out(sprintf("E\t%d\t%s\t%s", n, (id == "") ? syn : id, msg)) }
function flat_line(line, n,    key, rest, v, c, body, q, val, after) {
	line = strip(line, n)
	if (mode == "skill") {
		if (n == 1) {
			if (line != "---") { err(1, "missing frontmatter: first line must be ---", fm); stop = 1; return 1 }
			return 0
		}
		if (line == "---") { closed = 1; return 1 }
	}
	if (line ~ ctl) { err(n, "control character (tab or other) is not allowed"); return 0 }
	if (line ~ /^[ ]*$/) return 0
	if (line ~ /^#/) return 0
	if (line ~ /^ /) { err(n, "indented line: nesting is not supported"); return 0 }
	if (line == "---" || line == "...") { err(n, "document markers are not supported"); return 0 }
	if (line ~ /^-( |$)/) { err(n, "block lists are not supported"); return 0 }
	if (line ~ /^\[/) { err(n, "flow lists are not supported"); return 0 }
	if (line ~ /^\{/) { err(n, "inline maps are not supported"); return 0 }
	if (line ~ /^[&*]/) { err(n, "anchors and aliases are not supported"); return 0 }
	if (!match(line, /^[^:]*:/)) { err(n, "expected key: \"value\""); return 0 }
	key = substr(line, 1, RLENGTH - 1)
	rest = substr(line, RLENGTH + 1)
	if (key !~ /^[a-z][a-z0-9_]*$/) {
		err(n, "invalid key \"" key "\" (lowercase letter, then lowercase letters, digits, or underscores)")
		return 0
	}
	if (rest == "") { err(n, "missing value for \"" key "\" (nested mappings are not supported)"); return 0 }
	if (substr(rest, 1, 1) != " " || substr(rest, 2, 1) == " ") {
		err(n, "expected exactly one space after the colon of \"" key "\"")
		return 0
	}
	v = substr(rest, 2)
	c = substr(v, 1, 1)
	if (c != "\"") {
		if (c == "\047") err(n, "single-quoted value for \"" key "\": use double quotes")
		else if (c == "&") err(n, "anchors are not supported")
		else if (c == "*") err(n, "aliases are not supported")
		else if (c == "|" || c == ">") err(n, "block scalars are not supported")
		else if (c == "[") err(n, "flow lists are not supported")
		else if (c == "{") err(n, "inline maps are not supported")
		else err(n, "value for \"" key "\" must be double-quoted")
		return 0
	}
	body = substr(v, 2)
	if (index(body, "\\")) { err(n, "escape sequences are not supported in \"" key "\""); return 0 }
	q = index(body, "\"")
	if (!q) { err(n, "unclosed double quote in \"" key "\" (multiline values are not supported)"); return 0 }
	val = substr(body, 1, q - 1)
	after = substr(body, q + 1)
	if (after ~ /^ +#/) { err(n, "inline comments are not supported"); return 0 }
	if (after != "") { err(n, "unexpected content after the closing quote of \"" key "\""); return 0 }
	if (key in seen) { err(n, "duplicate key \"" key "\" (first on line " seen[key] ")"); return 0 }
	seen[key] = n
	kv[key] = val
	out(sprintf("K\t%s\t%d\t%s", key, n, val))
	return 0
}
function flat_end(nr,    i) {
	if (mode != "skill") return
	if (stop) { print buf[1]; return }
	if (!closed) {
		if (nr == 0) printf "E\t1\t%s\tmissing frontmatter: file is empty\n", fm
		else printf "E\t1\t%s\tunclosed frontmatter: no closing ---\n", fm
		return
	}
	for (i = 1; i <= nbuf; i++) print buf[i]
}
'
FLAT_AWK=$COMMON_FN$FLAT_FN'
BEGIN { flat_init() }
{ if (flat_line($0, NR)) exit }
END { flat_end(NR) }
'

parse_flat() {
	awk -v mode="$2" "$FLAT_AWK" "$1"
}

# Report "E" records from parser output ($1) against path $2. Returns 1 if any.
report_errors() {
	re_bad=0
	while IFS="$TAB" read -r re_tag re_line re_id re_msg; do
		[ "$re_tag" = "E" ] || continue
		fail "$re_id" "$2:$re_line: $re_msg"
		re_bad=1
	done <<EOF
$1
EOF
	return "$re_bad"
}

has_frontmatter() {
	awk "$COMMON_FN"'NR == 1 { found = (strip($0, 1) == "---"); exit }
	END { exit !found }' "$1"
}

# Acceptance criteria (plan.md) and the Verify table (verify.md), read in
# that order. Prints "A<TAB>path<TAB>line<TAB>rule ID<TAB>message",
# "N<TAB>count" (defined ACs), and, when a report is given, "P<TAB>1|0"
# (1 = table valid and every Result PASS or HUMAN).
AC_FN='
function ac_err(f, n, id, msg) { printf "A\t%s\t%d\t%s\t%s\n", f, n, id, msg; vbad = (f == vrel) ? 1 : vbad }
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function cells(s,    n, k) {
	s = trim(s)
	sub(/^\|/, "", s); sub(/\|$/, "", s)
	n = split(s, cell, "|")
	for (k = 1; k <= n; k++) cell[k] = trim(cell[k])
	return n
}
function ac_line(line, fnr,    id, rest, n) {
	if (fnr == 1) acfile++
	line = strip(line, fnr)
	if (acfile == 1) {
		if (line ~ /^##?[ \t]/) { in_ac = (line ~ /^## Acceptance criteria[ \t]*$/); return }
		if (!in_ac || line !~ /^- AC-/) return
		if (line !~ /^- AC-[1-9][0-9]*: [^[:space:]]/) { ac_err(prel, fnr, "RPI-AC-FORMAT", "malformed acceptance criterion (expected \"- AC-N: text\" with N a positive integer)"); return }
		id = line; sub(/^- /, "", id); sub(/:.*/, "", id)
		if (id in defined) { ac_err(prel, fnr, "RPI-AC-UNIQUE", "duplicate acceptance criterion " id " (first on line " defined[id] ")"); return }
		defined[id] = fnr; order[++nac] = id
		rest = line; sub(/^- AC-[1-9][0-9]*: /, "", rest)
		if (rest ~ /^Human check \([^)]*[^ \t)][^)]*\): [^[:space:]]/) human[id] = 1
		return
	}
	if (acfile != 2) return
	if (state == 0) {
		if (line ~ /^Implemented by:/) {
			implc++
			if (implc == 1) implfirst = fnr
			if (implc > 1) ac_err(vrel, fnr, "RPI-REPORT-IMPLEMENTED-BY", "duplicate \"Implemented by:\" line (first on line " implfirst ")")
			rest = line
			sub(/^Implemented by:[ \t]*/, "", rest)
			if (trim(rest) == "") ac_err(vrel, fnr, "RPI-REPORT-IMPLEMENTED-BY", "blank \"Implemented by:\" value")
			return
		}
		if (line ~ /^[ \t]*\|/ && cells(line) == 4 && cell[1] == "AC ID" && cell[2] == "Method" && cell[3] == "Evidence" && cell[4] == "Result") {
			if (implc == 0) ac_err(vrel, fnr, "RPI-REPORT-IMPLEMENTED-BY", "missing \"Implemented by:\" line before the table")
			state = 1; hline = fnr
		}
		return
	}
	if (state >= 1 && line ~ /^Implemented by:/) {
		if (implc == 0) ac_err(vrel, fnr, "RPI-REPORT-IMPLEMENTED-BY", "missing \"Implemented by:\" line before the table")
		else ac_err(vrel, fnr, "RPI-REPORT-IMPLEMENTED-BY", "duplicate \"Implemented by:\" line (first on line " implfirst ")")
		return
	}
	if (state == 1) {
		if (line !~ /^[ \t]*\|[-:| \t]+$/ || line !~ /-/) { ac_err(vrel, fnr, "RPI-REPORT-TABLE", "expected the table separator row after the header"); state = 3; return }
		state = 2; return
	}
	if (state == 2) {
		if (line !~ /^[ \t]*\|/) { state = 3 }
		else {
			n = cells(line)
			if (n != 4) { ac_err(vrel, fnr, "RPI-REPORT-ROW", "row must have exactly 4 cells (encode literal pipes as &#124;)"); return }
			id = cell[1]
			if (id !~ /^AC-[1-9][0-9]*$/) { ac_err(vrel, fnr, "RPI-REPORT-ROW", "invalid AC ID \"" id "\""); return }
			if (cell[2] == "") ac_err(vrel, fnr, "RPI-REPORT-ROW", "blank Method for " id)
			if (cell[3] == "") ac_err(vrel, fnr, "RPI-REPORT-ROW", "blank Evidence for " id)
			if (cell[4] == "FAIL") anyfail = 1
			else if (cell[4] == "HUMAN") { if ((id in defined) && !(id in human)) ac_err(vrel, fnr, "RPI-REPORT-HUMAN", "Result HUMAN for " id " needs its plan.md criterion to start with \"Human check (<reason>): \"") }
			else if (cell[4] != "PASS") ac_err(vrel, fnr, "RPI-REPORT-ROW", "Result for " id " must be PASS, FAIL or HUMAN, found \"" cell[4] "\"")
			if (id in row) ac_err(vrel, fnr, "RPI-REPORT-COVERAGE", "duplicate row for " id " (first on line " row[id] ")")
			else { row[id] = fnr; rows++ }
			return
		}
	}
	if (state == 3 && line ~ /^Overall verdict:/) verdict = 1
}
function ac_end(    i, id) {
	printf "N\t%d\n", nac
	if (!hasverify) return
	if (!hline) {
		if (hasverify && implc == 0) ac_err(vrel, 1, "RPI-REPORT-IMPLEMENTED-BY", "missing \"Implemented by:\" line before the table")
		ac_err(vrel, 1, "RPI-REPORT-TABLE", "missing table with header | AC ID | Method | Evidence | Result |")
	}
	else {
		if (!verdict) ac_err(vrel, hline, "RPI-REPORT-VERDICT", "missing \"Overall verdict:\" line after the table")
		for (i = 1; i <= nac; i++) if (!(order[i] in row)) ac_err(vrel, hline, "RPI-REPORT-COVERAGE", "missing row for " order[i])
		for (id in row) if (!(id in defined)) ac_err(vrel, row[id], "RPI-REPORT-COVERAGE", id " is not defined in the plan")
	}
	printf "P\t%d\n", (hline && !vbad && !anyfail) ? 1 : 0
}
'
AC_AWK=$COMMON_FN$AC_FN'
{ ac_line($0, FNR) }
END { ac_end() }
'

# Spike prototype declaration (plan.md): sets spfound.
SPIKE_FN='
function sp_line(line, n) {
	line = strip(line, n)
	if (line ~ /^Prototype: none$/ || line ~ /^Prototype: disposable - [^[:space:]]/) spfound = 1
}
'

has_spike_prototype() {
	awk "$COMMON_FN$SPIKE_FN"'{ sp_line($0, NR); if (spfound) exit }
	END { exit !spfound }' "$1"
}

# Epic child tasks (plan.md) of the epic epic_id.
# Prints "G<TAB>line<TAB>rule ID<TAB>message", "C<TAB>child_id" per valid
# unique child, and "H<TAB>count".
CHILD_FN='
function ch_err(n, id, msg) { printf "G\t%d\t%s\t%s\n", n, id, msg }
function ch_line(line, n,    cid, d) {
	line = strip(line, n)
	if (line ~ /^##?[ \t]/) { in_ch = (line ~ /^## Child tasks[ \t]*$/); return }
	if (!in_ch || line !~ /^- Child:/) return
	if (line !~ /^- Child: [0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[a-z0-9]+(-[a-z0-9]+)*: [^[:space:]]/) {
		ch_err(n, "RPI-EPIC-CHILD-FORMAT", "malformed child entry (expected \"- Child: <YYYYMMDD-slug>: <summary>\")")
		return
	}
	cid = line; sub(/^- Child: /, "", cid); sub(/:.*/, "", cid)
	d = substr(cid, 1, 8)
	if (!valid_date(substr(d, 1, 4) "-" substr(d, 5, 2) "-" substr(d, 7, 2))) {
		ch_err(n, "RPI-EPIC-CHILD-FORMAT", "invalid calendar date in child task ID \"" cid "\"")
		return
	}
	if (cid == epic_id) {
		ch_err(n, "RPI-EPIC-CHILD-UNIQUE", "child task \"" cid "\" must not reference the epic itself")
		return
	}
	if (cid in chseen) {
		ch_err(n, "RPI-EPIC-CHILD-UNIQUE", "duplicate child task \"" cid "\" (first on line " chseen[cid] ")")
		return
	}
	chseen[cid] = n
	nch++
	printf "C\t%s\n", cid
}
'
CHILD_AWK=$COMMON_FN$CHILD_FN'
{ ch_line($0, NR) }
END { printf "H\t%d\n", nch + 0 }
'

# One pass over a task folder. Operands: task.yaml (if readable) first, then
# the folder's readable *.md files in glob order. Prints the flat parser's
# records for task.yaml; the "A", "N" and "P" records for plan.md and
# verify.md when acfast is 1; the "G", "C" and "H" records for plan.md; then
# "M<TAB>x<bits>", one frontmatter bit per *.md operand, and
# "V<TAB>name<TAB>updated<TAB>approved_at<TAB>approved_by<TAB>research line<TAB>prototype"
# with 1 for valid or present. RPI_TASK_NAME holds the folder name.
TASK_AWK=$COMMON_FN$FLAT_FN$AC_FN$SPIKE_FN$CHILD_FN'
BEGIN {
	flat_init()
	for (i = 1; i < ARGC; i++) {
		b = ARGV[i]
		sub(/.*\//, "", b)
		if (b == "task.yaml") role[ARGV[i]] = "t"
		else {
			role[ARGV[i]] = (b == "plan.md") ? "p" : (b == "verify.md") ? "v" : "m"
			ord[ARGV[i]] = ++nmd
		}
	}
}
{
	r = role[FILENAME]
	if (r == "t") { flat_line($0, FNR); next }
	if (FNR == 1 && strip($0, 1) == "---") hasfm[ord[FILENAME]] = 1
	if (r == "p") {
		if ($0 ~ /^Research: skipped - [^[:space:]]/) rline = 1
		sp_line($0, FNR)
		epic_id = kv["id"]
		ch_line($0, FNR)
	}
	if (acfast && (r == "p" || r == "v")) ac_line($0, FNR)
}
END {
	if (acfast) ac_end()
	printf "H\t%d\n", nch + 0
	bits = "x"
	for (i = 1; i <= nmd; i++) bits = bits ((i in hasfm) ? 1 : 0)
	printf "M\t%s\n", bits
	name = ENVIRON["RPI_TASK_NAME"]
	nameok = name ~ /^[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[a-z0-9]+(-[a-z0-9]+)*$/ &&
		valid_date(substr(name, 1, 4) "-" substr(name, 5, 2) "-" substr(name, 7, 2))
	approver = kv["approved_by"] ~ /^[A-Za-z0-9][A-Za-z0-9._-]* \([^()]*[^() ][^()]*\)$/
	printf "V\t%d\t%d\t%d\t%d\t%d\t%d\n", nameok, valid_date(kv["updated"]), valid_date(kv["approved_at"]), approver, rline, spfound
}
'

# Check whether exact line $1 appears in newline-delimited list $2.
line_in_list() {
	[ -n "$2" ] && printf '%s\n' "$2" | grep -Fqx -- "$1"
}

# Validate one epic child task without clobbering parent t_* variables.
# Prints nothing on success; calls fail directly on violations.
check_epic_child() {
	ce_rel=$1
	ce_id=$2
	ce_epic_branch=$3
	ce_epic_pr=$4
	ce_seen_branches=$5
	ce_seen_prs=$6
	ce_dir=$ROOT/docs/tasks/$ce_id
	ce_yaml=$ce_dir/task.yaml
	ce_last_branch=""
	ce_last_pr=""

	if [ ! -f "$ce_yaml" ] || [ ! -r "$ce_yaml" ]; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" is missing readable docs/tasks/$ce_id/task.yaml"
		return 0
	fi
	ce_out=$(parse_flat "$ce_yaml" task)
	ce_bad=0
	ce_schema=""
	ce_type=""
	ce_status=""
	ce_vskip=""
	ce_branch=""
	ce_pr=""
	ce_key_count=0
	ce_unknown=0
	while IFS="$TAB" read -r ce_tag ce_k ce_line ce_val; do
		case "$ce_tag" in
			E) ce_bad=1 ;;
			K)
				if is_task_key "$ce_k"; then
					ce_key_count=$((ce_key_count + 1))
					case "$ce_k" in
						schema) ce_schema=$ce_val ;;
						type) ce_type=$ce_val ;;
						status) ce_status=$ce_val ;;
						verify_skipped_reason) ce_vskip=$ce_val ;;
						task_branch) ce_branch=$ce_val ;;
						pull_request) ce_pr=$ce_val ;;
					esac
				else
					ce_unknown=1
				fi
				;;
		esac
	done <<EOF
$ce_out
EOF
	if [ "$ce_bad" -ne 0 ]; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" has invalid task.yaml syntax"
		return 0
	fi
	if [ "$ce_unknown" -ne 0 ] || [ "$ce_key_count" -ne 23 ] || [ "$ce_schema" != "2" ]; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" must have valid schema \"2\" task.yaml"
		return 0
	fi
	if [ "$ce_type" = "epic" ]; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" must not have type \"epic\""
	fi
	if [ "$ce_status" != "verified" ]; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" must have status \"verified\" (found \"$ce_status\")"
	fi
	if [ -n "$ce_vskip" ]; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" must not skip verify"
	fi
	if [ ! -f "$ce_dir/verify.md" ]; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" is missing verify.md"
	fi
	if [ -z "$ce_branch" ]; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" must have a nonblank task_branch"
	elif [ "$ce_branch" = "$ce_epic_branch" ]; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" shares task_branch \"$ce_branch\" with the epic"
	elif line_in_list "$ce_branch" "$ce_seen_branches"; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" shares task_branch \"$ce_branch\" with another child task"
	else
		ce_last_branch=$ce_branch
	fi
	if [ -z "$ce_pr" ]; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" must have a nonblank pull_request"
	elif [ "$ce_pr" = "$ce_epic_pr" ]; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" shares pull_request \"$ce_pr\" with the epic"
	elif line_in_list "$ce_pr" "$ce_seen_prs"; then
		fail RPI-EPIC-CHILD-VERIFIED "$ce_rel/plan.md: child task \"$ce_id\" shares pull_request \"$ce_pr\" with another child task"
	else
		ce_last_pr=$ce_pr
	fi
}

# ---------------------------------------------------------------------------
# Task state.
# ---------------------------------------------------------------------------
TASK_KEYS="schema id type status phase research_tool research_model plan_review_tool plan_review_model plan_tool plan_model implement_tool implement_model verify_tool verify_model research_skipped_reason verify_skipped_reason approved_by approved_at base_branch task_branch pull_request updated"

is_task_key() {
	case " $TASK_KEYS " in
		*" $1 "*) return 0 ;;
	esac
	return 1
}

# Load parser output ($1) into t_<key> variables; reports unknown keys ($2 = path).
load_task_keys() {
	lt_bad=0
	for lt_k in $TASK_KEYS; do
		eval "t_$lt_k=''; has_$lt_k=0"
	done
	while IFS="$TAB" read -r lt_tag lt_key lt_line lt_val; do
		[ "$lt_tag" = "K" ] || continue
		if is_task_key "$lt_key"; then
			eval "t_$lt_key=\$lt_val; has_$lt_key=1"
		else
			fail RPI-TASK-SCHEMA "$2:$lt_line: unknown key \"$lt_key\""
			lt_bad=1
		fi
	done <<EOF
$1
EOF
	for lt_k in $TASK_KEYS; do
		eval "lt_has=\$has_$lt_k"
		if [ "$lt_has" -eq 0 ]; then
			fail RPI-TASK-SCHEMA "$2: missing required key \"$lt_k\""
			lt_bad=1
		fi
	done
	return "$lt_bad"
}

# phase_index PHASE: sets pi to 0-3, or -1 for an unknown phase.
phase_index() {
	case "$1" in
		research) pi=0 ;;
		plan) pi=1 ;;
		implement) pi=2 ;;
		verify) pi=3 ;;
		*) pi=-1 ;;
	esac
}

check_md_frontmatter() {
	for cm_f in "$1"/*.md; do
		[ -f "$cm_f" ] || continue
		if has_frontmatter "$cm_f"; then
			fail RPI-MD-FRONTMATTER "$2/${cm_f##*/}: task Markdown must not have frontmatter (state lives in task.yaml)"
		fi
	done
}

check_template() {
	ct_rel=docs/tasks/_template
	for ct_f in task.yaml research.md plan.md log.md verify.md; do
		[ -f "$1/$ct_f" ] || fail RPI-SCAFFOLD-FILES "missing required file: $ct_rel/$ct_f"
	done
	check_md_frontmatter "$1" "$ct_rel"
	[ -f "$1/task.yaml" ] || return 0
	ct_out=$(parse_flat "$1/task.yaml" task)
	report_errors "$ct_out" "$ct_rel/task.yaml" || return 0
	load_task_keys "$ct_out" "$ct_rel/task.yaml" || return 0
	[ "$t_schema" = "2" ] || fail RPI-TASK-SCHEMA "$ct_rel/task.yaml: unsupported schema \"$t_schema\" (expected \"2\")"
}

# readable FILE: true for a regular file that can be read.
readable() {
	[ -f "$1" ] && [ -r "$1" ]
}

check_task() {
	ck_dir=$1
	ck_name=${ck_dir##*/}
	ck_rel=docs/tasks/$ck_name
	ck_yaml=$ck_rel/task.yaml

	# One awk pass reads every readable file of the folder. A file that
	# cannot be read goes to its single-purpose helper at its own step, so
	# any error the helper prints appears where it always did.
	ck_hasv=0
	[ ! -f "$ck_dir/verify.md" ] || [ ! -f "$ck_dir/plan.md" ] || ck_hasv=1
	ck_acfast=0
	if readable "$ck_dir/plan.md" && { [ "$ck_hasv" -eq 0 ] || [ -r "$ck_dir/verify.md" ]; }; then
		ck_acfast=1
	fi
	set --
	if readable "$ck_dir/task.yaml"; then
		set -- "$ck_dir/task.yaml"
	fi
	for ck_f in "$ck_dir"/*.md; do
		if readable "$ck_f"; then
			set -- "$@" "$ck_f"
		fi
	done
	ck_all=$(RPI_TASK_NAME=$ck_name awk -v mode=task -v prel="$ck_rel/plan.md" -v hasverify="$ck_hasv" \
		-v vrel="$ck_rel/verify.md" -v acfast="$ck_acfast" "$TASK_AWK" "$@" < /dev/null)
	ck_bits="" ck_name_ok=0 ck_upd_ok=0 ck_appr_at_ok=0 ck_appr_ok=0 ck_rline=0 ck_proto=0
	while IFS="$TAB" read -r ck_tag ck_a ck_b ck_c ck_d ck_e ck_g; do
		case "$ck_tag" in
			M) ck_bits=${ck_a#x} ;;
			V) ck_name_ok=$ck_a ck_upd_ok=$ck_b ck_appr_at_ok=$ck_c ck_appr_ok=$ck_d ck_rline=$ck_e ck_proto=$ck_g ;;
		esac
	done <<EOF
$ck_all
EOF

	for ck_f in "$ck_dir"/*.md; do
		[ -f "$ck_f" ] || continue
		if [ -r "$ck_f" ]; then
			ck_bit=${ck_bits%"${ck_bits#?}"}
			ck_bits=${ck_bits#?}
			[ "$ck_bit" = 1 ] || continue
		else
			has_frontmatter "$ck_f" || continue
		fi
		fail RPI-MD-FRONTMATTER "$ck_rel/${ck_f##*/}: task Markdown must not have frontmatter (state lives in task.yaml)"
	done

	if [ "$ck_name_ok" -ne 1 ]; then
		fail RPI-TASK-FOLDER-NAME "$ck_rel: task folder must be named YYYYMMDD-slug with a valid date and a lowercase hyphenated slug"
	fi

	if [ ! -f "$ck_dir/task.yaml" ]; then
		fail RPI-TASK-STATE-FILE "$ck_rel: missing task.yaml"
		return 0
	fi
	if [ -r "$ck_dir/task.yaml" ]; then
		ck_out=$ck_all
	else
		ck_out=$(parse_flat "$ck_dir/task.yaml" task)
	fi
	report_errors "$ck_out" "$ck_yaml" || return 0
	load_task_keys "$ck_out" "$ck_yaml" || return 0

	if [ "$t_schema" != "2" ]; then
		fail RPI-TASK-SCHEMA "$ck_yaml: unsupported schema \"$t_schema\" (expected \"2\")"
		return 0
	fi

	# Placeholders belong only in docs/tasks/_template/.
	for ck_k in $TASK_KEYS; do
		eval "ck_v=\$t_$ck_k"
		case "$ck_v" in
			*"<"*">"*) fail RPI-PLACEHOLDER "$ck_yaml: \"$ck_k\" contains a placeholder (\"<...>\" segment) in \"$ck_v\"; placeholders are only allowed in docs/tasks/_template/" ;;
		esac
	done

	[ "$t_id" = "$ck_name" ] || fail RPI-TASK-ID "$ck_yaml: id \"$t_id\" does not match folder \"$ck_name\""

	case "$t_type" in
		change|trivial|spike|epic) ;;
		*) fail RPI-TYPE "$ck_yaml: invalid type \"$t_type\" (expected change, trivial, spike, or epic)" ;;
	esac

	ck_pair_ok=1
	case "$t_status" in
		draft|approved|verified) ;;
		*) fail RPI-LIFECYCLE "$ck_yaml: invalid status \"$t_status\" (expected draft, approved, or verified)"; ck_pair_ok=0 ;;
	esac
	phase_index "$t_phase"
	ck_cur=$pi
	if [ "$ck_cur" -lt 0 ]; then
		fail RPI-LIFECYCLE "$ck_yaml: invalid phase \"$t_phase\" (expected research, plan, implement, or verify)"
		ck_pair_ok=0
	fi
	if [ "$ck_pair_ok" -eq 1 ]; then
		case "$t_phase/$t_status" in
			research/draft|plan/draft|implement/approved|verify/approved|verify/verified) ;;
			*) fail RPI-LIFECYCLE "$ck_yaml: invalid phase/status pair \"$t_phase / $t_status\"" ;;
		esac
	fi

	[ "$ck_upd_ok" -eq 1 ] || fail RPI-DATES "$ck_yaml: updated \"$t_updated\" is not a valid YYYY-MM-DD date"
	if [ -n "$t_approved_at" ] && [ "$ck_appr_at_ok" -ne 1 ]; then
		fail RPI-DATES "$ck_yaml: approved_at \"$t_approved_at\" is not a valid YYYY-MM-DD date"
	fi

	case "$t_status" in
		approved|verified)
			[ -n "$t_approved_by" ] || fail RPI-APPROVAL-REQUIRED "$ck_yaml: approved_by is required once approved"
			[ -n "$t_approved_at" ] || fail RPI-APPROVAL-REQUIRED "$ck_yaml: approved_at is required once approved"
			[ -n "$t_pull_request" ] || fail RPI-APPROVAL-REQUIRED "$ck_yaml: pull_request is required once approved"
			;;
		draft)
			if [ -n "$t_approved_by" ] || [ -n "$t_approved_at" ]; then
				fail RPI-DRAFT-UNAPPROVED "$ck_yaml: approved_by and approved_at must be blank while draft"
			fi
			;;
	esac

	if [ -n "$t_approved_by" ] && [ "$ck_appr_ok" -ne 1 ]; then
		fail RPI-APPROVER-FORMAT "$ck_yaml: approved_by \"$t_approved_by\" must be \"<user> (<where approved>)\", where <user> is the approver's code-host handle, e.g. \"jane.doe_2 (chat)\""
	fi

	[ -n "$t_base_branch" ] || fail RPI-BRANCHES "$ck_yaml: base_branch is required"
	[ -n "$t_task_branch" ] || fail RPI-BRANCHES "$ck_yaml: task_branch is required"
	if { [ -n "$t_plan_review_tool" ] && [ -z "$t_plan_review_model" ]; } ||
		{ [ -z "$t_plan_review_tool" ] && [ -n "$t_plan_review_model" ]; }; then
		fail RPI-PLAN-REVIEW-PAIR "$ck_yaml: plan_review_tool and plan_review_model must both be blank or both be nonblank"
	fi
	if [ "$ck_cur" -eq 0 ] && { [ -n "$t_plan_review_tool" ] || [ -n "$t_plan_review_model" ]; }; then
		fail RPI-PLAN-REVIEW-PHASE "$ck_yaml: plan review attribution is only allowed from the plan phase onwards"
	fi

	# Skips: only the trivial profile may skip research or Verify.
	ck_rskip=0
	ck_vskip=0
	if [ -n "$t_research_skipped_reason" ]; then
		ck_rskip=1
		[ "$t_type" = "trivial" ] || fail RPI-SKIP-TRIVIAL "$ck_yaml: research_skipped_reason is only allowed for type \"trivial\""
		[ "$t_phase" != "research" ] || fail RPI-SKIP-RESEARCH-PHASE "$ck_yaml: research cannot be skipped during the research phase"
	fi
	if [ -n "$t_verify_skipped_reason" ]; then
		ck_vskip=1
		[ "$t_type" = "trivial" ] || fail RPI-SKIP-TRIVIAL "$ck_yaml: verify_skipped_reason is only allowed for type \"trivial\""
	fi

	# Phase attribution: required for finished phases, blank for later or skipped ones.
	if [ "$ck_cur" -ge 0 ]; then
		for ck_p in research plan implement verify; do
			phase_index "$ck_p"
			ck_i=$pi
			eval "ck_tool=\$t_${ck_p}_tool; ck_model=\$t_${ck_p}_model"
			ck_skip=0
			{ [ "$ck_p" = research ] && [ "$ck_rskip" -eq 1 ]; } && ck_skip=1
			{ [ "$ck_p" = verify ] && [ "$ck_vskip" -eq 1 ]; } && ck_skip=1
			if [ "$ck_skip" -eq 1 ] || [ "$ck_i" -gt "$ck_cur" ]; then
				if [ -n "$ck_tool" ] || [ -n "$ck_model" ]; then
					fail RPI-ATTRIBUTION-PENDING "$ck_yaml: ${ck_p}_tool and ${ck_p}_model must be blank for a phase that has not run or was skipped"
				fi
			elif [ "$ck_i" -lt "$ck_cur" ] || [ "$t_status" = verified ]; then
				if [ -z "$ck_tool" ] || [ -z "$ck_model" ]; then
					fail RPI-ATTRIBUTION-COMPLETED "$ck_yaml: ${ck_p}_tool and ${ck_p}_model are required for a completed phase (use \"unknown\" or \"unspecified\" if needed)"
				fi
			fi
		done
	fi

	# Required documents.
	if [ "$ck_rskip" -eq 0 ] && [ ! -f "$ck_dir/research.md" ]; then
		fail RPI-DOC-RESEARCH "$ck_rel: missing research.md"
	fi
	if [ "$ck_cur" -ge 1 ] && [ ! -f "$ck_dir/plan.md" ]; then
		fail RPI-DOC-PLAN "$ck_rel: missing plan.md (required from the plan phase on)"
	fi
	if [ "$ck_cur" -ge 2 ] && [ ! -f "$ck_dir/log.md" ]; then
		fail RPI-DOC-LOG "$ck_rel: missing log.md (required from the implement phase on)"
	fi
	if [ "$ck_rskip" -eq 1 ] && [ -f "$ck_dir/plan.md" ]; then
		if [ ! -r "$ck_dir/plan.md" ] && grep -Eq '^Research: skipped - [^[:space:]]' "$ck_dir/plan.md"; then
			ck_rline=1
		fi
		[ "$ck_rline" -eq 1 ] || fail RPI-SKIP-RESEARCH-LINE "$ck_rel/plan.md: research is skipped, so the plan needs a line \"Research: skipped - <reason>\""
	fi

	ck_report=""
	if [ -f "$ck_dir/verify.md" ]; then
		ck_report=$ck_dir/verify.md
		[ "$ck_vskip" -eq 0 ] || fail RPI-VERIFY-SKIP-EXCLUSIVE "$ck_rel: verify_skipped_reason cannot coexist with an active verify.md"
		[ "$t_phase" = verify ] || fail RPI-VERIFY-PHASE-ONLY "$ck_rel: verify.md is only allowed in the verify phase"
		if [ ! -f "$ck_dir/plan.md" ]; then
			fail RPI-VERIFY-NEEDS-PLAN "$ck_rel: verify.md has no matching plan.md"
			ck_report=""
		fi
	elif [ "$t_phase" = verify ] && [ "$ck_vskip" -eq 0 ]; then
		fail RPI-DOC-VERIFY "$ck_rel: missing verify.md (required in the verify phase unless validly skipped)"
	fi

	ck_acs=0
	ck_pass=0
	if [ -f "$ck_dir/plan.md" ]; then
		if [ "$ck_acfast" -eq 1 ]; then
			ck_res=$ck_all
		else
			ck_res=$(awk -v prel="$ck_rel/plan.md" -v hasverify="$ck_hasv" -v vrel="$ck_rel/verify.md" \
				"$AC_AWK" "$ck_dir/plan.md" ${ck_report:+"$ck_report"})
		fi
		while IFS="$TAB" read -r ck_tag ck_a ck_b ck_c ck_d; do
			case "$ck_tag" in
				A) fail "$ck_c" "$ck_a:$ck_b: $ck_d" ;;
				N) ck_acs=$ck_a ;;
				P) ck_pass=$ck_a ;;
			esac
		done <<EOF
$ck_res
EOF
		if [ "$t_status" != draft ] && [ "$ck_acs" -eq 0 ]; then
			fail RPI-AC-REQUIRED "$ck_rel/plan.md: an approved plan needs at least one \"- AC-N: ...\" line under \"## Acceptance criteria\""
		fi
	fi

	if [ "$t_status" = verified ] && [ "$ck_vskip" -eq 0 ] && [ "$ck_pass" -ne 1 ]; then
		fail RPI-VERIFIED-PASS "$ck_yaml: status \"verified\" requires a valid verify.md whose every Result is PASS or HUMAN (or a valid trivial skip)"
	fi

	# Spike profile checks.
	if [ "$t_type" = "spike" ]; then
		if [ "$t_phase" = "verify" ] && [ ! -f "$ck_dir/report.md" ]; then
			fail RPI-SPIKE-REPORT "$ck_rel: missing report.md (required in the verify phase for type \"spike\")"
		fi
		if [ -f "$ck_dir/plan.md" ]; then
			if [ ! -r "$ck_dir/plan.md" ] && has_spike_prototype "$ck_dir/plan.md"; then
				ck_proto=1
			fi
			[ "$ck_proto" -eq 1 ] || fail RPI-SPIKE-PROTOTYPE "$ck_rel/plan.md: spike plan needs a line \"Prototype: none\" or \"Prototype: disposable - <disposition>\""
		fi
	fi

	# Epic profile checks.
	if [ "$t_type" = "epic" ] && [ -f "$ck_dir/plan.md" ]; then
		ck_ch_count=0
		ck_ch_ids=""
		if [ -r "$ck_dir/plan.md" ]; then
			ck_ch_res=$ck_all
		else
			ck_ch_res=$(awk -v epic_id="$t_id" "$CHILD_AWK" "$ck_dir/plan.md")
		fi
		while IFS="$TAB" read -r ck_tag ck_a ck_b ck_c; do
			case "$ck_tag" in
				G) fail "$ck_b" "$ck_rel/plan.md:$ck_a: $ck_c" ;;
				C) ck_ch_ids=${ck_ch_ids:+$ck_ch_ids
}$ck_a ;;
				H) ck_ch_count=$ck_a ;;
			esac
		done <<EOF
$ck_ch_res
EOF
		if [ "$t_status" != "draft" ] && [ "$ck_ch_count" -eq 0 ]; then
			fail RPI-EPIC-CHILD-REQUIRED "$ck_rel/plan.md: an approved epic plan needs at least one \"- Child: <YYYYMMDD-slug>: <summary>\" line under \"## Child tasks\""
		fi
		if [ "$t_status" = "verified" ] && [ -n "$ck_ch_ids" ]; then
			ck_seen_branches=""
			ck_seen_prs=""
			while IFS= read -r ck_cid; do
				[ -n "$ck_cid" ] || continue
				check_epic_child "$ck_rel" "$ck_cid" "$t_task_branch" "$t_pull_request" "$ck_seen_branches" "$ck_seen_prs"
				if [ -n "$ce_last_branch" ]; then
					ck_seen_branches=${ck_seen_branches:+$ck_seen_branches
}$ce_last_branch
				fi
				if [ -n "$ce_last_pr" ]; then
					ck_seen_prs=${ck_seen_prs:+$ck_seen_prs
}$ce_last_pr
				fi
			done <<EOF
$ck_ch_ids
EOF
		fi
	fi
}

# ---------------------------------------------------------------------------
# Skills.
# ---------------------------------------------------------------------------
check_skill() {
	cs_dir=$1
	cs_name=${cs_dir##*/}
	cs_rel=.agents/skills/$cs_name/SKILL.md
	cs_out=$(parse_flat "$cs_dir/SKILL.md" skill)
	report_errors "$cs_out" "$cs_rel" || return 0
	cs_has_name=0
	cs_has_desc=0
	while IFS="$TAB" read -r cs_tag cs_key cs_line cs_val; do
		[ "$cs_tag" = "K" ] || continue
		case "$cs_key" in
			name)
				cs_has_name=1
				if [ "$cs_val" != "$cs_name" ]; then
					fail RPI-SKILL-NAME "$cs_rel:$cs_line: name \"$cs_val\" does not match directory \"$cs_name\""
				fi
				;;
			description)
				cs_has_desc=1
				[ -n "$cs_val" ] || fail RPI-SKILL-DESCRIPTION "$cs_rel:$cs_line: description must not be empty"
				;;
		esac
	done <<EOF
$cs_out
EOF
	[ "$cs_has_name" -eq 1 ] || fail RPI-SKILL-NAME "$cs_rel: missing frontmatter key \"name\""
	[ "$cs_has_desc" -eq 1 ] || fail RPI-SKILL-DESCRIPTION "$cs_rel: missing frontmatter key \"description\""
}

# ---------------------------------------------------------------------------
# Main.
# ---------------------------------------------------------------------------
for req in \
	AGENTS.md \
	README.md \
	scripts/check.sh \
	scripts/rpi-check.sh \
	.agents/rpi/WORKFLOW.md \
	.agents/rpi/CHECKER.md \
	.agents/rpi/hooks/pre-push
do
	[ -f "$ROOT/$req" ] || fail RPI-SCAFFOLD-FILES "missing required file: $req"
done
if [ -f "$ROOT/.agents/rpi/hooks/pre-push" ] && [ ! -x "$ROOT/.agents/rpi/hooks/pre-push" ]; then
	fail RPI-HOOK-EXECUTABLE "not executable: .agents/rpi/hooks/pre-push"
fi

for sk in rpi-research rpi-plan rpi-implement rpi-verify; do
	[ -f "$ROOT/.agents/skills/$sk/SKILL.md" ] || fail RPI-SCAFFOLD-FILES "missing required file: .agents/skills/$sk/SKILL.md"
done
for sk_dir in "$ROOT"/.agents/skills/rpi-*; do
	[ -d "$sk_dir" ] || continue
	[ -f "$sk_dir/SKILL.md" ] || continue
	check_skill "$sk_dir"
done

if [ -d "$ROOT/docs/tasks/_template" ]; then
	check_template "$ROOT/docs/tasks/_template"
else
	fail RPI-SCAFFOLD-FILES "missing directory: docs/tasks/_template"
fi

for task_dir in "$ROOT"/docs/tasks/*; do
	[ -d "$task_dir" ] || continue
	[ "${task_dir##*/}" = "_template" ] && continue
	check_task "$task_dir"
done

if [ "$FAIL" -ne 0 ]; then
	printf 'rpi-check: FAIL\n' >&2
	exit 1
fi
printf 'rpi-check: OK\n'
