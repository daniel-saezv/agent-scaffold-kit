# Verify: Prepare the first published release (0.3.0)

Verifier: Claude Code subagent / unspecified. Session: separate subagent session that did not implement the task; it shares the tool (Claude Code) with the implementer and the model is unspecified for both.
Synced revision: bf31853 (informative reference only).

Implemented by: Claude Code / unspecified

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review | `.agents/rpi/VERSION:1` is `0.3.0`; `skills/install-rpi-kit/SKILL.md:8` is `Pinned version: 0.3.0`, no `0.2.0` under `skills/`; `README.md:53` ends `your-repo 0.3.0` | PASS |
| AC-2 | grep + run | no `0.2.0` in `scripts/test-upgrade.sh`; line 92 compares to `"$version"` (read from `VERSION` on line 8); `sh` and `dash` runs: OK (22 cases) | PASS |
| AC-3 | Run with `GIT_CONFIG_GLOBAL` set to a file with `hooksPath = /nonexistent` | `sh` and `dash scripts/test-install.sh` exit 0, OK (70 cases), no FAIL lines | PASS |
| AC-4 | Run without the variable + file review | both shells OK (70 cases); `scripts/test-install.sh:23-28` unsets `GIT_CONFIG_*`, sets `HOME`/`XDG_CONFIG_HOME` inside `$suite`, `GIT_CONFIG_NOSYSTEM=1`, before any fixture; per-case `HOME` (lines 345, 349) is also inside `$suite` | PASS |
| AC-5 | File review | `docs/DEVELOPMENT.md:76` `## Releasing`, steps 1-6 at lines 79-84 in the required order, human-creates-tag statement at line 83, git-config isolation note at line 86 | PASS |
| AC-6 | Ran all eight commands | `check.sh` (sh, dash): OK; `test-rpi-check.sh` (sh, dash): 239 cases passed; `test-install.sh`: OK (70); `test-upgrade.sh`: OK (22); all exit 0 | PASS |
| AC-7 | `git diff --stat origin/main...HEAD`, `git tag` | 10 files: the six planned files plus four under `docs/tasks/20261220-first-release/`; only `.agents/rpi/VERSION` is framework-owned; `git tag` is empty | PASS |

Overall verdict: PASS
