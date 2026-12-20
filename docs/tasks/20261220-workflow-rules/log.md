---
status: draft
task: 20261220-workflow-rules
phase: implement
tool: copilot-cli
model: gemini-helium
updated: 2026-12-20
---

# Log: workflow rules, template hygiene, and checker hardening

## Entries

### 2026-12-20

- Actions:
  - Resolved default branch from remote as `main` (`git ls-remote --symref origin HEAD`).
  - Created task branch `task/0003-workflow-rules` from `main`.
  - Completed `docs/tasks/0003-workflow-rules/research.md` (`status: done`).
- Deviations: none.
- Plan round — initial draft (`f35441e`): recorded workflow adjustments, checker requirements, and approval gate.
- Plan round — structured state and scope changes (`160600d`): integrated `task.yaml`, prose-only artifacts, and the scope-change procedure.
- Plan round — Verify (`1f7db06`): integrated evidence per AC and independent verification.
- Plan round — concurrency (`842bb9c`): integrated non-derived IDs, overlap checks, and base sync.
- Plan round — delivery (`d8f68df`): integrated phase preflight, commit/push/report closeout, and draft PR creation at Plan.
- Plan round — review corrections: renamed the task to `20261220-workflow-rules` and retained `task/0003-workflow-rules` to preserve the existing PR. This mismatch is intentional and is not a checker error. Replaced legacy migration with planned deletion, corrected PR attribution, and revised lifecycle, checker split, profiles, acceptance criteria, and self-review. The plan remains draft; no implementation was performed.
- Plan round — export, ownership, and checker tests: recorded the human's clean-export decision, planned one manifest and the framework/project ownership split, and assigned the fixture harness as independent Verify evidence for AC-10. No implementation was performed.
- Plan round — generic export seeds: moved rpi-kit-specific guidance into planned non-exported `docs/DEVELOPMENT.md`, specified the exact read-first instruction for `AGENTS.md`, and recorded dedicated seed files as installer follow-up. No implementation was performed.
- Approval (`2026-12-20`, human): "I approve docs/tasks/20261220-workflow-rules/plan.md as written. Implement one work item per session, starting with work item 1." Updated `docs/tasks/20261220-workflow-rules/plan.md` frontmatter to `status: approved` without changing plan body content.
- Work item 1 (`AC-1, AC-13, AC-14`, `copilot-cli` / `gemini-helium`):
  - Replaced `AGENTS.md` with a generic 15-line project-owned seed starting with the required instruction line pointing to `.agents/rpi/WORKFLOW.md`.
  - Created `.agents/rpi/WORKFLOW.md` defining the four phases, artifact locations, schema `"1"` / flat subset syntax, lifecycle (`verified` final branch status), plan mode, explicit named approval gate, backward transitions/defect loop (pointing to `rpi-plan` for scope changes), one short pointer to `rpi-verify`, preflight dirty-start handling, remote base resolution, closeout/stop semantics, non-derived IDs with no registry, dedicated-task-only framework changes, and ownership rules.
  - Deviations: kept existing YAML frontmatter in `plan.md` and `log.md` until work item 3 performs the atomic format/checker cutover.
  - Verified base branch from remote: `main` (`git ls-remote --symref origin HEAD` -> `e58ce90fa5324ddbfbbe1f5c4302c3213d248a6d`).
  - Verification: `sh scripts/check.sh` -> `OK` (exit 0); `dash scripts/check.sh` -> `OK` (exit 0).
- Transition note: until work item 3 creates `task.yaml`, the approval for this task is recorded in `plan.md` frontmatter and quoted in `log.md`, which satisfies the approval gate for work items 1–2.
- Defect loop — work item 1 (`copilot-cli` / `gemini-helium`, approval retained, `plan.md` unchanged):
  - Preflight: clean working tree on `task/0003-workflow-rules...origin/task/0003-workflow-rules`.
  - Defect: `.agents/rpi/WORKFLOW.md` omitted explicit rules for creating `task/<id>` from the up-to-date base branch, never committing directly to the base branch, allowing a different target branch only when explicitly named by the human in chat and recorded in `plan.md`, and reporting the exact blocker and stopping when PR operations are unavailable. `AGENTS.md` also included a redundant `## Ownership` section.
  - Fix: added all four missing rules to `.agents/rpi/WORKFLOW.md`, removed `## Ownership` from `AGENTS.md`, and recorded the work-item 1–2 approval transition note above.
- Work item 2 (`AC-3`, `antigravity` / `unspecified`):
  - Preflight: clean working tree on `task/0003-workflow-rules`, synced with `origin/task/0003-workflow-rules`. Verified remote `main` is still `e58ce90fa5324ddbfbbe1f5c4302c3213d248a6d` (`git ls-remote --symref origin HEAD`).
  - Confirmed via `gh pr view 2` that merged PR #2 (`e58ce90fa5324ddbfbbe1f5c4302c3213d248a6d`, merged `2026-12-20T09:45:23Z`) includes all five historical files: `docs/tasks/0001-bootstrap/{plan,log}.md` and `docs/tasks/0002-review-frontmatter/{research,plan,log}.md`.
  - Deleted all five files with `git rm` (removing both empty directories). Retained no local copies, created no `task.yaml` for them, and added no compatibility exceptions.
  - Deviations: none. Note that checker enforcement against legacy IDs/markers is scheduled for work item 3 (`scripts/rpi-check.sh`) as planned.
  - Verification: `sh scripts/check.sh` -> `OK` (exit 0); `dash scripts/check.sh` -> `OK` (exit 0).

