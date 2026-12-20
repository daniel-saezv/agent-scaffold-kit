# rpi-kit

A vendor-neutral **Research → Plan → Implement → Verify** (RPI) workflow scaffold for repositories where humans and coding agents collaborate through plain files in git.

Everything works by reading and writing files inside the repository—no vendor-specific configs, databases, or external dependencies.

## Install

Run the dependency-free POSIX `sh` installer against a new or existing directory:

```sh
sh scripts/install.sh /path/to/your-repo
```

The installer:

1. Copies every framework-owned path listed in `.agents/rpi/export-paths.txt` into the target directory.
2. Copies the generic project seeds from `.agents/rpi/seeds/` (`AGENTS.md`, `README.md`, and executable `scripts/check.sh`).
3. **Never overwrites existing files.** Pre-existing files at either seed or framework paths are skipped and reported.
4. When the target is a git repository, sets `core.hooksPath` to `.agents/rpi/hooks` if it is unset (or already set to `.agents/rpi/hooks`). If another `core.hooksPath` is already configured, or the target is not a git repository, it prints a warning and leaves git config unchanged.

`scripts/install.sh` never upgrades; use the upgrade command below.

## Upgrade

Check out the rpi-kit version you want to pin, then run the upgrade from that checkout:

```sh
sh scripts/upgrade.sh /path/to/your-repo 0.2.0
```

The version argument must equal the checkout's `.agents/rpi/VERSION`. The upgrade replaces only the framework-owned paths in `.agents/rpi/export-paths.txt` (files the new version no longer ships inside those paths are removed) and records the installed version in `.agents/rpi/VERSION`. `AGENTS.md`, `README.md`, `scripts/check.sh`, real `docs/tasks/<id>/` folders, seeds, and git config are never touched.

Version 0.2.0 upgrades schema-1 task states to schema 2, adding blank `plan_review_tool` and `plan_review_model` fields while preserving prior state. It stages migrations before writing and records the installed version only after task states migrate. It refuses, changing nothing, when the target has no installed framework, the pinned version is malformed or does not match the checkout, the installed version is newer (downgrade), a framework-owned or real task path is a symlink, or any real task has a missing or unsupported `schema` (supported values are listed in `.agents/rpi/task-schemas.txt`). Repeating a completed upgrade is a no-op.

## What gets installed

- **Framework-owned:** `.agents/rpi/` (including `WORKFLOW.md`, `hooks/pre-push`, `export-paths.txt`, and `seeds/`), `.agents/skills/rpi-research/`, `.agents/skills/rpi-plan/`, `.agents/skills/rpi-implement/`, `.agents/skills/rpi-verify/`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, and `scripts/test-rpi-check.sh`.
- **Seeds copied when absent (project-owned thereafter):** `AGENTS.md`, `README.md`, and `scripts/check.sh`.

## Workflow at a glance

Task state lives under `docs/tasks/<id>/`, with `task.yaml` as the only structured state file and prose-only Markdown (`research.md`, `plan.md`, `log.md`, `verify.md`):

1. **Research (`research` / `draft`)** — explore read-only, record findings and overlapping work.
2. **Plan (`plan` / `draft`)** — write `plan.md`, open a draft pull request, wait for explicit named approval.
3. **Implement (`implement` / `approved`)** — record approval, sync with base, implement planned files, push to the draft PR.
4. **Verify (`verify` / `approved` → `verified`)** — independently verify each acceptance criterion and mark the PR ready only when every criterion passes.

Run `sh scripts/check.sh` before finishing any phase or opening a pull request.

## Git hooks and host enforcement

The framework-owned `pre-push` hook at `.agents/rpi/hooks/pre-push` blocks direct pushes (including deletions) to the resolved remote base branch and runs `sh scripts/check.sh` on all other pushes. Client-side hooks can be bypassed (for example with `--no-verify`). Host enforcement such as branch protection or required CI is optional and never assumed.

## Contributing

Contributor notes and verification commands for developing rpi-kit itself live in `docs/DEVELOPMENT.md`.
