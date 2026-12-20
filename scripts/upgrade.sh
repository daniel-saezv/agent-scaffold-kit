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
# files, real task folders, seeds, and git config are never touched.
# Refuses, changing nothing, on a version mismatch, a downgrade, a missing
# install, a symlinked framework path, or an unsupported project task schema.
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
if [ -d "$TARGET/docs/tasks" ]; then
	for task_dir in "$TARGET"/docs/tasks/*/; do
		[ -d "$task_dir" ] || continue
		task_name=$(basename -- "$task_dir")
		[ "$task_name" != "_template" ] || continue
		task_yaml="$task_dir""task.yaml"
		if [ ! -f "$task_yaml" ]; then
			problem "docs/tasks/$task_name: missing task.yaml, cannot read its schema"
			continue
		fi
		schema_lines=$(tr -d '\r' < "$task_yaml" | grep -E '^schema: "[^"]*"$' || :)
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

[ "$PROBLEMS" -eq 0 ] || die "refusing to upgrade $TARGET; nothing was changed"

# Stage every framework-owned path before touching the target.
while IFS= read -r rel; do
	mkdir -p -- "$STAGE/$(dirname -- "$rel")"
	cp -pR -- "$KIT_ROOT/$rel" "$STAGE/$rel" || die "could not stage $rel; nothing was changed"
done < "$ENTRIES"

# Replace each framework-owned path, which also prunes files the kit dropped.
while IFS= read -r rel; do
	rm -rf -- "$TARGET/${rel:?}"
	mkdir -p -- "$TARGET/$(dirname -- "$rel")"
	mv -- "$STAGE/$rel" "$TARGET/$rel" || die "could not replace $rel; target may be partly upgraded, rerun the upgrade or restore from git"
	printf 'replace: %s\n' "$rel"
done < "$ENTRIES"

[ "$(read_version "$TARGET/.agents/rpi/VERSION")" = "$PINNED" ] || die "recorded version in $TARGET/.agents/rpi/VERSION is not $PINNED"
printf 'Upgraded %s from %s to %s.\n' "$TARGET" "$INSTALLED" "$PINNED"
