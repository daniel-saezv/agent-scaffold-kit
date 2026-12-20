#!/bin/sh
# install.sh: install the RPI workflow framework into a new or existing repository.
# Kit-only tool (not exported). POSIX sh and standard utilities only.
#
# Usage: sh scripts/install.sh [--dry-run] [--yes] <target-dir>
#
# Copies framework-owned paths listed in .agents/rpi/export-paths.txt plus the
# generic seeds from .agents/rpi/seeds/ without ever overwriting existing files.
#
# Existing agent setups: when the target already has instruction files
# (AGENTS.md, CLAUDE.md, GEMINI.md, Copilot, Cursor, ... rules) a marked
# read-first block is appended to each, and an existing shell scripts/check.sh
# gets a marked block that runs scripts/rpi-check.sh. Edits to existing files
# need consent: one prompt (default no) when stdin is a terminal, otherwise
# only with --yes. New files never need consent. --dry-run reports the plan and
# changes nothing. The installer refuses, changing nothing, when a framework
# skill name already exists with different content.
#
# Enables git core.hooksPath=.agents/rpi/hooks only when no other hook manager
# is detected. Upgrades are out of scope.
set -eu

usage() {
	printf 'usage: sh scripts/install.sh [--dry-run] [--yes] <target-dir>\n' >&2
	exit 2
}

DRY=0
YES=0
TARGET_ARG=
while [ "$#" -gt 0 ]; do
	case $1 in
		--dry-run) DRY=1 ;;
		--yes) YES=1 ;;
		-*) usage ;;
		*)
			[ -z "$TARGET_ARG" ] || usage
			TARGET_ARG=$1
			;;
	esac
	shift
done
[ -n "$TARGET_ARG" ] || usage

KIT_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
MANIFEST="$KIT_ROOT/.agents/rpi/export-paths.txt"
SEEDS="$KIT_ROOT/.agents/rpi/seeds"

RF_BEGIN='<!-- rpi-kit:begin read-first -->'
RF_END='<!-- rpi-kit:end read-first -->'
RF_TEXT='Before doing anything else, read .agents/rpi/WORKFLOW.md. Do not edit files or run git commands until you have read it.'
RC_BEGIN='# rpi-kit:begin run-check'
RC_END='# rpi-kit:end run-check'

if [ -e "$TARGET_ARG" ] && [ ! -d "$TARGET_ARG" ]; then
	printf 'FAIL: target exists and is not a directory: %s\n' "$TARGET_ARG" >&2
	exit 1
fi

if [ ! -f "$MANIFEST" ]; then
	printf 'FAIL: missing export manifest: %s\n' "$MANIFEST" >&2
	exit 1
fi

if [ -d "$TARGET_ARG" ]; then
	TARGET=$(CDPATH= cd -- "$TARGET_ARG" && pwd)
else
	TARGET=$TARGET_ARG
fi

WORK=$(mktemp -d)
trap 'rm -rf -- "$WORK"' 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

# ---------------------------------------------------------------------------
# Preflight 1: refuse, changing nothing, when a framework skill name is taken.
# ---------------------------------------------------------------------------
CONFLICTS=0
while IFS= read -r rel || [ -n "$rel" ]; do
	case $rel in
		.agents/skills/rpi-*) ;;
		*) continue ;;
	esac
	skill=${rel#.agents/skills/}
	skill=${skill%%/*}
	for skdir in .agents/skills .claude/skills; do
		existing="$TARGET/$skdir/$skill"
		if [ -e "$existing" ] || [ -L "$existing" ]; then
			if ! diff -r -q "$KIT_ROOT/$rel" "$existing" >/dev/null 2>&1; then
				printf 'FAIL: skill "%s" already exists at %s/%s with different content\n' "$skill" "$skdir" "$skill" >&2
				CONFLICTS=$((CONFLICTS + 1))
			fi
		fi
	done
done < "$MANIFEST"
if [ "$CONFLICTS" -ne 0 ]; then
	printf 'FAIL: refusing to install into %s; nothing was changed\n' "$TARGET" >&2
	exit 1
fi

# ---------------------------------------------------------------------------
# Preflight 2: plan edits to existing files.
# ---------------------------------------------------------------------------
list_candidates() {
	for lc_rel in AGENTS.md CLAUDE.md GEMINI.md .github/copilot-instructions.md .cursorrules .windsurfrules .clinerules CONVENTIONS.md; do
		if [ -f "$TARGET/$lc_rel" ]; then
			printf '%s\n' "$lc_rel"
		fi
	done
	for lc_f in "$TARGET"/.cursor/rules/*.md "$TARGET"/.cursor/rules/*.mdc "$TARGET"/.github/instructions/*.instructions.md; do
		if [ -f "$lc_f" ]; then
			printf '%s\n' "${lc_f#"$TARGET"/}"
		fi
	done
}

# block_state <file> <begin> <end>: print none, present, or malformed.
block_state() {
	awk -v b="$2" -v e="$3" '
		index($0, b) { nb++; if (open) bad = 1; open = 1; next }
		index($0, e) { ne++; if (!open) bad = 1; open = 0; next }
		END {
			if (nb == 0 && ne == 0 && !bad) print "none"
			else if (nb == 1 && ne == 1 && !bad && !open) print "present"
			else print "malformed"
		}' "$1"
}

EDITS="$WORK/edits"      # lines: <kind> <relpath>
NOTES="$WORK/notes"      # human-readable status lines
FOUND="$WORK/found"      # instruction files found (relpaths, one per real file)
KEPT="$WORK/kept"
: > "$EDITS"; : > "$NOTES"; : > "$FOUND"; : > "$KEPT"

if [ -d "$TARGET" ]; then
	list_candidates > "$WORK/cands"
	while IFS= read -r c || [ -n "$c" ]; do
		[ -n "$c" ] || continue
		dup=
		while IFS= read -r k || [ -n "$k" ]; do
			[ -n "$k" ] || continue
			if [ "$TARGET/$c" -ef "$TARGET/$k" ]; then
				dup=$k
				break
			fi
		done < "$KEPT"
		if [ -n "$dup" ]; then
			printf 'linked: %s is the same file as %s; edited once\n' "$c" "$dup" >> "$NOTES"
			printf '%s\n' "$c" >> "$FOUND"
			continue
		fi
		printf '%s\n' "$c" >> "$KEPT"
		printf '%s\n' "$c" >> "$FOUND"
		if [ -L "$TARGET/$c" ]; then
			printf 'linked: %s is a symlink; the file it points to is edited through it\n' "$c" >> "$NOTES"
		fi
		state=$(block_state "$TARGET/$c" "$RF_BEGIN" "$RF_END")
		case $state in
			present) printf 'present: read-first block in %s\n' "$c" >> "$NOTES" ;;
			malformed) printf 'malformed: read-first markers in %s; file not edited, fix or remove the markers by hand\n' "$c" >> "$NOTES" ;;
			none)
				if grep -q -F '.agents/rpi/WORKFLOW.md' "$TARGET/$c"; then
					printf 'points: %s already references .agents/rpi/WORKFLOW.md; no block added\n' "$c" >> "$NOTES"
				else
					printf 'read-first %s\n' "$c" >> "$EDITS"
				fi
				;;
		esac
	done < "$WORK/cands"

	CHK="$TARGET/scripts/check.sh"
	if [ -f "$CHK" ]; then
		state=$(block_state "$CHK" "$RC_BEGIN" "$RC_END")
		first=$(sed -n '1p' "$CHK")
		case $state in
			present) printf 'present: run-check block in scripts/check.sh\n' >> "$NOTES" ;;
			malformed) printf 'malformed: run-check markers in scripts/check.sh; file not edited, fix or remove the markers by hand\n' >> "$NOTES" ;;
			none)
				if grep -q -F 'rpi-check.sh' "$CHK"; then
					printf 'points: scripts/check.sh already mentions rpi-check.sh; no block added\n' >> "$NOTES"
				elif case $first in '#!'*) ! printf '%s\n' "$first" | grep -Eq '^#![[:space:]]*(/usr/bin/env[[:space:]]+)?([^[:space:]]*/)?(ba|da|k)?sh([[:space:]]|$)' ;; *) false ;; esac; then
					printf 'manual: scripts/check.sh is not a shell script; add a step that runs: sh scripts/rpi-check.sh\n' >> "$NOTES"
				elif grep -q "$(printf '\r')" "$CHK"; then
					printf 'manual: scripts/check.sh has CRLF line endings; add a step that runs: sh scripts/rpi-check.sh\n' >> "$NOTES"
				else
					printf 'run-check scripts/check.sh\n' >> "$EDITS"
				fi
				;;
		esac
	fi
fi

# ---------------------------------------------------------------------------
# Preflight 3: hook manager detection.
# ---------------------------------------------------------------------------
HOOK_ACTION=none     # none | enable | already | other | nogit
HOOK_REASON=
if [ -d "$TARGET" ] && git -C "$TARGET" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
	CURRENT_HOOKS=$(git -C "$TARGET" config --get core.hooksPath 2>/dev/null || :)
	if [ "$CURRENT_HOOKS" = ".agents/rpi/hooks" ]; then
		HOOK_ACTION=already
	elif [ -n "$CURRENT_HOOKS" ]; then
		HOOK_ACTION=other
		HOOK_REASON="core.hooksPath is already set to \"$CURRENT_HOOKS\""
	else
		GITHOOK=$(git -C "$TARGET" rev-parse --git-path hooks/pre-push 2>/dev/null || :)
		case $GITHOOK in /*) ;; *) GITHOOK="$TARGET/$GITHOOK" ;; esac
		HOOK_DIR=$(git -C "$TARGET" rev-parse --git-path hooks 2>/dev/null || :)
		case $HOOK_DIR in /*) ;; *) HOOK_DIR="$TARGET/$HOOK_DIR" ;; esac
		for hook_file in "$HOOK_DIR"/* "$HOOK_DIR"/.*; do
			[ -e "$hook_file" ] || [ -L "$hook_file" ] || continue
			hook_name=$(basename -- "$hook_file")
			case $hook_name in .|..|*.sample) continue ;; esac
			if [ -L "$hook_file" ] || [ -x "$hook_file" ]; then
				HOOK_REASON="an existing active hook is installed at $hook_file"
				break
			fi
		done
		if [ -n "$HOOK_REASON" ]; then
			:
		elif [ -d "$TARGET/.husky" ]; then
			HOOK_REASON="husky (.husky/) is present"
		elif [ -f "$TARGET/lefthook.yml" ] || [ -f "$TARGET/lefthook.yaml" ] || [ -f "$TARGET/.lefthook.yml" ] || [ -f "$TARGET/.lefthook.yaml" ]; then
			HOOK_REASON="lefthook is configured"
		elif [ -f "$TARGET/.pre-commit-config.yaml" ]; then
			HOOK_REASON="pre-commit is configured (.pre-commit-config.yaml)"
		elif [ -f "$TARGET/package.json" ] && grep -Eq 'husky|simple-git-hooks' "$TARGET/package.json"; then
			HOOK_REASON="husky or simple-git-hooks is configured in package.json"
		fi
		if [ -n "$HOOK_REASON" ]; then
			HOOK_ACTION=other
		else
			HOOK_ACTION=enable
		fi
	fi
else
	HOOK_ACTION=nogit
fi

# ---------------------------------------------------------------------------
# Summary and consent.
# ---------------------------------------------------------------------------
EDIT_COUNT=$(grep -c . "$EDITS" || :)
APPLY_EDITS=0

printf 'Install plan for %s%s\n' "$TARGET" "$( [ "$DRY" -eq 1 ] && printf ' (dry run)' )"
if [ -s "$NOTES" ]; then
	sed 's/^/  /' "$NOTES"
fi
if [ "$EDIT_COUNT" -gt 0 ]; then
	printf 'Planned edits to existing files (%s):\n' "$EDIT_COUNT"
	while read -r kind path; do
		case $kind in
			read-first) printf '  %s: append read-first block (%s ... %s)\n' "$path" "$RF_BEGIN" "$RF_END" ;;
			run-check) printf '  %s: add run-check block that runs scripts/rpi-check.sh\n' "$path" ;;
		esac
	done < "$EDITS"
else
	printf 'Planned edits to existing files: none\n'
fi
case $HOOK_ACTION in
	enable) printf 'Git hook: would set core.hooksPath=.agents/rpi/hooks\n' ;;
	already) printf 'Git hook: core.hooksPath is already .agents/rpi/hooks\n' ;;
	other) printf 'Git hook: %s; git config will not be changed\n' "$HOOK_REASON" ;;
	nogit) printf 'Git hook: not a git repository; nothing to configure\n' ;;
esac

if [ "$DRY" -eq 1 ]; then
	APPLY_EDITS=0
elif [ "$EDIT_COUNT" -gt 0 ]; then
	if [ "$YES" -eq 1 ]; then
		APPLY_EDITS=1
	elif [ -t 0 ]; then
		printf 'Apply these %s edit(s) to existing files? [y/N] ' "$EDIT_COUNT"
		ANSWER=
		read -r ANSWER || ANSWER=
		case $ANSWER in
			y|Y|yes|YES|Yes) APPLY_EDITS=1 ;;
			*) printf 'Edits to existing files declined.\n' ;;
		esac
	fi
fi

# ---------------------------------------------------------------------------
# Install new files.
# ---------------------------------------------------------------------------
INSTALLED=0
SKIPPED=0

if [ "$DRY" -eq 0 ]; then
	mkdir -p -- "$TARGET_ARG"
	TARGET=$(CDPATH= cd -- "$TARGET_ARG" && pwd)
fi

copy_file() {
	cf_src=$1
	cf_rel=$2
	cf_dst="$TARGET/$cf_rel"
	if [ -e "$cf_dst" ] || [ -L "$cf_dst" ]; then
		printf 'skip (exists): %s\n' "$cf_rel"
		SKIPPED=$((SKIPPED + 1))
		return 0
	fi
	if [ "$DRY" -eq 1 ]; then
		printf 'would install: %s\n' "$cf_rel"
		INSTALLED=$((INSTALLED + 1))
		return 0
	fi
	cf_parent=$(dirname -- "$cf_dst")
	mkdir -p -- "$cf_parent"
	cp -p -- "$cf_src" "$cf_dst"
	printf 'install: %s\n' "$cf_rel"
	INSTALLED=$((INSTALLED + 1))
}

copy_tree() {
	ct_src=$1
	ct_rel=$2
	[ "$DRY" -eq 1 ] || mkdir -p "$TARGET/$ct_rel"
	ct_list=$(mktemp)
	(cd -- "$ct_src" && find . \( -type f -o -type l \) | sort) > "$ct_list"
	while IFS= read -r ct_item || [ -n "$ct_item" ]; do
		[ -n "$ct_item" ] || continue
		ct_sub=${ct_item#./}
		copy_file "$ct_src/$ct_sub" "$ct_rel/$ct_sub"
	done < "$ct_list"
	rm -f -- "$ct_list"
}

# Install framework-owned paths from the manifest.
while IFS= read -r rel || [ -n "$rel" ]; do
	[ -n "$rel" ] || continue
	src="$KIT_ROOT/$rel"
	if [ ! -e "$src" ]; then
		printf 'FAIL: manifest entry missing in kit: %s\n' "$rel" >&2
		exit 1
	fi
	if [ -d "$src" ]; then
		copy_tree "$src" "$rel"
	else
		copy_file "$src" "$rel"
	fi
done < "$MANIFEST"

# Install generic seeds without overwriting existing project files.
copy_file "$SEEDS/AGENTS.md" "AGENTS.md"
copy_file "$SEEDS/README.md" "README.md"
copy_file "$SEEDS/check.sh" "scripts/check.sh"

# ---------------------------------------------------------------------------
# Marked edits to existing files (only after consent).
# ---------------------------------------------------------------------------
emit_line() {
	printf '%s%s\n' "$1" "$2"
}

apply_read_first() {
	arf_file="$TARGET/$1"
	arf_cr=
	if grep -q "$(printf '\r')" "$arf_file"; then
		arf_cr=$(printf '\r')
	fi
	{
		if [ -s "$arf_file" ] && [ -n "$(tail -c1 "$arf_file")" ]; then
			emit_line '' "$arf_cr"
		fi
		emit_line "$RF_BEGIN" "$arf_cr"
		emit_line "$RF_TEXT" "$arf_cr"
		emit_line "$RF_END" "$arf_cr"
	} >> "$arf_file"
}

apply_run_check() {
	arc_file="$TARGET/$1"
	arc_block="$WORK/run-check.block"
	{
		printf '%s\n' "$RC_BEGIN"
		printf '%s\n' 'sh "$(dirname -- "$0")/rpi-check.sh" "$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)" || { printf '"'"'FAIL: workflow check: scripts/rpi-check.sh\n'"'"' >&2; exit 1; }'
		printf '%s\n' "$RC_END"
	} > "$arc_block"
	arc_n=$(awk 'NF { l = NR } END { print l + 0 }' "$arc_file")
	arc_last=$(sed -n "${arc_n}p" "$arc_file")
	arc_new="$WORK/check.sh.new"
	if [ "$arc_n" -gt 0 ] && printf '%s\n' "$arc_last" | grep -Eq '^exit([[:space:]]|$)'; then
		{
			head -n $((arc_n - 1)) "$arc_file"
			cat "$arc_block"
			tail -n +"$arc_n" "$arc_file"
		} > "$arc_new"
	else
		{
			cat "$arc_file"
			if [ -s "$arc_file" ] && [ -n "$(tail -c1 "$arc_file")" ]; then
				printf '\n'
			fi
			cat "$arc_block"
		} > "$arc_new"
	fi
	cat "$arc_new" > "$arc_file"
}

if [ "$APPLY_EDITS" -eq 1 ]; then
	while read -r kind path; do
		case $kind in
			read-first) apply_read_first "$path"; printf 'edit: %s (read-first block)\n' "$path" ;;
			run-check) apply_run_check "$path"; printf 'edit: %s (run-check block)\n' "$path" ;;
		esac
	done < "$EDITS"
elif [ "$EDIT_COUNT" -gt 0 ] && [ "$DRY" -eq 0 ]; then
	PENDING_ARG=$(printf '%s' "$TARGET_ARG" | sed "s/'/'\\\\''/g")
	printf "Pending: %s edit(s) to existing files were not applied. Rerun with consent to apply them:\\n  sh scripts/install.sh --yes '%s'\\n" "$EDIT_COUNT" "$PENDING_ARG"
fi

# ---------------------------------------------------------------------------
# Git hook.
# ---------------------------------------------------------------------------
case $HOOK_ACTION in
	enable)
		if [ "$DRY" -eq 0 ]; then
			git -C "$TARGET" config core.hooksPath .agents/rpi/hooks
			printf 'hook: enabled core.hooksPath=.agents/rpi/hooks\n'
		fi
		;;
	already) printf 'hook: already set to .agents/rpi/hooks\n' ;;
	other)
		printf 'WARNING: %s; leaving git config unchanged. The framework hooks are NOT active.\n' "$HOOK_REASON" >&2
		printf 'To chain the framework pre-push hook, call it from your existing pre-push hook and forward stdin and arguments:\n  sh .agents/rpi/hooks/pre-push "$@"\nAt minimum, make your pre-push step run: sh scripts/rpi-check.sh\n' >&2
		;;
	nogit)
		printf 'WARNING: %s is not a git repository; skipped hook setup. Run "git init && git config core.hooksPath .agents/rpi/hooks" to enable the pre-push hook.\n' "$TARGET" >&2
		;;
esac

if [ "$DRY" -eq 1 ]; then
	printf 'Dry run: would install %d file(s), skip %d existing file(s). Nothing was changed.\n' "$INSTALLED" "$SKIPPED"
else
	printf 'Installed: %d file(s), skipped: %d existing file(s).\n' "$INSTALLED" "$SKIPPED"
fi

# ---------------------------------------------------------------------------
# Reconcile recommendation.
# ---------------------------------------------------------------------------
if [ -s "$FOUND" ]; then
	printf 'Agent instruction files found in this repository:\n'
	sed 's/^/  /' "$FOUND"
	printf 'Recommended first RPI task (adoption task): make this install the first commit on the adoption task branch and draft pull request, reconcile these files with .agents/rpi/WORKFLOW.md, and make all checks pass (suggested task slug: reconcile-agent-instructions).\n'
fi
