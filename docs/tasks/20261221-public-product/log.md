# Log: Prepare the repository as a public product

## Entries

### 2026-12-21 (Plan round 1)

- Phase: `plan` / `draft`
- Preflight: clean working tree on `claude/peaceful-dirac-wxmwfs`; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync` (`BASE_OID=e502d7ef98ed8b039ec96b9269dd967f667b6463`, shallow clone).
- Overlap check: none (no open pull requests; remote branches are `main` and this task branch; other task folders are `verified`).
- Human answers to the research questions, given in chat on 2026-12-21: copyright holder "Daniel Saez Vilarrubia"; additional community files "Issue templates, SECURITY.md, Code of conduct"; README shape "Short README + docs (Recommended)"; naming "Agent-scaffold-kit". The naming answer is ambiguous and the plan records its reading in `## Goal`.
- Actions: drafted `plan.md` and set `task.yaml` to `plan` / `draft` with plan attribution.
- Self-review counts: 8 work items, 11 distinct repository files, 10 ACs; 45 AC pairs checked with 0 conflicts.
- Independent review: not requested.

### 2026-12-21 (Plan round 2)

- Phase: `plan` / `draft`
- Trigger: the human approved the plan ("I approve docs/tasks/20261221-public-product/plan.md"), interrupted before the approval was recorded, withdrew it ("I dont approve"), and then asked: "rename the product to agent-scaffold-kit in the plan". No approval was ever recorded in `task.yaml`, so the plan was rewritten in place.
- Preflight: clean working tree on `claude/peaceful-dirac-wxmwfs`; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync` (`BASE_OID=e502d7ef98ed8b039ec96b9269dd967f667b6463`, shallow clone).
- Overlap check: none (unchanged; the only open pull request is this task's #33).
- Research impact: appended `## Addendum (2026-12-21): product rename to agent-scaffold-kit` to `research.md`.
- Actions: the plan now names the product agent-scaffold-kit in all documentation, adds AC-11, extends the allowed differences in AC-4, and proposes the rename of identifiers (markers, skill folder, install branch, release titles, script messages) as a separate dedicated task because it needs a migration and a release.
- Self-review counts: 8 work items, 11 distinct repository files, 11 ACs; 55 AC pairs checked with 0 conflicts.
- Independent review: not requested.
