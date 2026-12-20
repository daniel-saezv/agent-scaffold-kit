# Plan: upgrade command for installed projects

## Goal

Add a dependency-free POSIX `sh` command, `scripts/upgrade.sh <target-dir> <version>`, that updates a project with the RPI framework installed to a pinned rpi-kit version. It replaces only framework-owned paths, records the installed version in `.agents/rpi/VERSION`, and refuses (before changing anything) when the project's task schema is unsupported by the target version. This is a dedicated workflow task, so framework-owned paths may change.

Design decisions (from `research.md` open questions, recommended answers accepted by the human in chat):

- **Version:** the kit declares its version in `.agents/rpi/VERSION` as one line `MAJOR.MINOR.PATCH` (digits only). The first version is `0.1.0`. Because `.agents/rpi` is in `.agents/rpi/export-paths.txt`, the file is exported by install and replaced by upgrade, so the installed project records the version it holds. The upgrade runs from a kit checkout and requires the pinned `<version>` to equal that checkout's `.agents/rpi/VERSION`.
- **Supported task schemas:** the kit declares them in `.agents/rpi/task-schemas.txt`, one value per line (currently `1`), also exported.
- **Refusals (nothing is modified):** target is not a directory; target has no installed framework (`.agents/rpi/WORKFLOW.md` missing); pinned version is malformed or does not match the kit; the installed version is newer than the pinned one (downgrade); any real task `docs/tasks/<id>/task.yaml` (excluding `_template`) has a missing, unreadable, or unsupported `schema`; a framework-owned path in the target is a symlink.
- **No-op:** installed version equals the pinned version.
- **Installed without a version file** (installed before this task): treated as `0.0.0` and upgradable.
- **Replacement:** every manifest path is staged in a temporary directory first; only after staging succeeds is each framework-owned target path removed and replaced, so files the new version no longer ships are pruned. Project-owned paths (`AGENTS.md`, `README.md`, `scripts/check.sh`, real `docs/tasks/<id>/`) and git config are never touched, and seeds are not copied.
- `scripts/upgrade.sh` and `scripts/test-upgrade.sh` are kit-only and not exported.

Delivery branch: `claude/relaxed-heisenberg-lt0pgc` (the session's branch, recorded as `task_branch`) targeting `main` via a draft pull request.

## Overlapping work

`none` — `gh api repos/daniel-saezv/agent-scaffold-kit/pulls?state=open` returned an empty list, and `git ls-remote --heads origin` showed only `main` before this task's branch; all other `docs/tasks/` folders are verified and merged. Planned paths: `.agents/rpi/VERSION`, `.agents/rpi/task-schemas.txt`, `scripts/upgrade.sh`, `scripts/test-upgrade.sh`, `.github/workflows/ci.yml`, `README.md`, `docs/DEVELOPMENT.md`, `.agents/rpi/WORKFLOW.md`. The framework-owned ones are allowed because this is a dedicated workflow task.

## Work items

1. **Declare the kit version and supported schemas.** Files: `.agents/rpi/VERSION`, `.agents/rpi/task-schemas.txt`. Add `0.1.0` and `1`, each as a single line ending in a newline. Both are covered by `.agents/rpi` in the export manifest, so `scripts/install.sh` records them in new installs unchanged. **AC-1.**
2. **Add `scripts/upgrade.sh`.** Files: `scripts/upgrade.sh`. Implement the refusals, the no-op, staging, replace-and-prune of manifest paths, and the final printed summary exactly as described in the Goal, using only POSIX utilities. Preserve executable bits. Leave `scripts/install.sh` unchanged. **AC-2, AC-3, AC-4, AC-5, AC-6, AC-7, AC-8.**
3. **Add upgrade tests and wire them into CI.** Files: `scripts/test-upgrade.sh`, `.github/workflows/ci.yml`. Use temporary fixtures outside the repository, built by installing the kit then altering them, cleaned up on exit. Cover each acceptance criterion below. Add `sh scripts/test-upgrade.sh` and `dash scripts/test-upgrade.sh` to the CI run. **AC-9.**
4. **Document the command.** Files: `README.md`, `docs/DEVELOPMENT.md`, `.agents/rpi/WORKFLOW.md`. In the README replace "upgrades are out of scope" with upgrade usage, version recording, and the refusal conditions. In `docs/DEVELOPMENT.md` document `.agents/rpi/VERSION`, `.agents/rpi/task-schemas.txt`, `scripts/upgrade.sh`, the new test, and add the test to the command list. In `WORKFLOW.md` section 10, state that upgrade replaces the framework-owned paths and records the version in `.agents/rpi/VERSION`, and that it refuses unsupported task schemas. `scripts/install.sh` stays unchanged, so the docs say install never overwrites and upgrading uses `scripts/upgrade.sh`. **AC-10.**

## Acceptance criteria

- AC-1: `.agents/rpi/VERSION` contains exactly `0.1.0` and `.agents/rpi/task-schemas.txt` contains exactly `1`, each as one line; a fresh `scripts/install.sh` install into a temporary directory contains both files with the same content.
- AC-2: `scripts/upgrade.sh` exists, is POSIX `sh` with no third-party dependencies, and exits non-zero with a diagnostic, leaving the target byte-for-byte unchanged, when arguments are missing or extra, the target is not a directory, the target has no installed framework, or the pinned version is malformed or differs from the kit's `.agents/rpi/VERSION`.
- AC-3: Given an installed project whose recorded version is older than the kit's (or has no `.agents/rpi/VERSION`), `sh scripts/upgrade.sh <target> 0.1.0` exits 0, replaces every manifest path with the kit's content, deletes files inside those paths that the kit does not ship, and sets `.agents/rpi/VERSION` in the target to the pinned version.
- AC-4: After that upgrade, `AGENTS.md`, `README.md`, `scripts/check.sh`, every real `docs/tasks/<id>/` folder, and the target's git `core.hooksPath` are byte-for-byte unchanged, and files outside the manifest paths are neither added nor removed.
- AC-5: When any real task `docs/tasks/<id>/task.yaml` in the target has an unsupported `schema` value (not listed in the kit's `.agents/rpi/task-schemas.txt`) or no readable `schema`, the upgrade exits non-zero naming the task, and the target is byte-for-byte unchanged. The `_template` folder is not used for this check.
- AC-6: When the target's recorded version is greater than the pinned version, the upgrade refuses as a downgrade and the target is unchanged; when it equals the pinned version, the upgrade exits 0, reports that nothing changed, and leaves the target unchanged.
- AC-7: When a framework-owned manifest path in the target is a symlink, the upgrade refuses and the target is unchanged.
- AC-8: After a successful upgrade, `sh "$TARGET/scripts/check.sh"` passes in the target and the target's `.agents/rpi/hooks/pre-push` is executable.
- AC-9: `sh scripts/test-upgrade.sh` and `dash scripts/test-upgrade.sh` exit 0 covering AC-2 through AC-8, and `.github/workflows/ci.yml` runs both.
- AC-10: `README.md`, `docs/DEVELOPMENT.md`, and `.agents/rpi/WORKFLOW.md` section 10 describe the upgrade command, `.agents/rpi/VERSION`, `.agents/rpi/task-schemas.txt`, and the refusal conditions; `scripts/upgrade.sh` and `scripts/test-upgrade.sh` are absent from `.agents/rpi/export-paths.txt`; `sh scripts/check.sh` exits 0.

## Risks and out of scope

- **Version source:** the upgrade runs from a kit checkout at the pinned version; it does not fetch from the network or resolve git tags. Creating tags or releases is out of scope.
- **Dual schema declarations:** `scripts/rpi-check.sh` still hardcodes schema `"1"`, and `.agents/rpi/task-schemas.txt` declares it separately. Making the checker read that file is out of scope; a future schema change must update both.
- **Not fully atomic:** staging is validated before any change, but the replacement phase moves several paths in sequence and an I/O failure midway could leave a mixed state; the script reports this and the user can rerun it or restore from git.
- **Customized framework files:** local edits inside framework-owned paths are replaced by design (documented ownership); recovery is via git.
- **Out of scope:** migrating task files between schemas, upgrading seeds, changing git hooks configuration, and changes to `scripts/install.sh`.

## Self-review

- **Dependencies:** PASS — WI-1 supplies the version and schema files that WI-2 reads; WI-3 tests WI-2; WI-4 documents the finished behavior. No item depends on a later one.
- **Non-circular ACs:** PASS — every AC is checkable from repository files, script exit codes, and temporary fixtures; none depends on Verify or PR readiness.
- **Coverage:** PASS — WI-1 covers AC-1; WI-2 covers AC-2 to AC-8; WI-3 covers AC-9 (and exercises AC-2 to AC-8); WI-4 covers AC-10.
- **Size:** 4 work items, 8 distinct repository files, 10 acceptance criteria. PASS — one session.

## Amendments
