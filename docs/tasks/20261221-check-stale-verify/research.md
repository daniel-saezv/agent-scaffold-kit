# Research: 20261221-check-stale-verify

## Request

> Read AGENTS.md. New task: `sh .agents/wf.sh check` still passes when code is committed on a task's branch after the task was verified, so unverified code can be merged as verified. Make it refuse that. Work in autonomous mode

## Open tasks

`sh .agents/wf.sh status` reports one other open task:

- `task=20261221-deviations-blank-line phase=research mode=auto branch=task/20261221-deviations-blank-line`

It is still in research phase; it may also touch `.agents/wf.sh` and `scripts/test-wf.sh` when it moves to implementation.

## Findings

### Reproduction

In a throwaway repository initialized with `.agents/wf.sh` (version `0.8.1`), advancing a task through `research -> plan -> approval -> implement -> verify -> verified`, committing `echo hacked >> app.sh`, and running `sh .agents/wf.sh check` prints:

```
--- after verify ---
wf check: OK (1 tasks)
--- after post-verify commit ---
wf check: OK (1 tasks)
exit=0
```

### Root cause in `.agents/wf.sh`

- `start_verification()` (lines 210–217) records `verify_from` in `docs/tasks/<id>/status` as `$(git rev-parse HEAD)` right before committing the empty `verify.md` and `phase=verify`.
- `cmd_done()` in the `verify` case (lines 444–457) checks that `verify_from` is an ancestor of `HEAD` and that `changed "$from" "^$dir/verify\.md$|^$s$"` is empty before setting `phase=verified`. It leaves `verify_from` in `status`.
- `check_task()` (lines 351–372) for `phase=verified` only runs `check_report "$dir" PASS || bad=1` (line 369). It never checks whether files changed (or history was rewritten) after `verify_from`.
- `changed()` (lines 152–158) compares a commit against `HEAD` plus `git status --porcelain` (committed or uncommitted changes), and ignores `.agents/wf.sh` if `WF_VERSION` changed (so kit upgrades do not invalidate tasks).

### Who depends on `sh .agents/wf.sh check`

- `scripts/check.sh` (line 14) and `seeds/check.sh` (line 16) call `sh .agents/wf.sh check` as the first check.
- `.github/workflows/ci.yml` (line 44) runs `sh scripts/check.sh` on pull requests.
- `cmd_done()` in `implement` (line 440) runs `sh scripts/check.sh` before starting verification.
- `scripts/test-wf.sh` tests `check` on:
  - A verified task (line 171) and hand edits to `status` and `plan.md` (lines 175–183).
  - Legacy folders without `status` (lines 191–195).
  - A blocked task (line 225).
  - An autonomous task (line 275).
  - A second task started on the same branch (`claude/second`, lines 342–344) where the first task is already `verified`.
  - A finished `0.8.0` task upgraded to the new `wf.sh` (lines 462–463), where `verify_from` is empty and `.agents/wf.sh` changed during the upgrade.

### Release and size constraints

- `AGENTS.md` and `scripts/release-check.sh` require a new `WF_VERSION` in `.agents/wf.sh` and matching `Pinned version:` in `skills/install-rpi-kit/SKILL.md` whenever `.agents/wf.sh` or `seeds/` changes.
- Current `WF_VERSION` is `0.8.1`; the next patch version is `0.8.2`.
- `scripts/test-wf.sh` enforces that the Workflow block stays at most 300 words and each `next` guide stays at most 220 words.
- POSIX `sh` and git only; tests run under both `sh` and `dash`.

## Options

1. **Check `verify_from` inside `check_task()` for every `verified` task.**
   - Rejected: breaks as soon as a task is merged into `main` or a second task starts on the same branch, because later commits naturally change files relative to the old task's `verify_from`.
2. **Check `verify_from` inside `check_task()` only for the current branch's active task (i.e., `id` equals `branch_task`, and `current_branch` equals the task's recorded `branch` and is not `base`, default branch, or `HEAD`).**
   - Catches both committed and uncommitted changes after verification, and rewritten history where `verify_from` is no longer an ancestor of `HEAD`.
   - Zero false positives on `main`, on other branches, or when a second task is started on the same branch.
   - Reuses existing `changed()` helper, so `0.8.0` kit upgrades (changed `WF_VERSION`) continue to pass.
   - Falls back to `entered verify` when `verify_from` is empty (`0.8.0` tasks).
   - Trade-off: does not catch a revert only if we intersected with `merge_base`, so we compare directly against `verify_from` (no intersection with `merge_base`). Also, on a detached `HEAD` (such as CI checking out `refs/pull/N/merge`), `current_branch` is `HEAD`, so this guard will not fire there unless detached HEAD is handled separately.
3. **Also handle detached `HEAD` merge commits from CI.**
   - Adds complexity and risks false positives on detached checkouts of `main` or tags. Not needed to fix the reported branch check defect, and easy to add later if desired.

Option 2 is clean, minimal, consistent with `wf.sh`'s `changed()` and `load()` conventions, and handles reverts and history rewrites.

## Open questions

None blocking the plan. Proceeding in autonomous mode.
