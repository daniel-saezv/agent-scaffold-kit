#!/bin/sh
# Exercise scripts/install.sh in isolated temporary directories outside the repo.
set -eu

repo=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
installer=$repo/scripts/install.sh
temp_parent=$(CDPATH= cd -- "${TMPDIR:-/tmp}" && pwd -P)
case "$temp_parent/" in
	"$repo/"*) temp_parent=$(CDPATH= cd -- /tmp && pwd -P) ;;
esac
case "$temp_parent/" in
	"$repo/"*) printf '%s\n' 'Cannot create fixtures outside the repository.' >&2; exit 1 ;;
esac

suite=$(mktemp -d "$temp_parent/rpi-install-tests.XXXXXXXX")
trap 'rm -rf -- "$suite"' 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

# Isolate git from the caller's configuration: fixtures must not read or write
# the real global or system git config, whatever the environment sets.
unset GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS
mkdir -p "$suite/isolated-home"
HOME=$suite/isolated-home
XDG_CONFIG_HOME=$suite/isolated-home/xdg
GIT_CONFIG_NOSYSTEM=1
export HOME XDG_CONFIG_HOME GIT_CONFIG_NOSYSTEM

failures=0
cases=0

fail_case() {
	printf 'FAIL: %s: %s\n' "$1" "$2" >&2
	failures=$((failures + 1))
}

assert_eq() {
	if [ "$2" != "$3" ]; then
		fail_case "$1" "expected [$3], got [$2]"
	fi
}

assert_contains() {
	case "$2" in
		*"$3"*) ;;
		*) fail_case "$1" "expected output to contain [$3]" ;;
	esac
}

# 1. Invalid usage: no args, extra args, regular file target.
for shell in sh dash; do
	cases=$((cases + 1))
	rc=0
	"$shell" "$installer" > "$suite/out" 2> "$suite/err" || rc=$?
	[ "$rc" -ne 0 ] || fail_case "no-args ($shell)" "expected non-zero exit"

	cases=$((cases + 1))
	rc=0
	"$shell" "$installer" "$suite/a" "$suite/b" > "$suite/out" 2> "$suite/err" || rc=$?
	[ "$rc" -ne 0 ] || fail_case "extra-args ($shell)" "expected non-zero exit"

	cases=$((cases + 1))
	: > "$suite/not-a-dir"
	rc=0
	"$shell" "$installer" "$suite/not-a-dir" > "$suite/out" 2> "$suite/err" || rc=$?
	[ "$rc" -ne 0 ] || fail_case "file-target ($shell)" "expected non-zero exit"
done

# 2. Fresh non-git directory: creates dir, installs framework + seeds,
#    preserves exec bits, warns about skipped hook config, passes check.sh.
for shell in sh dash; do
	cases=$((cases + 1))
	target="$suite/fresh-$shell"
	"$shell" "$installer" "$target" > "$suite/out" 2> "$suite/err" || {
		fail_case "fresh-non-git ($shell)" "installer exited non-zero"
		continue
	}
	err_text=$(cat "$suite/err")
	assert_contains "fresh-non-git ($shell)" "$err_text" "not a git repository"
	[ -x "$target/.agents/rpi/hooks/pre-push" ] || fail_case "fresh-non-git ($shell)" "pre-push not executable"
	[ -x "$target/scripts/check.sh" ] || fail_case "fresh-non-git ($shell)" "scripts/check.sh not executable"
	[ -f "$target/.agents/rpi/CHECKER.md" ] || fail_case "fresh-non-git ($shell)" "missing .agents/rpi/CHECKER.md"
	cmp -s "$repo/.agents/rpi/CHECKER.md" "$target/.agents/rpi/CHECKER.md" || fail_case "fresh-non-git ($shell)" "CHECKER.md does not match source"
	[ ! -e "$target/.agents/rpi/seeds" ] || fail_case "fresh-non-git ($shell)" ".agents/rpi/seeds/ should not be exported"
	[ ! -e "$target/scripts/install.sh" ] || fail_case "fresh-non-git ($shell)" "scripts/install.sh should not be exported"
	[ ! -e "$target/scripts/test-install.sh" ] || fail_case "fresh-non-git ($shell)" "scripts/test-install.sh should not be exported"
	[ ! -e "$target/docs/DEVELOPMENT.md" ] || fail_case "fresh-non-git ($shell)" "docs/DEVELOPMENT.md should not be exported"
	cmp -s "$repo/.agents/rpi/seeds/README.md" "$target/README.md" || fail_case "fresh-non-git ($shell)" "README.md does not match seed"
	cmp -s "$repo/LICENSE" "$repo/.agents/rpi/LICENSE" || fail_case "fresh-non-git ($shell)" ".agents/rpi/LICENSE differs from the root LICENSE"
	cmp -s "$repo/.agents/rpi/LICENSE" "$target/.agents/rpi/LICENSE" || fail_case "fresh-non-git ($shell)" ".agents/rpi/LICENSE missing or does not match source"
	[ ! -e "$target/LICENSE" ] || fail_case "fresh-non-git ($shell)" "root LICENSE should not be exported"
	sh "$target/scripts/check.sh" > /dev/null 2>&1 || fail_case "fresh-non-git ($shell)" "target scripts/check.sh failed"
done

# 3. Existing git repository: enables core.hooksPath and passes check.sh.
for shell in sh dash; do
	cases=$((cases + 1))
	target="$suite/git-repo-$shell"
	mkdir -p "$target"
	git -C "$target" init -q
	"$shell" "$installer" "$target" > "$suite/out" 2> "$suite/err" || {
		fail_case "git-repo ($shell)" "installer exited non-zero"
		continue
	}
	hooks=$(git -C "$target" config --local --get core.hooksPath || :)
	assert_eq "git-repo ($shell)" "$hooks" ".agents/rpi/hooks"
	sh "$target/scripts/check.sh" > /dev/null 2>&1 || fail_case "git-repo ($shell)" "target scripts/check.sh failed"
done

# 4. Never overwrite existing project files or existing files under framework paths.
for shell in sh dash; do
	cases=$((cases + 1))
	target="$suite/no-overwrite-$shell"
	mkdir -p "$target/scripts" "$target/.agents/rpi"
	git -C "$target" init -q
	printf 'custom AGENTS\n' > "$target/AGENTS.md"
	printf 'custom README\n' > "$target/README.md"
	printf '#!/bin/sh\nexit 0\n' > "$target/scripts/check.sh"
	printf 'custom workflow\n' > "$target/.agents/rpi/WORKFLOW.md"
	"$shell" "$installer" "$target" > "$suite/out" 2> "$suite/err" || {
		fail_case "no-overwrite ($shell)" "installer exited non-zero"
		continue
	}
	out_text=$(cat "$suite/out")
	assert_eq "no-overwrite AGENTS ($shell)" "$(cat "$target/AGENTS.md")" "custom AGENTS"
	assert_eq "no-overwrite README ($shell)" "$(cat "$target/README.md")" "custom README"
	assert_eq "no-overwrite check.sh ($shell)" "$(cat "$target/scripts/check.sh")" "$(printf '#!/bin/sh\nexit 0')"
	assert_eq "no-overwrite WORKFLOW ($shell)" "$(cat "$target/.agents/rpi/WORKFLOW.md")" "custom workflow"
	assert_contains "no-overwrite skip AGENTS ($shell)" "$out_text" "skip (exists): AGENTS.md"
	assert_contains "no-overwrite skip README ($shell)" "$out_text" "skip (exists): README.md"
	assert_contains "no-overwrite skip check.sh ($shell)" "$out_text" "skip (exists): scripts/check.sh"
	assert_contains "no-overwrite skip WORKFLOW ($shell)" "$out_text" "skip (exists): .agents/rpi/WORKFLOW.md"
done

# 5. Pre-existing custom core.hooksPath is left untouched with a warning.
for shell in sh dash; do
	cases=$((cases + 1))
	target="$suite/custom-hooks-$shell"
	mkdir -p "$target"
	git -C "$target" init -q
	git -C "$target" config core.hooksPath .custom-hooks
	"$shell" "$installer" "$target" > "$suite/out" 2> "$suite/err" || {
		fail_case "custom-hooks ($shell)" "installer exited non-zero"
		continue
	}
	hooks=$(git -C "$target" config --local --get core.hooksPath || :)
	assert_eq "custom-hooks ($shell)" "$hooks" ".custom-hooks"
	err_text=$(cat "$suite/err")
	assert_contains "custom-hooks warning ($shell)" "$err_text" ".custom-hooks"
done

# ---------------------------------------------------------------------------
# Existing agent setups: dry-run, consent, marked blocks, conflicts, hooks.
# ---------------------------------------------------------------------------
RF_BEGIN='<!-- rpi-kit:begin read-first -->'
RF_END='<!-- rpi-kit:end read-first -->'

# snapshot DIR: names, link targets, and checksums of everything under DIR.
snapshot() {
	(
		cd -- "$1"
		find . -path ./.git -prune -o -print | LC_ALL=C sort
		find . -path ./.git -prune -o -type l -exec sh -c 'for l; do printf "%s -> %s\n" "$l" "$(readlink "$l")"; done' sh {} +
		find . -path ./.git -prune -o -type f -exec cksum {} + | LC_ALL=C sort
	)
}

count_of() {
	grep -c -F -- "$2" "$1" || :
}

# remove_block FILE: the documented removal recipe, written to stdout.
remove_block() {
	sed '/rpi-kit:begin read-first/,/rpi-kit:end read-first/d' "$1"
}

# new_setup NAME: a git repo with several instruction files and a check.sh.
new_setup() {
	ns_dir="$suite/$1"
	mkdir -p "$ns_dir/.github" "$ns_dir/scripts"
	git -C "$ns_dir" init -q
	printf '# Agents\nproject rules\n' > "$ns_dir/AGENTS.md"
	ln -s AGENTS.md "$ns_dir/CLAUDE.md"
	printf 'gemini rules' > "$ns_dir/GEMINI.md"
	printf 'cursor rule\r\nsecond\r\n' > "$ns_dir/.cursorrules"
	printf 'copilot rules\n' > "$ns_dir/.github/copilot-instructions.md"
	printf '#!/bin/sh\necho project check\nexit 0\n' > "$ns_dir/scripts/check.sh"
}

for shell in sh dash; do
	# AC-1, AC-13: dry-run changes nothing, reports the plan, lists instruction files.
	cases=$((cases + 1))
	new_setup "dry-$shell"
	target="$suite/dry-$shell"
	before=$(snapshot "$target")
	"$shell" "$installer" --dry-run "$target" > "$suite/out" 2> "$suite/err" < /dev/null || fail_case "dry-run ($shell)" "expected exit 0"
	assert_eq "dry-run unchanged ($shell)" "$(snapshot "$target")" "$before"
	out_text=$(cat "$suite/out")
	assert_contains "dry-run plan ($shell)" "$out_text" "Planned edits to existing files (5)"
	assert_contains "dry-run check.sh ($shell)" "$out_text" "scripts/check.sh: add run-check block"
	assert_contains "dry-run instruction list ($shell)" "$out_text" "Agent instruction files found"
	assert_contains "dry-run reconcile ($shell)" "$out_text" "reconcile these files"
	[ -z "$(git -C "$target" config --local --get core.hooksPath || :)" ] || fail_case "dry-run ($shell)" "core.hooksPath was changed"
	rc=0
	"$shell" "$installer" --dry-run "$suite/dry-new-$shell" > /dev/null 2>&1 < /dev/null || rc=$?
	assert_eq "dry-run new target rc ($shell)" "$rc" "0"
	[ ! -e "$suite/dry-new-$shell" ] || fail_case "dry-run ($shell)" "dry-run created the target directory"

	# AC-2: same-named skills refuse, changing nothing; identical copies do not.
	cases=$((cases + 1))
	new_setup "skill-$shell"
	target="$suite/skill-$shell"
	mkdir -p "$target/.claude/skills/rpi-verify"
	printf 'someone else\n' > "$target/.claude/skills/rpi-verify/SKILL.md"
	before=$(snapshot "$target")
	for flags in "" "--yes"; do
		rc=0
		# shellcheck disable=SC2086
		"$shell" "$installer" $flags "$target" > "$suite/out" 2> "$suite/err" < /dev/null || rc=$?
		[ "$rc" -ne 0 ] || fail_case "skill-conflict ($shell $flags)" "expected non-zero exit"
		assert_eq "skill-conflict unchanged ($shell $flags)" "$(snapshot "$target")" "$before"
		assert_contains "skill-conflict message ($shell $flags)" "$(cat "$suite/err")" 'skill "rpi-verify" already exists at .claude/skills/rpi-verify'
	done
	rm -rf "$target/.claude"
	mkdir -p "$target/.agents/skills"
	cp -R "$repo/.agents/skills/rpi-plan" "$target/.agents/skills/rpi-plan"
	"$shell" "$installer" "$target" > /dev/null 2>&1 < /dev/null || fail_case "skill-identical ($shell)" "identical skill copy must not refuse"
	mkdir -p "$suite/skill-agents-$shell/.agents/skills/rpi-plan"
	printf 'other\n' > "$suite/skill-agents-$shell/.agents/skills/rpi-plan/SKILL.md"
	rc=0
	"$shell" "$installer" "$suite/skill-agents-$shell" > /dev/null 2>&1 < /dev/null || rc=$?
	[ "$rc" -ne 0 ] || fail_case "skill-conflict agents ($shell)" "expected non-zero exit"

	# AC-6: no terminal and no --yes edits nothing existing but installs new files.
	cases=$((cases + 1))
	new_setup "noconsent-$shell"
	target="$suite/noconsent-$shell"
	cp -R "$target" "$suite/orig-$shell"
	"$shell" "$installer" "$target" > "$suite/out" 2> "$suite/err" < /dev/null || fail_case "no-consent ($shell)" "expected exit 0"
	for f in AGENTS.md GEMINI.md .cursorrules .github/copilot-instructions.md scripts/check.sh; do
		cmp -s "$suite/orig-$shell/$f" "$target/$f" || fail_case "no-consent ($shell)" "$f was edited without consent"
	done
	[ -f "$target/.agents/rpi/WORKFLOW.md" ] || fail_case "no-consent ($shell)" "new files were not installed"
	assert_contains "no-consent pending ($shell)" "$(cat "$suite/out")" "sh scripts/install.sh --yes"

	# AC-3, AC-4, AC-7, AC-8, AC-9, AC-11, AC-13: consent with --yes.
	cases=$((cases + 1))
	"$shell" "$installer" --yes "$target" > "$suite/out" 2> "$suite/err" < /dev/null || fail_case "yes ($shell)" "expected exit 0"
	out_text=$(cat "$suite/out")
	summary_line=$(grep -n 'Planned edits to existing files' "$suite/out" | head -n 1 | cut -d: -f1)
	edit_line=$(grep -n '^edit: ' "$suite/out" | head -n 1 | cut -d: -f1)
	[ -n "$summary_line" ] && [ -n "$edit_line" ] && [ "$summary_line" -lt "$edit_line" ] || fail_case "yes summary first ($shell)" "summary must precede the first edit"
	for f in AGENTS.md GEMINI.md .cursorrules .github/copilot-instructions.md; do
		assert_eq "yes block count $f ($shell)" "$(count_of "$target/$f" "$RF_BEGIN")" "1"
		grep -q -F '.agents/rpi/WORKFLOW.md' "$target/$f" || fail_case "yes pointer $f ($shell)" "block does not name WORKFLOW.md"
	done
	[ -L "$target/CLAUDE.md" ] || fail_case "yes symlink ($shell)" "CLAUDE.md is no longer a symlink"
	assert_contains "yes linked note ($shell)" "$out_text" "linked: CLAUDE.md is the same file as AGENTS.md"
	for f in .windsurfrules .clinerules CONVENTIONS.md .cursor; do
		[ ! -e "$target/$f" ] || fail_case "yes no new tool files ($shell)" "$f must not be created"
	done
	grep -q "$(printf '\r')" "$target/.cursorrules" && [ "$(grep -c -v "$(printf '\r')\$" "$target/.cursorrules" || :)" -eq 0 ] || fail_case "yes CRLF ($shell)" "CRLF file got non-CRLF lines"
	assert_contains "yes check.sh ($shell)" "$(cat "$target/scripts/check.sh")" "rpi-kit:begin run-check"
	sh "$target/scripts/check.sh" > /dev/null 2>&1 || fail_case "yes check.sh runs ($shell)" "edited check.sh failed"
	# Idempotent rerun.
	after_first=$(snapshot "$target")
	"$shell" "$installer" --yes "$target" > "$suite/out" 2> /dev/null < /dev/null || fail_case "rerun ($shell)" "expected exit 0"
	assert_eq "rerun unchanged ($shell)" "$(snapshot "$target")" "$after_first"
	assert_contains "rerun present ($shell)" "$(cat "$suite/out")" "present: read-first block in AGENTS.md"
	# Removal by markers restores the original bytes.
	for f in AGENTS.md .cursorrules .github/copilot-instructions.md; do
		remove_block "$target/$f" > "$suite/removed"
		cmp -s "$suite/removed" "$suite/orig-$shell/$f" || fail_case "remove block $f ($shell)" "removal did not restore the original bytes"
	done
	# AC-18: a file without a final newline is restored plus exactly that one newline.
	remove_block "$target/GEMINI.md" > "$suite/removed"
	{ cat "$suite/orig-$shell/GEMINI.md"; printf '\n'; } > "$suite/expected"
	cmp -s "$suite/removed" "$suite/expected" || fail_case "remove block GEMINI.md ($shell)" "removal did not restore the original plus one final newline"
	sed '/rpi-kit:begin run-check/,/rpi-kit:end run-check/d' "$target/scripts/check.sh" > "$suite/removed"
	cmp -s "$suite/removed" "$suite/orig-$shell/scripts/check.sh" || fail_case "remove run-check ($shell)" "removal did not restore check.sh"

	# AC-5: check.sh variants.
	cases=$((cases + 1))
	target="$suite/chk-$shell"
	mkdir -p "$target/scripts"
	printf '#!/bin/sh\necho no exit' > "$target/scripts/check.sh"
	"$shell" "$installer" --yes "$target" > /dev/null 2>&1 < /dev/null || fail_case "check.sh append ($shell)" "expected exit 0"
	sh "$target/scripts/check.sh" > /dev/null 2>&1 || fail_case "check.sh append ($shell)" "edited check.sh failed"
	rm -f "$target/.agents/rpi/WORKFLOW.md"
	rc=0
	sh "$target/scripts/check.sh" > /dev/null 2>&1 || rc=$?
	[ "$rc" -ne 0 ] || fail_case "check.sh fails with workflow ($shell)" "failing rpi-check.sh must fail check.sh"
	target="$suite/chk-py-$shell"
	mkdir -p "$target/scripts"
	printf '#!/usr/bin/env python3\nprint(1)\n' > "$target/scripts/check.sh"
	cp "$target/scripts/check.sh" "$suite/py-before"
	"$shell" "$installer" --yes "$target" > "$suite/out" 2> /dev/null < /dev/null || fail_case "check.sh python ($shell)" "expected exit 0"
	cmp -s "$suite/py-before" "$target/scripts/check.sh" || fail_case "check.sh python ($shell)" "non-shell check.sh was edited"
	assert_contains "check.sh python note ($shell)" "$(cat "$suite/out")" "manual: scripts/check.sh is not a shell script"
	target="$suite/chk-wired-$shell"
	mkdir -p "$target/scripts"
	printf '#!/bin/sh\nsh scripts/rpi-check.sh\n' > "$target/scripts/check.sh"
	cp "$target/scripts/check.sh" "$suite/wired-before"
	"$shell" "$installer" --yes "$target" > "$suite/out" 2> /dev/null < /dev/null || fail_case "check.sh wired ($shell)" "expected exit 0"
	cmp -s "$suite/wired-before" "$target/scripts/check.sh" || fail_case "check.sh wired ($shell)" "already wired check.sh was edited"

	# AC-17: a file that already names WORKFLOW.md outside the markers gets no block.
	cases=$((cases + 1))
	target="$suite/points-$shell"
	mkdir -p "$target"
	printf 'See .agents/rpi/WORKFLOW.md\n' > "$target/AGENTS.md"
	printf 'plain\n' > "$target/CLAUDE.md"
	cp "$target/AGENTS.md" "$suite/points-before"
	"$shell" "$installer" --yes "$target" > "$suite/out" 2> /dev/null < /dev/null || fail_case "points ($shell)" "expected exit 0"
	cmp -s "$suite/points-before" "$target/AGENTS.md" || fail_case "points ($shell)" "file that already names WORKFLOW.md was edited"
	assert_contains "points note ($shell)" "$(cat "$suite/out")" "points: AGENTS.md already references"
	assert_eq "points other file edited ($shell)" "$(count_of "$target/CLAUDE.md" "$RF_BEGIN")" "1"

	# AC-21: a CRLF shell check.sh is reported for manual wiring and not edited.
	cases=$((cases + 1))
	target="$suite/crlf-chk-$shell"
	mkdir -p "$target/scripts"
	printf '#!/bin/sh\r\necho hi\r\n' > "$target/scripts/check.sh"
	cp "$target/scripts/check.sh" "$suite/crlf-before"
	"$shell" "$installer" --yes "$target" > "$suite/out" 2> /dev/null < /dev/null || fail_case "crlf check.sh ($shell)" "expected exit 0"
	cmp -s "$suite/crlf-before" "$target/scripts/check.sh" || fail_case "crlf check.sh ($shell)" "CRLF check.sh was edited"
	assert_contains "crlf check.sh note ($shell)" "$(cat "$suite/out")" "manual: scripts/check.sh has CRLF line endings"

	# AC-19: the pending rerun command quotes a target path with spaces.
	cases=$((cases + 1))
	target="$suite/sp ace's-$shell"
	mkdir -p "$target"
	printf 'rules\n' > "$target/AGENTS.md"
	"$shell" "$installer" "$target" > "$suite/out" 2> /dev/null < /dev/null || fail_case "pending quote ($shell)" "expected exit 0"
	rerun=$(sed -n "s/^  sh scripts\/install.sh --yes //p" "$suite/out")
	[ -n "$rerun" ] || fail_case "pending quote ($shell)" "no rerun command printed"
	eval "set -- $rerun"
	assert_eq "pending quote arg count ($shell)" "$#" "1"
	assert_eq "pending quote arg value ($shell)" "$1" "$target"

	# AC-20: core.hooksPath from the global git config counts as another hook manager.
	cases=$((cases + 1))
	target="$suite/globalhook-$shell"
	mkdir -p "$target" "$suite/home-$shell"
	git -C "$target" init -q
	printf '[core]\n\thooksPath = /somewhere/else\n' > "$suite/home-$shell/.gitconfig"
	HOME="$suite/home-$shell" XDG_CONFIG_HOME="$suite/home-$shell/xdg" GIT_CONFIG_NOSYSTEM=1 "$shell" "$installer" "$target" > "$suite/out" 2> "$suite/err" < /dev/null || fail_case "global hooksPath ($shell)" "expected exit 0"
	[ -z "$(git -C "$target" config --local --get core.hooksPath || :)" ] || fail_case "global hooksPath ($shell)" "local core.hooksPath was set over a global one"
	assert_contains "global hooksPath message ($shell)" "$(cat "$suite/err")" "framework hooks are NOT active"
	printf '[core]\n\thooksPath = .agents/rpi/hooks\n' > "$suite/home-$shell/.gitconfig"
	HOME="$suite/home-$shell" XDG_CONFIG_HOME="$suite/home-$shell/xdg" GIT_CONFIG_NOSYSTEM=1 "$shell" "$installer" "$target" > "$suite/out" 2> /dev/null < /dev/null || fail_case "global hooksPath ours ($shell)" "expected exit 0"
	assert_contains "global hooksPath ours ($shell)" "$(cat "$suite/out")" "already"

	# AC-10: malformed markers are reported and not edited.
	cases=$((cases + 1))
	target="$suite/bad-$shell"
	mkdir -p "$target"
	printf 'x\n%s\nno end\n' "$RF_BEGIN" > "$target/CLAUDE.md"
	printf 'dup\n%s\n%s\n%s\n%s\n' "$RF_BEGIN" "$RF_END" "$RF_BEGIN" "$RF_END" > "$target/GEMINI.md"
	printf 'stray\n%s\n' "$RF_END" > "$target/CONVENTIONS.md"
	printf 'fine\n' > "$target/.windsurfrules"
	cp "$target/CLAUDE.md" "$suite/bad-claude"
	"$shell" "$installer" --yes "$target" > "$suite/out" 2> /dev/null < /dev/null || fail_case "malformed ($shell)" "expected exit 0"
	cmp -s "$suite/bad-claude" "$target/CLAUDE.md" || fail_case "malformed ($shell)" "malformed file was edited"
	assert_eq "malformed count ($shell)" "$(grep -c '^ *malformed: ' "$suite/out" || :)" "3"
	assert_eq "malformed other file edited ($shell)" "$(count_of "$target/.windsurfrules" "$RF_BEGIN")" "1"

	# AC-12: other hook managers leave git config alone and report chaining.
	for signal in husky lefthook precommit gitHook packagejson; do
		cases=$((cases + 1))
		target="$suite/hook-$signal-$shell"
		mkdir -p "$target"
		git -C "$target" init -q
		case $signal in
			husky) mkdir -p "$target/.husky" ;;
			lefthook) printf 'pre-push:\n' > "$target/lefthook.yml" ;;
			precommit) printf 'repos: []\n' > "$target/.pre-commit-config.yaml" ;;
			gitHook) printf '#!/bin/sh\nexit 0\n' > "$target/.git/hooks/pre-push"; chmod +x "$target/.git/hooks/pre-push" ;;
			packagejson) printf '{"devDependencies":{"husky":"9"}}\n' > "$target/package.json" ;;
		esac
		"$shell" "$installer" "$target" > "$suite/out" 2> "$suite/err" < /dev/null || fail_case "hook-$signal ($shell)" "expected exit 0"
		[ -z "$(git -C "$target" config --local --get core.hooksPath || :)" ] || fail_case "hook-$signal ($shell)" "core.hooksPath was changed"
		err_text=$(cat "$suite/err")
		assert_contains "hook-$signal inactive ($shell)" "$err_text" "framework hooks are NOT active"
		assert_contains "hook-$signal chain ($shell)" "$err_text" "sh .agents/rpi/hooks/pre-push"
		assert_contains "hook-$signal rpi-check ($shell)" "$err_text" "sh scripts/rpi-check.sh"
		if printf '%s\n' "$err_text" | grep -Fq "sh scripts/check.sh"; then
			fail_case "hook-$signal no check.sh ($shell)" "hook chaining hint must reference sh scripts/rpi-check.sh, not sh scripts/check.sh"
		fi
	done
done

# AC-7: the interactive prompt, through a pseudo terminal when script(1) exists.
for shell in sh dash; do
	cases=$((cases + 1))
	if ! command -v script > /dev/null 2>&1 || ! script -qec true /dev/null > /dev/null 2>&1; then
		printf 'SKIP: prompt test (%s): script(1) with -c is not available\n' "$shell" >&2
		continue
	fi
	for answer in n y; do
		new_setup "tty-$answer-$shell"
		target="$suite/tty-$answer-$shell"
		before=$(cat "$target/AGENTS.md")
		(sleep 1; if [ "$answer" = y ]; then printf 'y\n'; else printf '\n'; fi; sleep 1) | script -qec "$shell $installer $target" /dev/null > "$suite/out" 2> /dev/null || :
		assert_contains "prompt shown ($shell $answer)" "$(cat "$suite/out")" "[y/N]"
		if [ "$answer" = y ]; then
			assert_eq "prompt yes ($shell)" "$(count_of "$target/AGENTS.md" "$RF_BEGIN")" "1"
		else
			assert_eq "prompt default no ($shell)" "$(cat "$target/AGENTS.md")" "$before"
		fi
	done
done

# ---------------------------------------------------------------------------
# Kit-only install skill (skills/install-rpi-kit): shape, pin, not exported.
# ---------------------------------------------------------------------------
# skill_problems SKILL_DIR VERSION_FILE MANIFEST: print one line per problem.
skill_problems() {
	sp_dir=$1
	sp_file=$sp_dir/SKILL.md
	sp_folder=$(basename -- "$sp_dir")
	if [ ! -f "$sp_file" ]; then
		printf 'missing %s\n' "$sp_file"
		return 0
	fi
	awk -v folder="$sp_folder" '
		NR == 1 { sub(/^\357\273\277/, ""); if ($0 != "---") { print "frontmatter must start on line 1 with ---"; bad = 1; exit } next }
		$0 == "---" { closed = 1; exit }
		/^name: "[^"]*"$/ { name = substr($0, 8, length($0) - 8); hn = 1; next }
		/^description: "[^"]*"$/ { desc = substr($0, 15, length($0) - 15); hd = 1; next }
		/^[a-z][a-z0-9_]*: "[^"]*"$/ { next }
		/^[ ]*$/ { next }
		/^#/ { next }
		{ print "malformed frontmatter line " NR; bad = 1 }
		END {
			if (bad) exit
			if (!closed) { print "frontmatter has no closing ---"; exit }
			if (!hn) print "frontmatter has no name"
			else {
				if (name != folder) print "name \"" name "\" differs from folder \"" folder "\""
				if (name !~ /^[a-z0-9]+(-[a-z0-9]+)*$/ || length(name) > 64) print "name must be lowercase letters, digits, and single hyphens, at most 64 characters"
			}
			if (!hd || desc ~ /^[ ]*$/) print "description is blank"
			else if (length(desc) > 1024) print "description is longer than 1024 characters"
		}' "$sp_file"
	sp_pins=$(grep -c '^Pinned version: ' "$sp_file" || :)
	sp_pin=$(sed -n 's/^Pinned version: //p' "$sp_file" | head -n 1)
	sp_ver=$(cat "$2")
	if [ "$sp_pins" -ne 1 ]; then
		printf 'expected exactly one "Pinned version:" line, found %s\n' "$sp_pins"
	elif [ "$sp_pin" != "$sp_ver" ]; then
		printf 'Pinned version %s differs from .agents/rpi/VERSION %s\n' "$sp_pin" "$sp_ver"
	fi
	if grep -Eq '^skills(/|$)' "$3"; then
		printf 'export manifest lists skills\n'
	fi
}

# The function runs in the shell running this harness; CI runs it under sh and dash.
skill_dir=$repo/skills/install-rpi-kit
for shell in sh dash; do
	# AC-9: the committed skill passes.
	cases=$((cases + 1))
	problems=$(skill_problems "$skill_dir" "$repo/.agents/rpi/VERSION" "$repo/.agents/rpi/export-paths.txt")
	assert_eq "install skill committed ($shell)" "$problems" ""

	# Adoption gating: step 7 runs rpi-check.sh (not check.sh) and step 8 opens a draft PR.
	cases=$((cases + 1))
	step7=$(sed -n '/^7\. \*\*Install and check\.\*\*/p' "$skill_dir/SKILL.md")
	step8=$(sed -n '/^8\. \*\*Deliver and report\.\*\*/p' "$skill_dir/SKILL.md")
	step_count=$(grep -c '^[1-9][0-9]*\. \*\*' "$skill_dir/SKILL.md")
	[ "$step_count" -le 8 ] || fail_case "install skill step count ($shell)" "expected at most 8 top-level numbered steps"
	assert_contains "install skill step 7 rpi-check ($shell)" "$step7" "sh scripts/rpi-check.sh"
	if printf '%s\n' "$step7" | grep -Fq "sh scripts/check.sh"; then
		fail_case "install skill step 7 no check.sh ($shell)" "step 7 must not gate on sh scripts/check.sh"
	fi
	assert_contains "install skill step 8 draft PR ($shell)" "$step8" "draft"

	# AC-9: each defect is reported.
	mut="$suite/skill-mut-$shell"
	for defect in nofront noclose badline wrongname badname blankdesc longdesc pin nopin manifest; do
		cases=$((cases + 1))
		rm -rf -- "$mut"
		mkdir -p "$mut/install-rpi-kit"
		cp "$skill_dir/SKILL.md" "$mut/install-rpi-kit/SKILL.md"
		cp "$repo/.agents/rpi/VERSION" "$mut/VERSION"
		cp "$repo/.agents/rpi/export-paths.txt" "$mut/manifest"
		f="$mut/install-rpi-kit/SKILL.md"
		d="$mut/install-rpi-kit"
		case $defect in
			nofront) sed '1d' "$f" > "$f.new"; expect='frontmatter must start' ;;
			noclose) sed '4,$d' "$f" > "$f.new"; expect='no closing ---' ;;
			badline) sed '2a\
  indented: "x"' "$f" > "$f.new"; expect='malformed frontmatter line' ;;
			wrongname) sed 's/^name: .*/name: "install-other"/' "$f" > "$f.new"; expect='differs from folder' ;;
			badname) mkdir -p "$mut/Install_Kit"; sed 's/^name: .*/name: "Install_Kit"/' "$f" > "$mut/Install_Kit/SKILL.md"; cp "$f" "$f.new"; d="$mut/Install_Kit"; expect='lowercase letters' ;;
			blankdesc) sed 's/^description: .*/description: " "/' "$f" > "$f.new"; expect='description is blank' ;;
			longdesc) long=$(awk 'BEGIN { for (i = 0; i < 1025; i++) printf "x" }'); sed "s/^description: .*/description: \"$long\"/" "$f" > "$f.new"; expect='longer than 1024' ;;
			pin) sed 's/^Pinned version: .*/Pinned version: 9.9.9/' "$f" > "$f.new"; expect='differs from .agents/rpi/VERSION' ;;
			nopin) sed '/^Pinned version: /d' "$f" > "$f.new"; expect='exactly one "Pinned version:" line' ;;
			manifest) cp "$f" "$f.new"; printf 'skills/install-rpi-kit\n' >> "$mut/manifest"; expect='export manifest lists skills' ;;
		esac
		mv "$f.new" "$f"
		problems=$(skill_problems "$d" "$mut/VERSION" "$mut/manifest")
		assert_contains "install skill $defect ($shell)" "$problems" "$expect"
	done

	# AC-9: an install into a fresh directory does not ship the skill.
	cases=$((cases + 1))
	target="$suite/skill-ship-$shell"
	"$shell" "$installer" "$target" > "$suite/out" 2> "$suite/err" < /dev/null || fail_case "install skill not shipped ($shell)" "install failed"
	[ ! -e "$target/skills" ] || fail_case "install skill not shipped ($shell)" "install created skills/"
done

if [ "$failures" -ne 0 ]; then
	printf 'test-install: FAIL (%d failure(s) in %d cases)\n' "$failures" "$cases" >&2
	exit 1
fi
printf 'test-install: OK (%d cases)\n' "$cases"
