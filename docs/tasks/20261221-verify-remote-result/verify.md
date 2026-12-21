# Verify: Verification observes the remote result of its last push

Verifier: Antigravity / unspecified. Session: separate subagent session; shares tool and model (Antigravity / unspecified) with Implement.
Synced revision: 7d9dae1c3708ea1dd638bcec442a38b0d9c2b359 (informative reference only).

Implemented by: Antigravity / unspecified

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review | `.agents/rpi/REWORK.md:85-87` adds `## Remote result` requiring Verify, after its last push, to observe checks, statuses, and merge-blocking conditions without assuming a specific platform, check set, merge requirement, or trigger timing, explicitly noting checks that only run once a PR is no longer a draft. | PASS |
| AC-2 | File review | `.agents/rpi/REWORK.md:91-92` requires waiting in bounded intervals with a clear time limit (`Pending checks`) and routes unreachable host, missing access/tooling, unknown status, or expired wait bound to "Verify blocked", explicitly stating unobservable state is never reported as `PASS`. | PASS |
| AC-3 | File review | `.agents/rpi/REWORK.md:89,93` preserves that Verify never fixes code, commits, settings, or PRs, and routes code- or commit-fixable failures through "Going back" (returning a ready PR to draft) and "Code route" inside `Automatic repair cycle: N of 2`. | PASS |
| AC-4 | File review | `.agents/rpi/REWORK.md:94` requires stopping with the exact blocker and a precise question without entering the repair loop or setting `status: "verified"` for human-required blockers (permissions, repository settings, approvals, commit signing, etc.). | PASS |
| AC-5 | File review and line count | `.agents/rpi/WORKFLOW.md:42,52,57-58,77` references `## Remote result` in `REWORK.md` and updates `verify` / `verified` exit, "After Verify", "Stop points", and "When something else happens"; `wc -l .agents/rpi/WORKFLOW.md` reports `89` lines (<= 160). | PASS |
| AC-6 | File review and line count | `.agents/skills/rpi-verify/SKILL.md:38,40-42,44,48-52` instructs Verify to keep `status: "approved"` until observed, mark the PR ready first if checks require non-draft, record `Remote observation:`, route failures/human blockers/unobservable state via `REWORK.md`, observe the final push, and never fix code/config; `wc -l .agents/skills/rpi-verify/SKILL.md` reports `52` lines (<= 80). | PASS |
| AC-7 | File review and git diff | `docs/tasks/_template/verify.md:13` adds `Remote observation:` outside the AC table (which ends at line 10); `git diff origin/main...HEAD -- .agents/rpi/CHECKER.md docs/tasks/_template/task.yaml` is empty. | PASS |
| AC-8 | File review and command run | `.agents/rpi/VERSION` is `0.5.2`, `skills/install-rpi-kit/SKILL.md:8` is `Pinned version: 0.5.2`, `README.md:54,77,78` uses `v0.5.2` / `0.5.2`; `sh scripts/check.sh` (`OK`), `sh scripts/test-rpi-check.sh` (`242 cases passed under sh and dash (484 runs); 48 rules covered by failing and passing cases; 18 hook runs passed`), `sh scripts/test-install.sh` (`OK (72 cases)`), `sh scripts/test-upgrade.sh` (`OK (32 cases)`), `sh scripts/release-check.sh validate` (`version 0.5.2 and skill pin match`), and `sh scripts/release-check.sh framework origin/main` (`framework version guard passed`) all exited 0. | PASS |

Overall verdict: PASS
Remote observation: PR #54 on `7d9dae1c3708ea1dd638bcec442a38b0d9c2b359` reported `mergeable: MERGEABLE`, `mergeStateStatus: CLEAN`, and all checks `SUCCESS` (`CI / Release guard`, `CI / Checks`, `CodeQL / Analyze (actions)`, `CodeQL`). Final Verify push will be observed after push and marking PR ready.
