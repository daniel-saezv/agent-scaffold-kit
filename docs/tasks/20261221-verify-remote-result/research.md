# Research: Verification observes the remote result of its last push

Source issue: `https://github.com/daniel-saezv/agent-scaffold-kit/issues/53` (`[P10] Verification observes the remote result of its last push`). This is a dedicated workflow task, so framework-owned paths may be changed in this task (`.agents/rpi/WORKFLOW.md:32`).

## Question

How should the RPI workflow, Verify skill, and rework rules be updated so that verification does not consider a task done until it has observed what the hosting platform reports for the pull request after its last push (checks and anything preventing merge), without assuming a specific platform, check set, merge requirement, or trigger timing (including checks that only run once a pull request is no longer a draft), while:

- handing code- or commit-fixable failures back to Implement inside the existing repair loop and its limit;
- stopping with a precise question when a human is required (permissions, repository settings, approvals, commit signing, or anything else outside the task);
- reporting unobservable remote state as unobservable, never as passed;
- bounding waits so waiting never blocks indefinitely;
- preserving the rule that Verify never fixes anything?

## Findings

1. **Current Verify lifecycle and PR readiness order.**
   - `.agents/rpi/WORKFLOW.md:42` defines `verify` / `verified` exit as: "The checked state is pushed; then the evidence (or skip reason) is in the pull request, which is marked ready. Final."
   - `.agents/rpi/WORKFLOW.md:52` states: "On `PASS`, stop: Verify alone publishes the evidence and marks the pull request ready. On `FAIL`, follow the route Verify recorded ("Verify FAIL" in `REWORK.md`); an automatic repair starts a new fresh Verify."
   - `.agents/skills/rpi-verify/SKILL.md:38-40` sets `status: "verified"`, runs the check, commits and pushes, and "only after that push, put the evidence table in the pull request description and mark the pull request ready."
   - `.agents/skills/rpi-verify/SKILL.md:50` states: "On success, the evidence table is in the pull request description and the pull request is ready; Verify is the only phase that marks it ready."
   - `.agents/skills/rpi-implement/SKILL.md:33` and `:43` keep the PR as a draft during Implement and forbid Implement from marking it ready.
   - Nowhere in `WORKFLOW.md`, `REWORK.md`, `PROFILES.md`, or `rpi-verify/SKILL.md` does Verify currently observe remote checks or mergeability status after its final push.

2. **Existing rework and blocked-Verify mechanics.**
   - `.agents/rpi/REWORK.md:5-11` ("Going back") already includes step 1: "If the pull request was marked ready, return it to draft." This means returning a ready PR to draft before moving back to `implement` / `approved` or `plan` / `draft` is already part of the framework.
   - `.agents/rpi/REWORK.md:13-31` ("Code route") defines the automatic repair loop: `Automatic repair cycle: N of 2`, at most two automatic repair cycles after one approval (so Verify runs at most three times). When two cycles are used, stop.
   - `.agents/rpi/REWORK.md:62-72` ("Verify FAIL") commits and pushes the failing report at `verify` / `approved`, keeps the PR draft, and either stops (if the repair limit is reached) or performs "Going back" and removes `verify.md` in a second commit to route to Code route or Plan route.
   - `.agents/rpi/REWORK.md:74-83` ("Verify blocked") covers data that cannot be obtained: "the remote or the pull request host fails, the sync check reports `indeterminate`, or a command cannot run for a reason outside the task." It retries the failing operation once, writes no verdict and no `verify.md`, changes neither `task.yaml` nor the pull request, discards uncommitted task-folder changes, reports the exact command/request and error output, and stops. Blocked is not `FAIL` and starts no move back.
   - `.agents/rpi/WORKFLOW.md:20` treats `indeterminate` from `scripts/rpi-sync-check.sh` as blocking Verify ("Verify blocked" in `REWORK.md`).
   - `.agents/rpi/PROFILES.md:12-15` allows `trivial` tasks to skip Verify: set `phase: "verify"`, `status: "verified"`, close out, publish skip reason in the PR, and mark it ready.

3. **Platform-agnostic conventions and checker boundaries.**
   - `.agents/rpi/WORKFLOW.md:3` states everything works by reading and writing files in the repository with no tool-specific files, folders, or syntax.
   - `.agents/rpi/SETUP.md:27` states: "Host enforcement, such as branch protection or CI running `sh scripts/check.sh`, is optional and never assumed."
   - `.agents/skills/rpi-plan/SKILL.md:34` handles hosts without draft PRs ("mark the pull request not ready in its title").
   - `.agents/rpi/CHECKER.md:3` defines the checker as offline: "it does not check branch names, pull request readiness, merges, or whether evidence is true."
   - `.agents/rpi/CHECKER.md:82-90` checks `verify.md` for `Implemented by:`, the `| AC ID | Method | Evidence | Result |` table, exact AC coverage, `Overall verdict:`, and `PASS` results for `status: "verified"`. Note that `verify.md` does not prohibit extra prose sections (e.g., remote observation details) before or after the table, and `schema: "2"` does not need to change to add prose rules.
   - `docs/tasks/_template/verify.md:1-13` provides the template for `verify.md`.

4. **Line budgets and export surface.**
   - `docs/DEVELOPMENT.md:28` gives guidance budgets: `.agents/rpi/WORKFLOW.md` at most 160 physical lines (currently 88 lines), and each `.agents/skills/rpi-*/SKILL.md` at most 80 physical lines (`rpi-verify/SKILL.md` is currently 50 lines). Rare/detailed cases belong in `.agents/rpi/REWORK.md` (currently 101 lines).
   - `.agents/rpi/export-paths.txt:1-18` lists the exported runtime framework files, including `WORKFLOW.md`, `REWORK.md`, `PROFILES.md`, `CHECKER.md`, `SETUP.md`, `VERSION`, `rpi-verify/SKILL.md`, `docs/tasks/_template`, `scripts/rpi-check.sh`, and `scripts/rpi-sync-check.sh`.

5. **Repository CI and release guard.**
   - `.github/workflows/ci.yml:7-48` triggers on `pull_request` targeting `main` and runs two jobs: `Release guard` (`sh scripts/release-check.sh validate` and `sh scripts/release-check.sh framework "$BASE_SHA"`) and `Checks` (`sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, `sh scripts/test-upgrade.sh`).
   - `.agents/rpi/VERSION` is currently `0.5.1`.
   - `docs/DEVELOPMENT.md:86-97` states that modifying framework-owned paths triggers the `Release guard` requirement to bump `.agents/rpi/VERSION` and update the pinned version in `skills/install-rpi-kit/SKILL.md` and `README.md` (verified by `scripts/test-install.sh`).
   - `scripts/check.sh:18-22` runs `scripts/rpi-check.sh`, `scripts/test-rpi-sync-check.sh` (`sh`/`dash`), and `scripts/test-release-check.sh` (`sh`/`dash`).

## Overlapping work

- Open pull requests (`gh pr list -R daniel-saezv/agent-scaffold-kit --state open`): none (`[]`).
- Pushed `task/*` branches (`git ls-remote --heads origin`): none (only `refs/heads/main`).
- Open task folders (`grep -H '^status:' docs/tasks/*/task.yaml`): none (all 27 existing task folders have `status: "verified"`).

Result: `none`.

## Open questions

1. **Draft-to-ready ordering when checks only run on non-draft PRs:** Should Verify transition a PR from draft to ready (keeping `task.yaml` at `verify` / `approved` until remote state is observed) only when no checks run while draft, or always after pushing the verified state and before final completion? Either way, `REWORK.md:9` already handles returning a ready PR to draft on rework.
2. **Concrete wait bound vs. policy-level bound:** Should the framework prescribe a specific polling interval/timeout or simply require a bounded wait (e.g., configurable/short timeout, stopping as unobservable/blocked if checks do not finish in time) without hard-coding a platform CLI?
3. **Where to record the observed remote result:** Should observed checks and mergeability be recorded in `verify.md` (e.g., a prose section or line such as `Remote observation:` outside the AC table, with no `task.yaml` schema change and no new `CHECKER.md` rule), or should the template `docs/tasks/_template/verify.md` also include a placeholder line?
4. **Release version bump:** Because this task edits framework-owned paths and `.github/workflows/ci.yml:35` enforces `sh scripts/release-check.sh framework "$BASE_SHA"`, should the plan include bumping `.agents/rpi/VERSION` (from `0.5.1` to `0.5.2`), `skills/install-rpi-kit/SKILL.md`, and `README.md` in the same PR so remote `Release guard` passes, or note it as a separate step? (Including it in this PR keeps `Release guard` green without a follow-up PR.)
5. **Trivial Verify skip interaction:** Should a `trivial` task with `verify_skipped_reason` (`PROFILES.md:12-15`) still skip remote observation, or note the skip?
