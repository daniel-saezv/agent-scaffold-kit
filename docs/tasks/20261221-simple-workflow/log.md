# Log: A workflow as simple as it can be

## Entries

### 2026-12-21: Plan round 1

- Trigger: the human answered the research open questions with "go with your recommendations and write the plan".
- Preflight: clean working tree. `sh scripts/rpi-sync-check.sh --base main --task claude/awesome-heisenberg-4vurto` reported `TASK_REMOTE=in_sync` and `BASE_SYNC=in_sync`.
- Decisions recorded in `plan.md` `## Goal`:
  - behaviour unchanged, with no rule retired;
  - layout option 2;
  - each routine read at most 50% of 0.4.4, enforced by a test;
  - a `## Who drives` section for the controlled mode only;
  - no finished-task Markdown read (the human did not name the task);
  - release 0.5.0.
- Research impact: none. No addendum.
- Changes: wrote `plan.md` (7 work items, 12 ACs, rule placement table). Set `task.yaml` to `plan` / `draft` with plan attribution. The model is recorded as `unspecified`, because this session does not write model identifiers into repository files.
- Self-review: dependencies pass; non-circular pass; coverage mapped for WI-1 to WI-7 (pass); consistency 66 pairs of 12 ACs checked, 0 conflicts; size 7 work items, 21 files, 12 ACs (pass).
- Independent plan review: not requested.

### 2026-12-21: Plan round 2 (scope change before approval)

- Trigger (quoted human request): "I dont want to enforce a test that checks that 50% or a rule in this task that is 50% , with just to make the framework more lightweight"
- Preflight: clean working tree. Sync check reported `TASK_REMOTE=in_sync` and `BASE_SYNC=in_sync`. Overlap recheck: the only open pull request is this task's #48. No new framework paths were added.
- Research impact: none. The research presented an enforced budget only as an option.
- Changes, rewritten in place (never approved):
  - Removed the 50% size target, the old AC-4 guard criterion, the line-length limit, and `scripts/test-read-budget.sh` with its `scripts/check.sh` wiring.
  - The Goal now aims for a lighter framework: each routine read smaller than in 0.4.4, and the total framework text not larger. This is measured, not enforced, by the task-local `measure-reads.sh` (WI-6).
  - The maintainer line budgets move unchanged to `docs/DEVELOPMENT.md`.
  - ACs renumbered from 1 to 11.
- Self-review: dependencies pass; non-circular pass; coverage mapped for WI-1 to WI-7 (pass); consistency 55 pairs of 11 ACs checked, 0 conflicts; size 7 work items, 21 files, 11 ACs (pass).
- Independent plan review: not requested.
