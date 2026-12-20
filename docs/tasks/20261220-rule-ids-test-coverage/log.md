# Log: Stable rule IDs and enforced test coverage for rpi-check.sh

## Entries

### 2026-12-20

- Round: plan round 1 (initial plan).
- Planned by: claude-code / claude-opus-5-5
- Preflight: working tree clean on `claude/awesome-fermat-r7t6go`; `origin/main` at `9c7dceb`; no open pull requests.
- Actions: wrote `plan.md` with 40 rule IDs, 4 work items, and 7 acceptance criteria. The open questions in `research.md` are resolved with the recommended answers, recorded as design decisions in `## Goal`; the human can change them before approval.
- Self-review: Dependencies PASS; Non-circular PASS; Coverage PASS (4 work items mapped); Consistency PASS (21 pairs of 7 ACs, no conflicts); Amendment not applicable; Size 4 work items / 4 files / 7 ACs, PASS.
- Check results: `sh scripts/check.sh` exits 0.

### 2026-12-20 (approval)

- Approval: the human replied "Approve plan.md" in chat, answering the question "Do you approve `docs/tasks/20261220-rule-ids-test-coverage/plan.md` as written?". Recorded as `approved_by: "daniel-saezv (chat)"`, `approved_at: "2026-12-20"`.
- Sync: `origin/main` is still `9c7dceb`, the base of the task branch; no merge needed.

### 2026-12-20 (work item 1)

- Work item: 1 (AC-1)
- Implemented by: claude-code / claude-opus-5-5
- Preflight: working tree clean apart from the approval edits; `origin/main` still `9c7dceb`.
- Actions: rewrote `.agents/rpi/WORKFLOW.md` section 3 "Rules enforced by `scripts/rpi-check.sh`":
  - added a paragraph on the ID format, the diagnostic format, stability, and what the harness enforces, followed by `Retired rule IDs: none.`;
  - added a "Syntax and schema" group for `RPI-FLAT-SYNTAX` and `RPI-TASK-SCHEMA`;
  - split the bundled bullets (folder name and `id`, `plan.md` and `log.md`, the four `verify.md` conditions, criterion uniqueness and the minimum count, the skill frontmatter rules);
  - started each rule bullet with its ID (40 in total);
  - turned the four unenforced statements into "Note:" bullets without an ID.
- Deviations: none.
- Check results: `sh scripts/check.sh` exits 0.

### 2026-12-20 (work items 2 and 3)

- Work item: 2 (AC-2), 3 (AC-3, AC-4, AC-5)
- Implemented by: claude-code / claude-opus-5-5
- Preflight: as above.
- Actions:
  - `scripts/rpi-check.sh`:
    - `fail` takes the rule ID first and prints `FAIL: [<ID>] ...`;
    - `FLAT_AWK` records are `E<TAB>line<TAB>ID<TAB>message` (`RPI-FLAT-SYNTAX` by default, `RPI-SKILL-FRONTMATTER` for the missing, unclosed, and empty frontmatter errors);
    - `AC_AWK` records are `E<TAB>path<TAB>line<TAB>ID<TAB>message`;
    - every shell `fail` call is tagged, and the header comments are updated without literal IDs;
    - removed the unreachable missing-file branch of `check_skill`.
  - `scripts/test-rpi-check.sh`:
    - every expected diagnostic is prefixed with `[<ID>] `;
    - `run_case` validates the prefixes and the `run_case 0` tags, and credits the IDs only when the case matched under both shells;
    - 22 existing passing cases are tagged;
    - added 13 cases: `line-start-anchor`, `reordered-keys`, `valid-folder-name`, `leap-day-dates`, `angle-brackets-without-segment`, `free-form-task-branch`, `markdown-rule-after-first-line`, `approval-format-valid-*` (2), `draft-with-pull-request`, `pre-push-owner-executable`, `extra-template-file`, `skill-empty-file`;
    - added the coverage gate after the cases, and the rule count to the summary.
- Deviations:
  - WI-2 and WI-3 are committed together, so that `scripts/test-rpi-check.sh` passes at every commit.
  - The plan names one `approval-format-valid` case. It is a loop of two cases named `approval-format-valid-jane.doe_2` and `approval-format-valid-9user`.
- Check results:
  - Before the new cases, the 189 existing cases passed with only the `[<ID>] ` prefixes added, which shows that the messages are otherwise unchanged.
  - `sh` and `dash` `scripts/test-rpi-check.sh`: `202 cases passed under sh and dash (404 runs); 40 rules covered by failing and passing cases; 14 hook runs passed`.
  - Gate mutations in temporary copies (AC-5): each run reported the expected `coverage:` line, and a mutated run exits 1.
    - (a) untagging `RPI-HOOK-EXECUTABLE` reports no passing case;
    - (b) a documented, untested `RPI-EXAMPLE-RULE` reports no failing and no passing case;
    - (c) the same rule undocumented reports "not documented";
    - (d) documented only reports "not enforced";
    - a tag naming an unknown rule and a malformed tag are also reported.

### 2026-12-20 (work item 4)

- Work item: 4 (AC-6)
- Implemented by: claude-code / claude-opus-5-5
- Actions: added "Checker rule IDs" to `docs/DEVELOPMENT.md`.
- Deviations: none.
- Check results: `sh` and `dash` runs of `scripts/check.sh`, `scripts/test-rpi-check.sh`, `scripts/test-install.sh`, and `scripts/test-upgrade.sh` all exit 0. `.agents/rpi/VERSION` is `0.1.0`. `git diff --stat origin/main` lists only the planned files and the task folder.

Task is ready for Verify, preferably in another session.

### 2026-12-20 (verify, FAIL)

- Verifier: claude-code / claude-opus-5-5. Session: separate session (session_01TFPLz8ZUhwZTcz5VePUbSa) that did not implement the task, but it shares the tool and model with every implementing entry.
- Revision: 8f657ce verified; the failing report was committed in 9b71404 (informative references only).
- Route: plan. Task returns to `plan` / `draft`. Approval and the implement and verify attribution are cleared, and the pull request stays a draft.
- Reason: AC-2 cannot be met as written. Its first bullet requires every diagnostic to have the form `FAIL: [<ID>] <path>[:<line>]: <message>`. Five call sites print `<message>: <path>` instead:
  - `scripts/rpi-check.sh:315`, `:538`, and `:545` print `missing required file: <path>`;
  - `:541` prints `not executable: .agents/rpi/hooks/pre-push`;
  - `:556` prints `missing directory: docs/tasks/_template`.
  Its fourth bullet, and the Goal ("Messages ... stay the same"), require exactly these messages to stay unchanged. Changing the code would break one bullet to meet the other, so the plan is internally inconsistent. The same format claim is stated for "every diagnostic" in `.agents/rpi/WORKFLOW.md:54`. The next Plan round must amend this: either relax the documented format and AC-2 for these diagnostics, or allow them to be reworded to `<path>: <message>`.
- Evidence table from the failing report:

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Extracted section 3 of `.agents/rpi/WORKFLOW.md` (from "### Rules enforced by" to "## 4.") and compared its IDs with the plan table using grep, sort, and diff | 40 bullets start with exactly one backticked ID, and the set equals the 40 plan IDs. Outside the `Retired rule IDs:` line, the only other ID tokens are `RPI-FLAT-SYNTAX` and `RPI-TASK-SCHEMA`, inside the template "Note:" bullet. The ID format, the diagnostic format, and "never renamed or reused" are stated at `.agents/rpi/WORKFLOW.md:54`. `Retired rule IDs: none.` is at `.agents/rpi/WORKFLOW.md:56`. The four unenforced statements are "Note:" bullets without an ID (`.agents/rpi/WORKFLOW.md:97`, `:98`, `:121`, `:130`) | PASS |
| AC-2 | grep for distinct IDs in `scripts/rpi-check.sh`; read `check_skill`; stripped the `[<ID>] ` prefixes and `run_case 0` tags from the new harness and diffed it against main's harness; ran the checker on a broken copy of the repository | 40 distinct IDs, equal to the plan set. The `check_skill` missing-file branch is gone (`scripts/rpi-check.sh:498-524`, and its caller at :549 skips folders without `SKILL.md`). The prefix-stripped diff shows only the summary lines differ, so existing messages, order, and exit codes are unchanged. Not met: bullet 1 says every diagnostic has the form `FAIL: [<ID>] <path>[:<line>]: <message>`, but five call sites print `<message>: <path>`: `scripts/rpi-check.sh:315`, `:538`, and `:545` (`missing required file: <path>`), `:541` (`not executable: .agents/rpi/hooks/pre-push`), and `:556` (`missing directory: docs/tasks/_template`). Actual output: `FAIL: [RPI-HOOK-EXECUTABLE] not executable: .agents/rpi/hooks/pre-push`. Bullet 4 requires these messages unchanged, so the code cannot meet both bullets | FAIL |
| AC-3 | Read `run_case` and the gate (`scripts/test-rpi-check.sh:167-227`, `:775-807`); ran a temporary copy with three probe cases added before the gate | The probes reported `probe-malformed: malformed rule tag "bad-tag"`, `probe-noprefix: expected diagnostic lacks a "[<rule ID>] " prefix: ...`, and `coverage: RPI-NOT-REAL is named by a test case but not enforced by scripts/rpi-check.sh`, with exit 1. IDs are credited only when `case_matched` is 1 under both shells and the case is well formed (`:218-226`). Tags are read only in the `expected_exit 0` branch. The summary reports `40 rules covered`. The remaining gate violations are shown in AC-5 | PASS |
| AC-4 | grep for the new case names; ran `sh scripts/test-rpi-check.sh` and `dash scripts/test-rpi-check.sh` | All 12 named cases exist (`line-start-anchor` at `scripts/test-rpi-check.sh:291` through `bad_type_line`; `approval-format-valid-*` is a loop at `:525`). `baseline` is an untagged `run_case 0` (`:257-258`). Both shells exit 0: `202 cases passed under sh and dash (404 runs); 40 rules covered by failing and passing cases; 14 hook runs passed` | PASS |
| AC-5 | Ran four mutations, each in its own `git archive HEAD` copy in the scratchpad, then ran `sh scripts/test-rpi-check.sh` in each copy | (a) exit 1, `coverage: RPI-HOOK-EXECUTABLE has no passing case`. (b) exit 1, `RPI-EXAMPLE-RULE has no failing case` and `... has no passing case`. (c) exit 1, `RPI-EXAMPLE-RULE is enforced by scripts/rpi-check.sh but not documented`. (d) exit 1, `RPI-EXAMPLE-RULE is documented ... but not enforced` | PASS |
| AC-6 | Read the diff of `docs/DEVELOPMENT.md` | The "Checker rule IDs" section (`docs/DEVELOPMENT.md:45-53`) requires a new ID in the checker, a section 3 bullet, and failing plus tagged passing cases. It also states that the harness fails, naming the ID, otherwise | PASS |
| AC-7 | `cat .agents/rpi/VERSION`; `git diff --name-only origin/main...HEAD`; ran `sh` and `dash` on all four scripts | `VERSION` is `0.1.0`. The diff lists only the four planned files and the task folder. All eight runs exit 0: check `OK`, test-rpi-check as in AC-4, `test-install: OK (14 cases)`, `test-upgrade: OK (18 cases)` | PASS |

Overall verdict: FAIL

### 2026-12-20 (plan round 2: amendment)

- Round: plan amendment after the Verify FAIL on AC-2.
- Planned by: claude-code / claude-opus-5-5
- Trigger: the Verify session's report above. AC-2 required path-first diagnostics everywhere, and also required the five message-first scaffold diagnostics to stay unchanged.
- Research impact: added "Addendum (2026-12-20): diagnostic shapes" to `research.md`.
- Changes:
  - retired AC-1 and AC-2;
  - added AC-8 and AC-9, which document the prefix as `FAIL: [<ID>] <diagnostic>` and keep every message unchanged;
  - added a dated amendment overriding the Goal's diagnostic-format bullet and work items 1 and 2.
- Self-review (amendment): Amendment PASS; Coverage PASS; Consistency PASS (21 pairs of 7 current ACs, no conflicts); Size 4 work items / 4 files / 7 ACs, PASS.
- Check results: `sh scripts/check.sh` exits 0.

### 2026-12-20 (approval of amendment)

- Approval: the human replied "Approve amended plan.md" in chat, answering the question "Do you approve the amended `docs/tasks/20261220-rule-ids-test-coverage/plan.md`, or would you rather reword the five messages?". Recorded as `approved_by: "daniel-saezv (chat)"`, `approved_at: "2026-12-20"`.
- Sync: `origin/main` is still `9c7dceb`; no merge needed. `plan.md` is unchanged since the amendment commit `f788ec4`.

### 2026-12-20 (work items 1 and 2, amended)

- Work item: 1 (AC-8), 2 (AC-9), per the 2026-12-20 amendment
- Implemented by: claude-code / claude-opus-5-5
- Preflight: working tree clean; the branch matches its remote.
- Actions:
  - `.agents/rpi/WORKFLOW.md` section 3 now states the format as `FAIL: [<ID>] <diagnostic>`. The diagnostic is usually `<path>[:<line>]: <message>`, and a few scaffold diagnostics name the path last.
  - The `scripts/rpi-check.sh` header comment says the same, without a literal ID.
  - No diagnostic text changed.
- Deviations: none.
- Check results: `sh` and `dash` runs of `scripts/check.sh`, `scripts/test-rpi-check.sh` (202 cases, 40 rules covered, 14 hook runs), `scripts/test-install.sh`, and `scripts/test-upgrade.sh` all exit 0.

Task is ready for Verify, preferably in another session.
