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
- AC-3: `.agents/rpi/VERSION`, `Pinned version:` in `skills/install-rpi-kit/SKILL.md`, and the quick-start clone (`--branch v0.4.4`) and `scripts/upgrade.sh` examples in `README.md` are all bumped to `0.4.4`, and `sh scripts/release-check.sh framework 58c24424a1c943bfd506d45714f8775db8690764` exits 0.

## Risks and out of scope

- Keep the required template `verify.md` and checker requirements unchanged.
- No checker, checker-test, installer, or upgrader behavior changes are in scope.

## Self-review

- Dependencies: WI-1 is the only work item and has no prerequisites.
- Coverage: WI-1: copy instructions -> AC-1; Verify-stage timing -> AC-2.
- Consistency: checked both pairs of the 2 ACs and each against WI-1 and Goal; no conflicts found.
- Size: 1 work item, 2 repository files, 2 ACs; suitable for one implementation and review session.
- Amendment: not applicable; this plan has not been approved.

## Amendments

### 2026-12-21: Bump kit version for framework-owned changes

- Trigger: CI `Release guard` failed on PR #44 (run `50786768875`, job `156728075188`) with `release-check: framework-owned changes require a .agents/rpi/VERSION bump`.
- Precedence: This amendment adds WI-2 and AC-3 to satisfy `scripts/release-check.sh framework` and `docs/DEVELOPMENT.md` (`## Releasing`). It leaves WI-1, AC-1, AC-2, and the approved `## Self-review` unchanged.
- Added work item — **WI-2: Bump kit version from `0.4.3` to `0.4.4`**
  - Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`
  - Depends on: WI-1 (optional order; can be applied on the same branch after WI-1).
  - Update `.agents/rpi/VERSION` from `0.4.3` to `0.4.4`.
  - Update `Pinned version:` in `skills/install-rpi-kit/SKILL.md` from `0.4.3` to `0.4.4`.
  - Update the quick-start clone command (`--branch v0.4.3` -> `--branch v0.4.4`) and both `scripts/upgrade.sh` examples (`0.4.3` -> `0.4.4`) in `README.md`.
  - Requirements covered: version bump & matching references -> AC-3.
- Added AC: `AC-3`.
- Retired ACs: none.
- Ownership: `.agents/rpi/VERSION` is framework-owned; this is already a dedicated workflow task. `skills/install-rpi-kit/SKILL.md` and `README.md` are kit-only / project-owned and required by `docs/DEVELOPMENT.md` `## Releasing`.

#### Self-review

- Dependencies: WI-1 has no prerequisites; WI-2 follows WI-1.
- Non-circular ACs: AC-1, AC-2, and AC-3 are each directly checkable from files and commands without depending on Verify or PR readiness.
- Coverage: WI-1: copy instructions -> AC-1; Verify-stage timing -> AC-2. WI-2: version bump & matching references -> AC-3. Every AC is covered by a work item.
- Consistency: checked all 3 pairs of the 3 ACs (AC-1/AC-2, AC-1/AC-3, AC-2/AC-3) and each against WI-1, WI-2, and Goal; no conflicts found.
- Amendment: (a) approved body outside `## Acceptance criteria` and `## Amendments` is unchanged; (b) `## Acceptance criteria` equals approved set (`AC-1`, `AC-2`) plus `AC-3`, no IDs retired or reused; (c) overridden scope is limited to adding WI-2 / AC-3 for the required release version bump; (d) Coverage and Consistency checked with amendments applied.
- Size: 2 work items, 5 distinct repository files, 3 ACs; suitable for one implementation and review session.
