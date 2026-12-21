# Research: Reduce the task log to the minimum

## Question

Which framework rules, skills, templates, checker rules, and docs define what must be written to and read from `docs/tasks/<id>/log.md`, and what is the smallest set of changes that reduces `log.md` to the minimum required by issue #49 while keeping every safeguard, existing task compatibility, and schema backward compatibility?

This is a dedicated workflow task (issue #49: `[P9] Reduce the task log to the minimum`), so changing framework-owned paths is in scope per `.agents/rpi/WORKFLOW.md:32`.

## Findings

### Baseline measurements

- Existing `verified` task logs (`docs/tasks/20*/log.md`, excluding this task folder), measured with `wc -w`: 26 files, total `27,651` words, min `224` (`20261220-upgrade-command`), median `492.0`, mean `1,063.5`, max `6,738` (`20261221-simple-workflow`).
- Workflow rules themselves (`.agents/rpi/WORKFLOW.md`, `REWORK.md`, `PROFILES.md`, `CHECKER.md`, and `.agents/skills/rpi-*/SKILL.md`): `6,230` words total.
- Current template `docs/tasks/_template/log.md`: `29` words (`169` bytes).
- Note: prose of `verified` task folders was not read (only `status` in `task.yaml` and `wc` counts).

### What the checker reads or enforces for `log.md`

- `scripts/rpi-check.sh:516` includes `log.md` in the frontmatter check (`RPI-MD-FRONTMATTER`, no leading `---`).
- `scripts/rpi-check.sh:707-708` enforces `RPI-DOC-LOG`: `log.md` must exist from the `implement` phase onward (`ck_cur -ge 2`).
- `scripts/rpi-check.sh` does not validate `log.md` content or structure.
- `.agents/rpi/CHECKER.md:14` defines `schema: "2"` with 23 keys; no change to `task.yaml` schema is required because nothing needs to move out of `log.md`.
- `.agents/rpi/CHECKER.md:18` (`RPI-SCAFFOLD-FILES`) requires `docs/tasks/_template/log.md`.
- `.agents/rpi/CHECKER.md:52` notes that `implement_tool` / `implement_model` name the last session that changed files in Implement and `- Implemented by: <tool> / <model>` lines in `log.md` are the complete record.
- `.agents/rpi/CHECKER.md:69` documents `RPI-DOC-LOG`.
- `.agents/rpi/CHECKER.md:84` documents `RPI-REPORT-IMPLEMENTED-BY` (in `verify.md`, not `log.md`).
- `scripts/test-rpi-check.sh` tests `RPI-DOC-LOG` (lines `143`, `684-685`), `RPI-MD-FRONTMATTER` (lines `90`, `696`, `926`), and `RPI-REPORT-IMPLEMENTED-BY` (lines `814-827`). No checker test expects specific prose headings in `log.md`.

### Every rule that writes to or reads from `log.md`

1. **`.agents/rpi/WORKFLOW.md`**
   - Line `13`: Phases table lists `Implement | code changes, log.md`.
   - Line `28`: Independent Verify states claims in `log.md`, commit messages, or the PR are not evidence. (Keep.)
   - Line `40`: Lifecycle exit for `implement` / `approved` says "Every work item in scope is implemented and logged". (Tighten to what the log keeps.)
   - Line `49`: Approval gate requires quoting the approval in `log.md`. (Keep.)
   - Line `68`: Starting a task copies `log.md` from `_template/`. (Keep.)

2. **`.agents/skills/rpi-plan/SKILL.md`**
   - Line `31`: Step 10 requires "Log the round in `log.md`: what changed and the self-review counts." (Remove — narrative of plan rounds and self-review counts are already in `plan.md` / `## Self-review` and git history; only independent plan review findings belong in `log.md`, which `PROFILES.md` covers.)
   - Line `57`: Exit bullet requires "Every plan round has a `log.md` entry pushed before waiting." (Remove/update to require logging only scope-change requests or independent plan review findings when used.)

3. **`.agents/skills/rpi-implement/SKILL.md`**
   - Line `10`: Lists `log.md` as entry input. (Keep.)
   - Line `20`: Step 2 requires "Record an `indeterminate` result and its reason in `log.md`." (Remove — `WORKFLOW.md:20` already requires reporting `*_REASON` and never claiming the branch is out of sync; sync results should not be written to `log.md`.)
   - Line `22`: Step 4 requires adding an `Approval:` entry quoting the new approval. (Keep.)
   - Lines `30-36`: Step 12 requires an entry for **each work item** with: work item and AC IDs, preflight and sync results, actions, deviations with reasons, check results, and `- Implemented by: <tool> / <model>`. (Reduce to keep only: deviations from the approved plan with their reasons, and `- Implemented by: <tool> / <model>` for each distinct tool/model pair that changed files — no per-work-item preflight, sync, actions, or check results.)
   - Line `44`: Exit bullet requires "`log.md` has the approval quote and one entry per work item." (Update to: approval quote, any deviations with reasons, and `- Implemented by:` lines.)

4. **`.agents/skills/rpi-verify/SKILL.md`**
   - Line `15`: "Not evidence: claims in `log.md`, commit messages or the pull request. Read `log.md` only for the `- Implemented by:` lines and the repair markers." (Keep as-is.)
   - Line `35`: Builds `Implemented by:` in `verify.md` from distinct pairs in `log.md` (with fallback for older entries). (Keep as-is — preserves compatibility with older tasks.)

5. **`.agents/rpi/REWORK.md`**
   - Line `11`: "Going back" step 3 requires: "Before removing `verify.md`, copy into `log.md` the failing report's verifier, session, informative revision, evidence table, overall verdict, and the route with its reason." (Reduce: do not copy the full failing verification report into `log.md`, since `REWORK.md:64` already commits and pushes the failing `verify.md` before step 4 removes it in a second commit; record instead the failing report's commit hash as an informative reference and the route with its reason.)
   - Line `19`: "Code route" step 3 requires "Log the defect in `log.md`." (Keep concise or fold into the fix entry; defect reason is brief and explains why the repair ran.)
   - Lines `20-21`: Fix gets its own `log.md` entry with `- Implemented by: <tool> / <model>` and `Automatic repair cycle: N of 2` when automatic. (Keep.)
   - Line `29`: Counts `Automatic repair cycle:` markers after the latest `Approval:` entry. (Keep.)
   - Line `44`: "Plan route" step 6 requires "Log the round in `log.md`: the trigger (quoted, when it is a request), the research impact, and what changed." (Reduce to: quote every request that changed scope, with what it changed. Drop narrative of plan rounds and redundant "no research impact" notes when there was no scope request.)

6. **`.agents/rpi/PROFILES.md`**
   - Line `34`: Epic profile requires logging created/coordinated child tasks in the epic's `log.md`. (Can stay or note as minimal; child tasks are already listed in `plan.md` under `## Child tasks` and checked by `RPI-EPIC-CHILD-VERIFIED`.)
   - Lines `44, 46`: Independent plan review requires recording the reviewed revision and findings (or explicit no-findings result) in `log.md`, and keeping them there before clearing `plan_review_tool` / `plan_review_model` on a plan edit. (Keep — explicitly required by issue #49.)

7. **`docs/tasks/_template/log.md`**
   - Lines `5-12`: Currently pre-populates `- Work item:`, `- Implemented by:`, `- Preflight:`, `- Actions:`, `- Deviations:`, `- Check results:`. (Replace with a minimal template that does not prompt for preflight, actions, or check results, and lists only the items issue #49 keeps.)

8. **`README.md`**
   - Line `33`: "After you approve the plan by name, the agent implements it and logs each work item." (Update to match minimal log.)
   - Line `43`: `log.md        what was done, and every deviation` (Update to match minimal log.)

### Compatibility and upgrade constraints

- No `task.yaml` schema change is needed, so `scripts/upgrade.sh`, `.agents/rpi/task-schemas.txt`, and existing task folders require no migration and keep passing `scripts/rpi-check.sh`.
- Existing task logs are left untouched.
- `RPI-DOC-LOG` and `rpi-verify/SKILL.md` continue to work identically for both old logs (full work-item entries, older attribution formats, copied failing reports) and new minimal logs.
- An open task that started before an upgrade can still finish under the rules it started with without failing any check, because `log.md` remains free-text and unvalidated by `scripts/rpi-check.sh`.

## Overlapping work

- Open pull requests (`gh pr list --state open`): none (`[]`).
- Pushed `task/*` branches (`git branch -a`): none (only `main` and `remotes/origin/main`).
- Open task folders (`docs/tasks/*/task.yaml` with `status` other than `verified`): none (all 26 existing task folders have `status: "verified"`).

## Open questions

None blocking Plan. Design notes to confirm during Plan review:
1. In `.agents/rpi/REWORK.md:11`, replacing the copied failing report table with a one-line reference (failing commit hash + route + reason) preserves evidence in git history on the task branch while removing report duplication from `log.md`. Note that if a pull request is squash-merged, intermediate commits on the task branch are not in the base branch's linear history unless the PR itself is kept on the code host — worth flagging in `## Risks and out of scope` for the human approver.
2. In `.agents/rpi/PROFILES.md:34` (Epic), logging child tasks in `log.md` is redundant with `## Child tasks` in `plan.md`, so Plan can propose dropping or keeping it concise (recommend keeping the epic log minimal: only deviations, approvals, scope changes, and attribution).
