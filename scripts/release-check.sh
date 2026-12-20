#!/bin/sh
# release-check.sh: validate rpi-kit versions and enforce framework bump rules.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
VERSION_FILE="$ROOT/.agents/rpi/VERSION"
SKILL_FILE="$ROOT/skills/install-rpi-kit/SKILL.md"
SEMVER='^[0-9]+\.[0-9]+\.[0-9]+$'

die() {
	printf 'release-check: %s\n' "$*" >&2
	exit 1
}

read_version() {
	[ -f "$1" ] || die "missing $1"
	sed -n '1p' "$1"
}

validate() {
	[ -f "$VERSION_FILE" ] || die "missing $VERSION_FILE"
	version=$(read_version "$VERSION_FILE") || exit 1
	printf '%s\n' "$version" | grep -Eq "$SEMVER" ||
		die "invalid MAJOR.MINOR.PATCH version: $version"
	[ -f "$SKILL_FILE" ] || die "missing $SKILL_FILE"
	pin=$(sed -n 's/^Pinned version: //p' "$SKILL_FILE")
	[ -n "$pin" ] || die "missing Pinned version in $SKILL_FILE"
	[ "$pin" = "$version" ] ||
		die "skill pin $pin does not match VERSION $version"
	printf 'release-check: version %s and skill pin match\n' "$version"
}

is_framework_change() {
	base=$1
	git -C "$ROOT" diff --name-only "$base"...HEAD -- \
		.agents/rpi/ \
		'.agents/skills/rpi-*' \
		docs/tasks/_template/ \
		scripts/rpi-check.sh \
		scripts/test-rpi-check.sh |
		grep -q .
}

framework() {
	[ "$#" -eq 1 ] || die "usage: sh scripts/release-check.sh framework <base>"
	validate
	base=$1
	git -C "$ROOT" rev-parse --verify "$base^{commit}" >/dev/null 2>&1 ||
		die "base revision does not resolve: $base"
	base_version=$(git -C "$ROOT" show "$base:.agents/rpi/VERSION" 2>/dev/null) ||
		die "base has no .agents/rpi/VERSION"
	current_version=$(read_version "$VERSION_FILE")
	if is_framework_change "$base"; then
		[ "$current_version" != "$base_version" ] ||
			die "framework-owned changes require a .agents/rpi/VERSION bump"
	fi
	printf 'release-check: framework version guard passed\n'
}

release() {
	[ "$#" -eq 1 ] || die "usage: sh scripts/release-check.sh release <base>"
	validate
	base=$1
	git -C "$ROOT" rev-parse --verify "$base^{commit}" >/dev/null 2>&1 ||
		die "base revision does not resolve: $base"
	base_version=$(git -C "$ROOT" show "$base:.agents/rpi/VERSION" 2>/dev/null) ||
		die "base has no .agents/rpi/VERSION"
	current_version=$(read_version "$VERSION_FILE")
	[ "$current_version" != "$base_version" ] ||
		die "release refused: VERSION is unchanged"
	tag="v$current_version"
	if git -C "$ROOT" rev-parse --verify "refs/tags/$tag" >/dev/null 2>&1; then
		die "release refused: local tag $tag already exists"
	fi
	if git -C "$ROOT" ls-remote --exit-code --tags origin "refs/tags/$tag" >/dev/null 2>&1; then
		die "release refused: remote tag $tag already exists"
	fi
	printf 'release-check: release %s is eligible\n' "$tag"
}

case "${1:-}" in
	validate) validate ;;
	framework) shift; framework "$@" ;;
	release) shift; release "$@" ;;
	*) die "usage: sh scripts/release-check.sh <validate|framework|release> [base]" ;;
esac
