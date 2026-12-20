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

- Work item 3 (`AC-4, AC-5, AC-6, AC-9, AC-15`, `claude-code` / `unspecified`):
  - Preflight: clean working tree on `task/0003-workflow-rules`, in sync with `origin/task/0003-workflow-rules`. Remote `main` is still `e58ce90fa5324ddbfbbe1f5c4302c3213d248a6d` (`git ls-remote --symref origin HEAD`), so no planned file changed upstream. PR #3 is open, draft, `task/0003-workflow-rules` -> `main`.
  - Approval: the human asked in this session to "implement work item 3 of the approved plan in docs/tasks/20261220-workflow-rules/"; the named approval quoted above is now recorded in `task.yaml` (`approved_by: "human"`, `approved_at: "2026-12-20"`).
  - Templates: replaced frontmatter in `docs/tasks/_template/{research,plan,log}.md` with prose-only Markdown and added `task.yaml` (schema `"1"`, all 21 keys, placeholders) and `verify.md` (`AC ID | Method | Evidence | Result` table and `Overall verdict:` line). The research and plan templates have `## Overlapping work`; the plan template has `## Acceptance criteria` with `- AC-1:`, work-item AC references, `## Self-review`, and `## Amendments`.
  - Active task: added `task.yaml` (`phase: "implement"`, `status: "approved"`, PR #3 URL, `task_branch: "task/0003-workflow-rules"`) and removed the frontmatter from `research.md`, `plan.md`, and `log.md` without changing their body prose. Removing the plan frontmatter is the cutover this work item prescribes, not a plan content edit.
  - Skills: double-quoted the `name` and `description` values in all skill frontmatter.
  - Checker: added framework-owned `scripts/rpi-check.sh` (optional `ROOT` argument for fixtures). It uses one awk flat parser for `task.yaml` and skill frontmatter, with `path:line` diagnostics. It validates the schema, ID and folder, type, phase/status pairs, dates, approval and PR fields, phase attribution, trivial-only skips, required documents, frontmatter-free task Markdown, AC definitions, the Verify table, required scaffold files, and skill names. It reports every failure before exiting 1. No legacy or compatibility path exists. `scripts/check.sh` is now a generic project-owned seed: it runs `rpi-check.sh`, then a project-checks section, and exits 1 if any check failed.
  - Deviations:
    - Created a minimal `.agents/skills/rpi-verify/SKILL.md`. The plan quotes "all four skill frontmatters" here and the checker must require all four skills, but the skill did not exist yet. Work item 5 completes its procedure.
    - `implement_tool` / `implement_model` record this session (`claude-code` / `unspecified`). The model is withheld by this tool's policy. Earlier work items' tools are listed in the entries above.
    - Interpretation choices not spelled out in the plan: attribution is required for phases before the current one (and for Verify once `verified`) and must be blank for later or skipped phases; `verify.md` is rejected outside the verify phase; the research skip is detected by a line starting with `Research: skipped` in `plan.md`; a placeholder is a whole value of the form `<...>`; a skill may have frontmatter keys besides `name` and `description`.
  - Verification: `sh scripts/check.sh` -> `rpi-check: OK`, `OK` (exit 0); `dash scripts/check.sh` -> same (exit 0). Smoke-tested about 50 matrix mutations in a scratch copy under both shells (quoting, line syntax, nesting, lists, anchors, duplicates, control characters, BOM/CRLF, schema/keys, IDs and legacy folders, profiles and skips, dates including Feb 29, placeholders, phase/status pairs, approval/PR, required documents, frontmatter, AC rows, Result column, scaffold, skill names, failure accumulation). Each produced the expected exit code and diagnostic. The scratch fixtures were deleted; the automated harness is work item 4.
