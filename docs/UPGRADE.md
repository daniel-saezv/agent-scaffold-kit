# Upgrading agent-scaffold-kit

This is the full reference for `scripts/upgrade.sh`. Installation is described in [INSTALL.md](INSTALL.md).

## Upgrade

Check out the agent-scaffold-kit version you want to pin, then preview or run the upgrade from that checkout:

```sh
sh scripts/upgrade.sh --dry-run /path/to/your-repo <version>
sh scripts/upgrade.sh --yes /path/to/your-repo <version>
```

The version argument must equal the checkout's `.agents/rpi/VERSION`. The upgrade replaces only the framework-owned paths in `.agents/rpi/export-paths.txt` (files the new version no longer ships inside those paths are removed) and records the installed version in `.agents/rpi/VERSION`. `--dry-run` changes nothing. Existing project-owned files are changed only with `--yes` or an affirmative terminal `[y/N]` prompt: missing canonical `read-first` and `run-check` blocks are added, outdated block bodies are replaced, matching blocks and `rpi-check.sh`/`WORKFLOW.md` references are left alone, and malformed markers refuse the upgrade. Same-version reruns apply consented marked-block edits without replacing framework files. `AGENTS.md`, `README.md`, `scripts/check.sh`, real `docs/tasks/<id>/` folders, seeds, and git config are otherwise never touched wholesale.

Version 0.2.0 upgrades schema-1 task states to schema 2, adding blank `plan_review_tool` and `plan_review_model` fields while preserving prior state. It stages migrations before writing and records the installed version only after task states migrate. It refuses, changing nothing, when the target has no installed framework, the pinned version is malformed or does not match the checkout, the installed version is newer (downgrade), a framework-owned or real task path is a symlink, or any real task has a missing or unsupported `schema` (supported values are listed in `.agents/rpi/task-schemas.txt`). Repeating a completed upgrade is a no-op.
