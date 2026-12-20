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
