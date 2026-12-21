#!/bin/sh
# install.sh: install agent-scaffold-kit into a repository, or upgrade an install.
# Kit-only tool (not installed). POSIX sh and standard utilities only.
#
# Usage: sh scripts/install.sh [--dry-run] [--yes] <target-dir>
#        sh scripts/upgrade.sh [--dry-run] [--yes] <target-dir> <version>
#
# Install writes .agents/wf.sh and, where they are absent, the seeds AGENTS.md,
# README.md and scripts/check.sh. In existing files it adds marked blocks:
# the workflow block in AGENTS.md, a one-line pointer to it in the other agent
# instruction files, and a run-check block in a shell scripts/check.sh. Edits
# to existing files need consent (--yes, or "y" at a terminal prompt); new files
# do not. --dry-run reports the plan and changes nothing.
#
# Upgrade (--upgrade, used by scripts/upgrade.sh) needs consent for every change.
# From a 0.x install with .agents/rpi/ it removes the old framework files, puts
# the workflow block where the old read-first line was, and points
# scripts/check.sh at the new check. Finished tasks (docs/tasks/<id>/task.yaml)
# are never touched; it refuses while an old-format task is unfinished.
# Both refuse, changing nothing, on anything they cannot do safely.
set -eu

usage() {
	printf 'usage: sh scripts/install.sh [--dry-run] [--yes] <target-dir>\n' >&2
	exit 2
}

DRY=0 YES=0 UPGRADE=0 TARGET_ARG=
while [ "$#" -gt 0 ]; do
	case $1 in
		--dry-run) DRY=1 ;;
		--yes) YES=1 ;;
		--upgrade) UPGRADE=1 ;;
		-*) usage ;;
		*) [ -z "$TARGET_ARG" ] || usage; TARGET_ARG=$1 ;;
	esac
	shift
done
[ -n "$TARGET_ARG" ] || usage

die() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }

KIT_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
WF_SRC=$KIT_ROOT/.agents/wf.sh
SEEDS=$KIT_ROOT/seeds
KIT_VERSION=$(sed -n 's/^WF_VERSION=//p' "$WF_SRC" 2>/dev/null | sed -n 1p)
[ -n "$KIT_VERSION" ] || die "cannot read WF_VERSION from $WF_SRC"

RF_BEGIN='<!-- rpi-kit:begin read-first -->'
RF_END='<!-- rpi-kit:end read-first -->'
RC_BEGIN='# rpi-kit:begin run-check'
RC_END='# rpi-kit:end run-check'
POINTER='Before doing anything else, read the Workflow section of AGENTS.md and follow it.'
OLD_RF='Before doing anything else, read .agents/rpi/WORKFLOW.md. Do not edit files or run git commands until you have read it.'
OLD_SEED_CHECK='sh "$ROOT/scripts/rpi-check.sh" "$ROOT" || fail "workflow check: scripts/rpi-check.sh"'
# The checks line of 0.x AGENTS.md seeds, which names removed files, and its replacement.
OLD_CHECKS_1='Run `sh scripts/check.sh` before finishing any phase or opening a pull request (for the adoption-task exception during initial setup, see `.agents/rpi/WORKFLOW.md`). Add project-specific test, lint, typecheck, and build commands in the project-checks section of `scripts/check.sh`.'
OLD_CHECKS_2='Run `sh scripts/check.sh` before finishing any phase or opening a pull request (for the exception during the first task after install, see `.agents/rpi/SETUP.md`). Add project-specific test, lint, typecheck, and build commands in the project-checks section of `scripts/check.sh`.'
NEW_CHECKS='`sh scripts/check.sh` runs the workflow check and the project'"'"'s checks. Add the project'"'"'s test, lint, typecheck and build commands to it.'
# Paths that 0.x versions installed and that this version no longer uses.
OLD_PATHS='.agents/rpi .agents/skills/rpi-research .agents/skills/rpi-plan .agents/skills/rpi-implement .agents/skills/rpi-verify docs/tasks/_template scripts/rpi-check.sh scripts/rpi-sync-check.sh scripts/test-rpi-check.sh'

WORK=$(mktemp -d)
trap 'rm -rf -- "$WORK"' 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

block_body() { # block_body <file> <begin> <end>: the lines between the markers, without CR
	awk -v b="$2" -v e="$3" 'index($0, e) { on = 0 } on { sub(/\r$/, ""); print } index($0, b) { on = 1 }' "$1"
}
block_state() { # none, present or malformed
	awk -v b="$2" -v e="$3" '
		index($0, b) { nb++; if (open) bad = 1; open = 1; next }
		index($0, e) { ne++; if (!open) bad = 1; open = 0; next }
		END {
			if (nb == 0 && ne == 0) print "none"
			else if (nb == 1 && ne == 1 && !bad && !open) print "present"
			else print "malformed"
		}' "$1"
}
cmp_ver() { # cmp_ver A B: lt, eq or gt
	for i in 1 2 3; do
		x=$(printf '%s\n' "$1" | cut -d. -f"$i"); y=$(printf '%s\n' "$2" | cut -d. -f"$i")
		if [ "${x:-0}" -lt "${y:-0}" ]; then echo lt; return; fi
		if [ "${x:-0}" -gt "${y:-0}" ]; then echo gt; return; fi
	done
	echo eq
}
has_cr() { grep -q "$(printf '\r')" "$1"; }
line_of() { # line_of <file> <exact line>: first line number, CR ignored
	L=$2 awk 'BEGIN { l = ENVIRON["L"] } { sub(/\r$/, "") } $0 == l { print NR; exit }' "$1"
}

CORE=$(block_body "$SEEDS/AGENTS.md" "$RF_BEGIN" "$RF_END")
RC_TEXT=$(block_body "$SEEDS/check.sh" "$RC_BEGIN" "$RC_END")
[ -n "$CORE" ] && [ -n "$RC_TEXT" ] || die "the kit's seeds have no marked blocks"

# ---------------------------------------------------------------------------
# Target and installed version.
# ---------------------------------------------------------------------------
if [ -e "$TARGET_ARG" ] && [ ! -d "$TARGET_ARG" ]; then die "target is not a directory: $TARGET_ARG"; fi
if [ -d "$TARGET_ARG" ]; then TARGET=$(CDPATH= cd -- "$TARGET_ARG" && pwd -P); else TARGET=$TARGET_ARG; fi
[ "$TARGET" != "$KIT_ROOT" ] || die "the target is the kit checkout itself"

INSTALLED= LEGACY=0
if [ -f "$TARGET/.agents/wf.sh" ]; then
	INSTALLED=$(sed -n 's/^WF_VERSION=//p' "$TARGET/.agents/wf.sh" | sed -n 1p)
	[ -n "$INSTALLED" ] || die "$TARGET/.agents/wf.sh has no WF_VERSION line"
elif [ -f "$TARGET/.agents/rpi/VERSION" ]; then
	INSTALLED=$(sed -n '1{s/[[:space:]]*$//;p;}' "$TARGET/.agents/rpi/VERSION")
	LEGACY=1
elif [ -f "$TARGET/.agents/rpi/WORKFLOW.md" ]; then
	INSTALLED=0.0.0 LEGACY=1
fi
printf '%s\n' "${INSTALLED:-0.0.0}" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || die "installed version is not MAJOR.MINOR.PATCH: $INSTALLED"

QUOTED=$(printf '%s' "$TARGET_ARG" | sed "s/'/'\\\\''/g")
if [ "$UPGRADE" -eq 0 ] && [ -n "$INSTALLED" ]; then
	die "agent-scaffold-kit $INSTALLED is already installed in $TARGET; upgrade it with: sh scripts/upgrade.sh '$QUOTED' $KIT_VERSION"
fi
if [ "$UPGRADE" -eq 1 ]; then
	[ -n "$INSTALLED" ] || die "no agent-scaffold-kit install found in $TARGET; install it with: sh scripts/install.sh '$QUOTED'"
	[ "$(cmp_ver "$INSTALLED" "$KIT_VERSION")" != gt ] || die "installed version $INSTALLED is newer than $KIT_VERSION; downgrades are refused"
fi

# ---------------------------------------------------------------------------
# Plan. Lines in $PLAN: <action> <path> [<detail>]. Nothing changes yet.
# ---------------------------------------------------------------------------
PLAN=$WORK/plan NOTES=$WORK/notes
: > "$PLAN"; : > "$NOTES"
PROBLEMS=0
problem() { printf 'FAIL: %s\n' "$1" >&2; PROBLEMS=$((PROBLEMS + 1)); }
plan() { printf '%s\n' "$*" >> "$PLAN"; }
note() { printf '%s\n' "$*" >> "$NOTES"; }

for p in .agents .agents/wf.sh scripts scripts/check.sh AGENTS.md; do
	[ ! -L "$TARGET/$p" ] || problem "$p is a symlink; refusing to write through it"
done

# Framework file.
if [ ! -f "$TARGET/.agents/wf.sh" ]; then plan create .agents/wf.sh
elif ! cmp -s "$WF_SRC" "$TARGET/.agents/wf.sh"; then plan update .agents/wf.sh
fi

# Old framework files and unfinished old-format tasks.
if [ "$LEGACY" -eq 1 ]; then
	for p in $OLD_PATHS; do
		if [ -e "$TARGET/$p" ] || [ -L "$TARGET/$p" ]; then plan remove "$p"; fi
	done
	for y in "$TARGET"/docs/tasks/*/task.yaml; do
		[ -f "$y" ] || continue
		t=$(basename "$(dirname "$y")")
		[ "$t" != _template ] || continue
		st=$(tr -d '\r' < "$y" | sed -n 's/^status:[[:space:]]*"\{0,1\}\([a-z_]*\)"\{0,1\}[[:space:]]*$/\1/p' | sed -n 1p)
		[ "$st" = verified ] || problem "docs/tasks/$t is an unfinished task (status \"$st\"); finish it with the installed version, or delete it, before upgrading"
	done
	hp=$(git -C "$TARGET" config --get core.hooksPath 2>/dev/null || true)
	[ "$hp" != .agents/rpi/hooks ] || note "git config core.hooksPath points to .agents/rpi/hooks, which this version removes; clear it with: git config --unset core.hooksPath"
fi

# Seeds where absent.
if [ ! -e "$TARGET/AGENTS.md" ]; then plan create AGENTS.md seed; fi
if [ "$UPGRADE" -eq 0 ]; then
	[ -e "$TARGET/README.md" ] || plan create README.md seed
	[ -e "$TARGET/scripts/check.sh" ] || plan create scripts/check.sh seed
fi

# Blocks in existing agent instruction files.
{
	for f in AGENTS.md CLAUDE.md GEMINI.md .github/copilot-instructions.md .cursorrules .windsurfrules .clinerules CONVENTIONS.md; do
		printf '%s\n' "$f"
	done
	for f in "$TARGET"/.cursor/rules/*.md "$TARGET"/.cursor/rules/*.mdc "$TARGET"/.github/instructions/*.instructions.md; do
		[ -e "$f" ] && printf '%s\n' "${f#"$TARGET"/}"
	done
} > "$WORK/candidates"
while IFS= read -r f; do
	[ -f "$TARGET/$f" ] || continue
	case $f in *[[:space:]]*) note "$f has a space in its name; add this line to it by hand: $POINTER"; continue ;; esac
	if [ -L "$TARGET/$f" ]; then note "$f is a symlink; it was left alone (its target gets the block if it is an instruction file)"; continue; fi
	if [ "$f" = AGENTS.md ]; then want=$CORE kind=workflow; else want=$POINTER kind=pointer; fi
	case $(block_state "$TARGET/$f" "$RF_BEGIN" "$RF_END") in
	present)
		[ "$(block_body "$TARGET/$f" "$RF_BEGIN" "$RF_END")" = "$want" ] || plan edit "$f" update "$kind" ;;
	malformed) problem "$f has malformed rpi-kit read-first markers; fix or remove them by hand" ;;
	none)
		if [ -n "$(line_of "$TARGET/$f" "$OLD_RF")" ]; then plan edit "$f" replace "$kind"; else plan edit "$f" add "$kind"; fi ;;
	esac
	if [ "$f" = AGENTS.md ] && { [ -n "$(line_of "$TARGET/$f" "$OLD_CHECKS_1")" ] || [ -n "$(line_of "$TARGET/$f" "$OLD_CHECKS_2")" ]; }; then
		plan edit "$f" replace checks-line
	fi
done < "$WORK/candidates"

# The run-check block in an existing scripts/check.sh.
if [ -f "$TARGET/scripts/check.sh" ] && [ ! -L "$TARGET/scripts/check.sh" ]; then
	c=$TARGET/scripts/check.sh
	case $(block_state "$c" "$RC_BEGIN" "$RC_END") in
	present)
		if [ "$(block_body "$c" "$RC_BEGIN" "$RC_END")" != "$RC_TEXT" ]; then
			if has_cr "$c"; then problem "scripts/check.sh has CRLF line endings; replace its run-check block by hand with: $RC_TEXT"
			else plan edit scripts/check.sh update run-check; fi
		fi ;;
	malformed) problem "scripts/check.sh has malformed rpi-kit run-check markers; fix or remove them by hand" ;;
	none)
		first=$(sed -n 1p "$c")
		if [ -n "$(line_of "$c" "$OLD_SEED_CHECK")" ]; then plan edit scripts/check.sh replace run-check
		elif grep -q 'rpi-check\.sh' "$c"; then problem "scripts/check.sh runs scripts/rpi-check.sh, which this version removes; replace that step with: sh .agents/wf.sh check"
		elif has_cr "$c"; then note "scripts/check.sh has CRLF line endings; add a step that runs: sh .agents/wf.sh check"
		elif case $first in '#!'*) ! printf '%s\n' "$first" | grep -Eq '^#![[:space:]]*(/usr/bin/env[[:space:]]+)?([^[:space:]]*/)?(ba|da|k)?sh([[:space:]]|$)' ;; *) false ;; esac; then
			note "scripts/check.sh is not a shell script; add a step that runs: sh .agents/wf.sh check"
		else plan edit scripts/check.sh add run-check
		fi ;;
	esac
fi

# Other mentions of removed files are for the person to fix.
if [ "$LEGACY" -eq 1 ]; then
	printf 'README.md\n' >> "$WORK/candidates"
	while IFS= read -r f; do
		[ -f "$TARGET/$f" ] && [ ! -L "$TARGET/$f" ] || continue
		left=$(O1=$OLD_RF O2=$OLD_CHECKS_1 O3=$OLD_CHECKS_2 awk -v b="$RF_BEGIN" -v e="$RF_END" '
			index($0, b) { on = 1 } { l = $0; sub(/\r$/, "", l) }
			!on && l != ENVIRON["O1"] && l != ENVIRON["O2"] && l != ENVIRON["O3"] && (index(l, ".agents/rpi/") || index(l, "rpi-check.sh")) { n = n (c++ ? ", " : "") NR }
			index($0, e) { on = 0 } END { if (c) print (c > 1 ? "lines " : "line ") n }' "$TARGET/$f")
		[ -z "$left" ] || note "$f still names files this version removes ($left); update them by hand"
	done < "$WORK/candidates"
fi

[ "$PROBLEMS" -eq 0 ] || die "refusing to change $TARGET; nothing was changed"

# ---------------------------------------------------------------------------
# Report the plan, then ask for consent where it is needed.
# ---------------------------------------------------------------------------
if [ "$UPGRADE" -eq 1 ]; then printf 'agent-scaffold-kit: upgrade %s from %s to %s\n' "$TARGET" "$INSTALLED" "$KIT_VERSION"
else printf 'agent-scaffold-kit %s: install into %s\n' "$KIT_VERSION" "$TARGET"; fi
if [ ! -s "$PLAN" ]; then
	sed 's/^/  note: /' "$NOTES"
	printf 'Nothing to change: %s is installed and current.\n' "$KIT_VERSION"
	exit 0
fi
describe() { # describe <op> <kind>: how an edit is reported
	case $1:$2 in
	replace:checks-line) printf 'replace the old checks line, which names removed files' ;;
	replace:*) printf 'replace the old workflow line with the %s block' "$2" ;;
	*) printf '%s the %s block' "$1" "$2" ;;
	esac
}
while read -r action path rest; do
	case $action in
	create) printf '  create: %s%s\n' "$path" "$([ -n "$rest" ] && printf ' (%s)' "$rest")" ;;
	update|remove) printf '  %s: %s\n' "$action" "$path" ;;
	edit) set -- $rest; printf '  edit: %s (%s)\n' "$path" "$(describe "$1" "$2")" ;;
	esac
done < "$PLAN"
sed 's/^/  note: /' "$NOTES"

if [ "$UPGRADE" -eq 1 ]; then NEEDS=$(wc -l < "$PLAN"); else NEEDS=$(grep -c '^edit ' "$PLAN" || true); fi
NEEDS=$((NEEDS + 0))
if [ "$DRY" -eq 1 ]; then printf 'Dry run: nothing was changed.\n'; exit 0; fi
CONSENT=0
if [ "$NEEDS" -gt 0 ]; then
	if [ "$YES" -eq 1 ]; then CONSENT=1
	elif [ -t 0 ]; then
		printf 'Apply these changes? [y/N] '
		answer=; read -r answer || answer=
		case $answer in y|Y|yes|YES|Yes) CONSENT=1 ;; esac
	fi
	if [ "$CONSENT" -eq 0 ] && [ "$UPGRADE" -eq 1 ]; then
		printf 'Nothing was changed. Rerun with consent to apply:\n  sh scripts/upgrade.sh --yes '"'"'%s'"'"' %s\n' "$QUOTED" "$KIT_VERSION"
		exit 0
	fi
fi

# ---------------------------------------------------------------------------
# Apply.
# ---------------------------------------------------------------------------
write_block() { # write_block <begin> <body> <end> <cr>
	printf '%s%s\n' "$1" "$4"
	printf '%s\n' "$2" | while IFS= read -r l; do printf '%s%s\n' "$l" "$4"; done
	printf '%s%s\n' "$3" "$4"
}
add_block_top() { # add_block_top <file> <begin> <body> <end>: after a title or front matter, else at the top
	ab=$1 cr=
	if has_cr "$ab"; then cr=$(printf '\r'); fi
	first=$(sed -n '1{s/\r$//;p;}' "$ab")
	n=0
	if [ "$first" = --- ]; then
		n=$(awk 'NR > 1 { sub(/\r$/, "") } NR > 1 && $0 == "---" { print NR; exit }' "$ab"); n=${n:-0}
	elif case $first in '# '*) true ;; *) false ;; esac; then n=1
	fi
	{
		[ "$n" -eq 0 ] || { head -n "$n" "$ab"; printf '%s\n' "$cr"; }
		write_block "$2" "$3" "$4" "$cr"
		if [ -s "$ab" ] && [ "$(wc -l < "$ab")" -gt "$n" ]; then printf '%s\n' "$cr"; tail -n +"$((n + 1))" "$ab"; fi
	} > "$WORK/new"
	cat "$WORK/new" > "$ab"
}
replace_line_with_block() { # replace_line_with_block <file> <line number> <begin> <body> <end>
	rf=$1 ln=$2 cr=
	if has_cr "$rf"; then cr=$(printf '\r'); fi
	{ head -n "$((ln - 1))" "$rf"; write_block "$3" "$4" "$5" "$cr"; tail -n +"$((ln + 1))" "$rf"; } > "$WORK/new"
	cat "$WORK/new" > "$rf"
}
replace_line() { # replace_line <file> <line number> <text>
	rf=$1 cr=
	if has_cr "$rf"; then cr=$(printf '\r'); fi
	{ head -n "$(($2 - 1))" "$rf"; printf '%s%s\n' "$3" "$cr"; tail -n +"$(($2 + 1))" "$rf"; } > "$WORK/new"
	cat "$WORK/new" > "$rf"
}
update_block() { # update_block <file> <begin> <body> <end>
	uf=$1 cr=
	if has_cr "$uf"; then cr=$(printf '\r'); fi
	b=$(awk -v m="$2" 'index($0, m) { print NR; exit }' "$uf")
	e=$(awk -v m="$4" 'index($0, m) { print NR; exit }' "$uf")
	{ head -n "$((b - 1))" "$uf"; write_block "$2" "$3" "$4" "$cr"; tail -n +"$((e + 1))" "$uf"; } > "$WORK/new"
	cat "$WORK/new" > "$uf"
}
add_run_check() { # before a final exit line, else at the end
	ac=$TARGET/scripts/check.sh
	last=$(awk 'NF { l = NR } END { print l + 0 }' "$ac")
	if [ "$last" -gt 0 ] && sed -n "${last}p" "$ac" | grep -Eq '^exit([[:space:]]|$)'; then
		{ head -n "$((last - 1))" "$ac"; write_block "$RC_BEGIN" "$RC_TEXT" "$RC_END" ""; tail -n +"$last" "$ac"; } > "$WORK/new"
	else
		{ cat "$ac"; if [ -s "$ac" ] && [ -n "$(tail -c1 "$ac")" ]; then printf '\n'; fi; write_block "$RC_BEGIN" "$RC_TEXT" "$RC_END" ""; } > "$WORK/new"
	fi
	cat "$WORK/new" > "$ac"
}

mkdir -p "$TARGET"
PENDING=0
while read -r action path rest; do
	case $action in
	create|update)
		mkdir -p "$TARGET/$(dirname "$path")"
		case $path in
		.agents/wf.sh) cp "$WF_SRC" "$TARGET/$path" ;;
		AGENTS.md) cp "$SEEDS/AGENTS.md" "$TARGET/$path" ;;
		README.md) cp "$SEEDS/README.md" "$TARGET/$path" ;;
		scripts/check.sh) cp "$SEEDS/check.sh" "$TARGET/$path"; chmod +x "$TARGET/$path" ;;
		esac
		printf '%s: %s\n' "$action" "$path" ;;
	remove)
		rm -rf -- "${TARGET:?}/$path"
		printf 'remove: %s\n' "$path" ;;
	edit)
		if [ "$CONSENT" -eq 0 ]; then PENDING=$((PENDING + 1)); continue; fi
		set -- $rest
		if [ "$2" = checks-line ]; then
			ln=$(line_of "$TARGET/$path" "$OLD_CHECKS_1"); [ -n "$ln" ] || ln=$(line_of "$TARGET/$path" "$OLD_CHECKS_2")
			replace_line "$TARGET/$path" "$ln" "$NEW_CHECKS"
		elif [ "$2" = run-check ]; then
			case $1 in
			add) add_run_check ;;
			update) update_block "$TARGET/$path" "$RC_BEGIN" "$RC_TEXT" "$RC_END" ;;
			replace) replace_line_with_block "$TARGET/$path" "$(line_of "$TARGET/$path" "$OLD_SEED_CHECK")" "$RC_BEGIN" "$RC_TEXT" "$RC_END" ;;
			esac
		else
			if [ "$2" = workflow ]; then body=$CORE; else body=$POINTER; fi
			case $1 in
			add) add_block_top "$TARGET/$path" "$RF_BEGIN" "$body" "$RF_END" ;;
			update) update_block "$TARGET/$path" "$RF_BEGIN" "$body" "$RF_END" ;;
			replace) replace_line_with_block "$TARGET/$path" "$(line_of "$TARGET/$path" "$OLD_RF")" "$RF_BEGIN" "$body" "$RF_END" ;;
			esac
		fi
		printf 'edit: %s (%s)\n' "$path" "$(describe "$1" "$2")" ;;
	esac
done < "$PLAN"
rmdir "$TARGET/.agents/skills" 2>/dev/null || true
chmod +x "$TARGET/.agents/wf.sh" 2>/dev/null || true

if [ "$PENDING" -gt 0 ]; then
	printf 'Pending: %s edit(s) to existing files were not applied. Apply them with consent:\n  sh scripts/upgrade.sh --yes '"'"'%s'"'"' %s\n' "$PENDING" "$QUOTED" "$KIT_VERSION"
fi
if [ "$UPGRADE" -eq 1 ]; then printf 'Upgraded to agent-scaffold-kit %s. Run sh scripts/check.sh in the target, then commit the change on a branch.\n' "$KIT_VERSION"
else printf 'Installed agent-scaffold-kit %s. Commit it on a branch and open a pull request; then give your agent a task.\n' "$KIT_VERSION"; fi
