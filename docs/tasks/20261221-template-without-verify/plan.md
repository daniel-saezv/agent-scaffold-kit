# Plan: Exclude verify.md when scaffolding a new task

## Goal

Prevent the template copy in Research from adding `verify.md` before the task reaches Verify. Keep `verify.md` in `docs/tasks/_template/`; copy only `task.yaml`, `research.md`, `plan.md`, and `log.md` when creating a task, and create `verify.md` from the template during Verify. Deliver on `task/20261221-template-without-verify` in its draft pull request to `main`.

## Overlapping work

none. Rechecked open pull requests, pushed `task/*` branches, and non-verified task states for the planned workflow and Research skill paths; no overlapping work was found.

## Work items

### WI-1: Clarify which template files are copied at task creation

Files: `.agents/rpi/WORKFLOW.md`, `.agents/skills/rpi-research/SKILL.md`

- Update the new-task instructions to copy the four non-Verify files by name and explicitly leave `verify.md` out until Verify.
- Preserve the existing Verify-stage creation of `verify.md` from the template.
- Requirements covered: copy instructions -> AC-1; Verify-stage timing -> AC-2.

## Acceptance criteria

- AC-1: `.agents/rpi/WORKFLOW.md` and `.agents/skills/rpi-research/SKILL.md` both instruct new-task setup to copy `task.yaml`, `research.md`, `plan.md`, and `log.md` from the template without copying `verify.md`.
- AC-2: The workflow documentation states that `verify.md` is created from the template during Verify, and the task checker passes for a Research-phase task created without `verify.md`.

## Risks and out of scope

- Keep the required template `verify.md` and checker requirements unchanged.
- No checker, checker-test, installer, or upgrader behavior changes are in scope.

## Self-review

- Dependencies: WI-1 is the only work item and has no prerequisites.
- Coverage: WI-1: copy instructions -> AC-1; Verify-stage timing -> AC-2.
- Consistency: checked both pairs of the 2 ACs and each against WI-1 and Goal; no conflicts found.
- Size: 1 work item, 2 repository files, 2 ACs; suitable for one implementation and review session.
- Amendment: not applicable; this plan has not been approved.
