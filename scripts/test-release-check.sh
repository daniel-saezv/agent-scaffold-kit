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
"${1:-sh}" scripts/release-check.sh release "$base" >/dev/null ||
	fail "eligible release refused"
ok "eligible release accepted"

git tag v0.3.2
if "${1:-sh}" scripts/release-check.sh release "$base" >/dev/null 2>&1; then
	fail "existing local tag accepted"
fi
git tag -d v0.3.2 >/dev/null
ok "existing local tag refused"

printf '0.3.2\n' > .agents/rpi/VERSION
printf 'Pinned version: 0.3.2\n' > skills/install-rpi-kit/SKILL.md
if "${1:-sh}" scripts/release-check.sh release HEAD >/dev/null 2>&1; then
	fail "same-version release accepted"
fi
ok "same-version release refused"

mv .agents/rpi/VERSION "$SUITE/VERSION.saved"
if "${1:-sh}" scripts/release-check.sh validate >/dev/null 2>&1; then
	fail "missing VERSION accepted"
fi
mv "$SUITE/VERSION.saved" .agents/rpi/VERSION
ok "missing VERSION refused"

printf 'release-check-test: OK\n'
