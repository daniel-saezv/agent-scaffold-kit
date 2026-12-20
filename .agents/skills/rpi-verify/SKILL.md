---
name: "rpi-verify"
description: "Run the Verify phase of the RPI workflow: independently check each acceptance criterion of an approved docs/tasks/<id>/plan.md against the synced branch and record the evidence table and verdict in docs/tasks/<id>/verify.md. Use after Implement hands off."
---

# RPI Verify

## Inputs

- `docs/tasks/<id>/task.yaml` with `phase: "verify"` and `status: "approved"`.
- The approved `docs/tasks/<id>/plan.md` and the task branch diff against the base branch. Do not rely on claims in `log.md`.

## Steps

1. Follow preflight and closeout in `.agents/rpi/WORKFLOW.md`.
2. For each `- AC-N` in the plan, run or inspect what proves it and record the method, the actual evidence, and `PASS` or `FAIL`.
3. Write `docs/tasks/<id>/verify.md` with one table row per AC ID and an `Overall verdict:` line, and record verifier attribution in `task.yaml`.
4. Never fix code. On a failure, follow the backward transitions in `.agents/rpi/WORKFLOW.md`.

## Output

- `docs/tasks/<id>/verify.md` with the `AC ID | Method | Evidence | Result` table and overall verdict.

## Exit criteria

- `sh scripts/check.sh` exits 0.
- `status: "verified"` only when every Result is `PASS`.
