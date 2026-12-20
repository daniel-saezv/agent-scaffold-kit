---
name: "rpi-implement"
description: "Run the implementation phase of the RPI workflow from an approved docs/tasks/<NNNN-slug>/plan.md, logging actions and deviations in log.md and verifying with scripts/check.sh. Use only after a human sets plan.md to status: approved."
---

# RPI Implement

## Inputs

- `docs/tasks/<NNNN-slug>/plan.md` with `status: approved`.
- `AGENTS.md`.

## Steps

1. Check `docs/tasks/<NNNN-slug>/plan.md`. If it is missing or does not have `status: approved`, stop immediately without changing files.
2. Implement the planned changes in small, logical steps.
3. Append dated entries to `docs/tasks/<NNNN-slug>/log.md` recording actions taken, deviations from the plan with rationale, and verification results.
4. Run `sh scripts/check.sh`. If it fails, fix the files rather than loosening the script.
5. When all acceptance criteria are satisfied and checks pass, set `log.md` and `plan.md` to `status: done`.

## Output

- Code and documentation changes matching the approved plan.
- `docs/tasks/<NNNN-slug>/log.md` with valid frontmatter (`status: done`, `task`, `phase: implement`, `tool`, `model`, `updated`).
- `docs/tasks/<NNNN-slug>/plan.md` updated to `status: done`.

## Exit criteria

- `sh scripts/check.sh` exits 0.
- All acceptance criteria in `plan.md` are met.
- Every deviation from the plan is recorded in `log.md` with the reason.
- Both `plan.md` and `log.md` have `status: done`.
