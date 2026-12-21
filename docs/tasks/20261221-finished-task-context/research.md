# Research: Finished-task context growth

## Question

How should the RPI workflow keep the context needed to start new work from growing with completed task history, without losing useful task evidence or weakening workflow checks? The issue requests this as a dedicated workflow task for release 0.4.1.

## Findings

- New work starts from `docs/tasks/_template/`, and task artifacts are scoped to one `docs/tasks/<id>/` directory (`.agents/rpi/WORKFLOW.md:7-14,21-24`). The Research skill asks agents to inspect other **open** task folders and open pull requests for overlap, not to read every completed task (`.agents/skills/rpi-research/SKILL.md:19-21`).
- Completed task records are retained in the repository: a merged `verified` task is complete with no post-merge bookkeeping (`.agents/rpi/WORKFLOW.md:67`), and real task folders are project-owned and never removed or overwritten by upgrades (`.agents/rpi/WORKFLOW.md:146-149`; `README.md:56`).
- The checker treats every non-hidden folder under `docs/tasks/` except `_template` as a task that needs `task.yaml` (`.agents/rpi/CHECKER.md:24-26`). `scripts/rpi-check.sh` enumerates `docs/tasks/*` and calls `check_task` for each directory (`scripts/rpi-check.sh:779-782`), so validation work scales with retained task-folder count even though Research is directed to focus on open work. This is a repository/check cost; the checked-in workflow does not require loading all completed task Markdown when starting a task.
- There is no documented archive or compaction policy. An archive placed under `docs/tasks/` would currently be interpreted by the checker as task folders; a different location or checker behavior would need an explicit contract. Epic verification requires each listed child task to be present as a verified record (`.agents/rpi/WORKFLOW.md:71`), so any archival approach must preserve lookup and verification evidence.
- The repository is currently at version `0.4.0` (`.agents/rpi/VERSION:1`). The issue requests release `0.4.1`; version changes are dedicated workflow tasks and the release process requires a version bump (`docs/DEVELOPMENT.md:84-88`).

## Overlapping work

None. The open pull request query returned no results, and the remote `task/*` branch query returned no results. All pre-existing task folders inspected for overlap were at `verify` / `verified` (for example, `docs/tasks/20261220-checker-context-budget/task.yaml`), so no open task overlaps likely changes to `.agents/rpi/`, `.agents/skills/rpi-*`, `scripts/rpi-check.sh`, or release-version files.

## Open questions

- Is the concern specifically agent prompt/context tokens, or should the change also bound checker runtime and repository size? Current Research instructions already avoid reading completed task reports, while the checker still traverses every task folder.
- Should completed task files remain directly addressable in place, move to a documented archive, or be summarized/compacted? What evidence must remain available for epic-child verification and future audit?
- Should task discovery/overlap checking use a lightweight index or continue to inspect task metadata directly? If archives are introduced, where should they live and how should checker, installer, and upgrade behavior treat them?
