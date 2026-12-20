#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
SUITE=$(mktemp -d)
trap 'rm -rf "$SUITE"' EXIT HUP INT TERM

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
ok() { printf 'PASS: %s\n' "$*"; }

mkdir -p "$SUITE/repo/.agents/rpi" "$SUITE/repo/.agents/skills/rpi-test" \
	"$SUITE/repo/docs/tasks/_template" "$SUITE/repo/scripts" \
	"$SUITE/repo/skills/install-rpi-kit"
git -C "$SUITE/repo" init -q
git -C "$SUITE/repo" config user.email test@example.com
git -C "$SUITE/repo" config user.name Test
git -C "$SUITE/repo" config commit.gpgsign false

printf '0.3.1\n' > "$SUITE/repo/.agents/rpi/VERSION"
printf 'Pinned version: 0.3.1\n' > "$SUITE/repo/skills/install-rpi-kit/SKILL.md"
cp "$ROOT/scripts/release-check.sh" "$SUITE/repo/scripts/release-check.sh"

git -C "$SUITE/repo" add .
git -C "$SUITE/repo" -c commit.gpgsign=false commit -qm base
base=$(git -C "$SUITE/repo" rev-parse HEAD)

cd "$SUITE/repo"
"${1:-sh}" scripts/release-check.sh validate >/dev/null ||
	fail "valid version"
ok "valid version"

printf '9.x\n' > .agents/rpi/VERSION
if "${1:-sh}" scripts/release-check.sh validate >/dev/null 2>&1; then
	fail "malformed version accepted"
fi
ok "malformed version refused"

for extra in '9.9.9' 'not a version' ''; do
	printf '0.3.1\n%s\n' "$extra" > .agents/rpi/VERSION
	if "${1:-sh}" scripts/release-check.sh validate >/dev/null 2>&1; then
		fail "version with an extra line accepted"
	fi
done
ok "extra version lines refused"

printf '0.3.2\n' > .agents/rpi/VERSION
printf 'Pinned version: 9.9.9\n' > skills/install-rpi-kit/SKILL.md
if "${1:-sh}" scripts/release-check.sh validate >/dev/null 2>&1; then
	fail "mismatched pin accepted"
fi
ok "mismatched pin refused"

printf 'Pinned version: 0.3.2\n' > skills/install-rpi-kit/SKILL.md
printf 'framework\n' > .agents/rpi/WORKFLOW.md
git add .agents/rpi/WORKFLOW.md .agents/rpi/VERSION skills/install-rpi-kit/SKILL.md
git -c commit.gpgsign=false commit -qm framework-bump
"${1:-sh}" scripts/release-check.sh framework "$base" >/dev/null ||
	fail "framework bump refused"
ok "framework bump accepted"

printf 'unchanged\n' > .agents/rpi/WORKFLOW.md
git add .agents/rpi/WORKFLOW.md
git -c commit.gpgsign=false commit -qm framework-unchanged
cp .agents/rpi/VERSION "$SUITE/current-version"
printf '0.3.1\n' > .agents/rpi/VERSION
git add .agents/rpi/VERSION
git -c commit.gpgsign=false commit -qm reverse-version
if "${1:-sh}" scripts/release-check.sh framework "$base" >/dev/null 2>&1; then
	fail "framework change with missing bump accepted"
fi
ok "framework change with missing bump refused"

printf '0.3.2\n' > .agents/rpi/VERSION
printf 'Pinned version: 0.3.2\n' > skills/install-rpi-kit/SKILL.md
git add .agents/rpi/VERSION skills/install-rpi-kit/SKILL.md
git -c commit.gpgsign=false commit -qm release-bump
target=$(git rev-parse HEAD)
mkdir -p "$SUITE/bin" "$SUITE/api"
cat > "$SUITE/bin/gh" <<'MOCK'
#!/bin/sh
set -eu
method=GET
path=
object=
sha=
tag_name=
message=
type=
ref=
for arg do
	case "$arg" in
		POST) method=POST ;;
		repos/*) path=$arg ;;
		object=*) object=${arg#object=} ;;
		sha=*) sha=${arg#sha=} ;;
		tag=*) tag_name=${arg#tag=} ;;
		message=*) message=${arg#message=} ;;
		type=*) type=${arg#type=} ;;
		ref=*) ref=${arg#ref=} ;;
	esac
done
endpoint=${path#repos/example/test}
printf '%s %s\n' "$method" "$endpoint" >> "$GH_MOCK_DIR/calls"
failure=
[ ! -f "$GH_MOCK_DIR/failure" ] || failure=$(cat "$GH_MOCK_DIR/failure")
missing() { printf 'HTTP/2.0 404 Not Found\n'; exit 1; }
error() { printf 'HTTP/2.0 500 Server Error\n' >&2; exit 1; }
reply() { printf 'HTTP/2.0 200 OK\n\n%s\n' "$1"; }
case "$method $endpoint" in
	'GET ') [ "$failure" != repo_read ] || error; printf 'example/test\n' ;;
	'GET /git/ref/tags/v0.3.2')
		[ "$failure" != tag_read ] || error
		[ -f "$GH_MOCK_DIR/ref" ] || missing
		reply "$(cat "$GH_MOCK_DIR/ref")"
		;;
	'GET /git/tags/'*)
		[ -f "$GH_MOCK_DIR/object" ] || missing
		reply "commit $(cat "$GH_MOCK_DIR/object")"
		;;
	'GET /releases/tags/v0.3.2')
		[ "$failure" != release_read ] || error
		[ -f "$GH_MOCK_DIR/release" ] || missing
		reply "$(cat "$GH_MOCK_DIR/release")"
		;;
	'POST /git/tags')
		[ "$failure" != tag_object_create ] || error
		[ "$tag_name" = v0.3.2 ] && [ "$message" = 'rpi-kit 0.3.2' ] &&
			[ "$type" = commit ] || error
		printf '%s\n' "$object" > "$GH_MOCK_DIR/object"
		printf '%s\n' aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
		;;
	'POST /git/refs')
		[ "$failure" != ref_create ] || error
		[ "$ref" = refs/tags/v0.3.2 ] || error
		printf 'tag %s\n' "$sha" > "$GH_MOCK_DIR/ref"
		[ "$failure" != ref_race ] || error
		;;
	'POST /releases')
		[ "$failure" != release_create ] || error
		printf 'v0.3.2\n' > "$GH_MOCK_DIR/release"
		[ "$failure" != release_race ] || error
		;;
	*) printf 'unexpected API request: %s %s\n' "$method" "$endpoint" >&2; exit 1 ;;
esac
MOCK
chmod +x "$SUITE/bin/gh"
PATH="$SUITE/bin:$PATH"
GH_MOCK_DIR="$SUITE/api"
GITHUB_REPOSITORY=example/test
export PATH GH_MOCK_DIR GITHUB_REPOSITORY
run_publish() { "${1:-sh}" scripts/release-check.sh publish "$2" "$target"; }
shell=${1:-sh}

: > "$GH_MOCK_DIR/calls"
run_publish "$shell" HEAD >/dev/null || fail "non-release push failed"
[ ! -s "$GH_MOCK_DIR/calls" ] || fail "non-release push contacted API"
ok "non-release push skips publication"

awk '
	/^      - name: Publish changed version if needed$/ { step=1; next }
	step && /^        run: \|$/ { script=1; next }
	script && /^      - / { exit }
	script { sub(/^          /, ""); print }
' "$ROOT/.github/workflows/release.yml" |
	sed 's/${{ github\.event\.before }}/$SIMULATED_BEFORE/g' > "$SUITE/push-step.sh"
grep -q 'release-check.sh publish' "$SUITE/push-step.sh" ||
	fail "could not extract workflow publication step"
SIMULATED_BEFORE=$target
GITHUB_SHA=$target
export SIMULATED_BEFORE GITHUB_SHA
: > "$GH_MOCK_DIR/calls"
"$shell" "$SUITE/push-step.sh" >/dev/null || fail "simulated non-release workflow push failed"
[ ! -s "$GH_MOCK_DIR/calls" ] || fail "non-release workflow push contacted API"
ok "actual workflow step skips simulated non-release push"

SIMULATED_BEFORE=$base
export SIMULATED_BEFORE
"$shell" "$SUITE/push-step.sh" >/dev/null || fail "new release refused"
grep -q '^POST /git/tags$' "$GH_MOCK_DIR/calls" || fail "annotated tag object not created"
grep -q '^POST /git/refs$' "$GH_MOCK_DIR/calls" || fail "tag ref not created"
grep -q '^POST /releases$' "$GH_MOCK_DIR/calls" || fail "Release not created"
[ "$(cat "$GH_MOCK_DIR/ref")" = 'tag aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' ] ||
	fail "tag ref is not annotated"
[ "$(cat "$GH_MOCK_DIR/object")" = "$target" ] || fail "tag points to wrong commit"
ok "new annotated release published"

: > "$GH_MOCK_DIR/calls"
run_publish "$shell" "$base" >/dev/null || fail "published rerun failed"
if grep -q '^POST ' "$GH_MOCK_DIR/calls"; then fail "published rerun mutated API"; fi
ok "matching published rerun is a no-op"

rm "$GH_MOCK_DIR/release"
: > "$GH_MOCK_DIR/calls"
run_publish "$shell" "$base" >/dev/null || fail "missing Release recovery failed"
grep -q '^POST /releases$' "$GH_MOCK_DIR/calls" || fail "missing Release not created"
if grep -q '^POST /git/' "$GH_MOCK_DIR/calls"; then fail "recovery moved tag"; fi
ok "missing Release recovered without moving tag"

printf 'commit %s\n' "$base" > "$GH_MOCK_DIR/ref"
: > "$GH_MOCK_DIR/calls"
if run_publish "$shell" "$base" >/dev/null 2>&1; then fail "conflicting tag accepted"; fi
if grep -q '^POST ' "$GH_MOCK_DIR/calls"; then fail "conflicting tag caused mutation"; fi
ok "conflicting tag refused"

printf 'tag aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\n' > "$GH_MOCK_DIR/ref"
printf '%s\n' "$base" > "$GH_MOCK_DIR/object"
if run_publish "$shell" "$base" >/dev/null 2>&1; then fail "conflicting annotated tag accepted"; fi
printf '%s\n' "$target" > "$GH_MOCK_DIR/object"
ok "conflicting annotated tag refused"

for failure in tag_read release_read; do
	printf '%s\n' "$failure" > "$GH_MOCK_DIR/failure"
	if run_publish "$shell" "$base" >/dev/null 2>&1; then fail "$failure accepted"; fi
done
rm "$GH_MOCK_DIR/ref" "$GH_MOCK_DIR/release"
for failure in repo_read tag_object_create ref_create release_create; do
	printf '%s\n' "$failure" > "$GH_MOCK_DIR/failure"
	if run_publish "$shell" "$base" >/dev/null 2>&1; then fail "$failure accepted"; fi
	rm -f "$GH_MOCK_DIR/ref" "$GH_MOCK_DIR/release"
done
rm "$GH_MOCK_DIR/failure"
ok "lookup and publication errors refused"

for failure in ref_race release_race; do
	rm -f "$GH_MOCK_DIR/ref" "$GH_MOCK_DIR/release"
	printf '%s\n' "$failure" > "$GH_MOCK_DIR/failure"
	run_publish "$shell" "$base" >/dev/null 2>&1 || fail "$failure was not recovered"
done
rm "$GH_MOCK_DIR/failure"
ok "matching tag and Release creation races recovered"

mv .agents/rpi/VERSION "$SUITE/VERSION.saved"
if "${1:-sh}" scripts/release-check.sh validate >/dev/null 2>&1; then
	fail "missing VERSION accepted"
fi
mv "$SUITE/VERSION.saved" .agents/rpi/VERSION
ok "missing VERSION refused"

printf 'release-check-test: OK\n'
