#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
FAIL=0

fail() {
	printf 'FAIL: %s\n' "$1" >&2
	FAIL=1
}

relpath() {
	case "$1" in
		"$ROOT"/*) printf '%s\n' "${1#"$ROOT"/}" ;;
		*) printf '%s\n' "$1" ;;
	esac
}

extract_frontmatter() {
	awk '
		{ sub(/\r$/, "") }
		NR == 1 {
			if ($0 != "---") { rc = 2; exit }
			in_fm = 1
			next
		}
		in_fm {
			if ($0 == "---") { closed = 1; exit }
			print
		}
		END {
			if (rc) exit rc
			if (NR == 0) exit 2
			if (!closed) exit 3
		}
	' "$1"
}

frontmatter_value() {
	printf '%s\n' "$1" | awk -v key="$2" '
		{
			line = $0
			sub(/\r$/, "", line)
			if (index(line, key ":") == 1) {
				val = substr(line, length(key) + 2)
				sub(/^[ \t]+/, "", val)
				sub(/[ \t]+$/, "", val)
				print val
				found = 1
				exit 0
			}
		}
		END {
			if (!found) exit 1
		}
	'
}

check_artifact() {
	ca_file=$1
	ca_rel=$(relpath "$ca_file")
	ca_fm=""
	if ! ca_fm=$(extract_frontmatter "$ca_file"); then
		fail "$ca_rel: missing or unclosed YAML frontmatter"
		return 1
	fi

	ca_bad=0
	for ca_key in status task phase tool model updated; do
		if ! ca_val=$(frontmatter_value "$ca_fm" "$ca_key"); then
			fail "$ca_rel: missing frontmatter key '$ca_key'"
			ca_bad=1
		elif [ -z "$ca_val" ]; then
			fail "$ca_rel: empty frontmatter key '$ca_key'"
			ca_bad=1
		elif [ "$ca_key" = "status" ]; then
			case "$ca_val" in
				draft|approved|done) ;;
				*)
					fail "$ca_rel: invalid status '$ca_val' (expected draft, approved, or done)"
					ca_bad=1
					;;
			esac
		fi
	done
	return "$ca_bad"
}

check_skill() {
	cs_file=$1
	cs_rel=$(relpath "$cs_file")
	cs_dir=$(basename -- "$(dirname -- "$cs_file")")
	cs_fm=""
	if ! cs_fm=$(extract_frontmatter "$cs_file"); then
		fail "$cs_rel: missing or unclosed YAML frontmatter"
		return 1
	fi

	cs_bad=0
	if ! cs_name=$(frontmatter_value "$cs_fm" "name"); then
		fail "$cs_rel: missing frontmatter key 'name'"
		cs_bad=1
	elif [ -z "$cs_name" ]; then
		fail "$cs_rel: empty frontmatter key 'name'"
		cs_bad=1
	elif [ "$cs_name" != "$cs_dir" ]; then
		fail "$cs_rel: frontmatter name '$cs_name' does not match directory '$cs_dir'"
		cs_bad=1
	fi

	if ! cs_desc=$(frontmatter_value "$cs_fm" "description"); then
		fail "$cs_rel: missing frontmatter key 'description'"
		cs_bad=1
	elif [ -z "$cs_desc" ]; then
		fail "$cs_rel: empty frontmatter key 'description'"
		cs_bad=1
	fi

	return "$cs_bad"
}

# Required files
for req in \
	AGENTS.md \
	README.md \
	scripts/check.sh \
	.agents/skills/rpi-research/SKILL.md \
	.agents/skills/rpi-plan/SKILL.md \
	.agents/skills/rpi-implement/SKILL.md \
	docs/tasks/_template/research.md \
	docs/tasks/_template/plan.md \
	docs/tasks/_template/log.md
do
	if [ ! -f "$ROOT/$req" ]; then
		fail "missing required file: $req"
	fi
done

# Task artifacts under docs/tasks/ (including _template)
if [ -d "$ROOT/docs/tasks" ]; then
	if ! find "$ROOT/docs/tasks" -type f -name '*.md' | sort | {
		loop_bad=0
		while IFS= read -r file; do
			check_artifact "$file" || loop_bad=1
		done
		exit "$loop_bad"
	}; then
		FAIL=1
	fi
else
	fail "missing directory: docs/tasks"
fi

# Skills under .agents/skills/
if [ -d "$ROOT/.agents/skills" ]; then
	if ! find "$ROOT/.agents/skills" -type f -name 'SKILL.md' | sort | {
		loop_bad=0
		while IFS= read -r file; do
			check_skill "$file" || loop_bad=1
		done
		exit "$loop_bad"
	}; then
		FAIL=1
	fi
else
	fail "missing directory: .agents/skills"
fi

# ---------------------------------------------------------------------------
# Project checks
# Add project-specific test, lint, typecheck, and build commands below.
# Call `fail "<message>"` on failure so all checks run before exiting.
# ---------------------------------------------------------------------------

if [ "$FAIL" -ne 0 ]; then
	printf 'FAIL\n' >&2
	exit 1
fi

printf 'OK\n'
