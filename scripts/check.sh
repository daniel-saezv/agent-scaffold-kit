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
	printf '%s\n' "$1" | LC_ALL=C awk -v key="$2" '
		function utf8(n) {
			if (n < 128) return sprintf("%c", n)
			if (n < 2048) return sprintf("%c%c", 192 + int(n / 64), 128 + n % 64)
			if (n < 65536) return sprintf("%c%c%c", 224 + int(n / 4096), 128 + int(n / 64) % 64, 128 + n % 64)
			return sprintf("%c%c%c%c", 240 + int(n / 262144), 128 + int(n / 4096) % 64, 128 + int(n / 64) % 64, 128 + n % 64)
		}
		function scalar(s,    quote, out, i, c, esc, count, hex, n, j, digit, rest) {
			sub(/^[ \t]+/, "", s)
			quote = substr(s, 1, 1)
			if (quote != "\"" && quote != sprintf("%c", 39)) {
				sub(/(^|[ \t]+)#.*/, "", s)
				sub(/[ \t]+$/, "", s)
				return s
			}
			out = ""
			for (i = 2; i <= length(s); i++) {
				c = substr(s, i, 1)
				if (c == quote) {
					if (quote != "\"" && substr(s, i + 1, 1) == quote) {
						out = out quote
						i++
						continue
					}
					rest = substr(s, i + 1)
					if (rest !~ /^[ \t]*(#.*)?$/) invalid = 1
					return out
				}
				if (quote != "\"" || c != "\\") {
					out = out c
					continue
				}
				esc = substr(s, ++i, 1)
				if (esc == "\"" || esc == "\\" || esc == "/") out = out esc
				else if (esc == " ") out = out " "
				else if (esc == "a") out = out sprintf("%c", 7)
				else if (esc == "b") out = out sprintf("%c", 8)
				else if (esc == "t" || esc == "\t") out = out "\t"
				else if (esc == "n") out = out "\n"
				else if (esc == "v") out = out sprintf("%c", 11)
				else if (esc == "f") out = out sprintf("%c", 12)
				else if (esc == "r") out = out "\r"
				else if (esc == "e") out = out sprintf("%c", 27)
				else if (esc == "N") out = out utf8(133)
				else if (esc == "_") out = out utf8(160)
				else if (esc == "L") out = out utf8(8232)
				else if (esc == "P") out = out utf8(8233)
				else if (esc == "x" || esc == "u" || esc == "U") {
					count = esc == "x" ? 2 : (esc == "u" ? 4 : 8)
					hex = substr(s, i + 1, count)
					if (length(hex) != count || hex ~ /[^0-9a-fA-F]/) { invalid = 1; return "" }
					n = 0
					for (j = 1; j <= count; j++) {
						digit = index("0123456789abcdef", tolower(substr(hex, j, 1))) - 1
						n = n * 16 + digit
					}
					if (n == 0 || n > 1114111 || (n >= 55296 && n <= 57343)) { invalid = 1; return "" }
					out = out utf8(n)
					i += count
				} else { invalid = 1; return "" }
			}
			invalid = 1
			return ""
		}
		{
			line = $0
			sub(/\r$/, "", line)
			if (index(line, key ":") == 1) {
				val = scalar(substr(line, length(key) + 2))
				if (invalid) exit 1
				printf "%s.", val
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
			continue
		fi
		ca_val=${ca_val%.}
		if [ -z "$ca_val" ]; then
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
	else
		cs_name=${cs_name%.}
		if [ -z "$cs_name" ]; then
			fail "$cs_rel: empty frontmatter key 'name'"
			cs_bad=1
		elif [ "$cs_name" != "$cs_dir" ]; then
			fail "$cs_rel: frontmatter name '$cs_name' does not match directory '$cs_dir'"
			cs_bad=1
		fi
	fi

	if ! cs_desc=$(frontmatter_value "$cs_fm" "description"); then
		fail "$cs_rel: missing frontmatter key 'description'"
		cs_bad=1
	else
		cs_desc=${cs_desc%.}
		if [ -z "$cs_desc" ]; then
			fail "$cs_rel: empty frontmatter key 'description'"
			cs_bad=1
		fi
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
