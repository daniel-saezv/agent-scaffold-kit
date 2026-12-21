#!/bin/sh
# measure-reads.sh: size of the framework text an agent is told to read in
# each phase. Usage: sh docs/tasks/20261221-simple-workflow/measure-reads.sh [repo-root]
# Counts only framework and instruction files, not the task's own research.md,
# plan.md, or log.md, which vary per task. Tokens are estimated as bytes / 4.
# Edit the read sets below if the plan changes which files each phase reads.
set -eu
ROOT=${1:-.}
cd "$ROOT"

S=.agents/skills
T=docs/tasks/_template
BASE="AGENTS.md .agents/rpi/WORKFLOW.md"

measure() {
	label=$1
	shift
	lines=0 words=0 bytes=0
	for f in "$@"; do
		[ -f "$f" ] || { printf 'missing: %s\n' "$f" >&2; exit 1; }
		set -- $(wc -l -w -c < "$f")
		lines=$((lines + $1)) words=$((words + $2)) bytes=$((bytes + $3))
	done
	printf '%-28s %5d lines %6d words %7d bytes ~%5d tokens\n' "$label" "$lines" "$words" "$bytes" $((bytes / 4))
}

measure "Research (routine)" $BASE $S/rpi-research/SKILL.md $T/task.yaml $T/research.md
measure "Plan (routine)" $BASE $S/rpi-plan/SKILL.md $T/plan.md $T/log.md
measure "Implement (routine)" $BASE $S/rpi-implement/SKILL.md $T/log.md
measure "Verify (routine)" $BASE $S/rpi-verify/SKILL.md $T/verify.md
measure "+ checker diagnostics" .agents/rpi/CHECKER.md
measure "+ scope change (plan skill)" $S/rpi-plan/SKILL.md
measure "Full task, all phases" $BASE $S/rpi-research/SKILL.md $S/rpi-plan/SKILL.md $S/rpi-implement/SKILL.md $S/rpi-verify/SKILL.md $T/task.yaml $T/research.md $T/plan.md $T/log.md $T/verify.md
