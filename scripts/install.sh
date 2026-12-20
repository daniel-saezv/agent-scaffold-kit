#!/bin/sh
# install.sh: install the RPI workflow framework into a new or existing repository.
# Kit-only tool (not exported). POSIX sh and standard utilities only.
#
# Usage: sh scripts/install.sh <target-dir>
#
# Copies framework-owned paths listed in .agents/rpi/export-paths.txt plus the
# generic seeds from .agents/rpi/seeds/ without ever overwriting existing files.
# Enables git core.hooksPath=.agents/rpi/hooks when <target-dir> is a git work
# tree and core.hooksPath is unset or already .agents/rpi/hooks.
# Upgrades are out of scope.
set -eu

if [ "$#" -ne 1 ] || [ -z "$1" ]; then
	printf 'usage: sh scripts/install.sh <target-dir>\n' >&2
	exit 2
fi

KIT_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
MANIFEST="$KIT_ROOT/.agents/rpi/export-paths.txt"
SEEDS="$KIT_ROOT/.agents/rpi/seeds"
TARGET_ARG=$1

if [ -e "$TARGET_ARG" ] && [ ! -d "$TARGET_ARG" ]; then
	printf 'FAIL: target exists and is not a directory: %s\n' "$TARGET_ARG" >&2
	exit 1
fi

if [ ! -f "$MANIFEST" ]; then
	printf 'FAIL: missing export manifest: %s\n' "$MANIFEST" >&2
	exit 1
fi

mkdir -p -- "$TARGET_ARG"
TARGET=$(CDPATH= cd -- "$TARGET_ARG" && pwd)

INSTALLED=0
SKIPPED=0

copy_file() {
	cf_src=$1
	cf_rel=$2
	cf_dst="$TARGET/$cf_rel"
	if [ -e "$cf_dst" ] || [ -L "$cf_dst" ]; then
		printf 'skip (exists): %s\n' "$cf_rel"
		SKIPPED=$((SKIPPED + 1))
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
	mkdir -p -- "$TARGET/$ct_rel"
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

# Enable git pre-push hook when inside a git work tree.
if git -C "$TARGET" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
	CURRENT_HOOKS=$(git -C "$TARGET" config --local --get core.hooksPath 2>/dev/null || :)
	if [ -z "$CURRENT_HOOKS" ]; then
		git -C "$TARGET" config core.hooksPath .agents/rpi/hooks
		printf 'hook: enabled core.hooksPath=.agents/rpi/hooks\n'
	elif [ "$CURRENT_HOOKS" = ".agents/rpi/hooks" ]; then
		printf 'hook: already set to .agents/rpi/hooks\n'
	else
		printf 'WARNING: core.hooksPath is already set to "%s"; leaving it unchanged. To switch, run: git config core.hooksPath .agents/rpi/hooks\n' "$CURRENT_HOOKS" >&2
	fi
else
	printf 'WARNING: %s is not a git repository; skipped hook setup. Run "git init && git config core.hooksPath .agents/rpi/hooks" to enable the pre-push hook.\n' "$TARGET" >&2
fi

printf 'Installed: %d file(s), skipped: %d existing file(s).\n' "$INSTALLED" "$SKIPPED"
