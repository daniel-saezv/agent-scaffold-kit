# Verify: Merge-strategy-agnostic workflow

Verifier: copilot-cli / gemini-helium. Session: separate session using the same tool (copilot-cli); Implement recorded model as unknown.
Synced revision: a25e611330f6557c5ea344c6d4b03117e322c71c (informative reference only).

Implemented by: copilot-cli / unknown

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review | `.agents/rpi/WORKFLOW.md:123` states the workflow works with merge commits, squash merges, and rebase merges, that anything needed after merge must live in files under `docs/tasks/<id>/` rather than only in git history, and that commit hashes are informative references only. | PASS |
| AC-2 | File review | `.agents/rpi/WORKFLOW.md:141` instructs preserving preceding failing verification evidence (verifier, session, informative revision, evidence table, overall verdict, and route/reason) in `docs/tasks/<id>/log.md` before removing `verify.md`. | PASS |
| AC-3 | File review | `.agents/rpi/WORKFLOW.md:183` states reported commit hashes are informative references only. | PASS |
| AC-4 | File review | `.agents/skills/rpi-verify/SKILL.md:36` and `:55` instruct preserving failing verification evidence in `docs/tasks/<id>/log.md` before removing `verify.md`; `:24` scopes `plan.md` git-history checks to while the task branch is open; `:33`, `:39`, and `:50` mark the synced revision and reported commit hashes as informative references only. | PASS |
| AC-5 | File review | `.agents/skills/rpi-implement/SKILL.md:19` scopes `plan.md` git-history checks to while the task branch is open; `:21` clarifies open-branch merge sync does not restrict the PR merge strategy into the base branch; `:27` states reported commit hashes are informative references only. | PASS |
| AC-6 | File review | `.agents/skills/rpi-research/SKILL.md:23` and `.agents/skills/rpi-plan/SKILL.md:32` state reported commit hashes are informative references only. | PASS |
| AC-7 | File review | `docs/tasks/_template/verify.md:4` reads `Synced revision: <commit> (informative reference only).`, starts with `# Verify:` (no YAML frontmatter), and preserves the valid `AC ID &#124; Method &#124; Evidence &#124; Result` evidence table header and separator. | PASS |
| AC-8 | File review and grep | `README.md:16` states the workflow supports merge commits, squash merges, and rebase merges with post-merge state and evidence in `docs/tasks/<id>/` and commit hashes as informative references only; grep found no `DEVELOPMENT.md` or `20261220` references in `README.md`. | PASS |
| AC-9 | Command execution | `sh scripts/check.sh`, `dash scripts/check.sh`, `sh scripts/test-rpi-check.sh`, and `dash scripts/test-rpi-check.sh` all exited 0 (`rpi-check: OK` / `OK` under both shells; `test-rpi-check: 184 cases passed under sh and dash (368 runs); 14 hook runs passed` under both shells). | PASS |

Overall verdict: PASS
