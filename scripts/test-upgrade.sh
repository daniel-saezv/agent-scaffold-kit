#!/bin/sh
# Exercise scripts/upgrade.sh in isolated temporary directories outside the repo.
set -eu

repo=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
installer=$repo/scripts/install.sh
upgrader=$repo/scripts/upgrade.sh
version=$(sed -n 1p "$repo/.agents/rpi/VERSION")
temp_parent=$(CDPATH= cd -- "${TMPDIR:-/tmp}" && pwd -P)
case "$temp_parent/" in
	"$repo/"*) temp_parent=$(CDPATH= cd -- /tmp && pwd -P) ;;
esac
case "$temp_parent/" in
	"$repo/"*) printf '%s\n' 'Cannot create fixtures outside the repository.' >&2; exit 1 ;;
esac

suite=$(mktemp -d "$temp_parent/rpi-upgrade-tests.XXXXXXXX")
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
		*) fail_case "$1" "expected output to contain [$3], got [$2]" ;;
	esac
}

# snapshot DIR: names, link targets, and checksums of everything under DIR.
snapshot() {
	(
		cd -- "$1"
		find . | LC_ALL=C sort
		find . -type f -exec cksum {} + | LC_ALL=C sort
	)
}

# new_project NAME OLDVERSION: install the kit, then pretend it is an older install.
new_project() {
	np_dir="$suite/$1"
	mkdir -p "$np_dir"
	git -C "$np_dir" init -q
	sh "$installer" "$np_dir" > /dev/null 2>&1 < /dev/null
	if [ -n "$2" ]; then
		printf '%s\n' "$2" > "$np_dir/.agents/rpi/VERSION"
	else
		rm -f "$np_dir/.agents/rpi/VERSION"
	fi
	printf 'project AGENTS\n' > "$np_dir/AGENTS.md"
	printf 'project README\n' > "$np_dir/README.md"
	mkdir -p "$np_dir/docs/tasks/20260101-real"
	cp "$repo/docs/tasks/_template/task.yaml" "$np_dir/docs/tasks/20260101-real/task.yaml"
	sed -i.bak -e 's/^id: .*/id: "20260101-real"/' -e 's/^schema: .*/schema: "1"/' "$np_dir/docs/tasks/20260101-real/task.yaml"
	rm -f "$np_dir/docs/tasks/20260101-real/task.yaml.bak"
	awk '!/^plan_review_tool:/ && !/^plan_review_model:/' "$np_dir/docs/tasks/20260101-real/task.yaml" > "$np_dir/docs/tasks/20260101-real/task.yaml.tmp"
	mv "$np_dir/docs/tasks/20260101-real/task.yaml.tmp" "$np_dir/docs/tasks/20260101-real/task.yaml"
	printf 'project file\n' > "$np_dir/src.txt"
}

# expect_refusal LABEL SHELL TARGET VERSION [TEXT]: refuse and leave TARGET unchanged.
expect_refusal() {
	er_before=$(snapshot "$3")
	er_rc=0
	"$2" "$upgrader" "$3" "$4" > "$suite/out" 2> "$suite/err" || er_rc=$?
	[ "$er_rc" -ne 0 ] || fail_case "$1" "expected non-zero exit"
	assert_eq "$1 unchanged" "$(snapshot "$3")" "$er_before"
	if [ "$#" -ge 5 ]; then
		assert_contains "$1 message" "$(cat "$suite/err")" "$5"
	fi
}

for shell in sh dash; do
	# AC-1: fresh install carries the version and schema files.
	cases=$((cases + 1))
	fresh="$suite/fresh-$shell"
	"$shell" "$installer" "$fresh" > /dev/null 2>&1
	assert_eq "version file ($shell)" "$(cat "$fresh/.agents/rpi/VERSION")" "$version"
	assert_eq "schemas file ($shell)" "$(cat "$fresh/.agents/rpi/task-schemas.txt")" "1
2"

	# AC-2: invalid usage and refusals leave targets unchanged.
	cases=$((cases + 1))
	rc=0
	"$shell" "$upgrader" > /dev/null 2>&1 || rc=$?
	[ "$rc" -ne 0 ] || fail_case "no-args ($shell)" "expected non-zero exit"
	rc=0
	"$shell" "$upgrader" "$fresh" "$version" extra > /dev/null 2>&1 || rc=$?
	[ "$rc" -ne 0 ] || fail_case "extra-args ($shell)" "expected non-zero exit"
	rc=0
	"$shell" "$upgrader" "$suite/does-not-exist" "$version" > /dev/null 2>&1 || rc=$?
	[ "$rc" -ne 0 ] || fail_case "missing-target ($shell)" "expected non-zero exit"
	: > "$suite/not-a-dir"
	rc=0
	"$shell" "$upgrader" "$suite/not-a-dir" "$version" > /dev/null 2>&1 || rc=$?
	[ "$rc" -ne 0 ] || fail_case "file-target ($shell)" "expected non-zero exit"

	cases=$((cases + 1))
	new_project "refuse-$shell" 0.0.1
	expect_refusal "malformed version ($shell)" "$shell" "$suite/refuse-$shell" "1.x" "not MAJOR.MINOR.PATCH"
	expect_refusal "version mismatch ($shell)" "$shell" "$suite/refuse-$shell" "9.9.9" "does not match this kit"
	mkdir -p "$suite/empty-$shell"
	expect_refusal "not installed ($shell)" "$shell" "$suite/empty-$shell" "$version" "no installed framework"

	# AC-3, AC-4, AC-8: upgrade from an older version, with a stale file and a version-less install.
	for old in 0.0.1 ""; do
		cases=$((cases + 1))
		name="upgrade-$shell-${old:-none}"
		new_project "$name" "$old"
		target="$suite/$name"
		# Exercise BOM, CRLF, comments, a later schema key, a missing final newline,
		# and permission preservation on the schema-1 state.
		awk 'NR==1 { printf "\357\273\277# legacy comment\r\n%s\r\n", $0; next } { printf "%s\r\n", $0 }' "$target/docs/tasks/20260101-real/task.yaml" > "$suite/legacy.yaml"
		mv "$suite/legacy.yaml" "$target/docs/tasks/20260101-real/task.yaml"
		chmod 640 "$target/docs/tasks/20260101-real/task.yaml"
		truncate -s -1 "$target/docs/tasks/20260101-real/task.yaml"
		mkdir -p "$target/docs/tasks/20260102-current"
		cp "$target/docs/tasks/_template/task.yaml" "$target/docs/tasks/20260102-current/task.yaml"
		cp "$target/docs/tasks/_template/research.md" "$target/docs/tasks/20260102-current/research.md"
		sed -i.bak 's/^id: .*/id: "20260102-current"/' "$target/docs/tasks/20260102-current/task.yaml"
		rm -f "$target/docs/tasks/20260102-current/task.yaml.bak"
		current_before=$(snapshot "$target/docs/tasks/20260102-current")
		cp "$target/docs/tasks/20260101-real/task.yaml" "$suite/legacy-before.yaml"
		printf 'stale\n' > "$target/.agents/rpi/stale-file"
		# Older footprints carry no license file; the upgrade must add it.
		rm -f "$target/.agents/rpi/LICENSE"
		mkdir -p "$target/.agents/rpi/seeds"
		printf 'stale seed\n' > "$target/.agents/rpi/seeds/README.md"
		printf 'stale harness\n' > "$target/scripts/test-rpi-check.sh"
		printf 'local edit\n' > "$target/scripts/rpi-check.sh"
		printf 'stale\n' > "$target/docs/tasks/_template/stale.md"
		git -C "$target" config core.hooksPath .custom-hooks
		agents_sum=$(cksum < "$target/AGENTS.md")
		outside_before=$(cat "$target/src.txt")
		"$shell" "$upgrader" "$target" "$version" > "$suite/out" 2> "$suite/err" || {
			fail_case "upgrade $name" "upgrader exited non-zero: $(cat "$suite/err")"
			continue
		}
		assert_eq "$name version" "$(cat "$target/.agents/rpi/VERSION")" "$version"
		[ ! -e "$target/.agents/rpi/stale-file" ] || fail_case "$name" "stale file under .agents/rpi not pruned"
		[ ! -e "$target/.agents/rpi/seeds" ] || fail_case "$name" "stale .agents/rpi/seeds not pruned"
		[ ! -e "$target/scripts/test-rpi-check.sh" ] || fail_case "$name" "stale scripts/test-rpi-check.sh not pruned"
		[ ! -e "$target/docs/tasks/_template/stale.md" ] || fail_case "$name" "stale file under _template not pruned"
		cmp -s "$repo/scripts/rpi-check.sh" "$target/scripts/rpi-check.sh" || fail_case "$name" "rpi-check.sh not replaced"
		cmp -s "$repo/.agents/rpi/WORKFLOW.md" "$target/.agents/rpi/WORKFLOW.md" || fail_case "$name" "WORKFLOW.md not replaced"
		cmp -s "$repo/.agents/rpi/CHECKER.md" "$target/.agents/rpi/CHECKER.md" || fail_case "$name" "CHECKER.md not replaced"
		cmp -s "$repo/.agents/rpi/LICENSE" "$target/.agents/rpi/LICENSE" || fail_case "$name" ".agents/rpi/LICENSE not added by the upgrade"
		[ ! -e "$target/LICENSE" ] || fail_case "$name" "root LICENSE should not be created by the upgrade"
		assert_eq "$name AGENTS" "$(cksum < "$target/AGENTS.md")" "$agents_sum"
		assert_eq "$name README" "$(cat "$target/README.md")" "project README"
		assert_eq "$name src" "$(cat "$target/src.txt")" "$outside_before"
		tr -d '\r' < "$target/docs/tasks/20260101-real/task.yaml" | grep -Fxq 'schema: "2"' || fail_case "$name schema" "schema-1 task was not migrated"
		tr -d '\r' < "$target/docs/tasks/20260101-real/task.yaml" | grep -Fxq 'plan_review_tool: ""' || fail_case "$name review tool" "review tool was not added blank"
		tr -d '\r' < "$target/docs/tasks/20260101-real/task.yaml" | grep -Fxq 'plan_review_model: ""' || fail_case "$name review model" "review model was not added blank"
		grep -Fq '# legacy comment' "$target/docs/tasks/20260101-real/task.yaml" || fail_case "$name comment" "comment was not preserved"
		[ "$(stat -c '%a' "$target/docs/tasks/20260101-real/task.yaml")" = 640 ] || fail_case "$name permissions" "task state permissions changed"
		assert_eq "$name schema-2 state" "$(snapshot "$target/docs/tasks/20260102-current")" "$current_before"
		awk 'BEGIN { bom=sprintf("%c%c%c",239,187,191) } { line=$0; if (FNR==1 && substr(line,1,3)==bom) line=substr(line,4); sub(/\r$/, "", line); if (line ~ /^[a-z][a-z0-9_]*: / && line !~ /^(schema|plan_review_tool|plan_review_model): /) print line }' "$suite/legacy-before.yaml" | LC_ALL=C sort > "$suite/before-values"
		awk 'BEGIN { bom=sprintf("%c%c%c",239,187,191) } { line=$0; if (FNR==1 && substr(line,1,3)==bom) line=substr(line,4); sub(/\r$/, "", line); if (line ~ /^[a-z][a-z0-9_]*: / && line !~ /^(schema|plan_review_tool|plan_review_model): /) print line }' "$target/docs/tasks/20260101-real/task.yaml" | LC_ALL=C sort > "$suite/after-values"
		cmp -s "$suite/before-values" "$suite/after-values" || fail_case "$name state preservation" "migration changed a field other than schema or added review fields"
		[ "$(od -An -tx1 -N3 "$target/docs/tasks/20260101-real/task.yaml" | tr -d ' \n')" = efbbbf ] || fail_case "$name BOM" "migration did not preserve the BOM"
		LC_ALL=C grep -q "$(printf '\r')" "$target/docs/tasks/20260101-real/task.yaml" || fail_case "$name CRLF" "migration did not preserve CRLF"
		tr -d '\r' < "$target/docs/tasks/20260101-real/task.yaml" | grep -Fxq 'approved_by: ""' || fail_case "$name preservation" "existing fields were not preserved"
		assert_eq "$name hooksPath" "$(git -C "$target" config --local --get core.hooksPath)" ".custom-hooks"
		[ -x "$target/.agents/rpi/hooks/pre-push" ] || fail_case "$name" "pre-push not executable"
		# The fixture's real task is a template copy, so give it valid state before checking.
		rm -rf "$target/docs/tasks/20260101-real" "$target/docs/tasks/20260102-current"
		sh "$target/scripts/check.sh" > /dev/null 2>&1 || fail_case "$name" "target scripts/check.sh failed"
	done

	# AC-5: unsupported or unreadable task schema refuses and leaves everything unchanged.
	cases=$((cases + 1))
	new_project "schema-$shell" 0.0.1
	target="$suite/schema-$shell"
	sed -i.bak 's/^schema: .*/schema: "9"/' "$target/docs/tasks/20260101-real/task.yaml"
	rm -f "$target/docs/tasks/20260101-real/task.yaml.bak"
	expect_refusal "unsupported schema ($shell)" "$shell" "$target" "$version" "20260101-real"
	assert_contains "unsupported schema text ($shell)" "$(cat "$suite/err")" 'unsupported task schema "9"'
	printf 'id: "x"\n' > "$target/docs/tasks/20260101-real/task.yaml"
	expect_refusal "unreadable schema ($shell)" "$shell" "$target" "$version" "20260101-real"
	rm "$target/docs/tasks/20260101-real/task.yaml"
	expect_refusal "missing task.yaml ($shell)" "$shell" "$target" "$version" "missing task.yaml"
	# A bad template schema does not matter; only real tasks are checked.
	cases=$((cases + 1))
	new_project "template-$shell" 0.0.1
	sed -i.bak 's/^schema: .*/schema: "9"/' "$suite/template-$shell/docs/tasks/_template/task.yaml"
	rm -f "$suite/template-$shell/docs/tasks/_template/task.yaml.bak"
	"$shell" "$upgrader" "$suite/template-$shell" "$version" > /dev/null 2>&1 || fail_case "template schema ($shell)" "upgrade should ignore _template"

	# AC-6: downgrade refused; same version is a no-op.
	cases=$((cases + 1))
	new_project "newer-$shell" 9.0.0
	expect_refusal "downgrade ($shell)" "$shell" "$suite/newer-$shell" "$version" "downgrades are refused"
	new_project "same-$shell" "$version"
	same_before=$(snapshot "$suite/same-$shell")
	"$shell" "$upgrader" "$suite/same-$shell" "$version" > "$suite/out" 2> "$suite/err" || fail_case "same version ($shell)" "expected exit 0"
	assert_contains "same version ($shell)" "$(cat "$suite/out")" "nothing changed"
	assert_eq "same version unchanged ($shell)" "$(snapshot "$suite/same-$shell")" "$same_before"

	# AC-3/AC-7: dry-run changes nothing; same-version reruns apply consented marked-block edits.
	cases=$((cases + 1))
	new_project "dry-block-$shell" 0.0.1
	target="$suite/dry-block-$shell"
	before=$(snapshot "$target")
	"$shell" "$upgrader" --dry-run "$target" "$version" > "$suite/out" 2> "$suite/err" || fail_case "upgrade dry-run ($shell)" "expected exit 0"
	assert_eq "upgrade dry-run unchanged ($shell)" "$(snapshot "$target")" "$before"
	assert_contains "upgrade dry-run plan ($shell)" "$(cat "$suite/out")" "Dry run: nothing changed"

	cases=$((cases + 1))
	new_project "same-block-$shell" "$version"
	target="$suite/same-block-$shell"
	printf 'old rules\n<!-- rpi-kit:begin read-first -->\nold text\n<!-- rpi-kit:end read-first -->\n' > "$target/AGENTS.md"
	printf '#!/bin/sh\nold check\n# rpi-kit:begin run-check\nold body\n# rpi-kit:end run-check\nexit 0\n' > "$target/scripts/check.sh"
	"$shell" "$upgrader" --yes "$target" "$version" > "$suite/out" 2> "$suite/err" || fail_case "same-version block rerun ($shell)" "expected exit 0"
	grep -Fq 'Before doing anything else, read .agents/rpi/WORKFLOW.md.' "$target/AGENTS.md" || fail_case "same-version read-first ($shell)" "read-first block was not updated"
	grep -Fq 'sh "$(dirname -- "$0")/rpi-check.sh"' "$target/scripts/check.sh" || fail_case "same-version run-check ($shell)" "run-check block was not updated"
	assert_contains "same-version rerun framework ($shell)" "$(cat "$suite/out")" "no framework replacements or migrations"

	# AC-4: CRLF scripts/check.sh with an existing outdated block remains manual-only.
	cases=$((cases + 1))
	new_project "crlf-block-$shell" "$version"
	target="$suite/crlf-block-$shell"
	printf '#!/bin/sh\r\n# rpi-kit:begin run-check\r\nold body\r\n# rpi-kit:end run-check\r\nexit 0\r\n' > "$target/scripts/check.sh"
	before=$(cksum < "$target/scripts/check.sh")
	"$shell" "$upgrader" --yes "$target" "$version" > "$suite/out" 2> "$suite/err" || fail_case "CRLF existing block ($shell)" "expected exit 0"
	assert_eq "CRLF existing block unchanged ($shell)" "$(cksum < "$target/scripts/check.sh")" "$before"
	assert_contains "CRLF existing block manual ($shell)" "$(cat "$suite/out")" "marked block not updated"

	# AC-4: instruction paths containing spaces get their block added.
	cases=$((cases + 1))
	new_project "space-$shell" "$version"
	target="$suite/space-$shell"
	mkdir -p "$target/.cursor/rules"
	printf 'rules\n' > "$target/.cursor/rules/project rules.md"
	"$shell" "$upgrader" --yes "$target" "$version" > "$suite/out" 2> "$suite/err" || fail_case "space path ($shell)" "expected exit 0"
	grep -Fq 'rpi-kit:begin read-first' "$target/.cursor/rules/project rules.md" || fail_case "space path ($shell)" "block not added to path with spaces"

	# AC-5/AC-7: updates keep bytes outside the markers and a second run is a no-op.
	cases=$((cases + 1))
	new_project "bytes-$shell" "$version"
	target="$suite/bytes-$shell"
	printf 'pre\r\n<!-- rpi-kit:begin read-first -->\r\nold\r\n<!-- rpi-kit:end read-first -->\r\nsuffix' > "$target/AGENTS.md"
	printf '#!/bin/sh\nold check\n# rpi-kit:begin run-check\nold body\n# rpi-kit:end run-check\nexit 0\n' > "$target/scripts/check.sh"
	"$shell" "$upgrader" --yes "$target" "$version" > "$suite/out" 2> "$suite/err" || fail_case "byte preservation ($shell)" "expected exit 0"
	tail -c 8 "$target/AGENTS.md" | od -An -c | tr -s ' ' | grep -Fq '\r \n s u f f i x' || fail_case "byte preservation ($shell)" "suffix bytes changed"
	"$shell" "$upgrader" --yes "$target" "$version" > "$suite/out" 2> "$suite/err" || fail_case "idempotent rerun ($shell)" "expected exit 0"
	assert_contains "idempotent rerun ($shell)" "$(cat "$suite/out")" "Already at version $version; nothing changed."

	# Symlinked task paths must be refused before any framework replacement.
	cases=$((cases + 1))
	new_project "task-symlink-$shell" 0.0.1
	mv "$suite/task-symlink-$shell/docs/tasks/20260101-real" "$suite/task-real-$shell"
	ln -s "$suite/task-real-$shell" "$suite/task-symlink-$shell/docs/tasks/20260101-real"
	expect_refusal "task symlink ($shell)" "$shell" "$suite/task-symlink-$shell" "$version" "symlinked task path"

	# AC-7: symlinked framework path refused.
	cases=$((cases + 1))
	new_project "symlink-$shell" 0.0.1
	mv "$suite/symlink-$shell/scripts/rpi-check.sh" "$suite/real-check-$shell"
	ln -s "$suite/real-check-$shell" "$suite/symlink-$shell/scripts/rpi-check.sh"
	expect_refusal "symlink ($shell)" "$shell" "$suite/symlink-$shell" "$version" "symlink"

	# AC-14: marked blocks are recognized, kept byte-identical, and malformed markers refuse.
	cases=$((cases + 1))
	new_project "blocks-$shell" 0.0.1
	target="$suite/blocks-$shell"
	printf 'claude rules\n' > "$target/CLAUDE.md"
	"$shell" "$installer" --yes "$target" > /dev/null 2>&1 < /dev/null || fail_case "blocks setup ($shell)" "install --yes failed"
	printf '0.0.1\n' > "$target/.agents/rpi/VERSION"
	grep -q 'rpi-kit:begin read-first' "$target/CLAUDE.md" || fail_case "blocks setup ($shell)" "fixture has no block"
	claude_before=$(cksum < "$target/CLAUDE.md")
	"$shell" "$upgrader" "$target" "$version" > "$suite/out" 2> "$suite/err" || fail_case "blocks upgrade ($shell)" "upgrader exited non-zero: $(cat "$suite/err")"
	assert_contains "blocks reported ($shell)" "$(cat "$suite/out")" "present: CLAUDE.md read-first"
	assert_eq "blocks unchanged ($shell)" "$(cksum < "$target/CLAUDE.md")" "$claude_before"
	new_project "badblocks-$shell" 0.0.1
	target="$suite/badblocks-$shell"
	printf 'x\n<!-- rpi-kit:begin read-first -->\n' > "$target/CLAUDE.md"
	expect_refusal "malformed block ($shell)" "$shell" "$target" "$version" "malformed rpi-kit read-first markers"
done

if [ "$failures" -ne 0 ]; then
	printf 'test-upgrade: FAIL (%d failure(s) in %d cases)\n' "$failures" "$cases" >&2
	exit 1
fi
printf 'test-upgrade: OK (%d cases)\n' "$cases"
