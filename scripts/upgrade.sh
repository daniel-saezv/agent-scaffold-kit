#!/bin/sh
# upgrade.sh: upgrade an installed RPI framework to a pinned rpi-kit version.
# Kit-only tool (not exported). POSIX sh and standard utilities only.
#
# Usage: sh scripts/upgrade.sh [--dry-run] [--yes] <target-dir> <version>
#
# Run it from a rpi-kit checkout whose .agents/rpi/VERSION equals <version>.
# Replaces only the framework-owned paths listed in .agents/rpi/export-paths.txt
# (files the kit no longer ships inside those paths are removed), which also
# records the new version in <target-dir>/.agents/rpi/VERSION. Project-owned
# files, task Markdown, seeds, and git config are never touched; schema-1
# task.yaml files receive the documented state migration.
# Migrates schema-1 task states and replaces only framework paths.
# Refuses, changing nothing, on a version mismatch, downgrade, missing install,
# symlinked paths, or unsupported task schemas.
set -eu

DRY=0
YES=0
TARGET_ARG=
PINNED=
while [ "$#" -gt 0 ]; do
	case $1 in
		--dry-run) DRY=1 ;;
		--yes) YES=1 ;;
		-*) printf 'usage: sh scripts/upgrade.sh [--dry-run] [--yes] <target-dir> <version>\n' >&2; exit 2 ;;
		*)
			if [ -z "$TARGET_ARG" ]; then TARGET_ARG=$1
			elif [ -z "$PINNED" ]; then PINNED=$1
			else printf 'usage: sh scripts/upgrade.sh [--dry-run] [--yes] <target-dir> <version>\n' >&2; exit 2
			fi
			;;
	esac
	shift
done
if [ -z "$TARGET_ARG" ] || [ -z "$PINNED" ]; then
	printf 'usage: sh scripts/upgrade.sh [--dry-run] [--yes] <target-dir> <version>\n' >&2
	exit 2
fi

KIT_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
MANIFEST="$KIT_ROOT/.agents/rpi/export-paths.txt"
SCHEMAS="$KIT_ROOT/.agents/rpi/task-schemas.txt"
SEMVER='^[0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*$'

die() {
	printf 'FAIL: %s\n' "$1" >&2
	exit 1
}

read_version() {
	# Print the first line of file $1 without a trailing CR or spaces.
	sed -n '1{s/[[:space:]]*$//;p;q;}' "$1"
}

# cmp_ver A B: print lt, eq, or gt.
cmp_ver() {
	cv_a=$1
	cv_b=$2
	for cv_i in 1 2 3; do
		cv_x=$(printf '%s\n' "$cv_a" | cut -d. -f"$cv_i")
		cv_y=$(printf '%s\n' "$cv_b" | cut -d. -f"$cv_i")
		if [ "$cv_x" -lt "$cv_y" ]; then
			printf 'lt\n'
			return 0
		elif [ "$cv_x" -gt "$cv_y" ]; then
			printf 'gt\n'
			return 0
		fi
	done
	printf 'eq\n'
}

[ -f "$MANIFEST" ] || die "missing export manifest: $MANIFEST"
[ -f "$SCHEMAS" ] || die "missing task schema list: $SCHEMAS"
[ -f "$KIT_ROOT/.agents/rpi/VERSION" ] || die "missing kit version file: $KIT_ROOT/.agents/rpi/VERSION"

KIT_VERSION=$(read_version "$KIT_ROOT/.agents/rpi/VERSION")
printf '%s\n' "$KIT_VERSION" | grep -Eq "$SEMVER" || die "kit version is not MAJOR.MINOR.PATCH: $KIT_VERSION"
printf '%s\n' "$PINNED" | grep -Eq "$SEMVER" || die "pinned version is not MAJOR.MINOR.PATCH: $PINNED"
[ "$PINNED" = "$KIT_VERSION" ] || die "pinned version $PINNED does not match this kit checkout ($KIT_VERSION); run the upgrade from a rpi-kit checkout at $PINNED"

[ -d "$TARGET_ARG" ] || die "target is not a directory: $TARGET_ARG"
TARGET=$(CDPATH= cd -- "$TARGET_ARG" && pwd -P)
[ "$TARGET" != "$KIT_ROOT" ] || die "target is the kit checkout itself: $TARGET"
[ -f "$TARGET/.agents/rpi/WORKFLOW.md" ] || die "no installed framework found in $TARGET (missing .agents/rpi/WORKFLOW.md); use scripts/install.sh first"

if [ -f "$TARGET/.agents/rpi/VERSION" ]; then
	INSTALLED=$(read_version "$TARGET/.agents/rpi/VERSION")
	printf '%s\n' "$INSTALLED" | grep -Eq "$SEMVER" || die "installed version is not MAJOR.MINOR.PATCH: $INSTALLED"
else
	INSTALLED=0.0.0
fi

case $(cmp_ver "$INSTALLED" "$PINNED") in
	gt)
		die "installed version $INSTALLED is newer than pinned version $PINNED; downgrades are refused"
		;;
esac

# Collect manifest entries and validate them before any change.
ENTRIES=$(mktemp)
STAGE=$(mktemp -d)
BLOCK_PLAN=$(mktemp)
BLOCK_NOTES=$(mktemp)
trap 'rm -rf -- "$ENTRIES" "$STAGE" "$BLOCK_PLAN" "$BLOCK_NOTES"' 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

while IFS= read -r rel || [ -n "$rel" ]; do
	[ -n "$rel" ] || continue
	printf '%s\n' "$rel" >> "$ENTRIES"
done < "$MANIFEST"

PROBLEMS=0
problem() {
	printf 'FAIL: %s\n' "$1" >&2
	PROBLEMS=$((PROBLEMS + 1))
}

while IFS= read -r rel; do
	[ -e "$KIT_ROOT/$rel" ] || problem "manifest entry missing in kit: $rel"
	if [ -d "$KIT_ROOT/$rel" ] && [ -n "$(find "$KIT_ROOT/$rel" -type l)" ]; then
		problem "kit path contains symlinks: $rel"
	fi
	# No component of a framework-owned target path may be a symlink.
	walk=$TARGET
	rest=$rel
	while [ -n "$rest" ]; do
		part=${rest%%/*}
		case $rest in
			*/*) rest=${rest#*/} ;;
			*) rest= ;;
		esac
		walk="$walk/$part"
		if [ -L "$walk" ]; then
			problem "framework path is a symlink in target: ${walk#"$TARGET"/}"
			break
		fi
	done
done < "$ENTRIES"

# Every real task must declare a task schema this kit supports.
if [ -L "$TARGET/docs/tasks" ]; then
	problem "docs/tasks is a symlinked task path"
elif [ -d "$TARGET/docs/tasks" ]; then
	for task_dir in "$TARGET"/docs/tasks/*/; do
		[ -d "$task_dir" ] || continue
		task_name=$(basename -- "$task_dir")
		[ "$task_name" != "_template" ] || continue
		task_yaml="$task_dir""task.yaml"
		if [ ! -f "$task_yaml" ]; then
			problem "docs/tasks/$task_name: missing task.yaml, cannot read its schema"
			continue
		fi
		if [ -L "$TARGET/docs/tasks/$task_name" ] || [ -L "$task_yaml" ]; then
			problem "docs/tasks/$task_name: symlinked task path is unsafe to migrate"
			continue
		fi
		schema_lines=$(awk 'BEGIN { bom=sprintf("%c%c%c",239,187,191) } { line=$0; if (NR==1 && substr(line,1,3)==bom) line=substr(line,4); sub(/\r$/, "", line); if (line ~ /^schema: "[^"]*"$/) print line }' "$task_yaml")
		schema_count=$(printf '%s' "$schema_lines" | grep -c . || :)
		if [ "$schema_count" -ne 1 ]; then
			problem "docs/tasks/$task_name/task.yaml: no single readable schema value"
			continue
		fi
		schema_value=${schema_lines#schema: \"}
		schema_value=${schema_value%\"}
		if ! tr -d '\r' < "$SCHEMAS" | grep -Fxq -- "$schema_value"; then
			problem "docs/tasks/$task_name/task.yaml: unsupported task schema \"$schema_value\" (kit $PINNED supports: $(tr -d '\r' < "$SCHEMAS" | tr '\n' ' ' | sed 's/ $//'))"
		fi
	done
fi

# Recognize install.sh's marked blocks and plan canonical marked-block changes.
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

RF_BEGIN='<!-- rpi-kit:begin read-first -->'
RF_END='<!-- rpi-kit:end read-first -->'
RC_BEGIN='# rpi-kit:begin run-check'
RC_END='# rpi-kit:end run-check'
RF_TEXT='Before doing anything else, read .agents/rpi/WORKFLOW.md. Do not edit files or run git commands until you have read it.'
RC_TEXT='sh "$(dirname -- "$0")/rpi-check.sh" "$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)" || { printf '"'"'FAIL: workflow check: scripts/rpi-check.sh\n'"'"' >&2; exit 1; }'

read_block_body() {
	rb_file=$1
	rb_begin=$2
	rb_end=$3
	rb_out=$4
	awk -v b="$rb_begin" -v e="$rb_end" '
		index($0,b) { inside=1; next }
		index($0,e) { inside=0; next }
		inside { sub(/\r$/, "", $0); print }
	' "$rb_file" > "$rb_out"
}

emit_block() {
	eb_kind=$1
	eb_file=$2
	eb_action=$3
	printf '%s %s %s\n' "$eb_kind" "$eb_action" "$eb_file" >> "$BLOCK_PLAN"
	case $eb_action in
		present) printf 'present: %s %s\n' "$eb_file" "$eb_kind" >> "$BLOCK_NOTES" ;;
		add) printf 'planned: add %s block to %s\n' "$eb_kind" "$eb_file" >> "$BLOCK_NOTES" ;;
		update) printf 'planned: update %s block in %s\n' "$eb_kind" "$eb_file" >> "$BLOCK_NOTES" ;;
	esac
}

BLOCK_FILES=$(mktemp)
{
	for bf in AGENTS.md CLAUDE.md GEMINI.md .github/copilot-instructions.md .cursorrules .windsurfrules .clinerules CONVENTIONS.md; do
		[ ! -f "$TARGET/$bf" ] || printf '%s\n' "$bf"
	done
	for bf in "$TARGET"/.cursor/rules/*.md "$TARGET"/.cursor/rules/*.mdc "$TARGET"/.github/instructions/*.instructions.md; do
		[ ! -f "$bf" ] || printf '%s\n' "${bf#"$TARGET"/}"
	done
} > "$BLOCK_FILES"

KEPT="$STAGE/kept"
: > "$KEPT"
while IFS= read -r bf || [ -n "$bf" ]; do
	[ -n "$bf" ] || continue
	dup=
	while IFS= read -r k || [ -n "$k" ]; do
		[ -n "$k" ] || continue
		if [ "$TARGET/$bf" -ef "$TARGET/$k" ]; then dup=$k; break; fi
	done < "$KEPT"
	if [ -n "$dup" ]; then
		printf 'linked: %s is the same file as %s; edited once\n' "$bf" "$dup" >> "$BLOCK_NOTES"
		continue
	fi
	printf '%s\n' "$bf" >> "$KEPT"
	state=$(block_state "$TARGET/$bf" "$RF_BEGIN" "$RF_END")
	case $state in
		present)
			body="$STAGE/body-$(echo "$bf" | tr '/' '-')"
			read_block_body "$TARGET/$bf" "$RF_BEGIN" "$RF_END" "$body"
			if [ "$(cat "$body")" = "$RF_TEXT" ]; then
				emit_block read-first "$bf" present
			else
				emit_block read-first "$bf" update
			fi
			;;
		malformed) problem "$bf: malformed rpi-kit read-first markers; fix or remove them by hand" ;;
		none)
			if grep -q -F '.agents/rpi/WORKFLOW.md' "$TARGET/$bf"; then
				printf 'points: %s already references .agents/rpi/WORKFLOW.md; no block added\n' "$bf" >> "$BLOCK_NOTES"
			else
				emit_block read-first "$bf" add
			fi
			;;
	esac
done < "$BLOCK_FILES"
rm -f -- "$BLOCK_FILES"

if [ -f "$TARGET/scripts/check.sh" ]; then
	state=$(block_state "$TARGET/scripts/check.sh" "$RC_BEGIN" "$RC_END")
	first=$(sed -n '1p' "$TARGET/scripts/check.sh")
	case $state in
		present)
			if grep -q "$(printf '\r')" "$TARGET/scripts/check.sh"; then
				printf 'manual: scripts/check.sh has CRLF line endings; marked block not updated\n' >> "$BLOCK_NOTES"
			else
				body="$STAGE/run-check-body"
				read_block_body "$TARGET/scripts/check.sh" "$RC_BEGIN" "$RC_END" "$body"
				if [ "$(cat "$body")" = "$RC_TEXT" ]; then
					emit_block run-check scripts/check.sh present
				else
					emit_block run-check scripts/check.sh update
				fi
			fi
			;;
		malformed) problem "scripts/check.sh: malformed rpi-kit run-check markers; fix or remove them by hand" ;;
		none)
			if grep -q -F 'rpi-check.sh' "$TARGET/scripts/check.sh"; then
				printf 'points: scripts/check.sh already mentions rpi-check.sh; no block added\n' >> "$BLOCK_NOTES"
			elif case $first in '#!'*) ! printf '%s\n' "$first" | grep -Eq '^#![[:space:]]*(/usr/bin/env[[:space:]]+)?([^[:space:]]*/)?(ba|da|k)?sh([[:space:]]|$)' ;; *) false ;; esac; then
				printf 'manual: scripts/check.sh is not a shell script; add a step that runs: sh scripts/rpi-check.sh\n' >> "$BLOCK_NOTES"
			elif grep -q "$(printf '\r')" "$TARGET/scripts/check.sh"; then
				printf 'manual: scripts/check.sh has CRLF line endings; add a step that runs: sh scripts/rpi-check.sh\n' >> "$BLOCK_NOTES"
			else
				emit_block run-check scripts/check.sh add
			fi
			;;
	esac
fi

[ "$PROBLEMS" -eq 0 ] || die "refusing to upgrade $TARGET; nothing was changed"

printf 'Upgrade plan for %s%s\n' "$TARGET" "$([ "$DRY" -eq 1 ] && printf ' (dry run)' )"
if [ -s "$BLOCK_NOTES" ]; then sed 's/^/  /' "$BLOCK_NOTES"; fi
if [ $(cmp_ver "$INSTALLED" "$PINNED") = eq ]; then
	printf '  framework: already at version %s; no framework replacements or migrations\n' "$PINNED"
else
	printf '  framework: replace manifest paths and migrate real schema-1 task states\n'
fi

APPLY_BLOCKS=0
EDIT_COUNT=0
while read -r kind action path; do
	[ "$action" = present ] || EDIT_COUNT=$((EDIT_COUNT + 1))
done < "$BLOCK_PLAN"
if [ "$EDIT_COUNT" -gt 0 ]; then
	printf 'Planned edits to existing project files (%s):\n' "$EDIT_COUNT"
	while read -r kind action path; do
		[ "$action" = present ] || printf '  %s: %s %s\n' "$path" "$action" "$kind"
	done < "$BLOCK_PLAN"
fi

if [ "$DRY" -eq 1 ]; then
	printf 'Dry run: nothing changed.\n'
	exit 0
elif [ "$EDIT_COUNT" -gt 0 ]; then
	if [ "$YES" -eq 1 ]; then
		APPLY_BLOCKS=1
	elif [ -t 0 ]; then
		printf 'Apply these %s edit(s) to existing project files? [y/N] ' "$EDIT_COUNT"
		answer=
		read -r answer || answer=
		case $answer in y|Y|yes|YES|Yes) APPLY_BLOCKS=1 ;; *) printf 'Edits to existing project files declined.\n' ;; esac
	else
		printf 'Edits to existing project files not applied without --yes.\n'
	fi
fi

if [ $(cmp_ver "$INSTALLED" "$PINNED") != eq ]; then
# Stage every framework-owned path before touching the target.
while IFS= read -r rel; do
	mkdir -p -- "$STAGE/$(dirname -- "$rel")"
	cp -pR -- "$KIT_ROOT/$rel" "$STAGE/$rel" || die "could not stage $rel; nothing was changed"
done < "$ENTRIES"

# Keep the old version marker until every task migration has been written.
cp -p -- "$KIT_ROOT/.agents/rpi/VERSION" "$STAGE/new-version" || die "could not stage the new version marker"
if [ -f "$TARGET/.agents/rpi/VERSION" ]; then
	cp -p -- "$TARGET/.agents/rpi/VERSION" "$STAGE/.agents/rpi/VERSION" || die "could not preserve the installed version during staging"
fi

# Stage schema-1 task migrations, preserving comments, BOM, CRLF, and permissions.
if [ -d "$TARGET/docs/tasks" ]; then
	for task_dir in "$TARGET"/docs/tasks/*/; do
		[ -d "$task_dir" ] || continue
		task_name=$(basename -- "$task_dir")
		[ "$task_name" != "_template" ] || continue
		task_yaml="$task_dir"task.yaml
		schema_value=$(awk 'BEGIN { bom=sprintf("%c%c%c",239,187,191) } { line=$0; if (NR==1 && substr(line,1,3)==bom) line=substr(line,4); sub(/\r$/, "", line); if (line ~ /^schema: "[^"]*"$/) { sub(/^schema: "/, "", line); sub(/"$/, "", line); print line } }' "$task_yaml")
		[ "$schema_value" = "1" ] || continue
		mkdir -p -- "$STAGE/task-migrations/$task_name"
		cp -p -- "$task_yaml" "$STAGE/task-migrations/$task_name/task.yaml"
		awk 'BEGIN { bom=sprintf("%c%c%c",239,187,191) }
		{
			line=$0; cr=""
			if (substr(line,length(line),1)=="\r") { cr="\r"; sub(/\r$/, "", line) }
			if (NR==1 && substr(line,1,3)==bom) { prefix=bom; line=substr(line,4) } else prefix=""
			if (line == "schema: \"1\"") line="schema: \"2\""
			print prefix line cr
			if (line ~ /^research_model: /) { print "plan_review_tool: \"\"" cr; print "plan_review_model: \"\"" cr }
		}' "$task_yaml" > "$STAGE/task-migrations/$task_name/migrated.yaml"
		chmod --reference="$task_yaml" "$STAGE/task-migrations/$task_name/migrated.yaml" 2>/dev/null || chmod "$(stat -c '%a' "$task_yaml")" "$STAGE/task-migrations/$task_name/migrated.yaml"
		mv -- "$STAGE/task-migrations/$task_name/migrated.yaml" "$STAGE/task-migrations/$task_name/task.yaml"
	done
fi

# Prune stale kit-only paths after staging succeeds, before framework replacement.
rm -rf -- "$TARGET/.agents/rpi/seeds"
rm -f -- "$TARGET/scripts/test-rpi-check.sh"

# Replace each framework-owned path, which also prunes files the kit dropped.
PRUNED_RPI=0
while IFS= read -r rel; do
	case $rel in
		.agents/rpi/*)
			if [ "$PRUNED_RPI" -eq 0 ]; then
				rm -rf -- "$TARGET/.agents/rpi"
				PRUNED_RPI=1
			fi
			;;
		.agents/skills/rpi-research/*)
			rm -rf -- "$TARGET/.agents/skills/rpi-research"
			;;
		.agents/skills/rpi-plan/*)
			rm -rf -- "$TARGET/.agents/skills/rpi-plan"
			;;
		.agents/skills/rpi-implement/*)
			rm -rf -- "$TARGET/.agents/skills/rpi-implement"
			;;
		.agents/skills/rpi-verify/*)
			rm -rf -- "$TARGET/.agents/skills/rpi-verify"
			;;
		docs/tasks/_template/*)
			rm -rf -- "$TARGET/docs/tasks/_template"
			;;
	esac
	rm -rf -- "$TARGET/${rel:?}"
	mkdir -p -- "$TARGET/$(dirname -- "$rel")"
	mv -- "$STAGE/$rel" "$TARGET/$rel" || die "could not replace $rel; target may be partly upgraded, rerun the upgrade or restore from git"
	printf 'replace: %s\n' "$rel"
done < "$ENTRIES"

if [ -d "$TARGET/docs/tasks" ]; then
	for migrated in "$STAGE"/task-migrations/*/task.yaml; do
		[ -f "$migrated" ] || continue
		task_name=$(basename -- "$(dirname -- "$migrated")")
		mv -- "$migrated" "$TARGET/docs/tasks/$task_name/task.yaml" || die "could not write migrated task state docs/tasks/$task_name/task.yaml; rerun the upgrade to finish"
	done
fi
cp -p -- "$STAGE/new-version" "$TARGET/.agents/rpi/VERSION" || die "task migrations completed but the version marker could not be updated; rerun the upgrade"
[ "$(read_version "$TARGET/.agents/rpi/VERSION")" = "$PINNED" ] || die "recorded version in $TARGET/.agents/rpi/VERSION is not $PINNED"
printf 'Upgraded %s from %s to %s.\n' "$TARGET" "$INSTALLED" "$PINNED"
fi

# Replace the lines between the markers, keeping every other byte of the file.
replace_block_body() {
	rp_file=$1
	rp_begin=$2
	rp_end=$3
	rp_text=$4
	rp_cr=$5
	rp_out=$6
	rp_b=$(awk -v b="$rp_begin" 'index($0,b) { print NR; exit }' "$rp_file")
	rp_e=$(awk -v e="$rp_end" 'index($0,e) { print NR; exit }' "$rp_file")
	{
		head -n "$rp_b" "$rp_file"
		printf '%s%s\n' "$rp_text" "$rp_cr"
		tail -n +"$rp_e" "$rp_file"
	} > "$rp_out"
}

apply_read_first_block() {
	ar_file=$TARGET/$1
	ar_action=$2
	ar_new="$STAGE/read-first.new"
	ar_cr=
	if grep -q "$(printf '\r')" "$ar_file"; then ar_cr=$(printf '\r'); fi
	if [ "$ar_action" = update ]; then
		replace_block_body "$ar_file" "$RF_BEGIN" "$RF_END" "$RF_TEXT" "$ar_cr" "$ar_new"
	else
		{
			cat "$ar_file"
			if [ -s "$ar_file" ] && [ -n "$(tail -c1 "$ar_file")" ]; then
				if [ -n "$ar_cr" ]; then printf '\r\n'; else printf '\n'; fi
			fi
			printf '%s%s\n' "$RF_BEGIN" "$ar_cr"
			printf '%s%s\n' "$RF_TEXT" "$ar_cr"
			printf '%s%s\n' "$RF_END" "$ar_cr"
		} > "$ar_new"
	fi
	cat "$ar_new" > "$ar_file"
	printf 'edit: %s (read-first block %s)\n' "$1" "$ar_action"
}

apply_run_check_block() {
	ar_action=$1
	ar_file=$TARGET/scripts/check.sh
	ar_new="$STAGE/run-check.new"
	if [ "$ar_action" = update ]; then
		replace_block_body "$ar_file" "$RC_BEGIN" "$RC_END" "$RC_TEXT" "" "$ar_new"
	else
		rc_block="$STAGE/run-check.block"
		{
			printf '%s\n' "$RC_BEGIN"
			printf '%s\n' 'sh "$(dirname -- "$0")/rpi-check.sh" "$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)" || { printf '"'"'FAIL: workflow check: scripts/rpi-check.sh\n'"'"' >&2; exit 1; }'
			printf '%s\n' "$RC_END"
		} > "$rc_block"
		rc_n=$(awk 'NF { l=NR } END { print l+0 }' "$ar_file")
		rc_last=$(sed -n "${rc_n}p" "$ar_file")
		if [ "$rc_n" -gt 0 ] && printf '%s\n' "$rc_last" | grep -Eq '^exit([[:space:]]|$)'; then
			{ head -n $((rc_n - 1)) "$ar_file"; cat "$rc_block"; tail -n +"$rc_n" "$ar_file"; } > "$ar_new"
		else
			{ cat "$ar_file"; if [ -s "$ar_file" ] && [ -n "$(tail -c1 "$ar_file")" ]; then printf '\n'; fi; cat "$rc_block"; } > "$ar_new"
		fi
	fi
	cat "$ar_new" > "$ar_file"
	printf 'edit: scripts/check.sh (run-check block %s)\n' "$ar_action"
}

if [ "$APPLY_BLOCKS" -eq 1 ]; then
	while read -r kind action path; do
		[ "$action" = present ] && continue
		case $kind in
			read-first) apply_read_first_block "$path" "$action" ;;
			run-check) apply_run_check_block "$action" ;;
		esac
	done < "$BLOCK_PLAN"
elif [ "$EDIT_COUNT" -gt 0 ] && [ "$YES" -eq 0 ] && [ "$DRY" -eq 0 ]; then
	PENDING_ARG=$(printf '%s' "$TARGET_ARG" | sed "s/'/'\\\\''/g")
	PINNED_ARG=$(printf '%s' "$PINNED" | sed "s/'/'\\\\''/g")
	printf "Pending: %s edit(s) to existing project files were not applied. Rerun with consent:\n  sh scripts/upgrade.sh --yes '%s' '%s'\n" "$EDIT_COUNT" "$PENDING_ARG" "$PINNED_ARG"
fi

if [ $(cmp_ver "$INSTALLED" "$PINNED") = eq ]; then
	if [ "$EDIT_COUNT" -gt 0 ] && [ "$APPLY_BLOCKS" -eq 1 ]; then
		printf 'Applied version %s marked-block edits.\n' "$PINNED"
	else
		printf 'Already at version %s; nothing changed.\n' "$PINNED"
	fi
fi
