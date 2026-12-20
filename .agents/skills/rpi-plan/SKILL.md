---
name: "rpi-plan"
description: "Run the planning phase of the RPI workflow and write an approval-gated plan to docs/tasks/<NNNN-slug>/plan.md. Use after research is complete and before implementing any changes."
---

# RPI Plan

## Inputs

- `docs/tasks/<NNNN-slug>/research.md` (with `status: done` when research is applicable).
- `AGENTS.md` and current repository state.

## Steps

1. Define the goal, scope, and explicit out-of-scope items.
2. List file-by-file changes required to meet the goal.
3. Write objectively verifiable acceptance criteria; map them to `scripts/check.sh` checks where possible.
4. Document key risks and mitigations.
5. If the tool has a plan mode, save its output to `docs/tasks/<NNNN-slug>/plan.md`.
6. Write `docs/tasks/<NNNN-slug>/plan.md` with the required six-key frontmatter and `status: draft`.
7. Run `sh scripts/check.sh`, then stop and wait for human approval.

## Output

- `docs/tasks/<NNNN-slug>/plan.md` with valid frontmatter (`status: draft`, `task`, `phase: plan`, `tool`, `model`, `updated`) and populated `Goal`, `Files`, `Acceptance criteria`, and `Risks` sections.

## Exit criteria

- Acceptance criteria are objectively checkable.
- `scripts/check.sh` covers those criteria where possible.
- Risks and out-of-scope items are documented.
- `plan.md` has `status: draft` awaiting human approval.
- `sh scripts/check.sh` exits 0.
