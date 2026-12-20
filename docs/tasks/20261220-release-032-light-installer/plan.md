# Plan: Release 0.3.2 with a lighter installer

## Goal

Release rpi-kit 0.3.2 so fresh and upgraded projects receive only runtime/framework files, installation completes through a shorter agent workflow, and an existing project hook setup is never silently replaced or bypassed.

Delivery is on `task/20261220-release-032-light-installer`, with a draft pull request to `main`.

Scope includes the export manifest and installer/upgrade implementation, install skill and release-facing documentation, hook-preservation tests, and the 0.3.2 version pin. It does not add a new task schema or change host enforcement.

## Overlapping work

- Open PR 19, `task/20261220-release-automation`, touches only `docs/tasks/20261220-release-automation/*` and does not change planned implementation or test paths.
- Existing verified task folders remain historical overlap only: install-command, install-existing-setups, upgrade-command, and adoption-no-dead-end touch the installer, upgrade, skill, seeds, and tests. They are not concurrent work.

## Work items

1. **Define the minimal runtime export and prune unused kit material.** Replace the broad `.agents/rpi` directory export with explicit runtime entries for `WORKFLOW.md`, `CHECKER.md`, `VERSION`, `task-schemas.txt`, `hooks/pre-push`, and any other file the installed project actually reads. Remove `scripts/test-rpi-check.sh` and seed internals from target-project installation output. Update installer and upgrader staging so 0.3.2 removes stale test-harness and seed paths left by an older install. Files: `.agents/rpi/export-paths.txt`, `scripts/install.sh`, `scripts/upgrade.sh`, `scripts/test-install.sh`, `scripts/test-upgrade.sh`. **AC-1, AC-2, AC-3.**
2. **Make hook preservation conservative.** Detect every real hook under the repository's active hook location, custom `core.hooksPath` values, and known hook-manager configuration. Set `.agents/rpi/hooks` only when Git has no active hooks and no hook-manager signal. Treat a symlink or executable hook file as existing, ignore `.git/hooks/*.sample`, and preserve all git config/local changes. Keep the existing non-interactive warning and chaining instructions. Files: `scripts/install.sh`, `scripts/test-install.sh`. **AC-4.**
3. **Shorten the install skill and clarify the user-facing footprint.** Reduce `skills/install-rpi-kit/SKILL.md` to no more than eight top-level numbered steps, with one dry-run summary and one explicit approval question, followed by install/check/commit/push/adoption delivery. Update `README.md` and `docs/DEVELOPMENT.md` to describe the runtime inventory, hook guarantees, upgrade pruning, and the shorter install flow without claiming that maintainer-only test files are installed. Files: `skills/install-rpi-kit/SKILL.md`, `README.md`, `docs/DEVELOPMENT.md`. **AC-5, AC-6.**
4. **Bump and verify release 0.3.2.** Set `.agents/rpi/VERSION` and the install skill pin to `0.3.2`, update the README upgrade example and release-facing documentation, and run the complete POSIX test matrix under `sh` and `dash`. Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`, `docs/DEVELOPMENT.md`, `scripts/test-install.sh`, `scripts/test-upgrade.sh`. **AC-7.**

## Acceptance criteria

- AC-1: The export manifest is an explicit runtime allowlist and does not contain `scripts/test-rpi-check.sh`, `.agents/rpi/seeds/`, kit-only installer scripts, development docs, or the install skill.
- AC-2: A fresh install contains the runtime allowlist, the required project seeds, and no `.agents/rpi/seeds/` directory or `scripts/test-rpi-check.sh`; existing project-owned files remain unchanged without consent.
- AC-3: An upgrade from an older installed 0.3.x footprint to 0.3.2 removes stale `scripts/test-rpi-check.sh` and `.agents/rpi/seeds/` entries while preserving project-owned files, real task folders, git config, and marked blocks.
- AC-4: In isolated repositories, an existing active pre-push or pre-commit hook, custom `core.hooksPath`, husky, lefthook, pre-commit, or simple-git-hooks setup leaves local git hook configuration unchanged and produces exact chaining guidance; sample hooks alone do not block enabling the rpi-kit hook.
- AC-5: `skills/install-rpi-kit/SKILL.md` has no more than eight top-level numbered steps and one explicit approval question, with no unapproved edit/install and no base-branch commit or push.
- AC-6: README and development documentation match the actual runtime export, one-step approval flow, hook behavior, and upgrade pruning.
- AC-7: `.agents/rpi/VERSION` and `skills/install-rpi-kit/SKILL.md` are exactly `0.3.2`, the README upgrade example is `0.3.2`, and `sh`/`dash` runs of `scripts/check.sh`, `scripts/test-rpi-check.sh`, `scripts/test-install.sh`, and `scripts/test-upgrade.sh` all exit zero.

## Risks and out of scope

- **Risk:** moving from a whole-directory export to explicit entries may leave stale framework files unless upgrade replacement is broadened. WI-1 and AC-3 add focused pruning tests.
- **Risk:** a hook-manager signal may be repository-specific or not detectable. WI-2 intentionally fails conservative and leaves hook configuration unchanged rather than risking a silent replacement.
- **Out of scope:** adding a task schema, creating or pushing a git tag, changing host branch protection or CI, and removing the existing first-adoption-commit/draft-PR delivery model.
- **Out of scope:** making project checks run automatically during installation or weakening explicit consent for edits to existing project files.

## Self-review

- **Dependencies:** WI-1 defines the export/pruning contract first; WI-2 consumes the installer behavior; WI-3 documents and shortens the skill; WI-4 bumps the version after behavior and tests are updated. No work item depends on a later one.
- **Non-circular ACs:** all seven ACs describe files or observable command behavior and do not depend on their own result or on the PR being ready.
- **Coverage:** WI-1 -> AC-1, AC-2, AC-3; WI-2 -> AC-4; WI-3 -> AC-5, AC-6; WI-4 -> AC-7. AC-1 through AC-7 are each covered by at least one work item.
- **Consistency:** 7 ACs checked pairwise against one another, the work items, and the goal; no conflicts found.
- **Amendment:** not applicable; this plan has not been approved.
- **Size:** 4 work items, 9 distinct implementation files, 7 acceptance criteria. This fits one implementation session.

## Amendments
- 2026-12-20 Amendment 1:
  - Trigger: Verify attempt 1 failed AC-6 because `docs/DEVELOPMENT.md` on the task branch had stale step and export references after upstream `main` changed through PR #19.
  - Research impact: no additional research impact; the amendment reconciles the approved plan with the merged base and does not change the underlying findings.
  - Override WI-3: reconcile `docs/DEVELOPMENT.md` with `main`, including the current eight-step install skill, runtime inventory, hook guarantees, upgrade pruning, and release-facing behavior. Keep `README.md` and `skills/install-rpi-kit/SKILL.md` within the approved WI-3 scope. Files: `skills/install-rpi-kit/SKILL.md`, `README.md`, `docs/DEVELOPMENT.md`.
  - Criteria: AC-1 through AC-7 remain unchanged; no criterion is retired or added.
  - Sync: merged `origin/main` into the task branch as merge commit `7a0586a`; upstream PR #19 task and release files are now available on the task branch.

  #### Self-review
  - **Dependencies:** the amendment reconciles documentation after implementation and before the next implementation round; no other work item changes dependency order.
  - **Non-circular ACs:** AC-6 remains an objectively checkable documentation comparison and does not depend on its own verification result or PR state.
  - **Coverage:** WI-3's reconciled documentation requirement remains covered by AC-6; no distinct requirement lacks an AC and no AC lacks work-item coverage.
  - **Consistency:** one AC set remains; AC-6 may refer to the reconciled documentation, while AC-1 through AC-7 retain no pairwise conflicts. The override names the only approved work item and file scope changed.
  - **Amendment:** the merge commit is `7a0586a`; approved body outside `## Acceptance criteria` and `## Amendments` is preserved, except the explicit WI-3 override precedence recorded above. AC-1 through AC-7 are unchanged and no AC ID is reused. The coverage and consistency checks apply to the amended plan.
  - **Size:** 4 work items, 9 distinct implementation files, 7 acceptance criteria. The plan remains one implementation session.
