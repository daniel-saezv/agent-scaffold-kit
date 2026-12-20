#!/bin/sh
# upgrade.sh: upgrade an installed RPI framework to a pinned rpi-kit version.
# Kit-only tool (not exported). POSIX sh and standard utilities only.
#
# Usage: sh scripts/upgrade.sh <target-dir> <version>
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

if [ "$#" -ne 2 ] || [ -z "$1" ] || [ -z "$2" ]; then
	printf 'usage: sh scripts/upgrade.sh <target-dir> <version>\n' >&2
	exit 2
fi

KIT_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
MANIFEST="$KIT_ROOT/.agents/rpi/export-paths.txt"
SCHEMAS="$KIT_ROOT/.agents/rpi/task-schemas.txt"
PINNED=$2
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

[ -d "$1" ] || die "target is not a directory: $1"
TARGET=$(CDPATH= cd -- "$1" && pwd -P)
[ "$TARGET" != "$KIT_ROOT" ] || die "target is the kit checkout itself: $TARGET"
[ -f "$TARGET/.agents/rpi/WORKFLOW.md" ] || die "no installed framework found in $TARGET (missing .agents/rpi/WORKFLOW.md); use scripts/install.sh first"

if [ -f "$TARGET/.agents/rpi/VERSION" ]; then
	INSTALLED=$(read_version "$TARGET/.agents/rpi/VERSION")
	printf '%s\n' "$INSTALLED" | grep -Eq "$SEMVER" || die "installed version is not MAJOR.MINOR.PATCH: $INSTALLED"
else
	INSTALLED=0.0.0
fi

case $(cmp_ver "$INSTALLED" "$PINNED") in
	eq)
		printf 'Already at version %s; nothing changed.\n' "$PINNED"
		exit 0
		;;
	gt)
		die "installed version $INSTALLED is newer than pinned version $PINNED; downgrades are refused"
		;;
esac

# Collect manifest entries and validate them before any change.
ENTRIES=$(mktemp)
STAGE=$(mktemp -d)
trap 'rm -rf -- "$ENTRIES" "$STAGE"' 0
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

# Recognize install.sh's marked blocks. They are never rewritten; malformed
# markers (unpaired or duplicate) refuse the upgrade before any change.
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

BLOCK_FILES=$(mktemp)
{
	for bf in AGENTS.md CLAUDE.md GEMINI.md .github/copilot-instructions.md .cursorrules .windsurfrules .clinerules CONVENTIONS.md; do
		[ ! -f "$TARGET/$bf" ] || printf '%s\n' "$bf"
	done
	for bf in "$TARGET"/.cursor/rules/*.md "$TARGET"/.cursor/rules/*.mdc "$TARGET"/.github/instructions/*.instructions.md; do
		[ ! -f "$bf" ] || printf '%s\n' "${bf#"$TARGET"/}"
	done
} > "$BLOCK_FILES"
while IFS= read -r bf || [ -n "$bf" ]; do
	[ -n "$bf" ] || continue
	case $(block_state "$TARGET/$bf" '<!-- rpi-kit:begin read-first -->' '<!-- rpi-kit:end read-first -->') in
		present) printf 'block present (kept as is): %s read-first\n' "$bf" ;;
		malformed) problem "$bf: malformed rpi-kit read-first markers; fix or remove them by hand" ;;
	esac
done < "$BLOCK_FILES"
rm -f -- "$BLOCK_FILES"
if [ -f "$TARGET/scripts/check.sh" ]; then
	case $(block_state "$TARGET/scripts/check.sh" '# rpi-kit:begin run-check' '# rpi-kit:end run-check') in
		present) printf 'block present (kept as is): scripts/check.sh run-check\n' ;;
		malformed) problem "scripts/check.sh: malformed rpi-kit run-check markers; fix or remove them by hand" ;;
	esac
fi

[ "$PROBLEMS" -eq 0 ] || die "refusing to upgrade $TARGET; nothing was changed"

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
