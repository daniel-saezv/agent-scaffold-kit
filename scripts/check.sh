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
	file=$1
	rel=$(relpath "$file")
	fm=""
	if ! fm=$(extract_frontmatter "$file"); then
		fail "$rel: missing or unclosed YAML frontmatter"
		return 1
	fi

	bad=0
	for key in status task phase tool model updated; do
		if ! val=$(frontmatter_value "$fm" "$key"); then
			fail "$rel: missing frontmatter key '$key'"
			bad=1
		elif [ -z "$val" ]; then
			fail "$rel: empty frontmatter key '$key'"
			bad=1
		elif [ "$key" = "status" ]; then
			case "$val" in
				draft|approved|done) ;;
				*)
					fail "$rel: invalid status '$val' (expected draft, approved, or done)"
					bad=1
					;;
			esac
		fi
	done
	return "$bad"
}

check_skill() {
	file=$1
	rel=$(relpath "$file")
	dir=$(basename -- "$(dirname -- "$file")")
	fm=""
	if ! fm=$(extract_frontmatter "$file"); then
		fail "$rel: missing or unclosed YAML frontmatter"
		return 1
	fi

	bad=0
	if ! name=$(frontmatter_value "$fm" "name"); then
		fail "$rel: missing frontmatter key 'name'"
		bad=1
	elif [ -z "$name" ]; then
		fail "$rel: empty frontmatter key 'name'"
		bad=1
	elif [ "$name" != "$dir" ]; then
		fail "$rel: frontmatter name '$name' does not match directory '$dir'"
		bad=1
	fi

	if ! desc=$(frontmatter_value "$fm" "description"); then
		fail "$rel: missing frontmatter key 'description'"
		bad=1
	elif [ -z "$desc" ]; then
		fail "$rel: empty frontmatter key 'description'"
		bad=1
	fi

	return "$bad"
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
		bad=0
		while IFS= read -r file; do
			check_artifact "$file" || bad=1
		done
		exit "$bad"
	}; then
		FAIL=1
	fi
else
	fail "missing directory: docs/tasks"
fi

# Skills under .agents/skills/
if [ -d "$ROOT/.agents/skills" ]; then
	if ! find "$ROOT/.agents/skills" -type f -name 'SKILL.md' | sort | {
		bad=0
		while IFS= read -r file; do
			check_skill "$file" || bad=1
		done
		exit "$bad"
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
