# Verify: Define and enforce spike and epic profiles

Verifier: Antigravity / unspecified. Session: separate session from implementation, sharing the same tool (Antigravity) and unspecified model.
Synced revision: 33c53adc449e6bc180c6d98084d70f0446dd73f9 (informative reference only).

Implemented by: Antigravity / unspecified

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File inspection and diff check against `main` (`f165abe8bb917e4959ff8091e6d17ed97fd3d9ad`) | `.agents/rpi/VERSION` is `0.2.0`; `.agents/rpi/task-schemas.txt` lists `1` and `2`; `git diff --name-only FETCH_HEAD...HEAD` touches none of `docs/tasks/_template/task.yaml`, `.agents/rpi/VERSION`, `.agents/rpi/task-schemas.txt`, or other real `docs/tasks/*/task.yaml` files; `scripts/test-rpi-check.sh:400-417` retains `RPI-SKIP-TRIVIAL` rejection for `spike` and `epic`. | PASS |
| AC-2 | File inspection | `.agents/rpi/CHECKER.md:33` updates `RPI-TYPE` to note profile-specific rules for `trivial`, `spike`, and `epic`; `.agents/rpi/CHECKER.md:89-100` documents `RPI-SPIKE-REPORT`, `RPI-SPIKE-PROTOTYPE`, `RPI-EPIC-CHILD-FORMAT`, `RPI-EPIC-CHILD-UNIQUE`, `RPI-EPIC-CHILD-REQUIRED`, and `RPI-EPIC-CHILD-VERIFIED` as backticked bullets matching `scripts/rpi-check.sh`. | PASS |
| AC-3 | Code review and offline grep check | `scripts/rpi-check.sh:258-270` (`has_spike_prototype`) tolerates optional BOM/CRLF and checks `^Prototype: none$` or `^Prototype: disposable - [^[:space:]]`; `scripts/rpi-check.sh:666-673` requires `report.md` in `verify` only and checks `plan.md` when present. No `git` calls or `RPI-*` comments exist in `scripts/rpi-check.sh`. | PASS |
| AC-4 | Code review | `scripts/rpi-check.sh:277-416` (`CHILD_AWK`, `line_in_list`, `check_epic_child`) and `scripts/rpi-check.sh:676-711` parse `## Child tasks` up to the next `#`/`##` heading with BOM/CRLF tolerance, validate date/slug/summary, reject duplicates and self-references, require at least one valid child when non-`draft`, and verify child schema-`"2"` `task.yaml`, non-`epic` type, `verified` status, blank `verify_skipped_reason`, existing `verify.md`, and distinct nonblank `task_branch`/`pull_request` without clobbering parent `t_*` variables. | PASS |
| AC-5 | File inspection and `wc -l` | `.agents/rpi/WORKFLOW.md:39` reads ``### Schema `"2"` keys (23 required)``; `.agents/rpi/WORKFLOW.md:71` summarizes `change`, `trivial`, `spike`, and `epic` profiles; `wc -l .agents/rpi/WORKFLOW.md` = `149` (≤ 160). | PASS |
| AC-6 | File inspection and `wc -l` | `spike` and `epic` guidance added to `.agents/skills/rpi-research/SKILL.md:20` (35 lines), `.agents/skills/rpi-plan/SKILL.md:20` (71 lines), `.agents/skills/rpi-implement/SKILL.md:24` (40 lines), and `.agents/skills/rpi-verify/SKILL.md:28` (62 lines) — all ≤ 80 lines. Comment hints for both profiles added at `docs/tasks/_template/plan.md:6-7`. | PASS |
| AC-7 | Test diff review | `scripts/test-rpi-check.sh:348-570` adds `setup_spike`, `add_child`, `setup_epic`, updates `profile-spike`/`profile-epic` and skip-rejection cases, and includes passing and failing cases for all six new rules covering BOM/CRLF, malformed/missing/indented/blank lines, section boundaries, duplicates, self-reference, draft zero-child epic, missing/invalid/non-verified/nested/skipped children, and shared `task_branch`/`pull_request` with the epic and between children. | PASS |
| AC-8 | Command execution | Under both `sh` and `dash`, all 8 commands exited `0`: `check.sh` (`rpi-check: OK` / `OK`), `test-rpi-check.sh` (`239 cases passed under sh and dash (478 runs); 48 rules covered by failing and passing cases; 14 hook runs passed`), `test-install.sh` (`OK (14 cases)`), `test-upgrade.sh` (`OK (20 cases)`). | PASS |

Overall verdict: PASS
