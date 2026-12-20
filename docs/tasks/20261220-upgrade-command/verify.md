# Verify: upgrade command for installed projects

Verifier: antigravity / unknown. Session: separate verification session (different tool and provider); implementation used claude-code / claude-sonnet-5-5.
Synced revision: cb565ec65e4e1d35a25979e34f28c7a618bf7e9c (informative reference only).

Implemented by: claude-code / claude-sonnet-5-5

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File inspection and fresh install probe | `.agents/rpi/VERSION` is 1 line (`0.1.0`, 6 bytes) and `.agents/rpi/task-schemas.txt` is 1 line (`1`, 2 bytes); fresh `sh scripts/install.sh` into a temp dir matched both files byte-for-byte via `cmp -s`. | PASS |
| AC-2 | POSIX syntax check and refusal tests | `sh -n scripts/upgrade.sh` and `dash -n scripts/upgrade.sh` exited 0; code review of `scripts/upgrade.sh:1-170` confirms POSIX `sh` and standard utilities only; `sh`/`dash scripts/test-upgrade.sh` verified missing/extra args, missing/file target, uninstalled target, malformed version, and mismatched version exit non-zero with diagnostics and unchanged target. | PASS |
| AC-3 | Upgrade probe and test suite | Independent probe upgraded an older-version (`0.0.1`) install and verified `diff -r` passed for every path in `.agents/rpi/export-paths.txt`, stale file `.agents/rpi/extra-stale` was deleted, and `.agents/rpi/VERSION` became `0.1.0`; `test-upgrade.sh` also passed both `0.0.1` and missing-VERSION upgrades. | PASS |
| AC-4 | Byte-for-byte preservation probe and test suite | Independent probe confirmed `cksum` unchanged for customized `AGENTS.md`, `README.md`, `scripts/check.sh`, `outside.txt`, and `docs/tasks/20261220-sample/task.yaml`, and `git config --local --get core.hooksPath` stayed `.my-hooks`; `test-upgrade.sh` verified the same under `sh` and `dash`. | PASS |
| AC-5 | Schema refusal tests and code review | `scripts/upgrade.sh:128-150` skips `_template` and checks each real `docs/tasks/<id>/task.yaml` against `.agents/rpi/task-schemas.txt`; `sh`/`dash scripts/test-upgrade.sh` verified unsupported schema `"2"`, missing `schema:` line, and missing `task.yaml` refuse naming `20260101-real` with unchanged target, while invalid `_template` schema is ignored. | PASS |
| AC-6 | Downgrade and same-version tests | `sh`/`dash scripts/test-upgrade.sh` verified version `9.0.0` is refused with `downgrades are refused` and unchanged target, and version `0.1.0` exits 0 reporting `nothing changed` with unchanged target. | PASS |
| AC-7 | File and directory symlink refusal probes | `sh`/`dash scripts/test-upgrade.sh` verified symlinked `scripts/rpi-check.sh` is refused with unchanged target; independent probe verified symlinked `.agents/rpi` directory is also refused with `symlink` diagnostic (`scripts/upgrade.sh:111-124`). | PASS |
| AC-8 | Post-upgrade target check and hook mode probe | After upgrading a project containing a valid real task, `sh "$TARGET/scripts/check.sh"` exited 0 and `[ -x "$TARGET/.agents/rpi/hooks/pre-push" ]` succeeded; `test-upgrade.sh:143-146` also passed under `sh` and `dash`. | PASS |
| AC-9 | Test execution and CI review | `sh scripts/test-upgrade.sh` and `dash scripts/test-upgrade.sh` both exited 0 (`test-upgrade: OK (18 cases)`) covering AC-2 through AC-8; `.github/workflows/ci.yml:29-30` runs both commands. | PASS |
| AC-10 | Documentation, manifest, and repository check review | `README.md:22-35`, `docs/DEVELOPMENT.md:37-43,57-63`, and `.agents/rpi/WORKFLOW.md:197` document the upgrade command, `.agents/rpi/VERSION`, `.agents/rpi/task-schemas.txt`, and refusal conditions; `.agents/rpi/export-paths.txt:1-8` omits `scripts/upgrade.sh` and `scripts/test-upgrade.sh`; `sh scripts/check.sh` and `dash scripts/check.sh` exited 0 (`rpi-check: OK`, `OK`). | PASS |

Overall verdict: PASS
