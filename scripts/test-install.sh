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
	[ -f "$target/.agents/rpi/seeds/README.md" ] || fail_case "fresh-non-git ($shell)" "missing seeds/README.md"
	[ ! -e "$target/scripts/install.sh" ] || fail_case "fresh-non-git ($shell)" "scripts/install.sh should not be exported"
	[ ! -e "$target/scripts/test-install.sh" ] || fail_case "fresh-non-git ($shell)" "scripts/test-install.sh should not be exported"
	[ ! -e "$target/docs/DEVELOPMENT.md" ] || fail_case "fresh-non-git ($shell)" "docs/DEVELOPMENT.md should not be exported"
	cmp -s "$repo/.agents/rpi/seeds/README.md" "$target/README.md" || fail_case "fresh-non-git ($shell)" "README.md does not match seed"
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

if [ "$failures" -ne 0 ]; then
	printf 'test-install: FAIL (%d failure(s) in %d cases)\n' "$failures" "$cases" >&2
	exit 1
fi
printf 'test-install: OK (%d cases)\n' "$cases"
