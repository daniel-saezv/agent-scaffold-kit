# Research: Reliable sync check in limited environments (0.3.3)

## Question

Issue #23 (`[P2] 0.3.3: Reliable sync check in limited environments`) requests a dedicated workflow task released as `0.3.3`:

> Agents running in cloud or limited environments sometimes report a task branch as out of sync with the base branch when it is not. A phase must never be blocked by a false sync result, and when the state cannot be determined, that must be reported as such. A base branch that moved should only reopen the plan when the upstream change actually affects the plan. A moved base is not a failed verification.

How does the workflow currently check sync with the remote and base branch, where can false or misleading sync results arise in limited/cloud environments, and how should the workflow and release version be updated?

## Findings

1. **Ownership confirmed.** Issue #23 explicitly declares this a dedicated workflow task released as `0.3.3`. Framework-owned paths (`.agents/rpi/WORKFLOW.md:142-152`) may be updated here.
2. **Current version and release coupling.**
   - `.agents/rpi/VERSION:1` is currently `0.3.2`.
   - `scripts/release-check.sh:34-58` requires a `.agents/rpi/VERSION` bump whenever any framework-owned path changes.
   - `scripts/release-check.sh:25-32` requires `skills/install-rpi-kit/SKILL.md:9` (`Pinned version:`) to match `.agents/rpi/VERSION`.
   - `docs/DEVELOPMENT.md:98-100` also instructs updating the `scripts/upgrade.sh` example in `README.md:56`.
3. **Current sync wording has no concrete command protocol and no indeterminate state.**
   - `.agents/skills/rpi-research/SKILL.md:16`, `.agents/skills/rpi-plan/SKILL.md:16`, `.agents/skills/rpi-implement/SKILL.md:16`, and `.agents/skills/rpi-verify/SKILL.md:23` all say: `confirm it matches its remote` without defining how to check or what to do when the remote cannot be reached or refs are missing/stale.
   - `.agents/skills/rpi-implement/SKILL.md:21` says: `fetch base_branch from the remote. If it moved past the task branch, list the files it changed since the merge base. If any of them is planned in plan.md, stop and apply the scope-change procedure in .agents/skills/rpi-plan/SKILL.md. Otherwise, merge the base branch into the task branch (never rebase or force-push the open task branch) and run the check.`
   - `.agents/skills/rpi-verify/SKILL.md:25` says: `fetch base_branch. If a file planned in plan.md changed there since the merge base, take the plan route in step 7. If the task branch does not contain the current base for any other reason, stop without changing files and report that Implement must sync first.`
   - `.agents/rpi/WORKFLOW.md:58-59` summarizes Implement as `Sync against the current base` and Verify as `Sync again`.
   - `.agents/rpi/WORKFLOW.md:85` says: `Plan is wrong, incomplete, edited after approval, or a planned file changed upstream: Return to plan / draft...`
4. **Why limited/cloud environments produce false "out of sync" results.**
   - There is no shared helper or prescribed git command sequence, so agents improvise commands such as comparing `HEAD` against a stale or absent `refs/remotes/origin/<base_branch>`.
   - Single-branch fetchspecs (common in CI and cloud sandboxes) make `git fetch origin <base_branch>` update `FETCH_HEAD` without updating `refs/remotes/origin/<base_branch>`.
   - Shallow clones can omit the merge base, causing `git merge-base` / `git merge-base --is-ancestor` / `git diff origin/<base>...HEAD` to fail or misreport divergence.
   - Detached HEAD, missing tracking refs, or restricted network/auth cause remote checks to fail; failing to distinguish "cannot determine" from "out of sync" blocks phases falsely.
5. **Over-broad plan-reopening and moved-base handling.**
   - Both `.agents/skills/rpi-implement/SKILL.md:21` and `.agents/skills/rpi-verify/SKILL.md:25` reopen the plan solely because a planned file path appears in the upstream diff, even if the upstream change does not affect the plan's work items or acceptance criteria.
   - `.agents/skills/rpi-verify/SKILL.md:25` routes a moved base touching a planned file into `step 7` (`Any FAIL`), conflating a moved base with a failed verification.
6. **Existing hook and line-budget context.**
   - `.agents/rpi/hooks/pre-push:11-31` resolves `refs/remotes/origin/HEAD` first and falls back to `git ls-remote --symref origin HEAD`; it only runs on push and does not perform sync checks.
   - Current physical line counts vs. `.agents/rpi/WORKFLOW.md:49` maintainer guidance (<= 160 for `WORKFLOW.md`, <= 80 for each `SKILL.md`): `WORKFLOW.md` = 152, `rpi-research/SKILL.md` = 35, `rpi-plan/SKILL.md` = 71, `rpi-implement/SKILL.md` = 40, `rpi-verify/SKILL.md` = 62.
   - `.agents/rpi/export-paths.txt:1-12` is the explicit allowlist of framework-owned runtime files installed into adopting projects.

## Overlapping work

- Open pull requests checked via GitHub MCP (`list_pull_requests`, `state: open`): none.
- Remote branches checked via `git ls-remote --heads origin`: only `main`.
- Other open tasks on `main`: none (all existing task folders in `docs/tasks/` are from merged PRs).
- Open issues checked for awareness (not blocking overlap): #24 (`0.4.0`), #25 (`0.4.1`), #26 (`0.4.2`), #27 (public product repo). None are active PRs or branches.

## Open questions

1. Should the sync-check logic be shipped as a small POSIX `sh` helper (e.g. `scripts/rpi-sync-check.sh`, exported via `.agents/rpi/export-paths.txt`) with unit tests, or strictly as concise documented rules in `WORKFLOW.md` and the four skills? A small helper script makes sync checks deterministic, testable under `sh` and `dash` across shallow/single-branch/offline/diverged fixtures, and keeps `WORKFLOW.md` and `SKILL.md` within their line budgets.
2. In `rpi-verify`, when the base branch moved and the upstream diff does NOT affect the plan, Verify should NOT record a failed verification; it should report the moved base / sync requirement clearly without writing a failing `verify.md` or invalidating approval. When it DOES affect the plan, it should take the plan route directly without recording a `FAIL` verification verdict.
