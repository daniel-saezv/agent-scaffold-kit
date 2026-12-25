#!/bin/sh
# test-install.sh: exercise scripts/install.sh and scripts/upgrade.sh in temporary
# repositories outside this one. Usage: sh scripts/test-install.sh [shell]
# Upgrades are tested from real 0.8.0, 0.7.0 and 0.4.4 installs built from the release
# tags when they are present (CI fetches them), and from a minimal 0.x install.
set -eu

SH=${1:-sh}
run() { $SH "$@"; } # $SH may hold words, like "bash --posix"
KIT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
INSTALL=$KIT/scripts/install.sh
UPGRADE=$KIT/scripts/upgrade.sh
VERSION=$(sed -n 's/^WF_VERSION=//p' "$KIT/.agents/wf.sh" | sed -n 1p)

T=$(mktemp -d "$(CDPATH= cd -- "${TMPDIR:-/tmp}" && pwd -P)/install-test.XXXXXX")
case $T/ in "$KIT/"*) printf 'temporary directory is inside the kit\n' >&2; exit 1 ;; esac
trap 'rm -rf -- "$T"' 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

# Keep git away from the caller's configuration.
unset GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS GIT_DIR GIT_WORK_TREE
HOME=$T/home XDG_CONFIG_HOME=$T/home/xdg GIT_CONFIG_NOSYSTEM=1
export HOME XDG_CONFIG_HOME GIT_CONFIG_NOSYSTEM
mkdir -p "$HOME"
git config --global user.name test
git config --global user.email test@example.invalid
git config --global init.defaultBranch main

FAILS=0
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILS=$((FAILS + 1)); }
ok() { "$@" > "$T/out" 2>&1 || { fail "expected success: $*"; sed 's/^/  | /' "$T/out" >&2; }; }
ko() { if "$@" > "$T/out" 2>&1; then fail "expected failure: $*"; fi; }
has() { grep -qF -- "$1" "$T/out" || fail "output lacks [$1]"; }
lacks() { if grep -qF -- "$1" "$T/out"; then fail "output has [$1]"; fi; }
same() { cmp -s "$1" "$2" || fail "$1 differs from $2"; }
snap() { (cd "$1" && find . -path ./.git -prune -o -type f -exec cksum {} + | LC_ALL=C sort); }
repo() { rm -rf "$T/$1"; git init -q "$T/$1"; }
commit() { git -C "$1" add -A && git -C "$1" commit -qm "$2"; }
block() { # block <file>: lines between the read-first markers
	awk '/rpi-kit:end read-first/ { on = 0 } on { sub(/\r$/, ""); print } /rpi-kit:begin read-first/ { on = 1 }' "$1"
}
POINTER='Before doing anything else, read the Workflow section of AGENTS.md and follow it.'

# --- usage -------------------------------------------------------------------
ko run "$INSTALL"
ko run "$INSTALL" "$T/a" "$T/b"
ko run "$INSTALL" --bogus "$T/a"
: > "$T/file"; ko run "$INSTALL" "$T/file"
ko run "$INSTALL" "$KIT"
ko run "$UPGRADE" "$T/a"
ko run "$UPGRADE" "$T/a" 0.0.1; has "does not match this kit checkout"
ko run "$UPGRADE" "$T/a" latest

# --- fresh install -------------------------------------------------------------
repo fresh
ok run "$INSTALL" "$T/fresh" < /dev/null
for f in .agents/wf.sh AGENTS.md README.md scripts/check.sh; do [ -f "$T/fresh/$f" ] || fail "fresh: $f missing"; done
same "$T/fresh/.agents/wf.sh" "$KIT/.agents/wf.sh"
same "$T/fresh/AGENTS.md" "$KIT/seeds/AGENTS.md"
same "$T/fresh/scripts/check.sh" "$KIT/seeds/check.sh"
[ -x "$T/fresh/.agents/wf.sh" ] || fail "fresh: wf.sh is not executable"
commit "$T/fresh" install
(cd "$T/fresh" && ok run scripts/check.sh)
(cd "$T/fresh" && ok run .agents/wf.sh version); has "$VERSION"
ko run "$INSTALL" "$T/fresh"; has "already installed"; has "upgrade.sh"
ok run "$UPGRADE" "$T/fresh" "$VERSION"; has "Nothing to change"
ok run "$INSTALL" "$T/new-dir"; [ -f "$T/new-dir/.agents/wf.sh" ] || fail "install into a missing directory"

# --- install into a repository that already has agent files --------------------
existing() {
	repo ex
	printf '# Title\n\nOwn notes.\n' > "$T/ex/AGENTS.md"
	printf -- '---\ndescription: rules\n---\nBe nice.\n' > "$T/ex/CLAUDE.md"
	printf 'Use tabs.\r\nNo globals.\r\n' > "$T/ex/GEMINI.md"
	mkdir -p "$T/ex/.cursor/rules" "$T/ex/scripts"
	printf 'Rule one.\n' > "$T/ex/.cursor/rules/a.mdc"
	printf 'Own readme.\n' > "$T/ex/README.md"
	printf '#!/bin/sh\nset -eu\necho own-check\nexit 0\n' > "$T/ex/scripts/check.sh"
	commit "$T/ex" own
}
existing
before=$(snap "$T/ex")
ok run "$INSTALL" --dry-run "$T/ex" < /dev/null; has "Dry run"; has "edit: AGENTS.md (add the workflow block)"
[ "$(snap "$T/ex")" = "$before" ] || fail "dry run changed files"
ok run "$INSTALL" "$T/ex" < /dev/null; has "Pending: 5 edit(s)"; has "upgrade.sh --yes"
[ -f "$T/ex/.agents/wf.sh" ] || fail "no-consent install: wf.sh not created"
git -C "$T/ex" diff --quiet || fail "no-consent install edited existing files"
ok run "$UPGRADE" --yes "$T/ex" "$VERSION"
[ "$(block "$T/ex/AGENTS.md")" = "$(block "$KIT/seeds/AGENTS.md")" ] || fail "AGENTS.md: workflow block differs from the seed"
[ "$(sed -n 1p "$T/ex/AGENTS.md")" = '# Title' ] || fail "AGENTS.md: title moved"
[ "$(sed -n 3p "$T/ex/AGENTS.md")" = '<!-- rpi-kit:begin read-first -->' ] || fail "AGENTS.md: block is not right after the title"
grep -q '^Own notes\.$' "$T/ex/AGENTS.md" || fail "AGENTS.md: own text lost"
[ "$(sed -n 4p "$T/ex/CLAUDE.md")" = '' ] && [ "$(sed -n 5p "$T/ex/CLAUDE.md")" = '<!-- rpi-kit:begin read-first -->' ] || fail "CLAUDE.md: block is not after the front matter"
[ "$(block "$T/ex/CLAUDE.md")" = "$POINTER" ] || fail "CLAUDE.md: pointer block"
[ "$(block "$T/ex/.cursor/rules/a.mdc")" = "$POINTER" ] || fail ".cursor rule: pointer block"
[ "$(grep -c "$(printf '\r')\$" "$T/ex/GEMINI.md")" -eq "$(wc -l < "$T/ex/GEMINI.md")" ] || fail "GEMINI.md: CRLF line endings not kept"
same "$T/ex/README.md" /dev/stdin <<EOF
Own readme.
EOF
[ "$(tail -n 1 "$T/ex/scripts/check.sh")" = 'exit 0' ] || fail "check.sh: final exit moved"
grep -q 'wf.sh" check' "$T/ex/scripts/check.sh" || fail "check.sh: run-check block missing"
commit "$T/ex" kit
(cd "$T/ex" && ok run scripts/check.sh); has own-check
ok run "$UPGRADE" --yes "$T/ex" "$VERSION"; has "Nothing to change"

# A stale block is updated in place.
sed 's/Finished tasks are history/Finished tasks are HISTORY/' "$T/ex/AGENTS.md" > "$T/x" && cat "$T/x" > "$T/ex/AGENTS.md"
ok run "$UPGRADE" --yes "$T/ex" "$VERSION"; has "edit: AGENTS.md (update the workflow block)"
[ "$(block "$T/ex/AGENTS.md")" = "$(block "$KIT/seeds/AGENTS.md")" ] || fail "stale block not updated"
[ "$(grep -c 'rpi-kit:begin read-first' "$T/ex/AGENTS.md")" -eq 1 ] || fail "block duplicated"

# --- refusals ------------------------------------------------------------------
existing
printf '<!-- rpi-kit:begin read-first -->\nhalf\n' >> "$T/ex/CLAUDE.md"
before=$(snap "$T/ex")
ko run "$INSTALL" --yes "$T/ex"; has "malformed"; has "nothing was changed"
[ "$(snap "$T/ex")" = "$before" ] || fail "refused install changed files"
existing
rm "$T/ex/AGENTS.md"; printf 'x\n' > "$T/elsewhere.md"; ln -s "$T/elsewhere.md" "$T/ex/AGENTS.md"
ko run "$INSTALL" --yes "$T/ex"; has "symlink"
[ ! -e "$T/ex/.agents" ] || fail "refused install created files"
repo nosh; mkdir -p "$T/nosh/scripts"; printf '#!/usr/bin/env python3\nprint(1)\n' > "$T/nosh/scripts/check.sh"
ok run "$INSTALL" --yes "$T/nosh"; has "is not a shell script"
grep -q wf.sh "$T/nosh/scripts/check.sh" && fail "a python check.sh was edited"

# --- upgrades -------------------------------------------------------------
TASK_DONE=20260101-finished
TASK_OPEN=20260102-open
add_tasks() { # add_tasks <repo> [open]: a finished old-format task, and an unfinished one if asked
	mkdir -p "$1/docs/tasks/$TASK_DONE"
	printf 'id: "%s"\nstatus: "verified"\n' "$TASK_DONE" > "$1/docs/tasks/$TASK_DONE/task.yaml"
	printf '# Research\n\nFound it.\n' > "$1/docs/tasks/$TASK_DONE/research.md"
	printf '# Verify\r\n\r\nPASS\r\n' > "$1/docs/tasks/$TASK_DONE/verify.md"
	if [ "${2:-}" = open ]; then
		mkdir -p "$1/docs/tasks/$TASK_OPEN"
		printf 'id: "%s"\nstatus: "implementing"\n' "$TASK_OPEN" > "$1/docs/tasks/$TASK_OPEN/task.yaml"
	fi
}
check_upgrade() { # check_upgrade <name> <repo> <old version>
	n=$1 r=$2 old=$3
	add_tasks "$r"; commit "$r" tasks
	tasks_before=$(snap "$r/docs/tasks/$TASK_DONE")
	before=$(snap "$r")
	ok run "$UPGRADE" "$r" "$VERSION" < /dev/null; has "upgrade $r from $old to $VERSION"; has "Rerun with consent"
	[ "$(snap "$r")" = "$before" ] || fail "$n: upgrade without consent changed files"
	ok run "$UPGRADE" --dry-run --yes "$r" "$VERSION"; has "Dry run"
	[ "$(snap "$r")" = "$before" ] || fail "$n: dry run changed files"
	ok run "$UPGRADE" --yes "$r" "$VERSION"; has "Upgraded to agent-scaffold-kit $VERSION"
	for p in .agents/rpi .agents/skills/rpi-plan .agents/skills/rpi-verify docs/tasks/_template scripts/rpi-check.sh scripts/rpi-sync-check.sh; do
		[ ! -e "$r/$p" ] || fail "$n: $p still exists"
	done
	same "$r/.agents/wf.sh" "$KIT/.agents/wf.sh"
	[ "$(snap "$r/docs/tasks/$TASK_DONE")" = "$tasks_before" ] || fail "$n: the finished task changed"
	[ "$(block "$r/AGENTS.md")" = "$(block "$KIT/seeds/AGENTS.md")" ] || fail "$n: AGENTS.md workflow block"
	if grep -n 'agents/rpi\|rpi-check' "$r/AGENTS.md" "$r/scripts/check.sh"; then fail "$n: AGENTS.md or check.sh still names removed files"; fi
	commit "$r" upgrade
	(cd "$r" && ok run scripts/check.sh); has "wf check: OK"
	ok run "$UPGRADE" "$r" "$VERSION"; has "Nothing to change"
	ko run "$INSTALL" "$r"; has "already installed"
}
from_tag() { # from_tag <tag> <repo>: install the tagged release into a new repository
	if ! git -C "$KIT" rev-parse -q --verify "$1^{commit}" > /dev/null; then
		printf 'skip: tag %s is not in this clone (git fetch --tags)\n' "$1"; return 1
	fi
	rm -rf "$T/kit-$1"; mkdir "$T/kit-$1"
	git -C "$KIT" archive "$1" | tar -x -C "$T/kit-$1"
	repo "$2"
	printf '# Mine\n\nOwn rules.\n' > "$T/$2/CLAUDE.md"
	mkdir -p "$T/$2/scripts"; printf '#!/bin/sh\nset -eu\necho own-check\n' > "$T/$2/scripts/check.sh"
	sh "$T/kit-$1/scripts/install.sh" --yes "$T/$2" > /dev/null
	commit "$T/$2" "install $1"
}
for tag in v0.8.0 v0.7.0 v0.4.4; do
	if from_tag "$tag" "up-$tag"; then
		check_upgrade "$tag" "$T/up-$tag" "${tag#v}"
		[ "$(block "$T/up-$tag/CLAUDE.md")" = "$POINTER" ] || fail "$tag: CLAUDE.md pointer block"
		(cd "$T/up-$tag" && ok run scripts/check.sh); has own-check
	fi
done
if from_tag v0.7.0 hooks; then
	ok run "$UPGRADE" --dry-run "$T/hooks" "$VERSION"; has "git config --unset core.hooksPath"
fi

# A minimal 0.x install, built by hand so the test runs without tags.
minimal() {
	repo min
	mkdir -p "$T/min/.agents/rpi" "$T/min/.agents/skills/rpi-plan" "$T/min/.agents/skills/own" "$T/min/scripts" "$T/min/docs/tasks/_template"
	printf '0.6.0\n' > "$T/min/.agents/rpi/VERSION"
	printf 'old\n' | tee "$T/min/.agents/rpi/WORKFLOW.md" "$T/min/.agents/skills/rpi-plan/SKILL.md" "$T/min/.agents/skills/own/SKILL.md" "$T/min/docs/tasks/_template/task.yaml" > /dev/null
	printf '#!/bin/sh\nexit 0\n' > "$T/min/scripts/rpi-check.sh"
	cat > "$T/min/AGENTS.md" <<'EOF'
# AGENTS.md

Before doing anything else, read .agents/rpi/WORKFLOW.md. Do not edit files or run git commands until you have read it.

## Verification

Run `sh scripts/check.sh` before finishing any phase or opening a pull request (for the exception during the first task after install, see `.agents/rpi/SETUP.md`). Add project-specific test, lint, typecheck, and build commands in the project-checks section of `scripts/check.sh`.
EOF
	cat > "$T/min/scripts/check.sh" <<'EOF'
#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
FAIL=0
fail() { printf 'FAIL: %s\n' "$1" >&2; FAIL=1; }
sh "$ROOT/scripts/rpi-check.sh" "$ROOT" || fail "workflow check: scripts/rpi-check.sh"
[ "$FAIL" -eq 0 ] || exit 1
echo OK
EOF
	commit "$T/min" min
}
minimal
check_upgrade minimal "$T/min" 0.6.0
[ -f "$T/min/.agents/skills/own/SKILL.md" ] || fail "minimal: a project skill was removed"
grep -q "runs the workflow check and the project's checks" "$T/min/AGENTS.md" || fail "minimal: old checks line not replaced"

# Unfinished old-format tasks block the upgrade.
minimal; add_tasks "$T/min" open; commit "$T/min" open
before=$(snap "$T/min")
ko run "$UPGRADE" --yes "$T/min" "$VERSION"; has "docs/tasks/$TASK_OPEN is an unfinished task"
[ "$(snap "$T/min")" = "$before" ] || fail "refused upgrade changed files"

# A check.sh that runs rpi-check.sh in its own way is for the person to change.
minimal; printf 'sh scripts/rpi-check.sh . || exit 1\n' >> "$T/min/scripts/check.sh"; sed -i.bak '/fail "workflow check/d' "$T/min/scripts/check.sh"; rm -f "$T/min/scripts/check.sh.bak"
ko run "$UPGRADE" --yes "$T/min" "$VERSION"; has "replace that step with: sh .agents/wf.sh check"

# No install, and downgrades.
repo none
ko run "$UPGRADE" --yes "$T/none" "$VERSION"; has "no agent-scaffold-kit install"
repo newer; mkdir -p "$T/newer/.agents"; printf '#!/bin/sh\nWF_VERSION=99.0.0\n' > "$T/newer/.agents/wf.sh"
ko run "$UPGRADE" --yes "$T/newer" "$VERSION"; has "downgrades are refused"

if [ "$FAILS" -ne 0 ]; then printf 'install-test: %s failure(s) (%s)\n' "$FAILS" "$SH" >&2; exit 1; fi
printf 'install-test: OK (%s)\n' "$SH"
