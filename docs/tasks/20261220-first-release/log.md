# Log: Prepare the first published release (0.3.0)

## Entries

### 2026-12-20

- Work item: Research and Plan round 1 (AC-1 to AC-7)
- Implemented by: n/a (no implementation yet)
- Preflight: working tree clean on `claude/sleepy-turing-4bxqze`; base `main` resolved with `git ls-remote --symref origin HEAD`.
- Actions: reproduced the `GIT_CONFIG_GLOBAL` failure (2 of 70 cases); found the hardcoded `0.2.0` in `scripts/test-upgrade.sh`; wrote `research.md` and `plan.md`; self-review: 4 work items, 7 files, 7 ACs, no conflicts.
- Deviations: task branch is the session-designated `claude/sleepy-turing-4bxqze`, not `task/<id>`; no draft pull request opened because the session forbids it unless the human asks.
- Check results: see the closeout report.

### 2026-12-20 (approval)

- Approval: the human replied "Approve plan" to the request to approve `docs/tasks/20261220-first-release/plan.md`; the human also chose to open the draft pull request (https://github.com/daniel-saezv/agent-scaffold-kit/pull/17).

### 2026-12-20 (implementation)

- Work item: 1-4 (AC-1 to AC-7)
- Implemented by: Claude Code / unspecified
- Preflight: clean tree before edits; `main` had not moved (no sync needed).
- Actions: bumped `.agents/rpi/VERSION`, the skill pin, and the `README.md` upgrade example to 0.3.0; `scripts/test-upgrade.sh` now compares against `$version`; `scripts/test-install.sh` unsets `GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM`, `GIT_CONFIG_COUNT`, `GIT_CONFIG_PARAMETERS`, sets `GIT_CONFIG_NOSYSTEM=1`, and uses an empty `HOME`/`XDG_CONFIG_HOME` inside the suite directory; added `## Releasing` to `docs/DEVELOPMENT.md`.
- Deviations: WI-2 mentioned optionally unsetting `GIT_DIR`/`GIT_WORK_TREE`; not done because they do not affect config lookup and the fixtures never set them.
- Check results: `sh`/`dash` of `scripts/check.sh`, `test-rpi-check.sh`, `test-install.sh` (70 cases), and `test-upgrade.sh` (22 cases) all exit 0; `test-install.sh` also passes under `sh` and `dash` with `GIT_CONFIG_GLOBAL` set to a file with `hooksPath = /nonexistent`.
