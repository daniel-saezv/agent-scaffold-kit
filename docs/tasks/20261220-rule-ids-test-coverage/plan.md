# Plan: Stable rule IDs and enforced test coverage for rpi-check.sh

## Goal

Every rule that `scripts/rpi-check.sh` enforces gets a stable ID. The ID is documented in `.agents/rpi/WORKFLOW.md` section 3 and printed with every diagnostic. `scripts/test-rpi-check.sh` exits 1 if any rule lacks at least one failing case or at least one passing case, or if the checker and the workflow disagree about which rules exist. This is a dedicated workflow task, so framework-owned paths may change.

Design decisions. These are the recommended answers to the open questions in `research.md`. They stand unless the human changes them before approving:

- **ID format:** `RPI-` followed by uppercase letters and digits joined by single hyphens, using a mnemonic name (for example `RPI-SKILL-NAME`). An ID is never renamed or reused. A retired ID moves to a `Retired rule IDs:` line in section 3. That line now reads `Retired rule IDs: none.`
- **Diagnostic format:** `FAIL: [<ID>] <path>[:<line>]: <message>`. Messages, paths, line numbers, diagnostic order, the final `rpi-check: OK` / `rpi-check: FAIL` lines, and exit codes stay the same.
- **Granularity:** one ID per independently checked condition. Bundled bullets in section 3 are split so that each bullet holds exactly one rule and starts with its ID. All `FLAT_AWK` syntax errors share `RPI-FLAT-SYNTAX`. The rules for the template `task.yaml` reuse `RPI-FLAT-SYNTAX` and `RPI-TASK-SCHEMA`, because the template's other values are not checked.
- **Unenforced statements:** these get no ID and are worded as notes outside the ID'd bullets:
  - "criterion IDs are never reused after approval", which is already stated in section 7;
  - the implement-attribution overwrite;
  - "the current phase's attribution may be blank or filled";
  - "the `Overall verdict:` value is not checked".
- **Dead code:** remove the unreachable missing-file branch in `check_skill` (`scripts/rpi-check.sh:498-501`).
- **Passing cases:** a passing case is a `run_case 0` that names the rule IDs it exercises. The untouched `baseline` case names none. Where no targeted passing case exists today, add one.
- **Version:** `.agents/rpi/VERSION` stays `0.1.0`.

Delivery branch: `claude/awesome-fermat-r7t6go` (this session's branch, recorded as `task_branch`), targeting `main` through a draft pull request.

### Rule IDs (40)

| ID | Rule (from `.agents/rpi/WORKFLOW.md` section 3) | Failing case(s) | Passing case(s) |
|---|---|---|---|
| `RPI-SCAFFOLD-FILES` | Required files and `docs/tasks/_template/` exist | `missing-scaffold-*`, `missing-skill-*`, `missing-template-*`, `missing-template-directory` | new `extra-template-file` |
| `RPI-HOOK-EXECUTABLE` | `.agents/rpi/hooks/pre-push` is executable | `non-executable-pre-push` | new `pre-push-owner-executable` |
| `RPI-SKILL-FRONTMATTER` | `SKILL.md` starts with `---` on line 1 and has a closing `---` | `skill-missing-frontmatter`, `unclosed-skill-frontmatter`, new `skill-empty-file` | `bom-and-crlf`, `additional-skill` |
| `RPI-SKILL-NAME` | `name` exists and equals the folder name | `skill-missing-name`, `skill-name-mismatch` | `additional-skill` |
| `RPI-SKILL-DESCRIPTION` | `description` exists and is nonblank | `skill-missing-description`, `skill-blank-description` | `additional-skill` |
| `RPI-FLAT-SYNTAX` | Flat subset syntax (task, template, skill frontmatter) | quoting and syntax cases, `unquoted-skill-metadata`, `template-unquoted-state`, new `line-start-anchor` | `comments-and-blank-lines`, `bom-and-crlf` |
| `RPI-TASK-SCHEMA` | Supported `schema` and exactly its keys (task and template) | `omitted-schema`, `unsupported-schema`, `missing-required-key`, `unknown-key`, `template-*-key`, `template-unsupported-schema` | `template-values-unchecked`, new `reordered-keys` |
| `RPI-TASK-STATE-FILE` | Each non-hidden task folder has `task.yaml` | `missing-state` | `hidden-task-directory` |
| `RPI-TASK-FOLDER-NAME` | Folder named `YYYYMMDD-slug` with a valid date | `invalid-id-*` | new `valid-folder-name` |
| `RPI-TASK-ID` | `id` equals the folder name | `mismatched-id` | new `valid-folder-name` |
| `RPI-MD-FRONTMATTER` | No task or template `.md` starts with `---` | `frontmatter-*`, `bom-markdown-frontmatter`, `additional-markdown-frontmatter` | new `markdown-rule-after-first-line` |
| `RPI-PLACEHOLDER` | No `<...>` segment in real task state | `real-task-placeholder`, `embedded-placeholder` | `template-values-unchecked`, new `angle-brackets-without-segment` |
| `RPI-TYPE` | `type` in `change \| trivial \| spike \| epic` | `invalid-profile-*` | `profile-*` |
| `RPI-LIFECYCLE` | Valid `status`, `phase`, and phase/status pair | `invalid-status-*`, `invalid-phase`, `verified-implement`, `approved-plan` | `research-draft`, `plan-draft`, `implement-approved`, `verify-approved` |
| `RPI-DATES` | `updated` and nonblank `approved_at` are valid dates | `invalid-updated-*`, `invalid-approval-date` | new `leap-day-dates` |
| `RPI-BRANCHES` | `base_branch` and `task_branch` nonblank | `blank-base_branch`, `blank-task_branch` | new `free-form-task-branch` |
| `RPI-APPROVAL-REQUIRED` | `approved_by`, `approved_at`, `pull_request` nonblank once approved | `blank-approved_by`, `blank-approved_at`, `blank-pull_request` | `plan-draft` (blank `pull_request` while draft) |
| `RPI-DRAFT-UNAPPROVED` | `approved_by` and `approved_at` blank while draft | `stale-approved_by`, `stale-approved_at` | new `draft-with-pull-request` |
| `RPI-APPROVER-FORMAT` | `approved_by` is `"<user> (<where approved>)"` | `approval-format-*` | new `approval-format-valid` |
| `RPI-ATTRIBUTION-COMPLETED` | Attribution filled for completed phases and `verify` once verified | `completed-*-blank-*` | `current-phase-blank` |
| `RPI-ATTRIBUTION-PENDING` | Attribution blank for later or skipped phases | `later-*-filled-*`, `skipped-*-filled-*` | `implement-approved` (current phase filled), `trivial-research-skip` |
| `RPI-SKIP-TRIVIAL` | Skip reasons only for `trivial` | `*-research-skip`, `*-verify-skip` | `trivial-research-skip`, `trivial-verify-skip` |
| `RPI-SKIP-RESEARCH-PHASE` | Research not skipped while `phase` is `research` | `research-skip-during-research` | `trivial-research-skip` |
| `RPI-SKIP-RESEARCH-LINE` | Skipped research needs `Research: skipped - <reason>` in `plan.md` | `research-skip-line-*` | `trivial-research-skip` |
| `RPI-DOC-RESEARCH` | `research.md` required unless research skipped | `missing-research` | `trivial-research-skip` |
| `RPI-DOC-PLAN` | `plan.md` required from `plan` on | `missing-plan`, `orphan-report` | `research-draft` |
| `RPI-DOC-LOG` | `log.md` required from `implement` on | `missing-log` | `plan-draft` |
| `RPI-DOC-VERIFY` | `verify.md` required in `verify` unless skipped | `missing-report` | `trivial-verify-skip` |
| `RPI-VERIFY-PHASE-ONLY` | `verify.md` only in the `verify` phase | `report-before-verify` | `verify-approved` |
| `RPI-VERIFY-SKIP-EXCLUSIVE` | `verify.md` cannot coexist with `verify_skipped_reason` | `trivial-skip-with-report` | `trivial-verify-skip` |
| `RPI-VERIFY-NEEDS-PLAN` | `verify.md` requires `plan.md` | `orphan-report` | `verify-approved` |
| `RPI-AC-FORMAT` | `- AC-` lines in the section are `- AC-N: <text>` | `criterion-*` | `criterion-section-boundary-*`, `text-around-criteria` |
| `RPI-AC-UNIQUE` | Criterion IDs unique in `plan.md` | `duplicate-criterion` | `criterion-section-boundary-*` |
| `RPI-AC-REQUIRED` | Approved or verified plan has at least one criterion | `approved-plan-without-criteria` | `draft-plan-without-criteria` |
| `RPI-REPORT-IMPLEMENTED-BY` | Exactly one nonblank `Implemented by:` line before the table | `missing-implemented-by`, `blank-implemented-by`, `duplicate-implemented-by`, `implemented-by-only-after-table` | `implemented-by-multiple-pairs` |
| `RPI-REPORT-TABLE` | Evidence table header and separator row | `missing-report-header`, `report-separator-*` | `report-table-whitespace`, `first-matching-report-table` |
| `RPI-REPORT-ROW` | 4 cells, `AC-N` ID, nonblank Method and Evidence, Result `PASS` or `FAIL` | `extra-report-cell`, `invalid-report-ac-id`, `blank-report-*`, `unknown-result`, `invalid-report-verified` | `pass-with-fail-in-other-cells`, `approved-result-fail` |
| `RPI-REPORT-COVERAGE` | One row per defined criterion, none undefined | `missing-ac-row`, `duplicate-ac-row`, `extra-ac-row`, `ac-only-in-evidence`, `report-separator-*`, `extra-report-cell`, `invalid-report-ac-id` | `first-matching-report-table` |
| `RPI-REPORT-VERDICT` | `Overall verdict:` line after the table | `missing-report-verdict`, `verdict-before-table` | `verdict-content-unchecked` |
| `RPI-VERIFIED-PASS` | `verified` needs a valid all-`PASS` report or a valid trivial skip | `verified-result-fail`, `invalid-report-verified`, `verified-implement` | `trivial-verify-skip`, `pass-with-fail-in-other-cells` |

The case lists name the cases that are expected to cover each rule. The harness's coverage gate is the authority: Implement may tag passing cases differently, as long as every rule ends up with a targeted failing and passing case.

## Overlapping work

none. Rechecked at plan time: `gh api repos/daniel-saezv/agent-scaffold-kit/pulls?state=open` returned no pull requests, `origin/main` is still `9c7dceb` (the research base), and every other `docs/tasks/` folder is `verify` / `verified`.

Planned paths:
- `.agents/rpi/WORKFLOW.md`, `scripts/rpi-check.sh`, and `scripts/test-rpi-check.sh`, which are framework-owned and allowed because this is a dedicated workflow task;
- `docs/DEVELOPMENT.md`, the kit's own contributor notes, which are not exported.

## Work items

1. **Document the rule IDs.** Files: `.agents/rpi/WORKFLOW.md`.
   - In section 3 "Rules enforced by `scripts/rpi-check.sh`", split bundled bullets so that each bullet is one rule, and start each with its ID in backticks, using the 40 IDs in the table above.
   - Add a short paragraph on the ID format, the diagnostic format `FAIL: [<ID>] <path>[:<line>]: <message>`, and stability (never renamed or reused), followed by the line `Retired rule IDs: none.`
   - Reword the unenforced statements listed in the Goal as notes without an ID.
   - **AC-1.**
2. **Tag every checker diagnostic.** Files: `scripts/rpi-check.sh`.
   - `fail` takes the rule ID as its first argument and prints `FAIL: [<ID>] <message>`.
   - `FLAT_AWK` and `AC_AWK` error records gain an ID field, and their readers print it.
   - Update the header comment without writing a literal ID.
   - Remove the unreachable branch in `check_skill`.
   - Depends on WI-1 for the ID list.
   - **AC-2.**
3. **Coverage gate and cases in the harness.** Files: `scripts/test-rpi-check.sh`.
   - Prefix every expected diagnostic with its `[<ID>] `.
   - `run_case 0` accepts rule IDs as tags. `run_case` rejects an expected diagnostic without an ID prefix and a malformed tag.
   - `run_case` records the failing and passing IDs of each case that matched under both shells.
   - Add the new cases named in the table. After all cases, run a coverage gate that compares three sets: the IDs found in `scripts/rpi-check.sh`, the IDs documented in `.agents/rpi/WORKFLOW.md` section 3 (excluding the `Retired rule IDs:` line), and the covered IDs. The gate exits 1 and names each violation.
   - Report the rule count in the success summary.
   - Depends on WI-1 and WI-2.
   - **AC-3, AC-4, AC-5.**
4. **Contributor note.** Files: `docs/DEVELOPMENT.md`. State that a new checker rule needs a new ID in the checker and in `WORKFLOW.md` section 3, plus at least one failing and one tagged passing case, and that the harness enforces this. **AC-6.**

AC-7 (scope and checks) applies to all work items.

## Acceptance criteria

- AC-3: `scripts/test-rpi-check.sh`:
  - requires every expected diagnostic of a failing case to start with `[<ID>] `;
  - accepts rule-ID tags only on `run_case 0`;
  - credits a rule as failing-covered or passing-covered only from a case that matched under both `sh` and `dash`.
  After all cases, the harness exits 1 and prints the offending rule ID for each of these:
  - a rule in the checker with no failing case;
  - a rule in the checker with no tagged passing case;
  - an ID in the checker but not documented in `WORKFLOW.md` section 3;
  - an ID documented there but not in the checker;
  - a tag or expected diagnostic naming an ID that is not in the checker.
  On success, its summary line reports the number of rules covered.
- AC-4: The harness has the new cases named in the table, at least `skill-empty-file`, `line-start-anchor`, `extra-template-file`, `pre-push-owner-executable`, `reordered-keys`, `valid-folder-name`, `markdown-rule-after-first-line`, `angle-brackets-without-segment`, `leap-day-dates`, `free-form-task-branch`, `draft-with-pull-request`, and `approval-format-valid`. The `baseline` case carries no tag. `sh scripts/test-rpi-check.sh` and `dash scripts/test-rpi-check.sh` both exit 0 and report 40 rules covered.
- AC-5: The gate fails when it should. Each mutation below is made in a temporary copy of the repository, and running the copy's `sh scripts/test-rpi-check.sh` exits 1 with the stated rule ID in its output:
  - (a) removing every passing tag of `RPI-HOOK-EXECUTABLE` reports it as lacking a passing case;
  - (b) adding a `fail RPI-EXAMPLE-RULE ...` call to the checker copy and documenting `RPI-EXAMPLE-RULE` in the `WORKFLOW.md` copy, without adding cases, reports it as lacking both a failing and a passing case;
  - (c) adding that checker call without documenting it reports `RPI-EXAMPLE-RULE` as undocumented;
  - (d) documenting `RPI-EXAMPLE-RULE` in `WORKFLOW.md` without a checker call reports it as not enforced.
- AC-6: `docs/DEVELOPMENT.md` states that adding a checker rule requires a new ID in `scripts/rpi-check.sh` and in `.agents/rpi/WORKFLOW.md` section 3, plus at least one failing and one tagged passing case in `scripts/test-rpi-check.sh`, and that the harness fails otherwise.
- AC-7: All of the following hold:
  - `.agents/rpi/VERSION` is still `0.1.0`;
  - the diff against `main` touches only `.agents/rpi/WORKFLOW.md`, `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`, `docs/DEVELOPMENT.md`, and `docs/tasks/20261220-rule-ids-test-coverage/`;
  - `sh` and `dash` runs of `scripts/check.sh`, `scripts/test-rpi-check.sh`, `scripts/test-install.sh`, and `scripts/test-upgrade.sh` all exit 0.
- AC-8: In `.agents/rpi/WORKFLOW.md` section 3 "Rules enforced by `scripts/rpi-check.sh`":
  - every bullet that states an enforced rule starts with exactly one ID in backticks;
  - the set of IDs matching `RPI-[A-Z0-9]+(-[A-Z0-9]+)*` in the section, outside the `Retired rule IDs:` line, is exactly the 40 IDs in this plan's table, each appearing once at a bullet start;
  - the section states the ID format and that IDs are never renamed or reused;
  - it states the diagnostic format as `FAIL: [<ID>] <diagnostic>`, where `<diagnostic>` is the checker's diagnostic text (usually `<path>[:<line>]: <message>`), and does not claim that every diagnostic starts with a path;
  - it contains the line `Retired rule IDs: none.`;
  - the four unenforced statements named in the Goal carry no ID.
- AC-9: In `scripts/rpi-check.sh`:
  - every diagnostic it prints is `FAIL: [<ID>] ` followed by the same diagnostic text that the checker on `origin/main` printed for the same fixture;
  - its header comment describes the format as `FAIL: [<rule ID>] <diagnostic>` without claiming that every diagnostic starts with a path, and contains no literal ID;
  - the set of distinct IDs matching `RPI-[A-Z0-9]+(-[A-Z0-9]+)*` in the file equals the 40 IDs in AC-8;
  - the unreachable missing-file branch of `check_skill` is gone;
  - apart from the added prefix, the diagnostic messages, their order, the final status line, and the exit codes for the existing cases are unchanged (the existing cases pass with only the `[<ID>] ` prefixes and tags added to their expectations).

## Risks and out of scope

- **Visible output change:** adopters who grep diagnostics will see a `[<ID>] ` prefix. Exit codes and the rest of each line are unchanged, and `scripts/check.sh` and the `pre-push` hook use only exit codes.
- **Coverage is not correctness:** the gate guarantees that each rule has a matching failing and passing case. It cannot prove that the cases are good boundaries. Reviewers still judge the cases.
- **Grep-based ID discovery:** any `RPI-...` token in `scripts/rpi-check.sh` counts as an enforced rule. Comments must not contain literal IDs, which WI-2 handles. In return, a new `fail` call cannot hide from the gate.
- **Large mechanical diff in the harness:** about 190 expectations gain a prefix. Running the harness under both shells catches mistakes.
- **Out of scope:** a version bump; changes to seeds, `README.md`, the skills, the template, and the `pre-push` hook tests; IDs for `scripts/install.sh` and `scripts/upgrade.sh` diagnostics; and rewriting earlier task records.

## Self-review

- **Dependencies:** PASS. WI-2 uses the IDs fixed in WI-1. WI-3 depends on WI-1 (documented IDs) and WI-2 (diagnostic prefixes). WI-4 describes the finished gate and comes last. No work item depends on a later one.
- **Non-circular ACs:** PASS. AC-1, AC-2, and AC-6 are checked by reading files and by grep. AC-3 and AC-4 are checked by reading the harness and running it. AC-5 by mutating temporary copies. AC-7 by the diff, `VERSION`, and exit codes. None depends on the Verify phase or on the pull request becoming ready.
- **Coverage (per requirement):** PASS.
  - WI-1: split bullets with IDs -> AC-1; format, diagnostic, and stability paragraph -> AC-1; `Retired rule IDs: none.` -> AC-1; unenforced statements without IDs -> AC-1; only the planned file -> AC-7.
  - WI-2: `fail` with ID and prefixed output -> AC-2; awk records with IDs -> AC-2; no literal ID in comments -> AC-2 (the ID set equals 40, so a stray comment ID would break it); dead branch removed -> AC-2; only the planned file -> AC-7.
  - WI-3: prefixed expectations -> AC-3, AC-4; tags on `run_case 0` -> AC-3; validation of prefixes and tags -> AC-3; credit only on matched runs -> AC-3; new cases -> AC-4; three-way gate with named violations -> AC-3, AC-5; rule count in the summary -> AC-3, AC-4.
  - WI-4: contributor note -> AC-6.
  - Every AC is covered: AC-1 by WI-1, AC-2 by WI-2, AC-3 to AC-5 by WI-3, AC-6 by WI-4, and AC-7 by all.
- **Consistency:** PASS. All 21 pairs of the 7 ACs were checked, and each AC against the work items and the Goal decisions. No conflicts were found.
  - AC-1 and AC-2 require the same 40-ID set.
  - AC-3's "tags only on `run_case 0`" matches the Goal's definition of a passing case.
  - AC-4's untagged `baseline` matches the Goal.
  - AC-5's mutations happen only in temporary copies, so they do not conflict with AC-7's diff scope.
  - AC-2's "messages unchanged except the prefix" is consistent with WI-3 adding prefixes to the expectations, and with AC-4 adding new cases, because new cases are not existing cases.
  - AC-7's file list matches the files the work items name, and the Goal keeps `VERSION`.
- **Amendment:** not applicable, because the plan has not been approved.
- **Size:** 4 work items, 4 distinct repository files (plus the task folder), 7 acceptance criteria. PASS: one session. The harness diff is large but mechanical.

## Amendments

### 2026-12-20: diagnostic format covers message-first diagnostics

Trigger: the first Verify run failed AC-2 (evidence preserved in `log.md`). Five scaffold diagnostics are message-first: `missing required file: <path>`, `not executable: <path>`, and `missing directory: <path>` (`scripts/rpi-check.sh:315`, `:538`, `:541`, `:545`, `:556`). AC-2 required every diagnostic to be `<path>[:<line>]: <message>` and also required the messages to stay unchanged, so it could not be met. AC-1 and work item 1 state the same path-first format for the documentation.

Resolution: keep every message unchanged and document the prefix as `FAIL: [<ID>] <diagnostic>`, where `<diagnostic>` is the checker's existing text (usually `<path>[:<line>]: <message>`). The five messages are not reworded.

- **Retired:** AC-1 (replaced by AC-8) and AC-2 (replaced by AC-9). Both required the path-first format for every diagnostic, which the unchanged messages cannot satisfy.
- **Added:**
  - AC-8: AC-1 with the corrected format statement;
  - AC-9: AC-2 with the corrected format statement, plus a requirement on the checker's header comment.
- **Overrides of the approved body:**
  - Goal, "Diagnostic format": read `FAIL: [<ID>] <diagnostic>`, where `<diagnostic>` is the existing text, usually `<path>[:<line>]: <message>`.
  - Work item 1: the paragraph states the diagnostic format as in the Goal override. The work item satisfies AC-8 instead of AC-1.
  - Work item 2: the header comment describes the format as `FAIL: [<rule ID>] <diagnostic>`. The work item satisfies AC-9 instead of AC-2.
  - Self-review, Coverage and Consistency: AC-1 reads as AC-8 and AC-2 as AC-9.
  - Unchanged: the rule ID table, work items 3 and 4, AC-3 to AC-7, and the Risks section.
- **Files affected:** the planned files of work items 1 and 2: `.agents/rpi/WORKFLOW.md` (one sentence, at line 54) and `scripts/rpi-check.sh` (the header comment). No new files; the AC-7 file list is unchanged.

#### Self-review

- **Amendment:** PASS.
  - (a) `git diff 47bade9 -- docs/tasks/20261220-rule-ids-test-coverage/plan.md` shows changes only inside `## Acceptance criteria` and `## Amendments`. `47bade9` is the plan commit that was approved; `plan.md` did not change between it and the approval.
  - (b) `## Acceptance criteria` is the approved set {AC-1 to AC-7}, minus the retired {AC-1, AC-2}, plus the added {AC-8, AC-9}. No ID is reused.
  - (c) Every overridden part is named above: the Goal "Diagnostic format" bullet, work items 1 and 2, and the Self-review references. Work items 1 and 2 name the retired AC-1 and AC-2, and both are overridden here. Work items 3 and 4 name only current ACs (AC-3 to AC-6), and the closing AC-7 line is current.
  - (d) Coverage and Consistency were rerun on the amended plan; the results follow.
- **Coverage (amended):** PASS.
  - WI-1: IDs and split bullets -> AC-8; format, stability, and diagnostic paragraph -> AC-8; `Retired rule IDs: none.` -> AC-8; unenforced notes -> AC-8; scope -> AC-7.
  - WI-2: prefixed output with unchanged text -> AC-9; awk records -> AC-9; header comment without literal IDs -> AC-9; dead branch -> AC-9; scope -> AC-7.
  - WI-3 and WI-4 are unchanged (AC-3 to AC-6).
  - Every current AC is covered: AC-3 to AC-5 by WI-3, AC-6 by WI-4, AC-7 by all, AC-8 by WI-1, and AC-9 by WI-2.
- **Consistency (amended):** PASS. All 21 pairs of the 7 current ACs (AC-3 to AC-9) were checked, and each AC against the work items and the Goal with its override. No conflicts were found.
  - AC-9's "same text as on `origin/main`" and "messages unchanged" agree, because both allow only the prefix to be added.
  - AC-8 and AC-9 describe the same format.
  - AC-8 and AC-9 require the same 40-ID set.
  - AC-3's requirement that every expected diagnostic starts with `[<ID>] ` is compatible with message-first diagnostics.
  - AC-7's file list covers the two files the amendment touches.
- **Size:** 4 work items, 4 files, 7 current ACs. PASS: the remaining work is two one-line edits plus reverification.
