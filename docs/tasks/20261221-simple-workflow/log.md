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
