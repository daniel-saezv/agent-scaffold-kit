# Log: Define and enforce spike and epic profiles

## Entries

### 2026-12-20 (Plan round 1)

- Trigger: Human replied `"use the recommended approach for each question"` to the Research open questions.
- Research impact: no research impact (decisions resolve the open questions recorded in `research.md`).
- Changes: Set `task.yaml` to `plan` / `draft` with `plan_tool: "Antigravity"` and `plan_model: "unspecified"`; drafted `plan.md` staying on schema `"2"` with 6 new offline checker rule IDs (`RPI-SPIKE-REPORT`, `RPI-SPIKE-PROTOTYPE`, `RPI-EPIC-CHILD-FORMAT`, `RPI-EPIC-CHILD-UNIQUE`, `RPI-EPIC-CHILD-REQUIRED`, `RPI-EPIC-CHILD-VERIFIED`), workflow/skill/template updates (including fixing the stale `WORKFLOW.md:39` heading), and test coverage updates in `scripts/test-rpi-check.sh`.
- Self-review: Dependencies pass; non-circular ACs pass (8 checked); coverage pass (WI-1..WI-3 mapped to AC-1..AC-8); consistency pass (28/28 pairs checked, 0 conflicts); size: 3 work items, 9 distinct files, 8 ACs.
- Independent review: not requested.

### 2026-12-20 (Approval)

- Approved by: `daniel-saezv (chat)` on `2026-12-20`
- Approval message: `"i Approve the plan docs/tasks/20261220-spike-epic-profiles/plan.md"`
- Preflight: clean working tree on `task/20261220-spike-epic-profiles`, up to date with `origin/task/20261220-spike-epic-profiles`; `origin/main` fetched at `f165abe8bb917e4959ff8091e6d17ed97fd3d9ad` (matches merge base, no upstream changes).

### 2026-12-20 (WI-1: Define spike and epic checker rules and update `CHECKER.md`)

- ACs: AC-1, AC-2, AC-3, AC-4
- Implemented by: Antigravity / unspecified
- Preflight / sync: clean tree; `origin/main` unchanged at merge base `f165abe8bb917e4959ff8091e6d17ed97fd3d9ad`.
- Actions: Updated `RPI-TYPE` in `.agents/rpi/CHECKER.md` and added documentation for `RPI-SPIKE-REPORT`, `RPI-SPIKE-PROTOTYPE`, `RPI-EPIC-CHILD-FORMAT`, `RPI-EPIC-CHILD-UNIQUE`, `RPI-EPIC-CHILD-REQUIRED`, and `RPI-EPIC-CHILD-VERIFIED`. Implemented `has_spike_prototype`, `CHILD_AWK`, `line_in_list`, and `check_epic_child` (without clobbering parent `t_*` variables, offline with no git calls, tolerating optional BOM/CRLF, and keeping no literal `RPI-*` tokens in comments) and wired them into `check_task` in `scripts/rpi-check.sh`. Kept schema `"2"`, `.agents/rpi/task-schemas.txt`, `.agents/rpi/VERSION`, and `RPI-SKIP-TRIVIAL` unchanged.
- Deviations: Moved `ce_last_branch=""` and `ce_last_pr=""` initialization to the top of `check_epic_child` before the missing-`task.yaml` early return after the first test run hit `set -u`.
- Checks: covered by final 8-command verification below (exit 0).

### 2026-12-20 (WI-2: Document spike and epic profiles in workflow, phase skills, and template)

- ACs: AC-1, AC-5, AC-6
- Implemented by: Antigravity / unspecified
- Actions: Updated `.agents/rpi/WORKFLOW.md` line-39 heading to `` ### Schema `"2"` keys (23 required) `` and added a concise summary of `change`, `trivial`, `spike`, and `epic` profiles (149 lines). Updated `.agents/skills/rpi-research/SKILL.md` (35 lines), `.agents/skills/rpi-plan/SKILL.md` (71 lines), `.agents/skills/rpi-implement/SKILL.md` (40 lines), and `.agents/skills/rpi-verify/SKILL.md` (62 lines) with `spike` and `epic` guidance. Added HTML comment hints for `spike` (`Prototype:`) and `epic` (`## Child tasks` / `- Child:`) in `docs/tasks/_template/plan.md`.
- Deviations: Preserved the original backticks around `"2"` on `WORKFLOW.md:39` to match the file's existing heading format.
- Checks: all line counts within budgets; covered by final 8-command verification below (exit 0).

### 2026-12-20 (WI-3: Cover all new rules and update profile fixtures in `scripts/test-rpi-check.sh`)

- ACs: AC-7, AC-8
- Implemented by: Antigravity / unspecified
- Actions: Added `setup_spike`, `add_child`, and `setup_epic` helpers in `scripts/test-rpi-check.sh`; updated `profile-spike`, `profile-epic`, and `spike`/`epic` `RPI-SKIP-TRIVIAL` cases to use them; added passing and failing cases for all 6 new rule IDs covering missing/present `report.md`, `Prototype: none`/`disposable`/missing/malformed/indented/blank/BOM+CRLF, `report.md` frontmatter, valid/ignored/boundary/BOM+CRLF/malformed `- Child:` entries, duplicate and self-referencing child IDs, draft/approved/verified zero-child epics, and verified-epic child checks (missing folder, invalid `task.yaml`, non-`verified`, nested `epic`, skipped verify, shared `task_branch`/`pull_request` with epic and between children).
- Deviations: Swapped the expected diagnostic order in `epic-child-invalid-yaml` to match directory sort order (`20240229-sample-change` before `20240301-bad-yaml`).
- Checks: `sh scripts/check.sh`, `dash scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `dash scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, `dash scripts/test-install.sh`, `sh scripts/test-upgrade.sh`, and `dash scripts/test-upgrade.sh` all exited `0` (239 cases / 478 runs under `sh` and `dash`; 48 rules covered by failing and passing cases; 14 hook runs passed; `test-install`: 14 cases; `test-upgrade`: 20 cases).


