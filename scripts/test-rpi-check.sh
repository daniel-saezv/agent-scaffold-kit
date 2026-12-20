#!/bin/sh
# Exercise the framework checker against generated scaffolds under sh and dash.
set -eu

repo=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
checker=$repo/scripts/rpi-check.sh
temp_parent=$(CDPATH= cd -- "${TMPDIR:-/tmp}" && pwd -P)
case "$temp_parent/" in
	"$repo/"*) temp_parent=$(CDPATH= cd -- /tmp && pwd -P) ;;
esac
case "$temp_parent/" in
	"$repo/"*) printf '%s\n' 'Cannot create fixtures outside the repository.' >&2; exit 1 ;;
esac

suite=$(mktemp -d "$temp_parent/rpi-check-tests.XXXXXXXX")
trap 'rm -rf -- "$suite"' 0
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

baseline=$suite/scaffold
task_rel=docs/tasks/20261220-workflow-rules
template_rel=docs/tasks/_template
yaml_rel=$task_rel/task.yaml
plan_rel=$task_rel/plan.md
verify_rel=$task_rel/verify.md
skill_rel=.agents/skills/rpi-research/SKILL.md

mkdir -p "$baseline/$task_rel" "$baseline/$template_rel" "$baseline/.agents/rpi" "$baseline/scripts"
# These scaffold files are presence checks. Only the framework checker is run.
touch "$baseline/AGENTS.md" "$baseline/README.md" "$baseline/.agents/rpi/WORKFLOW.md" "$baseline/scripts/check.sh"
cp "$checker" "$baseline/scripts/rpi-check.sh"

for skill in rpi-research rpi-plan rpi-implement rpi-verify; do
	skill_dir=$baseline/.agents/skills/$skill
	mkdir -p "$skill_dir"
	printf '%s\n' '---' "name: \"$skill\"" 'description: "Fixture skill"' '---' '# Fixture skill' > "$skill_dir/SKILL.md"
done

cat > "$baseline/$yaml_rel" <<'EOF'
schema: "1"
id: "20261220-workflow-rules"
type: "change"
status: "verified"
phase: "verify"
research_tool: "unknown"
research_model: "unspecified"
plan_tool: "test-tool"
plan_model: "test-model"
implement_tool: "test-tool"
implement_model: "test-model"
verify_tool: "test-tool"
verify_model: "test-model"
research_skipped_reason: ""
verify_skipped_reason: ""
approved_by: "example.user (chat)"
approved_at: "2024-02-29"
base_branch: "main"
task_branch: "task/0003-workflow-rules"
pull_request: "https://example.test/changes/3"
updated: "2026-12-20"
EOF
printf '# Research\n' > "$baseline/$task_rel/research.md"
printf '# Log\n' > "$baseline/$task_rel/log.md"
cat > "$baseline/$plan_rel" <<'EOF'
# Plan

## Acceptance criteria

- AC-1: Check the first behavior.
- AC-2: Check the second behavior.
EOF
cat > "$baseline/$verify_rel" <<'EOF'
# Verification

| AC ID | Method | Evidence | Result |
| --- | --- | --- | --- |
| AC-1 | Run first check | Output matches | PASS |
| AC-2 | Run second check | Output matches | PASS |

Overall verdict: PASS
EOF

for document in research.md plan.md log.md verify.md; do
	cp "$baseline/$task_rel/$document" "$baseline/$template_rel/$document"
done
sed 's/^id:.*/id: "<YYYYMMDD-slug>"/; s/^research_tool:.*/research_tool: "<tool>"/' \
	"$baseline/$yaml_rel" > "$baseline/$template_rel/task.yaml"

# Replace one line, or delete it when no replacement is supplied.
# Passing the text through the environment preserves backslashes and quotes.
edit_line() {
	edit_file=$1
	edit_number=$2
	shift 2
	REPLACEMENT=${1-} awk -v line="$edit_number" -v replace="$#" '
		NR != line { print; next }
		replace { print ENVIRON["REPLACEMENT"] }
	' "$edit_file" > "$suite/edited"
	mv "$suite/edited" "$edit_file"
}

set_state() {
	state_key=$1
	state_value=$2
	state_line=$(awk -v key="$state_key:" '$1 == key { print NR }' "$yaml")
	edit_line "$yaml" "$state_line" "$state_key: \"$state_value\""
}

# Create a fresh fixture before every mutation. Some cases begin at a
# different valid phase so they can isolate the rule under test.
start_case() {
	case_name=$1
	fixture=$suite/$case_name
	cp -R "$baseline" "$fixture"
	task=$fixture/$task_rel
	yaml=$fixture/$yaml_rel
	plan=$fixture/$plan_rel
	report=$fixture/$verify_rel
	skill_file=$fixture/$skill_rel

	case "${2:-verify/verified}" in
		verify/verified) ;;
		verify/approved) set_state status approved ;;
		research/draft|plan/draft|implement/approved)
			set_state phase "${2%/*}"
			set_state status "${2#*/}"
			rm "$report"
			for phase_field in verify_tool verify_model; do set_state "$phase_field" ''; done
			case "$2" in
				*/draft)
					for phase_field in implement_tool implement_model approved_by approved_at pull_request; do
						set_state "$phase_field" ''
					done
					rm "$task/log.md"
					;;
			esac
			if [ "$2" = research/draft ]; then
				for phase_field in plan_tool plan_model; do set_state "$phase_field" ''; done
				rm "$plan"
			fi
			;;
	esac
}

cases=0
failures=0
run_case() {
	expected_exit=$1
	shift
	cases=$((cases + 1))
	: > "$suite/expected.stderr"
	: > "$suite/expected.stdout"
	if [ "$expected_exit" -eq 0 ]; then
		printf '%s\n' 'rpi-check: OK' > "$suite/expected.stdout"
	else
		for diagnostic do
			printf 'FAIL: %s\n' "$diagnostic"
		done > "$suite/expected.stderr"
		printf '%s\n' 'rpi-check: FAIL' >> "$suite/expected.stderr"
	fi

	for shell in sh dash; do
		actual_exit=0
		"$shell" "$fixture/scripts/rpi-check.sh" "$fixture" > "$suite/stdout" 2> "$suite/stderr" || actual_exit=$?
		mismatch=0
		if [ "$actual_exit" -ne "$expected_exit" ]; then
			printf '%s (%s): expected exit %s, got %s\n' "$case_name" "$shell" "$expected_exit" "$actual_exit" >&2
			mismatch=1
		fi
		for stream in stdout stderr; do
			if ! cmp -s "$suite/expected.$stream" "$suite/$stream"; then
				printf '%s (%s): %s differs (expected versus actual)\n' "$case_name" "$shell" "$stream" >&2
				diff -u "$suite/expected.$stream" "$suite/$stream" >&2 || :
				mismatch=1
			fi
		done
		failures=$((failures + mismatch))
	done
	rm -rf -- "$fixture"
}

bad_type_line() {
	start_case "$1"
	edit_line "$yaml" 3 "$2"
	run_case 1 "$yaml_rel:3: $3"
}

add_frontmatter() {
	{ printf '%s\n' '---' 'status: "draft"' '---'; cat "$1"; } > "$suite/edited"
	mv "$suite/edited" "$1"
}

research_skip() {
	set_state research_tool ''
	set_state research_model ''
	set_state research_skipped_reason 'Existing behavior is documented'
	rm "$task/research.md"
	printf '\nResearch: skipped - Existing behavior is documented\n' >> "$plan"
}

verify_skip() {
	set_state verify_tool ''
	set_state verify_model ''
	set_state verify_skipped_reason 'Covered by an existing check'
	rm "$report"
}

# Quoting, strict line syntax, and the flat subset.
start_case baseline
run_case 0
bad_type_line unquoted-text 'type: change' 'value for "type" must be double-quoted'
start_case numeric-date
edit_line "$yaml" 21 'updated: 20261220'
run_case 1 "$yaml_rel:21: value for \"updated\" must be double-quoted"
start_case numeric-schema
edit_line "$yaml" 1 'schema: 1'
run_case 1 "$yaml_rel:1: value for \"schema\" must be double-quoted"
bad_type_line single-quoted "type: 'change'" 'single-quoted value for "type": use double quotes'
bad_type_line unclosed-quote 'type: "change' 'unclosed double quote in "type" (multiline values are not supported)'
bad_type_line no-space 'type:"change"' 'expected exactly one space after the colon of "type"'
bad_type_line inline-comment 'type: "change" # comment' 'inline comments are not supported'
bad_type_line trailing-token 'type: "change" extra' 'unexpected content after the closing quote of "type"'
bad_type_line escape-sequence 'type: "chan\ge"' 'escape sequences are not supported in "type"'
start_case multiline-value
edit_line "$yaml" 3 'type: "chan
ge"'
run_case 1 "$yaml_rel:3: unclosed double quote in \"type\" (multiline values are not supported)" \
	"$yaml_rel:4: expected key: \"value\""
bad_type_line indented-mapping ' type: "change"' 'indented line: nesting is not supported'
bad_type_line folded-scalar 'type: >' 'block scalars are not supported'
bad_type_line literal-scalar 'type: |' 'block scalars are not supported'
bad_type_line block-list '- change' 'block lists are not supported'
bad_type_line flow-list 'type: [change]' 'flow lists are not supported'
bad_type_line inline-map 'type: {value: change}' 'inline maps are not supported'
bad_type_line anchor 'type: &ref "change"' 'anchors are not supported'
bad_type_line alias 'type: *ref' 'aliases are not supported'
bad_type_line control-character "$(printf 'type: "chan\tge"')" 'control character (tab or other) is not allowed'
start_case duplicate-key
printf '%s\n' 'type: "change"' >> "$yaml"
run_case 1 "$yaml_rel:22: duplicate key \"type\" (first on line 3)"
start_case unclosed-skill-frontmatter
edit_line "$skill_file" 4
run_case 1 "$skill_rel:1: unclosed frontmatter: no closing ---"
start_case comments-and-blank-lines
printf '\n# Standalone comment\n' >> "$yaml"
set_state research_tool 'fixture#tool'
run_case 0
start_case bom-and-crlf
for file in "$yaml" "$skill_file"; do
	awk 'NR == 1 { printf "\357\273\277" } { printf "%s\r\n", $0 }' "$file" > "$suite/edited"
	mv "$suite/edited" "$file"
done
run_case 0

# Schema, identity, profiles, and dates.
start_case missing-state
rm "$yaml"
run_case 1 "$task_rel: missing task.yaml"
start_case omitted-schema
edit_line "$yaml" 1
run_case 1 "$yaml_rel: missing required key \"schema\""
start_case unsupported-schema
set_state schema 2
run_case 1 "$yaml_rel: unsupported schema \"2\" (expected \"1\")"
start_case missing-required-key
edit_line "$yaml" 18
run_case 1 "$yaml_rel: missing required key \"base_branch\""
start_case unknown-key
printf '%s\n' 'extra: "value"' >> "$yaml"
run_case 1 "$yaml_rel:22: unknown key \"extra\""
start_case mismatched-id
set_state id 20261220-another-task
run_case 1 "$yaml_rel: id \"20261220-another-task\" does not match folder \"20261220-workflow-rules\""
for folder in 0003-new-task 0001-bootstrap 0002-review-frontmatter; do
	start_case "invalid-id-$folder"
	set_state id "$folder"
	mv "$task" "$fixture/docs/tasks/$folder"
	run_case 1 "docs/tasks/$folder: task folder must be named YYYYMMDD-slug with a valid date and a lowercase hyphenated slug"
done
start_case legacy-approval
set_state approved_by 'unrecorded (pre-0003)'
run_case 1 "$yaml_rel: legacy approval marker \"unrecorded (pre-0003)\" is not allowed"

for profile in change trivial spike epic; do
	start_case "profile-$profile"
	set_state type "$profile"
	run_case 0
done
for profile in feat ''; do
	start_case "invalid-profile-${profile:-blank}"
	set_state type "$profile"
	run_case 1 "$yaml_rel: invalid type \"$profile\" (expected change, trivial, spike, or epic)"
done
for profile in change spike epic; do
	start_case "$profile-research-skip"
	set_state type "$profile"
	research_skip
	run_case 1 "$yaml_rel: research_skipped_reason is only allowed for type \"trivial\""
	start_case "$profile-verify-skip"
	set_state type "$profile"
	verify_skip
	run_case 1 "$yaml_rel: verify_skipped_reason is only allowed for type \"trivial\""
done
start_case trivial-research-skip
set_state type trivial
research_skip
run_case 0
start_case trivial-verify-skip
set_state type trivial
verify_skip
run_case 0
start_case trivial-skip-with-report
set_state type trivial
set_state verify_tool ''
set_state verify_model ''
set_state verify_skipped_reason 'Covered by an existing check'
run_case 1 "$task_rel: verify_skipped_reason cannot coexist with an active verify.md"

for invalid_date in 20-12-2026 2026-04-31 2026-02-29; do
	start_case "invalid-updated-$invalid_date"
	set_state updated "$invalid_date"
	run_case 1 "$yaml_rel: updated \"$invalid_date\" is not a valid YYYY-MM-DD date"
done
start_case invalid-approval-date
set_state approved_at 2026-02-29
run_case 1 "$yaml_rel: approved_at \"2026-02-29\" is not a valid YYYY-MM-DD date"
start_case real-task-placeholder
set_state research_tool '<tool>'
run_case 1 "$yaml_rel: \"research_tool\" contains a placeholder (\"<...>\" segment) in \"<tool>\"; placeholders are only allowed in docs/tasks/_template/"

# Lifecycle, document presence, approval, and PR state.
start_case research-draft research/draft
run_case 0
start_case plan-draft plan/draft
run_case 0
start_case implement-approved implement/approved
run_case 0
start_case verify-approved verify/approved
run_case 0
for status in done in_review; do
	start_case "invalid-status-$status"
	set_state status "$status"
	run_case 1 "$yaml_rel: invalid status \"$status\" (expected draft, approved, or verified)"
done
start_case invalid-phase implement/approved
set_state phase review
run_case 1 "$yaml_rel: invalid phase \"review\" (expected research, plan, implement, or verify)"
start_case verified-implement implement/approved
set_state status verified
run_case 1 "$yaml_rel: invalid phase/status pair \"implement / verified\"" \
	"$yaml_rel: status \"verified\" requires a valid verify.md whose every Result is PASS (or a valid trivial skip)"
start_case approved-plan implement/approved
set_state phase plan
set_state implement_tool ''
set_state implement_model ''
run_case 1 "$yaml_rel: invalid phase/status pair \"plan / approved\""

start_case missing-research research/draft
rm "$task/research.md"
run_case 1 "$task_rel: missing research.md"
start_case missing-plan plan/draft
rm "$plan"
run_case 1 "$task_rel: missing plan.md (required from the plan phase on)"
start_case missing-log implement/approved
rm "$task/log.md"
run_case 1 "$task_rel: missing log.md (required from the implement phase on)"
start_case missing-report verify/approved
rm "$report"
run_case 1 "$task_rel: missing verify.md (required in the verify phase unless validly skipped)"
start_case orphan-report verify/approved
rm "$plan"
run_case 1 "$task_rel: missing plan.md (required from the plan phase on)" "$task_rel: verify.md has no matching plan.md"
for folder in "$task_rel" "$template_rel"; do
	for document in research.md plan.md log.md verify.md; do
		start_case "frontmatter-${folder##*/}-$document"
		add_frontmatter "$fixture/$folder/$document"
		run_case 1 "$folder/$document: task Markdown must not have frontmatter (state lives in task.yaml)"
	done
done

for field in approved_by approved_at pull_request; do
	start_case "blank-$field" implement/approved
	set_state "$field" ''
	run_case 1 "$yaml_rel: $field is required once approved"
done
start_case stale-approval plan/draft
set_state approved_by 'example.user (chat)'
run_case 1 "$yaml_rel: approved_by and approved_at must be blank while draft"

# Verify report coverage and the exact Result cell.
start_case missing-ac-row verify/approved
edit_line "$report" 6
run_case 1 "$verify_rel:3: missing row for AC-2"
start_case duplicate-ac-row verify/approved
edit_line "$report" 6 '| AC-2 | Run second check | Output matches | PASS |
| AC-1 | Another check | Output matches | PASS |'
run_case 1 "$verify_rel:7: duplicate row for AC-1 (first on line 5)"
start_case extra-ac-row verify/approved
edit_line "$report" 6 '| AC-2 | Run second check | Output matches | PASS |
| AC-3 | Run extra check | Output matches | PASS |'
run_case 1 "$verify_rel:7: AC-3 is not defined in the plan"
start_case ac-only-in-evidence verify/approved
edit_line "$report" 5 '| AC-1 | Run first check | Also mentions AC-2 | PASS |'
edit_line "$report" 6
run_case 1 "$verify_rel:3: missing row for AC-2"
start_case verified-result-fail
edit_line "$report" 5 '| AC-1 | Look for PASS | PASS appeared | FAIL |'
run_case 1 "$yaml_rel: status \"verified\" requires a valid verify.md whose every Result is PASS (or a valid trivial skip)"
start_case unknown-result verify/approved
edit_line "$report" 5 '| AC-1 | Run first check | Output matches | pending |'
run_case 1 "$verify_rel:5: Result for AC-1 must be PASS or FAIL, found \"pending\""
start_case pass-with-fail-in-other-cells
edit_line "$report" 5 '| AC-1 | Look for FAIL | FAIL appeared as expected | PASS |'
run_case 0
start_case approved-result-fail verify/approved
edit_line "$report" 5 '| AC-1 | Run first check | Output differed | FAIL |'
edit_line "$report" 8 'Overall verdict: FAIL'
run_case 0

# Required scaffold files, skill metadata, and failure accumulation.
for document in task.yaml research.md plan.md log.md verify.md; do
	start_case "missing-template-$document"
	rm "$fixture/$template_rel/$document"
	run_case 1 "missing required file: $template_rel/$document"
done
for skill in rpi-research rpi-plan rpi-implement rpi-verify; do
	start_case "missing-skill-$skill"
	rm "$fixture/.agents/skills/$skill/SKILL.md"
	run_case 1 "missing required file: .agents/skills/$skill/SKILL.md"
done
start_case skill-name-mismatch
edit_line "$skill_file" 2 'name: "rpi-plan"'
run_case 1 "$skill_rel:2: name \"rpi-plan\" does not match directory \"rpi-research\""
start_case unquoted-skill-metadata
edit_line "$skill_file" 3 'description: Fixture skill'
run_case 1 "$skill_rel:3: value for \"description\" must be double-quoted"
start_case accumulate-task-and-skill-errors
edit_line "$yaml" 3 'type: change'
edit_line "$skill_file" 3 'description: Fixture skill'
run_case 1 "$skill_rel:3: value for \"description\" must be double-quoted" \
	"$yaml_rel:3: value for \"type\" must be double-quoted"

if [ "$failures" -ne 0 ]; then
	printf 'test-rpi-check: %s of %s case/shell runs failed\n' "$failures" "$((cases * 2))" >&2
	exit 1
fi
printf 'test-rpi-check: %s cases passed under sh and dash (%s runs)\n' "$cases" "$((cases * 2))"
