# Log: POSIX sh install command and dedicated seeds

## Plan round 1 (2026-12-20)

- Trigger: initial plan after Research (`3a098d7`).
- Research impact: no research impact.
- Changes: wrote `docs/tasks/20261220-install-command/plan.md` with 4 work items covering `.agents/rpi/seeds/`, narrowed `.agents/rpi/export-paths.txt`, `scripts/install.sh`, rewritten root `README.md` and updated docs, and `scripts/test-install.sh` + CI wiring.
- Self-review: dependencies PASS, non-circular ACs PASS, coverage PASS, size PASS (4 work items, 10 distinct repository files, 10 acceptance criteria).

## Approval (2026-12-20)

- Approved by: `daniel-saezv (chat)`
- Approval quote: `"I approve docs/tasks/20261220-install-command/plan.md"`
- Preflight and sync: clean working tree on `task/20261220-install-command`; remote matched `HEAD` (`c7150450e1209ac294df53f48b2baf28b50b41a1`); `git fetch origin main` showed 0 commits ahead of `HEAD`.

## Work item 1 (2026-12-20)

- Work item: 1 (AC-1, AC-2), copilot-cli / gemini-helium
- Preflight: clean tree, synced with `origin/main`.
- Actions: Copied generic `AGENTS.md`, `README.md`, and executable `scripts/check.sh` into `.agents/rpi/seeds/`. Removed root `AGENTS.md`, `README.md`, and `scripts/check.sh` from `.agents/rpi/export-paths.txt` so the manifest lists only framework-owned paths.
- Deviations: none.
- Check results: verified in suite run below.

## Work item 2 (2026-12-20)

- Work item: 2 (AC-3, AC-4, AC-5, AC-6, AC-7), copilot-cli / gemini-helium
- Preflight: clean relative to planned files.
- Actions: Added executable POSIX `sh` installer `scripts/install.sh` (not listed in `export-paths.txt`). Copies manifest paths and `.agents/rpi/seeds/` without overwriting existing files, preserves executable bits, warns on non-git targets without running `git init`, enables `core.hooksPath=.agents/rpi/hooks` when unset or already matching, and warns without overwriting custom `core.hooksPath`.
- Deviations: none.
- Check results: verified in suite run below.

## Work item 3 (2026-12-20)

- Work item: 3 (AC-8, AC-9), copilot-cli / gemini-helium
- Preflight: clean relative to planned files.
- Actions: Rewrote root `README.md` to describe rpi-kit itself (including `scripts/install.sh`, `.agents/rpi/seeds/`, ownership, hooks, and upgrades out of scope). Updated `.agents/rpi/WORKFLOW.md` section 10 and `docs/DEVELOPMENT.md` to document `.agents/rpi/seeds/`, `scripts/install.sh`, `scripts/test-install.sh`, and the narrowed manifest.
- Deviations: none.
- Check results: verified in suite run below.

## Work item 4 (2026-12-20)

- Work item: 4 (AC-10), copilot-cli / gemini-helium
- Preflight: clean relative to planned files.
- Actions: Added executable POSIX `sh` test harness `scripts/test-install.sh` covering invalid usage, fresh non-git install, existing git repo install, no-overwrite behavior, and custom `core.hooksPath` preservation under both `sh` and `dash`. Wired `sh scripts/test-install.sh` and `dash scripts/test-install.sh` into `.github/workflows/ci.yml`.
- Deviations: replaced recursive `copy_tree` in `scripts/install.sh` with a POSIX `find` loop after `test-install.sh` caught global variable clobbering across recursive calls in POSIX `sh`.
- Check results: `sh scripts/check.sh`, `dash scripts/check.sh`, `sh scripts/test-rpi-check.sh` (184 cases, 368 runs, 14 hook runs), `dash scripts/test-rpi-check.sh`, `sh scripts/test-install.sh` (14 cases), and `dash scripts/test-install.sh` (14 cases) all exited 0.
