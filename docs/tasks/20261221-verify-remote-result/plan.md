# Plan: Verification observes the remote result of its last push

## Goal

Update the RPI workflow rules so Verify does not consider a task finished until it has observed what the hosting platform reports for the pull request after its last push (checks and anything preventing merge), without assuming which platform, checks, merge requirements, or trigger timing exist (including checks that only run once a pull request is no longer a draft).

Source issue: `https://github.com/daniel-saezv/agent-scaffold-kit/issues/53`. This is a dedicated workflow task, so framework-owned paths may be modified (`.agents/rpi/WORKFLOW.md:32`).

Delivery branch: `task/20261221-verify-remote-result` targeting `main`. Draft pull request: to be opened after committing this plan and recorded in `task.yaml`.

## Overlapping work

Rechecked for all planned paths (`.agents/rpi/REWORK.md`, `.agents/rpi/WORKFLOW.md`, `.agents/skills/rpi-verify/SKILL.md`, `docs/tasks/_template/verify.md`, `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`):

- Open pull requests: none (`[]`).
- Pushed `task/*` branches: none (only `refs/heads/main`).
- Open task folders: none (all 27 existing task folders have `status: "verified"`).

Result: `none`.

## Work items

1. **WI-1: Define remote result observation and routing rules.** Add a `## Remote result` section to `.agents/rpi/REWORK.md` and update `.agents/rpi/WORKFLOW.md` (`Lifecycle`, `Who drives`, and `When something else happens`) so that:
   - after its last push, Verify observes whatever checks and merge-blocking conditions the hosting platform reports, assuming no specific platform, check set, merge requirement, or trigger timing (including checks that only run once the PR is no longer a draft);
   - waiting for pending checks is bounded and never blocks indefinitely;
   - code- or commit-fixable failures hand the task back to Implement with evidence via "Going back" (returning a ready PR to draft) and "Code route" inside the existing 2-cycle automatic repair limit;
   - human-required blockers (permissions, repository settings, approvals, commit signing, or anything else outside the task) stop with a precise question without entering the repair loop or setting `status: "verified"`;
   - unobservable remote state (unreachable host, missing tool/auth, unknown status, or wait bound expired) is reported as unobservable ("Verify blocked"), never as `PASS`;
   - Verify never fixes code, commits, settings, or PRs;
   - `.agents/rpi/WORKFLOW.md` stays at most 160 physical lines (`docs/DEVELOPMENT.md:28`).
   Files: `.agents/rpi/REWORK.md`, `.agents/rpi/WORKFLOW.md`. **AC-1, AC-2, AC-3, AC-4, AC-5.**

2. **WI-2: Update the Verify skill and report template.** Update `.agents/skills/rpi-verify/SKILL.md` so Verify observes the pull request's remote result after its last push (keeping `status: "approved"` until observed, marking the PR ready first if the platform only runs checks on non-draft PRs, observing the final push after setting `status: "verified"`, and routing any failure, human blocker, or unobservable state through `## Remote result` in `REWORK.md`), while keeping `SKILL.md` at most 80 physical lines (`docs/DEVELOPMENT.md:28`). Add a `Remote observation:` line to `docs/tasks/_template/verify.md` outside the AC table so existing offline checker rules in `.agents/rpi/CHECKER.md` stay unchanged.
   Files: `.agents/skills/rpi-verify/SKILL.md`, `docs/tasks/_template/verify.md`. **AC-6, AC-7.**

3. **WI-3: Bump the kit version for release CI.** Bump `.agents/rpi/VERSION` from `0.5.1` to `0.5.2` and update matching version pins in `skills/install-rpi-kit/SKILL.md` (`Pinned version: 0.5.2`) and `README.md` (`--branch v0.5.2` and `scripts/upgrade.sh` examples) so `.github/workflows/ci.yml` (`Release guard`) and `scripts/test-install.sh` pass.
   Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`. **AC-8.**

## Acceptance criteria

- AC-1: `.agents/rpi/REWORK.md` has a `## Remote result` section requiring Verify, after its last push, to observe what the hosting platform reports for the pull request (checks and merge-blocking conditions) without assuming a specific platform, check set, merge requirement, or trigger timing, explicitly addressing checks that only run once a pull request is no longer a draft.
- AC-2: `.agents/rpi/REWORK.md` (`## Remote result`) requires waiting for pending checks to be bounded so it never blocks indefinitely, and routes unobservable remote state (unreachable host, missing access/tool, unknown status, or expired wait bound) to "Verify blocked", explicitly stating it is never reported as `PASS`.
- AC-3: `.agents/rpi/REWORK.md` (`## Remote result`) routes code- or commit-fixable remote failures through "Going back" (returning a ready PR to draft) and "Code route" with the failure evidence inside the existing `Automatic repair cycle: N of 2` limit, and preserves the rule that Verify never fixes anything.
- AC-4: `.agents/rpi/REWORK.md` (`## Remote result`) stops with a precise question and does not enter the repair loop or set `status: "verified"` when a remote blocker requires a human (permissions, repository settings, approvals, commit signing, or anything else outside the task).
- AC-5: `.agents/rpi/WORKFLOW.md` references `## Remote result` in `REWORK.md`, updates the `verify` / `verified` exit, "After Verify", and "Stop points" to require observing the remote result of the last push before considering the task done (including stopping on human-required or unobservable remote state), and stays at most 160 physical lines.
- AC-6: `.agents/skills/rpi-verify/SKILL.md` instructs Verify to observe the remote pull request result after its last push (handling non-draft-only checks, recording the observation, and routing failures, human blockers, or unobservable state via `REWORK.md`), never fixes code or config, and stays at most 80 physical lines.
- AC-7: `docs/tasks/_template/verify.md` includes a `Remote observation:` line outside the `| AC ID | Method | Evidence | Result |` table, and `.agents/rpi/CHECKER.md` and `docs/tasks/_template/task.yaml` schema remain unchanged.
- AC-8: `.agents/rpi/VERSION` is `0.5.2`, the version pins in `skills/install-rpi-kit/SKILL.md` and `README.md` match `0.5.2`, and `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, `sh scripts/test-upgrade.sh`, and `sh scripts/release-check.sh validate` / `sh scripts/release-check.sh framework origin/main` all exit 0.

## Risks and out of scope

- **Risks:**
  - Marking a PR ready before observing checks that only run on non-draft PRs leaves the PR briefly ready while `status` is still `"approved"`. This is mitigated by `REWORK.md:9` ("If the pull request was marked ready, return it to draft") if any failure routes back to Implement or Plan.
  - Because pushing `status: "verified"` is itself a new push, platforms with PR checks will run checks on that push as well; Verify must observe the remote result of that final push before stopping as done.
- **Out of scope:**
  - Adding platform-specific CLI scripts (e.g., `gh`-only polling scripts) — the framework stays platform- and tool-agnostic.
  - Changing `task.yaml` schema (`"2"`) or adding new offline `CHECKER.md` rules.
  - Changing `trivial` Verify skip behaviour in `.agents/rpi/PROFILES.md`.

## Self-review

- **Dependencies:** WI-1 defines the rules in `REWORK.md` and `WORKFLOW.md`; WI-2 updates `rpi-verify/SKILL.md` and `docs/tasks/_template/verify.md` to reference those rules; WI-3 bumps the kit version after the framework files change. Order is valid.
- **Non-circular:** No criterion depends on its own verification, on Verify running, or on the pull request becoming ready.
- **Coverage:**
  - WI-1: platform-/trigger-agnostic observation & non-draft-only checks → AC-1; bounded wait & unobservable state → AC-2; code-/commit-fixable failure routing & Verify never fixes → AC-3; human-required blocker stop → AC-4; `WORKFLOW.md` lifecycle/stop points/references & ≤160 lines → AC-5.
  - WI-2: `rpi-verify/SKILL.md` remote observation steps, never fixes & ≤80 lines → AC-6; `verify.md` template `Remote observation:` line & unchanged `CHECKER.md`/schema → AC-7.
  - WI-3: `0.5.2` version bump in `VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md` & all checks green → AC-8.
  - Every criterion (`AC-1` through `AC-8`) is covered by a work item.
- **Consistency:** Checked all 8 criteria (`AC-1`–`AC-8`) pairwise and against `## Work items` and `## Goal`. No conflicts found.
- **Size:** 3 work items, 7 distinct repository files, 8 acceptance criteria. Fits comfortably in one session.

## Amendments
