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
task_id=20240229-sample-change
task_rel=docs/tasks/$task_id
template_rel=docs/tasks/_template
yaml_rel=$task_rel/task.yaml
plan_rel=$task_rel/plan.md
verify_rel=$task_rel/verify.md
skill_rel=.agents/skills/rpi-research/SKILL.md

mkdir -p "$baseline/$task_rel" "$baseline/$template_rel" "$baseline/.agents/rpi/hooks" "$baseline/scripts"
# These scaffold files are presence checks. Only the framework checker is run.
touch "$baseline/AGENTS.md" "$baseline/README.md" "$baseline/.agents/rpi/WORKFLOW.md" "$baseline/.agents/rpi/CHECKER.md" \
	"$baseline/.agents/rpi/hooks/pre-push" "$baseline/scripts/check.sh" "$baseline/scripts/rpi-check.sh"
chmod +x "$baseline/.agents/rpi/hooks/pre-push"

for skill in rpi-research rpi-plan rpi-implement rpi-verify; do
	skill_dir=$baseline/.agents/skills/$skill
	mkdir -p "$skill_dir"
	printf '%s\n' '---' "name: \"$skill\"" 'description: "Fixture skill"' '---' '# Fixture skill' > "$skill_dir/SKILL.md"
done

cat > "$baseline/$yaml_rel" <<EOF
schema: "2"
id: "$task_id"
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
approved_by: "Example.user_2-test (review thread)"
approved_at: "2024-02-29"
base_branch: "main"
task_branch: "task/example-branch"
pull_request: "https://example.test/changes/3"
updated: "2024-03-01"
plan_review_tool: ""
plan_review_model: ""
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

Implemented by: test-tool / test-model

| AC ID | Method | Evidence | Result |
| --- | --- | --- | --- |
| AC-1 | Run first check | Output matches | PASS |
| AC-2 | Run second check | Output matches | PASS |

Overall verdict: PASS
EOF

for document in research.md plan.md log.md verify.md; do
	cp "$baseline/$task_rel/$document" "$baseline/$template_rel/$document"
done
sed -e 's/^id:.*/id: "<YYYYMMDD-slug>"/' \
	-e 's|^task_branch:.*|task_branch: "task/<YYYYMMDD-slug>"|' \
	-e 's/^research_tool:.*/research_tool: "<tool>"/' \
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

# Rule coverage. Every rule ID in the checker needs at least one failing
# case (a run_case 1 that expects a "[<ID>] " diagnostic) and one passing
# case (a run_case 0 tagged with the ID). Only cases that match under both
# shells count. The gate at the end of the case list enforces this.
rule_pattern='RPI-[A-Z0-9]+(-[A-Z0-9]+)*'
covered_fail=$suite/covered-fail
covered_pass=$suite/covered-pass
: > "$covered_fail"
: > "$covered_pass"

cases=0
failures=0
harness_errors=0
# run_case 0 [RULE_ID...]: the checker passes; the IDs are the rules the case exercises.
# run_case 1 "[RULE_ID] DIAGNOSTIC"...: the checker fails with exactly these diagnostics.
run_case() {
	expected_exit=$1
	shift
	cases=$((cases + 1))
	: > "$suite/expected.stderr"
	: > "$suite/expected.stdout"
	: > "$suite/case-rules"
	case_ok=1
	case_matched=1
	if [ "$expected_exit" -eq 0 ]; then
		printf '%s\n' 'rpi-check: OK' > "$suite/expected.stdout"
		for rule_tag do
			if printf '%s\n' "$rule_tag" | grep -Eqx "$rule_pattern"; then
				printf '%s\n' "$rule_tag" >> "$suite/case-rules"
			else
				printf '%s: malformed rule tag "%s"\n' "$case_name" "$rule_tag" >&2
				case_ok=0
			fi
		done
	else
		for diagnostic do
			printf 'FAIL: %s\n' "$diagnostic"
			rule_id=$(printf '%s\n' "$diagnostic" | sed -n 's/^\[\([^]]*\)\] .*/\1/p')
			if printf '%s\n' "$rule_id" | grep -Eqx "$rule_pattern"; then
				printf '%s\n' "$rule_id" >> "$suite/case-rules"
			else
				printf '%s: expected diagnostic lacks a "[<rule ID>] " prefix: %s\n' "$case_name" "$diagnostic" >&2
				case_ok=0
			fi
		done > "$suite/expected.stderr"
		printf '%s\n' 'rpi-check: FAIL' >> "$suite/expected.stderr"
	fi

	for shell in sh dash; do
		actual_exit=0
		"$shell" "$checker" "$fixture" > "$suite/stdout" 2> "$suite/stderr" || actual_exit=$?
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
		[ "$mismatch" -eq 0 ] || case_matched=0
	done
	if [ "$case_ok" -eq 0 ]; then
		harness_errors=$((harness_errors + 1))
	elif [ "$case_matched" -eq 1 ]; then
		if [ "$expected_exit" -eq 0 ]; then
			cat "$suite/case-rules" >> "$covered_pass"
		else
			cat "$suite/case-rules" >> "$covered_fail"
		fi
	fi
	rm -rf -- "$fixture"
}

bad_type_line() {
	start_case "$1"
	edit_line "$yaml" 3 "$2"
	run_case 1 "[RPI-FLAT-SYNTAX] $yaml_rel:3: $3"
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
edit_line "$yaml" 21 'updated: 20240301'
run_case 1 "[RPI-FLAT-SYNTAX] $yaml_rel:21: value for \"updated\" must be double-quoted"
start_case numeric-schema
edit_line "$yaml" 1 'schema: 1'
run_case 1 "[RPI-FLAT-SYNTAX] $yaml_rel:1: value for \"schema\" must be double-quoted"
bad_type_line single-quoted "type: 'change'" 'single-quoted value for "type": use double quotes'
bad_type_line unclosed-quote 'type: "change' 'unclosed double quote in "type" (multiline values are not supported)'
bad_type_line no-space 'type:"change"' 'expected exactly one space after the colon of "type"'
bad_type_line extra-space 'type:  "change"' 'expected exactly one space after the colon of "type"'
bad_type_line invalid-key 'Type: "change"' 'invalid key "Type" (lowercase letter, then lowercase letters, digits, or underscores)'
bad_type_line nested-mapping 'type:' 'missing value for "type" (nested mappings are not supported)'
bad_type_line document-start '---' 'document markers are not supported'
bad_type_line document-end '...' 'document markers are not supported'
bad_type_line inline-comment 'type: "change" # comment' 'inline comments are not supported'
bad_type_line trailing-token 'type: "change" extra' 'unexpected content after the closing quote of "type"'
bad_type_line escape-sequence 'type: "chan\ge"' 'escape sequences are not supported in "type"'
start_case multiline-value
edit_line "$yaml" 3 'type: "chan
ge"'
run_case 1 "[RPI-FLAT-SYNTAX] $yaml_rel:3: unclosed double quote in \"type\" (multiline values are not supported)" \
	"[RPI-FLAT-SYNTAX] $yaml_rel:4: expected key: \"value\""
bad_type_line indented-mapping ' type: "change"' 'indented line: nesting is not supported'
bad_type_line folded-scalar 'type: >' 'block scalars are not supported'
bad_type_line literal-scalar 'type: |' 'block scalars are not supported'
bad_type_line block-list '- change' 'block lists are not supported'
bad_type_line flow-list 'type: [change]' 'flow lists are not supported'
bad_type_line inline-map 'type: {value: change}' 'inline maps are not supported'
bad_type_line anchor 'type: &ref "change"' 'anchors are not supported'
bad_type_line alias 'type: *ref' 'aliases are not supported'
bad_type_line control-character "$(printf 'type: "chan\tge"')" 'control character (tab or other) is not allowed'
bad_type_line line-start-anchor '&ref: "change"' 'anchors and aliases are not supported'
start_case reordered-keys
awk '{ line[NR] = $0 } END { for (i = NR; i >= 1; i--) print line[i] }' "$yaml" > "$suite/edited"
mv "$suite/edited" "$yaml"
run_case 0 RPI-TASK-SCHEMA
start_case duplicate-key
printf '%s\n' 'type: "change"' >> "$yaml"
run_case 1 "[RPI-FLAT-SYNTAX] $yaml_rel:24: duplicate key \"type\" (first on line 3)"
start_case unclosed-skill-frontmatter
edit_line "$skill_file" 4
run_case 1 "[RPI-SKILL-FRONTMATTER] $skill_rel:1: unclosed frontmatter: no closing ---"
start_case comments-and-blank-lines
printf '\n# Standalone comment\n' >> "$yaml"
set_state research_tool 'fixture#tool'
run_case 0 RPI-FLAT-SYNTAX
start_case bom-and-crlf
for file in "$yaml" "$skill_file"; do
	awk 'NR == 1 { printf "\357\273\277" } { printf "%s\r\n", $0 }' "$file" > "$suite/edited"
	mv "$suite/edited" "$file"
done
run_case 0 RPI-FLAT-SYNTAX RPI-SKILL-FRONTMATTER

# Schema, identity, profiles, and dates.
start_case missing-state
rm "$yaml"
run_case 1 "[RPI-TASK-STATE-FILE] $task_rel: missing task.yaml"
start_case omitted-schema
edit_line "$yaml" 1
run_case 1 "[RPI-TASK-SCHEMA] $yaml_rel: missing required key \"schema\""
start_case unsupported-schema
set_state schema 1
run_case 1 "[RPI-TASK-SCHEMA] $yaml_rel: unsupported schema \"1\" (expected \"2\")"
start_case missing-required-key
edit_line "$yaml" 18
run_case 1 "[RPI-TASK-SCHEMA] $yaml_rel: missing required key \"base_branch\""
start_case unknown-key
printf '%s\n' 'extra: "value"' >> "$yaml"
run_case 1 "[RPI-TASK-SCHEMA] $yaml_rel:24: unknown key \"extra\""
start_case mismatched-id
set_state id 20240229-other-change
run_case 1 "[RPI-TASK-ID] $yaml_rel: id \"20240229-other-change\" does not match folder \"$task_id\""
for folder in 0042-example 20230229-example 20240229-Example 20240229-double--hyphen 20240229-trailing-; do
	start_case "invalid-id-$folder"
	set_state id "$folder"
	mv "$task" "$fixture/docs/tasks/$folder"
	run_case 1 "[RPI-TASK-FOLDER-NAME] docs/tasks/$folder: task folder must be named YYYYMMDD-slug with a valid date and a lowercase hyphenated slug"
done
start_case valid-folder-name
set_state id 20000229-a1-b2-c3
mv "$task" "$fixture/docs/tasks/20000229-a1-b2-c3"
run_case 0 RPI-TASK-FOLDER-NAME RPI-TASK-ID
start_case hidden-task-directory
mkdir "$fixture/docs/tasks/.ignored"
run_case 0 RPI-TASK-STATE-FILE

setup_spike() {
	set_state type spike
	printf '\nPrototype: none\n' >> "$plan"
	if [ -f "$report" ]; then
		printf '# Report\n' > "$task/report.md"
	fi
}

add_child() {
	child_id=$1
	child_type=${2:-change}
	child_status=${3:-verified}
	child_branch=${4:-task/$child_id}
	child_pr=${5:-https://example.test/changes/$child_id}
	child_dir=$fixture/docs/tasks/$child_id
	mkdir -p "$child_dir"
	sed -e "s/^id:.*/id: \"$child_id\"/" \
		-e "s/^type:.*/type: \"$child_type\"/" \
		-e "s/^status:.*/status: \"$child_status\"/" \
		-e "s|^task_branch:.*|task_branch: \"$child_branch\"|" \
		-e "s|^pull_request:.*|pull_request: \"$child_pr\"|" \
		"$baseline/$yaml_rel" > "$child_dir/task.yaml"
	cp "$baseline/$task_rel/research.md" "$child_dir/research.md"
	cp "$baseline/$task_rel/plan.md" "$child_dir/plan.md"
	cp "$baseline/$task_rel/log.md" "$child_dir/log.md"
	if [ "$child_status" = verified ]; then
		cp "$baseline/$verify_rel" "$child_dir/verify.md"
	fi
}

setup_epic() {
	set_state type epic
	printf '\n## Child tasks\n\n- Child: 20240301-child-one: First child task.\n' >> "$plan"
	if [ -f "$report" ]; then
		add_child 20240301-child-one
	fi
}

for profile in change trivial spike epic; do
	start_case "profile-$profile"
	case "$profile" in
		spike) setup_spike ;;
		epic) setup_epic ;;
		*) set_state type "$profile" ;;
	esac
	run_case 0 RPI-TYPE
done
for profile in feat ''; do
	start_case "invalid-profile-${profile:-blank}"
	set_state type "$profile"
	run_case 1 "[RPI-TYPE] $yaml_rel: invalid type \"$profile\" (expected change, trivial, spike, or epic)"
done
for profile in change spike epic; do
	start_case "$profile-research-skip"
	case "$profile" in
		spike) setup_spike ;;
		epic) setup_epic ;;
		*) set_state type "$profile" ;;
	esac
	research_skip
	run_case 1 "[RPI-SKIP-TRIVIAL] $yaml_rel: research_skipped_reason is only allowed for type \"trivial\""
	start_case "$profile-verify-skip"
	case "$profile" in
		spike) setup_spike ;;
		epic) setup_epic ;;
		*) set_state type "$profile" ;;
	esac
	verify_skip
	run_case 1 "[RPI-SKIP-TRIVIAL] $yaml_rel: verify_skipped_reason is only allowed for type \"trivial\""
done

# Spike profile rules.
start_case spike-report-missing-verify
setup_spike
rm "$task/report.md"
run_case 1 "[RPI-SPIKE-REPORT] $task_rel: missing report.md (required in the verify phase for type \"spike\")"
for spike_phase in plan/draft implement/approved; do
	start_case "spike-no-report-${spike_phase%/*}" "$spike_phase"
	setup_spike
	run_case 0 RPI-SPIKE-REPORT RPI-SPIKE-PROTOTYPE
done
start_case spike-prototype-none
setup_spike
run_case 0 RPI-SPIKE-REPORT RPI-SPIKE-PROTOTYPE
start_case spike-prototype-disposable
set_state type spike
printf '\nPrototype: disposable - docs/tasks/%s/prototype\n' "$task_id" >> "$plan"
printf '# Report\n' > "$task/report.md"
run_case 0 RPI-SPIKE-PROTOTYPE
start_case spike-prototype-bom-crlf
set_state type spike
printf '\nPrototype: none\n' >> "$plan"
awk 'NR == 1 { printf "\357\273\277" } { printf "%s\r\n", $0 }' "$plan" > "$suite/edited"
mv "$suite/edited" "$plan"
printf '# Report\n' > "$task/report.md"
run_case 0 RPI-SPIKE-PROTOTYPE
spike_proto_diag="[RPI-SPIKE-PROTOTYPE] $plan_rel: spike plan needs a line \"Prototype: none\" or \"Prototype: disposable - <disposition>\""
for variation in missing malformed indented blank; do
	start_case "spike-prototype-$variation"
	set_state type spike
	printf '# Report\n' > "$task/report.md"
	case "$variation" in
		missing) ;;
		malformed) printf '\nPrototype: keep\n' >> "$plan" ;;
		indented) printf '\n Prototype: none\n' >> "$plan" ;;
		blank) printf '\nPrototype: disposable -   \n' >> "$plan" ;;
	esac
	run_case 1 "$spike_proto_diag"
done
start_case spike-report-frontmatter
setup_spike
add_frontmatter "$task/report.md"
run_case 1 "[RPI-MD-FRONTMATTER] $task_rel/report.md: task Markdown must not have frontmatter (state lives in task.yaml)"

# Epic profile rules.
start_case epic-valid-children
set_state type epic
printf '\n## Child tasks\n\nIntro line ignored.\n- Child: 20240301-child-one: First child.\n- Child: 20240302-child-two: Second child.\n' >> "$plan"
add_child 20240301-child-one
add_child 20240302-child-two
run_case 0 RPI-EPIC-CHILD-FORMAT RPI-EPIC-CHILD-UNIQUE RPI-EPIC-CHILD-REQUIRED RPI-EPIC-CHILD-VERIFIED
for heading_level in '#' '##'; do
	start_case "epic-section-boundary-${#heading_level}"
	setup_epic
	printf '\n%s Notes\n- Child: bad-id: Outside section.\n' "$heading_level" >> "$plan"
	run_case 0 RPI-EPIC-CHILD-FORMAT
done
start_case epic-child-bom-crlf
setup_epic
awk 'NR == 1 { printf "\357\273\277" } { printf "%s\r\n", $0 }' "$plan" > "$suite/edited"
mv "$suite/edited" "$plan"
run_case 0 RPI-EPIC-CHILD-FORMAT RPI-EPIC-CHILD-VERIFIED
for variation in invalid-date invalid-slug missing-summary blank-summary; do
	start_case "epic-child-format-$variation" implement/approved
	set_state type epic
	case "$variation" in
		invalid-date) child_line='- Child: 20230229-bad-date: Bad date.' ; diag='invalid calendar date in child task ID "20230229-bad-date"' ;;
		invalid-slug) child_line='- Child: 20240301-Bad_Slug: Bad slug.' ; diag='malformed child entry (expected "- Child: <YYYYMMDD-slug>: <summary>")' ;;
		missing-summary) child_line='- Child: 20240301-no-summary' ; diag='malformed child entry (expected "- Child: <YYYYMMDD-slug>: <summary>")' ;;
		blank-summary) child_line='- Child: 20240301-blank-summary:   ' ; diag='malformed child entry (expected "- Child: <YYYYMMDD-slug>: <summary>")' ;;
	esac
	printf '\n## Child tasks\n\n%s\n' "$child_line" >> "$plan"
	run_case 1 "[RPI-EPIC-CHILD-FORMAT] $plan_rel:10: $diag" \
		"[RPI-EPIC-CHILD-REQUIRED] $plan_rel: an approved epic plan needs at least one \"- Child: <YYYYMMDD-slug>: <summary>\" line under \"## Child tasks\""
done
start_case epic-child-duplicate implement/approved
set_state type epic
printf '\n## Child tasks\n\n- Child: 20240301-child-one: First.\n- Child: 20240301-child-one: Duplicate.\n' >> "$plan"
run_case 1 "[RPI-EPIC-CHILD-UNIQUE] $plan_rel:11: duplicate child task \"20240301-child-one\" (first on line 10)"
start_case epic-child-self-reference implement/approved
set_state type epic
printf '\n## Child tasks\n\n- Child: %s: Self.\n' "$task_id" >> "$plan"
run_case 1 "[RPI-EPIC-CHILD-UNIQUE] $plan_rel:10: child task \"$task_id\" must not reference the epic itself" \
	"[RPI-EPIC-CHILD-REQUIRED] $plan_rel: an approved epic plan needs at least one \"- Child: <YYYYMMDD-slug>: <summary>\" line under \"## Child tasks\""
start_case epic-draft-zero-children plan/draft
set_state type epic
run_case 0 RPI-EPIC-CHILD-REQUIRED
start_case epic-approved-zero-children implement/approved
set_state type epic
run_case 1 "[RPI-EPIC-CHILD-REQUIRED] $plan_rel: an approved epic plan needs at least one \"- Child: <YYYYMMDD-slug>: <summary>\" line under \"## Child tasks\""
start_case epic-verified-zero-children
set_state type epic
run_case 1 "[RPI-EPIC-CHILD-REQUIRED] $plan_rel: an approved epic plan needs at least one \"- Child: <YYYYMMDD-slug>: <summary>\" line under \"## Child tasks\""
start_case epic-child-missing-folder
set_state type epic
printf '\n## Child tasks\n\n- Child: 20240301-missing: Missing child.\n' >> "$plan"
run_case 1 "[RPI-EPIC-CHILD-VERIFIED] $plan_rel: child task \"20240301-missing\" is missing readable docs/tasks/20240301-missing/task.yaml"
start_case epic-child-invalid-yaml
set_state type epic
printf '\n## Child tasks\n\n- Child: 20240301-bad-yaml: Bad yaml.\n' >> "$plan"
add_child 20240301-bad-yaml
printf 'bad line\n' >> "$fixture/docs/tasks/20240301-bad-yaml/task.yaml"
run_case 1 "[RPI-EPIC-CHILD-VERIFIED] $plan_rel: child task \"20240301-bad-yaml\" has invalid task.yaml syntax" \
	"[RPI-FLAT-SYNTAX] docs/tasks/20240301-bad-yaml/task.yaml:24: expected key: \"value\""
start_case epic-child-not-verified
set_state type epic
printf '\n## Child tasks\n\n- Child: 20240301-wip: Still in progress.\n' >> "$plan"
add_child 20240301-wip change approved
edit_line "$fixture/docs/tasks/20240301-wip/task.yaml" 5 'phase: "implement"'
edit_line "$fixture/docs/tasks/20240301-wip/task.yaml" 12 'verify_tool: ""'
edit_line "$fixture/docs/tasks/20240301-wip/task.yaml" 13 'verify_model: ""'
run_case 1 "[RPI-EPIC-CHILD-VERIFIED] $plan_rel: child task \"20240301-wip\" must have status \"verified\" (found \"approved\")" \
	"[RPI-EPIC-CHILD-VERIFIED] $plan_rel: child task \"20240301-wip\" is missing verify.md"
start_case epic-child-nested-epic
set_state type epic
printf '\n## Child tasks\n\n- Child: 20240301-nested: Nested epic.\n' >> "$plan"
add_child 20240301-nested epic verified
printf '\n## Child tasks\n\n- Child: 20240302-leaf: Leaf task.\n' >> "$fixture/docs/tasks/20240301-nested/plan.md"
add_child 20240302-leaf
run_case 1 "[RPI-EPIC-CHILD-VERIFIED] $plan_rel: child task \"20240301-nested\" must not have type \"epic\""
start_case epic-child-skipped-verify
set_state type epic
printf '\n## Child tasks\n\n- Child: 20240301-trivial: Trivial skip.\n' >> "$plan"
add_child 20240301-trivial trivial verified
edit_line "$fixture/docs/tasks/20240301-trivial/task.yaml" 12 'verify_tool: ""'
edit_line "$fixture/docs/tasks/20240301-trivial/task.yaml" 13 'verify_model: ""'
edit_line "$fixture/docs/tasks/20240301-trivial/task.yaml" 15 'verify_skipped_reason: "Skipped"'
rm "$fixture/docs/tasks/20240301-trivial/verify.md"
run_case 1 "[RPI-EPIC-CHILD-VERIFIED] $plan_rel: child task \"20240301-trivial\" must not skip verify" \
	"[RPI-EPIC-CHILD-VERIFIED] $plan_rel: child task \"20240301-trivial\" is missing verify.md"
start_case epic-child-shared-branch-with-epic
set_state type epic
printf '\n## Child tasks\n\n- Child: 20240301-same-br: Shares branch.\n' >> "$plan"
add_child 20240301-same-br change verified task/example-branch
run_case 1 "[RPI-EPIC-CHILD-VERIFIED] $plan_rel: child task \"20240301-same-br\" shares task_branch \"task/example-branch\" with the epic"
start_case epic-child-shared-pr-with-epic
set_state type epic
printf '\n## Child tasks\n\n- Child: 20240301-same-pr: Shares PR.\n' >> "$plan"
add_child 20240301-same-pr change verified task/20240301-same-pr https://example.test/changes/3
run_case 1 "[RPI-EPIC-CHILD-VERIFIED] $plan_rel: child task \"20240301-same-pr\" shares pull_request \"https://example.test/changes/3\" with the epic"
start_case epic-children-shared-branch
set_state type epic
printf '\n## Child tasks\n\n- Child: 20240301-ch-a: Child A.\n- Child: 20240302-ch-b: Child B.\n' >> "$plan"
add_child 20240301-ch-a change verified task/shared-branch https://example.test/changes/a
add_child 20240302-ch-b change verified task/shared-branch https://example.test/changes/b
run_case 1 "[RPI-EPIC-CHILD-VERIFIED] $plan_rel: child task \"20240302-ch-b\" shares task_branch \"task/shared-branch\" with another child task"
start_case epic-children-shared-pr
set_state type epic
printf '\n## Child tasks\n\n- Child: 20240301-ch-a: Child A.\n- Child: 20240302-ch-b: Child B.\n' >> "$plan"
add_child 20240301-ch-a change verified task/ch-a https://example.test/changes/shared
add_child 20240302-ch-b change verified task/ch-b https://example.test/changes/shared
run_case 1 "[RPI-EPIC-CHILD-VERIFIED] $plan_rel: child task \"20240302-ch-b\" shares pull_request \"https://example.test/changes/shared\" with another child task"
start_case trivial-research-skip
set_state type trivial
research_skip
run_case 0 RPI-SKIP-TRIVIAL RPI-SKIP-RESEARCH-PHASE RPI-SKIP-RESEARCH-LINE RPI-DOC-RESEARCH RPI-ATTRIBUTION-PENDING
skip_line_diagnostic="[RPI-SKIP-RESEARCH-LINE] $plan_rel: research is skipped, so the plan needs a line \"Research: skipped - <reason>\""
for variation in missing prefix-only indented extra-space missing-space blank tab-only; do
	start_case "research-skip-line-$variation"
	set_state type trivial
	research_skip
	case "$variation" in
		missing) edit_line "$plan" 8 ;;
		prefix-only) edit_line "$plan" 8 'Research: skipped' ;;
		indented) edit_line "$plan" 8 ' Research: skipped - Reason' ;;
		extra-space) edit_line "$plan" 8 'Research: skipped  - Reason' ;;
		missing-space) edit_line "$plan" 8 'Research: skipped -Reason' ;;
		blank) edit_line "$plan" 8 'Research: skipped -  ' ;;
		tab-only) edit_line "$plan" 8 "$(printf 'Research: skipped - \t')" ;;
	esac
	run_case 1 "$skip_line_diagnostic"
done
start_case research-skip-during-research research/draft
set_state type trivial
set_state research_tool ''
set_state research_model ''
set_state research_skipped_reason 'Existing behavior is documented'
run_case 1 "[RPI-SKIP-RESEARCH-PHASE] $yaml_rel: research cannot be skipped during the research phase"
start_case trivial-verify-skip
set_state type trivial
verify_skip
run_case 0 RPI-SKIP-TRIVIAL RPI-DOC-VERIFY RPI-VERIFY-SKIP-EXCLUSIVE RPI-VERIFIED-PASS RPI-ATTRIBUTION-PENDING
start_case trivial-skip-with-report
set_state type trivial
set_state verify_tool ''
set_state verify_model ''
set_state verify_skipped_reason 'Covered by an existing check'
run_case 1 "[RPI-VERIFY-SKIP-EXCLUSIVE] $task_rel: verify_skipped_reason cannot coexist with an active verify.md"

for invalid_date in 01-03-2024 2024-04-31 2023-02-29; do
	start_case "invalid-updated-$invalid_date"
	set_state updated "$invalid_date"
	run_case 1 "[RPI-DATES] $yaml_rel: updated \"$invalid_date\" is not a valid YYYY-MM-DD date"
done
start_case invalid-approval-date
set_state approved_at 2023-02-29
run_case 1 "[RPI-DATES] $yaml_rel: approved_at \"2023-02-29\" is not a valid YYYY-MM-DD date"
start_case leap-day-dates
set_state updated 2000-02-29
set_state approved_at 2024-02-29
run_case 0 RPI-DATES
start_case real-task-placeholder
set_state research_tool '<tool>'
run_case 1 "[RPI-PLACEHOLDER] $yaml_rel: \"research_tool\" contains a placeholder (\"<...>\" segment) in \"<tool>\"; placeholders are only allowed in docs/tasks/_template/"
start_case embedded-placeholder
set_state task_branch 'task/<name>-example'
run_case 1 "[RPI-PLACEHOLDER] $yaml_rel: \"task_branch\" contains a placeholder (\"<...>\" segment) in \"task/<name>-example\"; placeholders are only allowed in docs/tasks/_template/"
start_case angle-brackets-without-segment
set_state research_tool 'tool > 1 < 2'
run_case 0 RPI-PLACEHOLDER
for branch_key in base_branch task_branch; do
	start_case "blank-$branch_key"
	set_state "$branch_key" ''
	run_case 1 "[RPI-BRANCHES] $yaml_rel: $branch_key is required"
done
start_case free-form-task-branch
set_state task_branch 'feature/any-name'
run_case 0 RPI-BRANCHES

# Lifecycle, document presence, approval, and PR state.
# Optional independent plan review attribution.
start_case plan-review-pair
set_state plan_review_tool test-tool
set_state plan_review_model test-model
run_case 0 RPI-PLAN-REVIEW-PAIR RPI-PLAN-REVIEW-PHASE
start_case plan-review-partial
set_state plan_review_tool test-tool
run_case 1 "[RPI-PLAN-REVIEW-PAIR] $yaml_rel: plan_review_tool and plan_review_model must both be blank or both be nonblank"
start_case plan-review-during-research research/draft
set_state plan_review_tool test-tool
set_state plan_review_model test-model
run_case 1 "[RPI-PLAN-REVIEW-PHASE] $yaml_rel: plan review attribution is only allowed from the plan phase onwards"

start_case research-draft research/draft
run_case 0 RPI-LIFECYCLE RPI-DOC-PLAN
start_case plan-draft plan/draft
run_case 0 RPI-LIFECYCLE RPI-APPROVAL-REQUIRED RPI-DOC-LOG
start_case implement-approved implement/approved
run_case 0 RPI-LIFECYCLE RPI-ATTRIBUTION-PENDING
start_case verify-approved verify/approved
run_case 0 RPI-LIFECYCLE RPI-VERIFY-PHASE-ONLY RPI-VERIFY-NEEDS-PLAN
for status in done in_review; do
	start_case "invalid-status-$status"
	set_state status "$status"
	run_case 1 "[RPI-LIFECYCLE] $yaml_rel: invalid status \"$status\" (expected draft, approved, or verified)"
done
start_case invalid-phase implement/approved
set_state phase review
run_case 1 "[RPI-LIFECYCLE] $yaml_rel: invalid phase \"review\" (expected research, plan, implement, or verify)"
start_case verified-implement implement/approved
set_state status verified
run_case 1 "[RPI-LIFECYCLE] $yaml_rel: invalid phase/status pair \"implement / verified\"" \
	"[RPI-VERIFIED-PASS] $yaml_rel: status \"verified\" requires a valid verify.md whose every Result is PASS or HUMAN (or a valid trivial skip)"
start_case approved-plan implement/approved
set_state phase plan
set_state implement_tool ''
set_state implement_model ''
run_case 1 "[RPI-LIFECYCLE] $yaml_rel: invalid phase/status pair \"plan / approved\""

start_case missing-research research/draft
rm "$task/research.md"
run_case 1 "[RPI-DOC-RESEARCH] $task_rel: missing research.md"
start_case missing-plan plan/draft
rm "$plan"
run_case 1 "[RPI-DOC-PLAN] $task_rel: missing plan.md (required from the plan phase on)"
start_case missing-log implement/approved
rm "$task/log.md"
run_case 1 "[RPI-DOC-LOG] $task_rel: missing log.md (required from the implement phase on)"
start_case missing-report verify/approved
rm "$report"
run_case 1 "[RPI-DOC-VERIFY] $task_rel: missing verify.md (required in the verify phase unless validly skipped)"
start_case orphan-report verify/approved
rm "$plan"
run_case 1 "[RPI-DOC-PLAN] $task_rel: missing plan.md (required from the plan phase on)" "[RPI-VERIFY-NEEDS-PLAN] $task_rel: verify.md has no matching plan.md"
start_case report-before-verify implement/approved
cp "$baseline/$verify_rel" "$report"
run_case 1 "[RPI-VERIFY-PHASE-ONLY] $task_rel: verify.md is only allowed in the verify phase"
for folder in "$task_rel" "$template_rel"; do
	for document in research.md plan.md log.md verify.md; do
		start_case "frontmatter-${folder##*/}-$document"
		add_frontmatter "$fixture/$folder/$document"
		run_case 1 "[RPI-MD-FRONTMATTER] $folder/$document: task Markdown must not have frontmatter (state lives in task.yaml)"
	done
done
start_case bom-markdown-frontmatter
{ printf '\357\273\277---\r\nstatus: "draft"\r\n---\r\n'; cat "$plan"; } > "$suite/edited"
mv "$suite/edited" "$plan"
run_case 1 "[RPI-MD-FRONTMATTER] $plan_rel: task Markdown must not have frontmatter (state lives in task.yaml)"
start_case additional-markdown-frontmatter
printf '%s\n' '---' 'status: "draft"' '---' '# Notes' > "$task/notes.md"
run_case 1 "[RPI-MD-FRONTMATTER] $task_rel/notes.md: task Markdown must not have frontmatter (state lives in task.yaml)"
start_case markdown-rule-after-first-line
printf '%s\n' '# Notes' '---' 'status: "draft"' '---' > "$task/notes.md"
printf '\n---\n' >> "$plan"
run_case 0 RPI-MD-FRONTMATTER

for field in approved_by approved_at pull_request; do
	start_case "blank-$field" implement/approved
	set_state "$field" ''
	run_case 1 "[RPI-APPROVAL-REQUIRED] $yaml_rel: $field is required once approved"
done
for stale_field in approved_by approved_at; do
	start_case "stale-$stale_field" plan/draft
	case "$stale_field" in
		approved_by) set_state approved_by 'example.user (chat)' ;;
		approved_at) set_state approved_at '2024-02-29' ;;
	esac
	run_case 1 "[RPI-DRAFT-UNAPPROVED] $yaml_rel: approved_by and approved_at must be blank while draft"
done
for variation in missing-place missing-parentheses leading-punctuation bad-character extra-space empty-place nested-place; do
	start_case "approval-format-$variation"
	case "$variation" in
		missing-place) approver='example.user' ;;
		missing-parentheses) approver='example.user review' ;;
		leading-punctuation) approver='_example (chat)' ;;
		bad-character) approver='example+user (chat)' ;;
		extra-space) approver='example.user  (chat)' ;;
		empty-place) approver='example.user ( )' ;;
		nested-place) approver='example.user (chat (thread))' ;;
	esac
	set_state approved_by "$approver"
	run_case 1 "[RPI-APPROVER-FORMAT] $yaml_rel: approved_by \"$approver\" must be \"<user> (<where approved>)\", where <user> is the approver's code-host handle, e.g. \"jane.doe_2 (chat)\""
done
for approver in 'jane.doe_2 (chat)' '9user (pull request review)'; do
	start_case "approval-format-valid-${approver%% *}"
	set_state approved_by "$approver"
	run_case 0 RPI-APPROVER-FORMAT
done
start_case draft-with-pull-request plan/draft
set_state pull_request 'https://example.test/changes/4'
run_case 0 RPI-DRAFT-UNAPPROVED

# Attribution is required for completed phases, forbidden for later or
# skipped phases, and optional in the current phase until it is verified.
for attribution in tool model; do
	start_case "completed-research-blank-$attribution" plan/draft
	set_state "research_$attribution" ''
	run_case 1 "[RPI-ATTRIBUTION-COMPLETED] $yaml_rel: research_tool and research_model are required for a completed phase (use \"unknown\" or \"unspecified\" if needed)"
	start_case "completed-verify-blank-$attribution"
	set_state "verify_$attribution" ''
	run_case 1 "[RPI-ATTRIBUTION-COMPLETED] $yaml_rel: verify_tool and verify_model are required for a completed phase (use \"unknown\" or \"unspecified\" if needed)"
	start_case "later-implement-filled-$attribution" plan/draft
	set_state "implement_$attribution" fixture
	run_case 1 "[RPI-ATTRIBUTION-PENDING] $yaml_rel: implement_tool and implement_model must be blank for a phase that has not run or was skipped"
	start_case "later-verify-filled-$attribution" implement/approved
	set_state "verify_$attribution" fixture
	run_case 1 "[RPI-ATTRIBUTION-PENDING] $yaml_rel: verify_tool and verify_model must be blank for a phase that has not run or was skipped"
	start_case "skipped-research-filled-$attribution"
	set_state type trivial
	research_skip
	set_state "research_$attribution" fixture
	run_case 1 "[RPI-ATTRIBUTION-PENDING] $yaml_rel: research_tool and research_model must be blank for a phase that has not run or was skipped"
	start_case "skipped-verify-filled-$attribution"
	set_state type trivial
	verify_skip
	set_state "verify_$attribution" fixture
	run_case 1 "[RPI-ATTRIBUTION-PENDING] $yaml_rel: verify_tool and verify_model must be blank for a phase that has not run or was skipped"
done
start_case current-phase-blank implement/approved
set_state implement_tool ''
set_state implement_model ''
run_case 0 RPI-ATTRIBUTION-COMPLETED

# Canonical acceptance criteria only count inside the designated section.
for variation in zero leading-zero blank bad-delimiter; do
	start_case "criterion-$variation" implement/approved
	case "$variation" in
		zero) criterion='- AC-0: Check this behavior.' ;;
		leading-zero) criterion='- AC-01: Check this behavior.' ;;
		blank) criterion="$(printf '%s\t' '- AC-1: ')" ;;
		bad-delimiter) criterion='- AC-1 Check this behavior.' ;;
	esac
	edit_line "$plan" 5 "$criterion"
	run_case 1 "[RPI-AC-FORMAT] $plan_rel:5: malformed acceptance criterion (expected \"- AC-N: text\" with N a positive integer)"
done
start_case duplicate-criterion implement/approved
edit_line "$plan" 6 '- AC-1: Another criterion.'
run_case 1 "[RPI-AC-UNIQUE] $plan_rel:6: duplicate acceptance criterion AC-1 (first on line 5)"
start_case approved-plan-without-criteria implement/approved
edit_line "$plan" 3 '## Another section'
run_case 1 "[RPI-AC-REQUIRED] $plan_rel: an approved plan needs at least one \"- AC-N: ...\" line under \"## Acceptance criteria\""
start_case draft-plan-without-criteria plan/draft
edit_line "$plan" 3 '## Another section'
run_case 0 RPI-AC-REQUIRED
for heading_level in '#' '##'; do
	start_case "criterion-section-boundary-${#heading_level}"
	printf '\n%s Notes\n- AC-1: Outside the acceptance criteria.\n- AC-03: Also outside.\n' "$heading_level" >> "$plan"
	run_case 0 RPI-AC-FORMAT RPI-AC-UNIQUE
done
start_case text-around-criteria
edit_line "$plan" 4 'Additional context.'
run_case 0 RPI-AC-FORMAT

# Verify report coverage and the exact Result cell.
start_case missing-implemented-by verify/approved
edit_line "$report" 3
run_case 1 "[RPI-REPORT-IMPLEMENTED-BY] $verify_rel:4: missing \"Implemented by:\" line before the table"
start_case blank-implemented-by verify/approved
edit_line "$report" 3 'Implemented by:'
run_case 1 "[RPI-REPORT-IMPLEMENTED-BY] $verify_rel:3: blank \"Implemented by:\" value"
start_case duplicate-implemented-by verify/approved
edit_line "$report" 4 'Implemented by: other-tool / other-model'
run_case 1 "[RPI-REPORT-IMPLEMENTED-BY] $verify_rel:4: duplicate \"Implemented by:\" line (first on line 3)"
start_case implemented-by-only-after-table verify/approved
edit_line "$report" 3
printf '\nImplemented by: late-tool / late-model\n' >> "$report"
run_case 1 "[RPI-REPORT-IMPLEMENTED-BY] $verify_rel:4: missing \"Implemented by:\" line before the table" \
	"[RPI-REPORT-IMPLEMENTED-BY] $verify_rel:11: missing \"Implemented by:\" line before the table"
start_case implemented-by-multiple-pairs
edit_line "$report" 3 'Implemented by: alpha / one; beta / two'
run_case 0 RPI-REPORT-IMPLEMENTED-BY
start_case missing-report-header verify/approved
edit_line "$report" 5 '| Criterion | Method | Evidence | Result |'
run_case 1 "[RPI-REPORT-TABLE] $verify_rel:1: missing table with header | AC ID | Method | Evidence | Result |"
for variation in no-dash invalid-character; do
	start_case "report-separator-$variation" verify/approved
	case "$variation" in
		no-dash) edit_line "$report" 6 '| : | : | : | : |' ;;
		invalid-character) edit_line "$report" 6 '| --- | --- | invalid | --- |' ;;
	esac
	run_case 1 "[RPI-REPORT-TABLE] $verify_rel:6: expected the table separator row after the header" \
		"[RPI-REPORT-COVERAGE] $verify_rel:5: missing row for AC-1" "[RPI-REPORT-COVERAGE] $verify_rel:5: missing row for AC-2"
done
start_case report-table-whitespace
edit_line "$report" 5 "$(printf '\t| AC ID\t|  Method | Evidence | Result |')"
edit_line "$report" 6 '  | :--- | :---: | --- | ---: |'
edit_line "$report" 7 "$(printf '\t| AC-1 | Run first check | Output &#124; matches |\tPASS\t|')"
printf '\n| This pipe line occurs after the table |\n' >> "$report"
run_case 0 RPI-REPORT-TABLE RPI-REPORT-ROW
start_case extra-report-cell verify/approved
edit_line "$report" 7 '| AC-1 | Run first check | Output | matches | PASS |'
run_case 1 "[RPI-REPORT-ROW] $verify_rel:7: row must have exactly 4 cells (encode literal pipes as &#124;)" \
	"[RPI-REPORT-COVERAGE] $verify_rel:5: missing row for AC-1"
start_case invalid-report-ac-id verify/approved
edit_line "$report" 7 '| AC-01 | Run first check | Output matches | PASS |'
run_case 1 "[RPI-REPORT-ROW] $verify_rel:7: invalid AC ID \"AC-01\"" "[RPI-REPORT-COVERAGE] $verify_rel:5: missing row for AC-1"
start_case blank-report-method verify/approved
edit_line "$report" 7 '| AC-1 |   | Output matches | PASS |'
run_case 1 "[RPI-REPORT-ROW] $verify_rel:7: blank Method for AC-1"
start_case blank-report-evidence verify/approved
edit_line "$report" 7 '| AC-1 | Run first check |   | PASS |'
run_case 1 "[RPI-REPORT-ROW] $verify_rel:7: blank Evidence for AC-1"
start_case missing-report-verdict verify/approved
edit_line "$report" 10
run_case 1 "[RPI-REPORT-VERDICT] $verify_rel:5: missing \"Overall verdict:\" line after the table"
start_case verdict-before-table verify/approved
edit_line "$report" 2 'Overall verdict: PASS'
edit_line "$report" 10
run_case 1 "[RPI-REPORT-VERDICT] $verify_rel:5: missing \"Overall verdict:\" line after the table"
start_case verdict-content-unchecked
edit_line "$report" 10 'Overall verdict:'
run_case 0 RPI-REPORT-VERDICT
start_case first-matching-report-table
cat >> "$report" <<'EOF'

| AC ID | Method | Evidence | Result |
| --- | --- | --- | --- |
| AC-3 | A later table | Outside the report table | FAIL |
EOF
run_case 0 RPI-REPORT-TABLE RPI-REPORT-COVERAGE
start_case invalid-report-verified
edit_line "$report" 7 '| AC-1 | Run first check |   | PASS |'
run_case 1 "[RPI-REPORT-ROW] $verify_rel:7: blank Evidence for AC-1" \
	"[RPI-VERIFIED-PASS] $yaml_rel: status \"verified\" requires a valid verify.md whose every Result is PASS or HUMAN (or a valid trivial skip)"
start_case missing-ac-row verify/approved
edit_line "$report" 8
run_case 1 "[RPI-REPORT-COVERAGE] $verify_rel:5: missing row for AC-2"
start_case duplicate-ac-row verify/approved
edit_line "$report" 8 '| AC-2 | Run second check | Output matches | PASS |
| AC-1 | Another check | Output matches | PASS |'
run_case 1 "[RPI-REPORT-COVERAGE] $verify_rel:9: duplicate row for AC-1 (first on line 7)"
start_case extra-ac-row verify/approved
edit_line "$report" 8 '| AC-2 | Run second check | Output matches | PASS |
| AC-3 | Run extra check | Output matches | PASS |'
run_case 1 "[RPI-REPORT-COVERAGE] $verify_rel:9: AC-3 is not defined in the plan"
start_case ac-only-in-evidence verify/approved
edit_line "$report" 7 '| AC-1 | Run first check | Also mentions AC-2 | PASS |'
edit_line "$report" 8
run_case 1 "[RPI-REPORT-COVERAGE] $verify_rel:5: missing row for AC-2"
start_case verified-result-fail
edit_line "$report" 7 '| AC-1 | Look for PASS | PASS appeared | FAIL |'
run_case 1 "[RPI-VERIFIED-PASS] $yaml_rel: status \"verified\" requires a valid verify.md whose every Result is PASS or HUMAN (or a valid trivial skip)"
start_case unknown-result verify/approved
edit_line "$report" 7 '| AC-1 | Run first check | Output matches | pending |'
run_case 1 "[RPI-REPORT-ROW] $verify_rel:7: Result for AC-1 must be PASS, FAIL or HUMAN, found \"pending\""
start_case pass-with-fail-in-other-cells
edit_line "$report" 7 '| AC-1 | Look for FAIL | FAIL appeared as expected | PASS |'
run_case 0 RPI-REPORT-ROW RPI-VERIFIED-PASS
start_case approved-result-fail verify/approved
edit_line "$report" 7 '| AC-1 | Run first check | Output differed | FAIL |'
edit_line "$report" 10 'Overall verdict: FAIL'
run_case 0 RPI-REPORT-ROW
start_case verified-human-marked
edit_line "$plan" 6 '- AC-2: Human check (needs a physical keyboard): Pressing F2 opens the panel.'
edit_line "$report" 8 '| AC-2 | Press F2 on a physical keyboard; the panel opens | Not observable here | HUMAN |'
run_case 0 RPI-REPORT-HUMAN RPI-REPORT-ROW RPI-VERIFIED-PASS
start_case human-not-marked
edit_line "$report" 8 '| AC-2 | Press F2 on a physical keyboard; the panel opens | Not observable here | HUMAN |'
run_case 1 "[RPI-REPORT-HUMAN] $verify_rel:8: Result HUMAN for AC-2 needs its plan.md criterion to start with \"Human check (<reason>): \"" \
	"[RPI-VERIFIED-PASS] $yaml_rel: status \"verified\" requires a valid verify.md whose every Result is PASS or HUMAN (or a valid trivial skip)"
for human_plan in blank-reason space-reason missing-text not-at-start; do
	start_case "human-marker-$human_plan" verify/approved
	case $human_plan in
		blank-reason) edit_line "$plan" 6 '- AC-2: Human check (): Pressing F2 opens the panel.' ;;
		space-reason) edit_line "$plan" 6 '- AC-2: Human check (  ): Pressing F2 opens the panel.' ;;
		missing-text) edit_line "$plan" 6 '- AC-2: Human check (needs a physical keyboard): ' ;;
		not-at-start) edit_line "$plan" 6 '- AC-2: Pressing F2 opens the panel. Human check (needs a physical keyboard): yes' ;;
	esac
	edit_line "$report" 8 '| AC-2 | Press F2; the panel opens | Not observable here | HUMAN |'
	run_case 1 "[RPI-REPORT-HUMAN] $verify_rel:8: Result HUMAN for AC-2 needs its plan.md criterion to start with \"Human check (<reason>): \""
done
start_case human-marked-observed-pass
edit_line "$plan" 6 '- AC-2: Human check (needs a physical keyboard): Pressing F2 opens the panel.'
run_case 0 RPI-REPORT-HUMAN RPI-VERIFIED-PASS

# Required scaffold files, skill metadata, and failure accumulation.
for scaffold_file in AGENTS.md README.md scripts/check.sh scripts/rpi-check.sh .agents/rpi/WORKFLOW.md .agents/rpi/CHECKER.md .agents/rpi/hooks/pre-push; do
	start_case "missing-scaffold-${scaffold_file##*/}"
	rm "$fixture/$scaffold_file"
	run_case 1 "[RPI-SCAFFOLD-FILES] missing required file: $scaffold_file"
done
start_case non-executable-pre-push
chmod -x "$fixture/.agents/rpi/hooks/pre-push"
run_case 1 "[RPI-HOOK-EXECUTABLE] not executable: .agents/rpi/hooks/pre-push"
start_case pre-push-owner-executable
chmod 700 "$fixture/.agents/rpi/hooks/pre-push"
run_case 0 RPI-HOOK-EXECUTABLE
start_case missing-template-directory
rm -r "$fixture/$template_rel"
run_case 1 "[RPI-SCAFFOLD-FILES] missing directory: $template_rel"
for document in task.yaml research.md plan.md log.md verify.md; do
	start_case "missing-template-$document"
	rm "$fixture/$template_rel/$document"
	run_case 1 "[RPI-SCAFFOLD-FILES] missing required file: $template_rel/$document"
done
start_case extra-template-file
printf '# Notes\n' > "$fixture/$template_rel/notes.md"
run_case 0 RPI-SCAFFOLD-FILES
start_case template-unsupported-schema
edit_line "$fixture/$template_rel/task.yaml" 1 'schema: "1"'
run_case 1 "[RPI-TASK-SCHEMA] $template_rel/task.yaml: unsupported schema \"1\" (expected \"2\")"
start_case template-unquoted-state
edit_line "$fixture/$template_rel/task.yaml" 1 'schema: 1'
run_case 1 "[RPI-FLAT-SYNTAX] $template_rel/task.yaml:1: value for \"schema\" must be double-quoted"
start_case template-missing-key
edit_line "$fixture/$template_rel/task.yaml" 18
run_case 1 "[RPI-TASK-SCHEMA] $template_rel/task.yaml: missing required key \"base_branch\""
start_case template-unknown-key
printf '%s\n' 'extra: "value"' >> "$fixture/$template_rel/task.yaml"
run_case 1 "[RPI-TASK-SCHEMA] $template_rel/task.yaml:24: unknown key \"extra\""
start_case template-values-unchecked
edit_line "$fixture/$template_rel/task.yaml" 3 'type: "<type>"'
edit_line "$fixture/$template_rel/task.yaml" 21 'updated: "<date>"'
run_case 0 RPI-TASK-SCHEMA RPI-PLACEHOLDER
for skill in rpi-research rpi-plan rpi-implement rpi-verify; do
	start_case "missing-skill-$skill"
	rm "$fixture/.agents/skills/$skill/SKILL.md"
	run_case 1 "[RPI-SCAFFOLD-FILES] missing required file: .agents/skills/$skill/SKILL.md"
done
start_case skill-missing-frontmatter
edit_line "$skill_file" 1
run_case 1 "[RPI-SKILL-FRONTMATTER] $skill_rel:1: missing frontmatter: first line must be ---"
start_case skill-empty-file
: > "$skill_file"
run_case 1 "[RPI-SKILL-FRONTMATTER] $skill_rel:1: missing frontmatter: file is empty"
start_case skill-missing-name
edit_line "$skill_file" 2
run_case 1 "[RPI-SKILL-NAME] $skill_rel: missing frontmatter key \"name\""
start_case skill-missing-description
edit_line "$skill_file" 3
run_case 1 "[RPI-SKILL-DESCRIPTION] $skill_rel: missing frontmatter key \"description\""
start_case skill-blank-description
edit_line "$skill_file" 3 'description: ""'
run_case 1 "[RPI-SKILL-DESCRIPTION] $skill_rel:3: description must not be empty"
start_case skill-name-mismatch
edit_line "$skill_file" 2 'name: "rpi-plan"'
run_case 1 "[RPI-SKILL-NAME] $skill_rel:2: name \"rpi-plan\" does not match directory \"rpi-research\""
start_case unquoted-skill-metadata
edit_line "$skill_file" 3 'description: Fixture skill'
run_case 1 "[RPI-FLAT-SYNTAX] $skill_rel:3: value for \"description\" must be double-quoted"
project_skill=.agents/skills/example-skill/SKILL.md
start_case project-owned-skill-exempt
mkdir -p "$fixture/${project_skill%/*}"
printf '%s\n' '---' 'name: example-skill' 'description: Project skill with YAML frontmatter' 'metadata:' '  owner: team' '---' > "$fixture/$project_skill"
run_case 0 RPI-SKILL-FRONTMATTER RPI-SKILL-NAME RPI-SKILL-DESCRIPTION
extra_rpi_skill=.agents/skills/rpi-extra/SKILL.md
start_case additional-rpi-skill
mkdir -p "$fixture/${extra_rpi_skill%/*}"
printf '%s\n' '---' 'name: "rpi-extra"' 'description: "Extra framework skill"' 'extra: "allowed"' '---' > "$fixture/$extra_rpi_skill"
run_case 0 RPI-SKILL-FRONTMATTER RPI-SKILL-NAME RPI-SKILL-DESCRIPTION
start_case malformed-additional-rpi-skill
mkdir -p "$fixture/${extra_rpi_skill%/*}"
printf '%s\n' '---' 'name: "rpi-extra"' 'description: Fixture skill' '---' > "$fixture/$extra_rpi_skill"
run_case 1 "[RPI-FLAT-SYNTAX] $extra_rpi_skill:3: value for \"description\" must be double-quoted"
start_case additional-rpi-skill-name-mismatch
mkdir -p "$fixture/${extra_rpi_skill%/*}"
printf '%s\n' '---' 'name: "rpi-other"' 'description: "Extra framework skill"' '---' > "$fixture/$extra_rpi_skill"
run_case 1 "[RPI-SKILL-NAME] $extra_rpi_skill:2: name \"rpi-other\" does not match directory \"rpi-extra\""
start_case additional-rpi-skill-blank-description
mkdir -p "$fixture/${extra_rpi_skill%/*}"
printf '%s\n' '---' 'name: "rpi-extra"' 'description: ""' '---' > "$fixture/$extra_rpi_skill"
run_case 1 "[RPI-SKILL-DESCRIPTION] $extra_rpi_skill:3: description must not be empty"
start_case accumulate-task-and-skill-errors
edit_line "$yaml" 3 'type: change'
edit_line "$skill_file" 3 'description: Fixture skill'
run_case 1 "[RPI-FLAT-SYNTAX] $skill_rel:3: value for \"description\" must be double-quoted" \
	"[RPI-FLAT-SYNTAX] $yaml_rel:3: value for \"type\" must be double-quoted"

# ---------------------------------------------------------------------------
# Rule coverage gate. The rules are the IDs that occur in the checker; the
# documented rules are the IDs that start a bullet in CHECKER.md.
# ---------------------------------------------------------------------------
checker_reference=$repo/.agents/rpi/CHECKER.md
gate_failures=0
gate_fail() {
	printf 'coverage: %s\n' "$1" >&2
	gate_failures=$((gate_failures + 1))
}
grep -oE "$rule_pattern" "$checker" | LC_ALL=C sort -u > "$suite/rules-enforced"
grep -E '^- `RPI-' "$checker_reference" | sed 's/^- `\([^`]*\)`.*/\1/' | LC_ALL=C sort -u > "$suite/rules-documented"
LC_ALL=C sort -u "$covered_fail" > "$suite/rules-failing"
LC_ALL=C sort -u "$covered_pass" > "$suite/rules-passing"
LC_ALL=C sort -u "$covered_fail" "$covered_pass" > "$suite/rules-tested"
rules=$(wc -l < "$suite/rules-enforced" | tr -d ' ')
[ "$rules" -gt 0 ] || gate_fail "no rule IDs found in scripts/rpi-check.sh"
# Print one line per ID in $1 that is not in $2.
missing_from() { LC_ALL=C comm -23 "$suite/$1" "$suite/$2"; }
for rule in $(missing_from rules-enforced rules-documented); do
	gate_fail "$rule is enforced by scripts/rpi-check.sh but not documented in .agents/rpi/CHECKER.md"
done
for rule in $(missing_from rules-documented rules-enforced); do
	gate_fail "$rule is documented in .agents/rpi/CHECKER.md but not enforced by scripts/rpi-check.sh"
done
for rule in $(missing_from rules-enforced rules-failing); do
	gate_fail "$rule has no failing case"
done
for rule in $(missing_from rules-enforced rules-passing); do
	gate_fail "$rule has no passing case (tag a run_case 0 with it)"
done
for rule in $(missing_from rules-tested rules-enforced); do
	gate_fail "$rule is named by a test case but not enforced by scripts/rpi-check.sh"
done

# ---------------------------------------------------------------------------
# Framework-owned pre-push hook tests in isolated temporary git repositories.
# ---------------------------------------------------------------------------
hook_cases=0
hook_failures=0

run_hook_case() {
	hc_name=$1
	hc_shell=$2
	hc_repo=$3
	hc_expected=$4
	hc_stdin=$5
	hc_pattern=$6
	hook_cases=$((hook_cases + 1))
	hc_out=$suite/hook-out
	hc_status=0
	(cd "$hc_repo" && printf '%s\n' "$hc_stdin" | "$hc_shell" "$repo/.agents/rpi/hooks/pre-push") >"$hc_out" 2>&1 || hc_status=$?
	if [ "$hc_status" -ne "$hc_expected" ]; then
		printf 'FAIL [%s/%s]: expected exit %s, got %s\n' "$hc_shell" "$hc_name" "$hc_expected" "$hc_status" >&2
		cat "$hc_out" >&2
		hook_failures=$((hook_failures + 1))
		return 0
	fi
	if [ -n "$hc_pattern" ] && ! grep -Fq -- "$hc_pattern" "$hc_out"; then
		printf 'FAIL [%s/%s]: output missing "%s"\n' "$hc_shell" "$hc_name" "$hc_pattern" >&2
		cat "$hc_out" >&2
		hook_failures=$((hook_failures + 1))
	fi
}

make_hook_repo() {
	mh_dir=$1
	mh_base=$2
	mh_check_exit=$3
	mkdir -p "$mh_dir/scripts"
	git init -q "$mh_dir"
	if [ -n "$mh_base" ]; then
		git -C "$mh_dir" remote add origin "https://example.invalid/repo.git"
		init_oid=$(GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid \
			GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid \
			git -C "$mh_dir" commit-tree -m init "$(git -C "$mh_dir" mktree </dev/null)")
		git -C "$mh_dir" update-ref "refs/remotes/origin/$mh_base" "$init_oid"
		git -C "$mh_dir" symbolic-ref refs/remotes/origin/HEAD "refs/remotes/origin/$mh_base"
	fi
	cat > "$mh_dir/scripts/rpi-check.sh" <<EOF
#!/bin/sh
echo "stub-rpi-check exit=$mh_check_exit"
exit $mh_check_exit
EOF
	chmod +x "$mh_dir/scripts/rpi-check.sh"
}

zero_oid=0000000000000000000000000000000000000000
fake_oid=1111111111111111111111111111111111111111

for hc_sh in sh dash; do
	hr_pass=$suite/hook-pass-$hc_sh
	make_hook_repo "$hr_pass" main 0
	run_hook_case block-base-push "$hc_sh" "$hr_pass" 1 \
		"refs/heads/main $fake_oid refs/heads/main $fake_oid" \
		'direct pushes to base branch "main" are blocked'
	run_hook_case block-base-delete "$hc_sh" "$hr_pass" 1 \
		"(delete) $zero_oid refs/heads/main $fake_oid" \
		'direct pushes to base branch "main" are blocked'
	run_hook_case allow-task-push "$hc_sh" "$hr_pass" 0 \
		"refs/heads/task/1 $fake_oid refs/heads/task/1 $zero_oid" \
		'stub-rpi-check exit=0'

	hr_projfail=$suite/hook-projfail-$hc_sh
	make_hook_repo "$hr_projfail" main 0
	printf '#!/bin/sh\necho "stub-project-check exit=1"\nexit 1\n' > "$hr_projfail/scripts/check.sh"
	chmod +x "$hr_projfail/scripts/check.sh"
	run_hook_case allow-task-push-when-project-check-fails "$hc_sh" "$hr_projfail" 0 \
		"refs/heads/task/1 $fake_oid refs/heads/task/1 $zero_oid" \
		'stub-rpi-check exit=0'

	hr_missing=$suite/hook-missing-$hc_sh
	make_hook_repo "$hr_missing" main 0
	rm "$hr_missing/scripts/rpi-check.sh"
	run_hook_case fail-closed-missing-rpi-check "$hc_sh" "$hr_missing" 1 \
		"refs/heads/task/1 $fake_oid refs/heads/task/1 $zero_oid" \
		'missing'

	hr_fail=$suite/hook-fail-$hc_sh
	make_hook_repo "$hr_fail" main 1
	run_hook_case block-failing-check "$hc_sh" "$hr_fail" 1 \
		"refs/heads/task/1 $fake_oid refs/heads/task/1 $zero_oid" \
		'stub-rpi-check exit=1'

	hr_trunk=$suite/hook-trunk-$hc_sh
	make_hook_repo "$hr_trunk" trunk 0
	run_hook_case block-non-main-base "$hc_sh" "$hr_trunk" 1 \
		"refs/heads/trunk $fake_oid refs/heads/trunk $fake_oid" \
		'direct pushes to base branch "trunk" are blocked'
	run_hook_case allow-main-when-base-is-trunk "$hc_sh" "$hr_trunk" 0 \
		"refs/heads/main $fake_oid refs/heads/main $zero_oid" \
		'stub-rpi-check exit=0'

	hr_nobase=$suite/hook-nobase-$hc_sh
	make_hook_repo "$hr_nobase" '' 0
	run_hook_case fail-closed-no-base "$hc_sh" "$hr_nobase" 1 \
		"refs/heads/task/1 $fake_oid refs/heads/task/1 $zero_oid" \
		'could not resolve remote base branch'
done

if [ "$failures" -ne 0 ] || [ "$harness_errors" -ne 0 ] || [ "$gate_failures" -ne 0 ] || [ "$hook_failures" -ne 0 ]; then
	printf 'test-rpi-check: %s of %s case/shell runs failed; %s malformed cases; %s coverage failures; %s of %s hook runs failed\n' \
		"$failures" "$((cases * 2))" "$harness_errors" "$gate_failures" "$hook_failures" "$hook_cases" >&2
	exit 1
fi
printf 'test-rpi-check: %s cases passed under sh and dash (%s runs); %s rules covered by failing and passing cases; %s hook runs passed\n' \
	"$cases" "$((cases * 2))" "$rules" "$hook_cases"
