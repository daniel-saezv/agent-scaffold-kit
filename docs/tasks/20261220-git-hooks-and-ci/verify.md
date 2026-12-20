# Verify: Framework-owned git hooks and optional CI

Verifier: claude-code / unspecified. Session: separate session and different tool from Implement (copilot-cli / gemini-helium); did not implement the task.
Synced revision: fd65bbff18b2981ef90b3577548d283f162dfa4d (contains `origin/main` e33a7ba; `plan.md` unchanged since approval, last edited in 4283fe2).

Implemented by: copilot-cli / gemini-helium

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review, `git ls-files -s`, `dash -n`, manifest review | `.agents/rpi/hooks/pre-push:1` is `#!/bin/sh`; index mode `100755`; `dash -n` OK; `.agents/rpi/export-paths.txt:1` lists `.agents/rpi`, and the clean export contains the hook with mode `rwx` | PASS |
| AC-2 | Real `git push` with `core.hooksPath` against a temporary bare remote (base `trunk`), plus suite cases | `git push origin trunk` and `git push origin :trunk` both rejected with `FAIL: pre-push: direct pushes to base branch "trunk" are blocked...`; remote `trunk` unchanged; suite cases `block-base-push`, `block-base-delete` pass under sh and dash | PASS |
| AC-3 | Real `git push` of task branches with a stub `scripts/check.sh`, plus suite cases | `task/a` (check exit 0) pushed and printed `stubcheck`; `task/b` (check exit 1) rejected, absent from `git ls-remote`; `.agents/rpi/hooks/pre-push:59` runs `sh "$ROOT/scripts/check.sh"` under `set -eu` | PASS |
| AC-4 | File review and real-remote test with no `refs/remotes/origin/HEAD`; unreachable origin | `.agents/rpi/hooks/pre-push:11-31` tries `symbolic-ref refs/remotes/origin/HEAD`, then `ls-remote --symref origin HEAD`; no `main` literal. With no origin/HEAD the fallback resolved `trunk`; with origin set to `/nonexistent` the hook exits 1 with `could not resolve remote base branch` | PASS |
| AC-5 | File review and checker suite cases | `scripts/rpi-check.sh:518-524` requires the file and checks `-x`; suite cases `missing-scaffold-pre-push` and `non-executable-pre-push` expect exit 1 and pass | PASS |
| AC-6 | Ran `sh scripts/test-rpi-check.sh` and `dash scripts/test-rpi-check.sh` | Both exit 0: `184 cases passed under sh and dash (368 runs); 14 hook runs passed`; hook cases cover base push, base delete, passing and failing check, `trunk` base, and fail-closed with no origin, each in a fresh `git init` under the suite temp dir | PASS |
| AC-7 | File review | `.agents/rpi/WORKFLOW.md:164-172` and `README.md:28-38` show `git config core.hooksPath .agents/rpi/hooks` and state host enforcement such as branch protection or required CI is optional and never assumed; `README.md` has no `DEVELOPMENT.md` link or kit-specific note | PASS |
| AC-8 | File review | `docs/DEVELOPMENT.md:34` describes `.github/workflows/ci.yml` as optional, informational, for rpi-kit's own repository only, and not exported | PASS |
| AC-9 | Parsed with `ruby -ryaml`; file review | Parses: keys `name`, `on`, `permissions`, `jobs`; `on` = `pull_request`, `push`; `.github/workflows/ci.yml:23-26` run the four commands; lines 1-6 mark it optional and informational | PASS |
| AC-10 | Ran the `git archive` export procedure from `docs/DEVELOPMENT.md` at HEAD into a scratch dir, then `sh scripts/check.sh` there | Export contains `.agents/rpi/hooks/pre-push`; no `.github/` and no `docs/DEVELOPMENT.md`; `rpi-check: OK` / `OK`, exit 0 | PASS |

Additional checks: `sh scripts/check.sh` and `dash scripts/check.sh` exit 0 at the synced revision.

Overall verdict: PASS
