# Development Guide

Contributor notes for developing this workflow kit itself. This file is **not** exported to adopting projects (it is intentionally omitted from `.agents/rpi/export-paths.txt`).

## Generic root seeds

Until a dedicated installer exists, the repository's root `AGENTS.md`, `README.md`, and `scripts/check.sh` double as clean-export seeds. Keep them generic and usable in any adopting project without edits:

- Do not add kit-specific contributor notes, internal task references, or links to `docs/DEVELOPMENT.md` in any of the three root seeds.
- Put kit-specific development guidance here.

## Framework development

Modify framework-owned files only in a dedicated workflow task, following `.agents/rpi/WORKFLOW.md`. The framework-owned paths are:

- `.agents/rpi/`
- `.agents/skills/rpi-research/`
- `.agents/skills/rpi-plan/`
- `.agents/skills/rpi-implement/`
- `.agents/skills/rpi-verify/`
- `docs/tasks/_template/`
- `scripts/rpi-check.sh`
- `scripts/test-rpi-check.sh`

Before finishing any phase or opening a pull request, run both entry points and the checker test harness under both `sh` and `dash`:

```sh
sh scripts/check.sh
dash scripts/check.sh
sh scripts/test-rpi-check.sh
dash scripts/test-rpi-check.sh
```

Enable the framework-owned `pre-push` hook locally with `git config core.hooksPath .agents/rpi/hooks`. This repository also includes an optional, informational GitHub Actions workflow at `.github/workflows/ci.yml` that runs the four commands above on `pull_request` and `push`. It applies to `rpi-kit`'s own repository only and is intentionally **not** exported (omitted from `.agents/rpi/export-paths.txt`). Host enforcement such as branch protection or required CI is optional and never assumed.

`scripts/test-rpi-check.sh` creates isolated temporary fixtures outside the repository and cleans them up on exit. Do not commit test fixtures to the repository.

## Clean export

`.agents/rpi/export-paths.txt` is the **sole** manifest of exported paths (one literal repository-relative file or directory per line, with no globs). It lists the framework-owned paths plus the three fresh-export root seeds (`AGENTS.md`, `README.md`, `scripts/check.sh`). It must never list `docs/DEVELOPMENT.md`, real `docs/tasks/<id>/` folders, or unrelated repository files.

A full repository checkout or a host "Use this template" copy is **not** a clean export. To produce a clean export from a committed revision, read the manifest from that same revision and pass it to `git archive` without duplicating the path list in the command:

```sh
REF=HEAD
DEST=/path/to/new-project
mkdir -p "$DEST"
set --
while IFS= read -r path; do
	[ -n "$path" ] && set -- "$@" "$path"
done <<EOF
$(git show "$REF:.agents/rpi/export-paths.txt")
EOF
[ "$#" -gt 0 ] || { printf 'export manifest is empty\n' >&2; exit 1; }
git archive --format=tar "$REF" -- "$@" | tar -x -C "$DEST"
```

The resulting directory contains only the manifest entries and passes `sh scripts/check.sh` unchanged:

```sh
sh "$DEST/scripts/check.sh"
```

This export is for fresh installs only. The manifest is an export allowlist, not permission to overwrite project-owned files or exported seeds (`AGENTS.md`, `README.md`, `scripts/check.sh`) during an upgrade.

## Installer follow-up

Implementing an installer or updater is out of scope for the current workflow task. A future installer task should:

- Consume `.agents/rpi/export-paths.txt` for fresh exports.
- Update only framework-owned paths during upgrades, leaving project-owned files (`AGENTS.md`, `scripts/check.sh`, real `docs/tasks/<id>/` folders) and exported seeds (`README.md`) untouched.
- Introduce dedicated seed files under `.agents/rpi/seeds/` so the root `AGENTS.md`, `README.md`, and `scripts/check.sh` no longer have to serve as generic seeds.
