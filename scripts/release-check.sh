#!/bin/sh
# release-check.sh: validate the kit's version and enforce framework bump rules.
# The version is the WF_VERSION line of .agents/wf.sh (0.x releases kept it in
# .agents/rpi/VERSION). Framework files are .agents/wf.sh and seeds/: a change
# to them needs a new version.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WF_FILE="$ROOT/.agents/wf.sh"
SKILL_FILE="$ROOT/skills/install-rpi-kit/SKILL.md"

die() {
	printf 'release-check: %s\n' "$*" >&2
	exit 1
}

version_of() { # version_of < .agents/wf.sh: its single WF_VERSION=MAJOR.MINOR.PATCH
	awk '/^WF_VERSION=/ { n++; v = substr($0, 12) }
		END { if (n != 1 || v !~ /^[0-9]+[.][0-9]+[.][0-9]+$/) exit 1; print v }'
}

read_version() {
	[ -f "$WF_FILE" ] || die "missing $WF_FILE"
	version_of < "$WF_FILE" || die "expected one WF_VERSION=MAJOR.MINOR.PATCH line in $WF_FILE"
}

version_at() { # version_at <revision>
	if git -C "$ROOT" cat-file -e "$1:.agents/wf.sh" 2>/dev/null; then
		git -C "$ROOT" show "$1:.agents/wf.sh" | version_of || die "base has no valid WF_VERSION"
	else
		v=$(git -C "$ROOT" show "$1:.agents/rpi/VERSION" 2>/dev/null | sed -n 1p)
		[ -n "$v" ] || die "base has no .agents/wf.sh or .agents/rpi/VERSION"
		printf '%s\n' "$v"
	fi
}

validate() {
	version=$(read_version) || exit 1
	[ -f "$SKILL_FILE" ] || die "missing $SKILL_FILE"
	pin=$(sed -n 's/^Pinned version: //p' "$SKILL_FILE")
	[ -n "$pin" ] || die "missing Pinned version in $SKILL_FILE"
	[ "$pin" = "$version" ] ||
		die "skill pin $pin does not match WF_VERSION $version"
	printf 'release-check: version %s and skill pin match\n' "$version"
}

is_framework_change() {
	base=$1
	git -C "$ROOT" diff --name-only "$base"...HEAD -- .agents/wf.sh seeds/ | grep -q .
}

framework() {
	[ "$#" -eq 1 ] || die "usage: sh scripts/release-check.sh framework <base>"
	validate
	base=$1
	git -C "$ROOT" rev-parse --verify "$base^{commit}" >/dev/null 2>&1 ||
		die "base revision does not resolve: $base"
	base_version=$(version_at "$base")
	current_version=$(read_version)
	if is_framework_change "$base"; then
		[ "$current_version" != "$base_version" ] ||
			die "changes to .agents/wf.sh or seeds/ require a new WF_VERSION"
	fi
	printf 'release-check: framework version guard passed\n'
}

lookup() {
	path=$1
	filter=$2
	if response=$(gh api --include "repos/$GITHUB_REPOSITORY/$path" --jq "$filter" 2>&1); then
		lookup_state=present
		lookup_value=$(printf '%s\n' "$response" | tail -n 1)
	elif printf '%s\n' "$response" | grep -Eq '^HTTP/[0-9.]+ 404([[:space:]]|$)'; then
		gh api "repos/$GITHUB_REPOSITORY" --jq .full_name >/dev/null ||
			die "cannot confirm repository access after missing $path"
		lookup_state=missing
		lookup_value=
	else
		printf '%s\n' "$response" >&2
		die "GitHub lookup failed: $path"
	fi
}

lookup_tag() {
	lookup "git/ref/tags/$tag" '.object.type + " " + .object.sha'
	[ "$lookup_state" = present ] || return 0
	depth=0
	while :; do
		printf '%s\n' "$lookup_value" | grep -Eq '^(tag|commit) [0-9a-f]{40}$' ||
			die "invalid tag object for $tag"
		set -- $lookup_value
		object_type=$1
		object_sha=$2
		case "$object_type" in
			commit)
				[ "$object_sha" = "$target" ] ||
					die "tag $tag points to a different commit"
				return 0
				;;
			tag)
				depth=$((depth + 1))
				[ "$depth" -le 10 ] || die "tag $tag has too many nested objects"
				lookup "git/tags/$object_sha" '.object.type + " " + .object.sha'
				[ "$lookup_state" = present ] || die "tag object for $tag is missing"
				;;
			*) die "tag $tag does not resolve to a commit" ;;
		esac
	done
}

lookup_release() {
	lookup "releases/tags/$tag" .tag_name
	if [ "$lookup_state" = present ]; then
		[ "$lookup_value" = "$tag" ] || die "unexpected Release tag for $tag"
	fi
}

publish() {
	[ "$#" -eq 2 ] || die "usage: sh scripts/release-check.sh publish <base> <commit>"
	base=$1
	target=$2
	[ -n "${GITHUB_REPOSITORY:-}" ] || die "GITHUB_REPOSITORY is required"
	[ "$(git -C "$ROOT" rev-parse HEAD)" = "$target" ] ||
		die "release target does not match HEAD"
	framework "$base"
	base_version=$(version_at "$base")
	current_version=$(read_version)
	if [ "$current_version" = "$base_version" ]; then
		printf 'release-check: version unchanged; nothing to publish\n'
		return 0
	fi
	tag="v$current_version"
	lookup_tag
	tag_state=$lookup_state
	lookup_release
	if [ "$tag_state" = missing ] && [ "$lookup_state" = present ]; then
		die "Release $tag exists without its tag"
	fi
	if [ "$tag_state" = missing ]; then
		tag_object=$(gh api --method POST "repos/$GITHUB_REPOSITORY/git/tags" \
			-f "tag=$tag" -f "message=agent-scaffold-kit $current_version" \
			-f "object=$target" -f type=commit --jq .sha) ||
			die "could not create annotated tag object for $tag"
		printf '%s\n' "$tag_object" | grep -Eq '^[0-9a-f]{40}$' ||
			die "invalid annotated tag object SHA for $tag"
		if ! gh api --method POST "repos/$GITHUB_REPOSITORY/git/refs" \
			-f "ref=refs/tags/$tag" -f "sha=$tag_object" >/dev/null; then
			lookup_tag
			[ "$lookup_state" = present ] || die "could not create tag $tag"
		fi
	fi
	lookup_release
	if [ "$lookup_state" = missing ]; then
		if ! gh api --method POST "repos/$GITHUB_REPOSITORY/releases" \
			-f "tag_name=$tag" -f "target_commitish=$target" \
			-f "name=agent-scaffold-kit $current_version" -F generate_release_notes=true >/dev/null; then
			lookup_tag
			[ "$lookup_state" = present ] || die "tag $tag disappeared"
			lookup_release
			[ "$lookup_state" = present ] || die "could not create Release $tag"
		fi
	fi
	printf 'release-check: release %s is published at %s\n' "$tag" "$target"
}

case "${1:-}" in
	validate) validate ;;
	framework) shift; framework "$@" ;;
	publish) shift; publish "$@" ;;
	*) die "usage: sh scripts/release-check.sh <validate|framework|publish> [arguments]" ;;
esac
