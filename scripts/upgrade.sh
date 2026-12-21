#!/bin/sh
# upgrade.sh: upgrade an agent-scaffold-kit install to the version of this kit checkout.
# Kit-only tool (not installed). POSIX sh and standard utilities only.
#
# Usage: sh scripts/upgrade.sh [--dry-run] [--yes] <target-dir> <version>
#
# <version> must equal this checkout's version (WF_VERSION in .agents/wf.sh), so
# the upgrade applied is the one that was pinned. The work is done by
# scripts/install.sh --upgrade; see its header for what changes.
set -eu

usage() {
	printf 'usage: sh scripts/upgrade.sh [--dry-run] [--yes] <target-dir> <version>\n' >&2
	exit 2
}

FLAGS= TARGET_ARG= PINNED=
while [ "$#" -gt 0 ]; do
	case $1 in
		--dry-run|--yes) FLAGS="$FLAGS $1" ;;
		-*) usage ;;
		*)
			if [ -z "$TARGET_ARG" ]; then TARGET_ARG=$1
			elif [ -z "$PINNED" ]; then PINNED=$1
			else usage
			fi ;;
	esac
	shift
done
[ -n "$TARGET_ARG" ] && [ -n "$PINNED" ] || usage

KIT_ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
KIT_VERSION=$(sed -n 's/^WF_VERSION=//p' "$KIT_ROOT/.agents/wf.sh" | sed -n 1p)
printf '%s\n' "$PINNED" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { printf 'FAIL: version is not MAJOR.MINOR.PATCH: %s\n' "$PINNED" >&2; exit 1; }
[ "$PINNED" = "$KIT_VERSION" ] || { printf 'FAIL: version %s does not match this kit checkout (%s); run the upgrade from a checkout at %s\n' "$PINNED" "$KIT_VERSION" "$PINNED" >&2; exit 1; }

# shellcheck disable=SC2086
exec sh "$KIT_ROOT/scripts/install.sh" --upgrade $FLAGS "$TARGET_ARG"
