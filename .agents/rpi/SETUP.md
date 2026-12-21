# SETUP.md

Read this for the first task after an install (the adoption task), to enable the git hook, or before changing project-owned files, marked blocks, seeds or the installed kit version.

## Adoption task

The first RPI task after an install reconciles the repository's existing agent instructions with the workflow and makes all checks pass.

- It starts on the install branch, where the install is its first commit, and reuses that branch's draft pull request.
- It is the only task that may close Research, Plan or Implement while project checks fail. Its closeout runs `sh scripts/rpi-check.sh` and notes the failing project checks.
- `sh scripts/rpi-check.sh` must always pass.
- Its Verify requires every check in `sh scripts/check.sh` to pass.

Every later task follows the normal rules.

## Git hooks

The kit ships an executable hook at `.agents/rpi/hooks/pre-push`. Enable it locally with:

```sh
git config core.hooksPath .agents/rpi/hooks
```

- It blocks direct pushes, including deletions, to the resolved remote base branch.
- It runs `sh scripts/rpi-check.sh` on every other push.
- Git does not enable tracked hooks by itself, and client-side hooks can be bypassed, for example with `--no-verify`.
- Host enforcement, such as branch protection or CI running `sh scripts/check.sh`, is optional and never assumed.

## Ownership and upgrades

When asked to upgrade the installed kit, read and follow the official [upgrade skill](https://github.com/daniel-saezv/agent-scaffold-kit/blob/main/skills/upgrade-rpi-kit/SKILL.md). It finds the latest published release, previews the changes for approval, and delivers a checked pull request.

- **Project-owned, never overwritten or removed on upgrade:** `AGENTS.md`, `README.md`, `scripts/check.sh`, and real `docs/tasks/<id>/` folders.
- **`scripts/check.sh`:** runs `scripts/rpi-check.sh`, then the project checks added in its project-checks section.
- **Seeds:** generic `AGENTS.md`, `README.md` and `scripts/check.sh` under `.agents/rpi/seeds/` are copied into a repository only where the file is absent, and never overwritten on install or upgrade.
- **Marked blocks:** the installer and the upgrader edit project-owned files only between `rpi-kit:begin <name>` and `rpi-kit:end <name>` markers: `read-first` in agent instruction files, `run-check` in `scripts/check.sh`.
  - Edits need consent: `--dry-run` previews, `--yes` approves, otherwise a terminal asks once.
  - The upgrader adds missing blocks and updates outdated block bodies, keeping the surrounding content. Malformed markers make it refuse before any change.
  - To remove a block, delete the lines from its begin marker through its end marker.
- **Upgrade:** `scripts/upgrade.sh [--dry-run] [--yes] <target-dir> <version>`, run from a kit checkout at that version.
  - It replaces the framework-owned paths, migrates supported real task schemas, and records the version in `.agents/rpi/VERSION`.
  - It refuses, changing nothing, on a downgrade, a version mismatch, symlinks, malformed blocks, or an unsupported real task schema.
  - A same-version rerun applies consented marked-block edits and is otherwise a no-op.
  - It does not change git config.
