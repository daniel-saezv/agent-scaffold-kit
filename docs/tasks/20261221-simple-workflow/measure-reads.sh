#!/bin/sh
# measure-reads.sh: size of the framework text an agent is told to read in
# each phase. Usage: sh docs/tasks/20261221-simple-workflow/measure-reads.sh [repo-root]
# Counts only framework and instruction files, not the task's own research.md,
# plan.md, or log.md, which vary per task. Tokens are estimated as bytes / 4.
# Edit the read sets below if the plan changes which files each phase reads.
# Also reports each file the totals compare, the longest line of WORKFLOW.md
# and the skills, and an "All framework text" total. A reference that does
# not exist (as on 0.4.4) is listed as absent and left out of the total.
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

R=.agents/rpi
for f in $R/REWORK.md $R/PROFILES.md $R/SETUP.md; do
	if [ -f "$f" ]; then measure "${f#$R/}" "$f"; else printf '%-28s absent\n' "${f#$R/}"; fi
done
measure "CHECKER.md" $R/CHECKER.md
measure "seeds/README.md" $R/seeds/README.md
measure "seeds/AGENTS.md" $R/seeds/AGENTS.md
measure "_template/plan.md" $T/plan.md
measure "_template/task.yaml" $T/task.yaml
for f in $R/WORKFLOW.md $S/rpi-research/SKILL.md $S/rpi-plan/SKILL.md $S/rpi-implement/SKILL.md $S/rpi-verify/SKILL.md; do
	awk -v f="$f" 'length($0) > max { max = length($0); n = NR } END { printf "longest line %-40s %5d chars (line %d)\n", f, max, n }' "$f"
done
ALL="$BASE $S/rpi-research/SKILL.md $S/rpi-plan/SKILL.md $S/rpi-implement/SKILL.md $S/rpi-verify/SKILL.md $R/CHECKER.md $T/task.yaml $T/research.md $T/plan.md $T/log.md $T/verify.md $R/seeds/AGENTS.md $R/seeds/README.md"
for f in $R/REWORK.md $R/PROFILES.md $R/SETUP.md; do
	[ ! -f "$f" ] || ALL="$ALL $f"
done
measure "All framework text" $ALL
