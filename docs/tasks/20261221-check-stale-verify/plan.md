# Plan: 20261221-check-stale-verify

## Changes

- `.agents/wf.sh`:
  - Bump `WF_VERSION` from `0.8.1` to `0.8.2`.
  - In `cmd_check()`, compute `cur=$(current_branch)`, `def=$(base_branch)`, and `active=$(branch_task)` once before looping over tasks (so `git ls-remote` is not called once per task).
  - In `check_task()`, when `phase=verified` and `$id` is the active task on the current branch (`[ "$id" = "$active" ]`, `[ "$cur" != HEAD ]`, `[ "$cur" = "$(get "$s" branch)" ]`, `[ "$cur" != "$(get "$s" base)" ]`, `[ "$cur" != "$def" ]`):
    - Resolve `from=$(get "$s" verify_from)`; if empty (a `0.8.0` task), fall back to `entered verify`.
    - If `git merge-base --is-ancestor "$from" HEAD 2>/dev/null` fails, print `$s: this branch no longer has the commit verification started from ($from); run: $WF reverify` and mark `bad=1`.
    - Otherwise run `changed "$from" "^$dir/verify\.md$|^$s$"`. If non-empty, print `$dir: changed after verification (run: $WF reverify):` followed by the changed file paths and mark `bad=1`.
  - Note: because `changed()` compares directly against `verify_from` (without intersecting with `merge_base`), reverting a verified change after verification is also caught. And because `changed()` ignores `.agents/wf.sh` when `WF_VERSION` changes, kit upgrades on verified `0.8.0` tasks continue to pass.
- `skills/install-rpi-kit/SKILL.md`:
  - Update `Pinned version: 0.8.1` to `Pinned version: 0.8.2` to match `WF_VERSION`.
- `scripts/test-wf.sh`:
  - Add end-to-end tests covering:
    - post-verify code commit on the task's branch is refused by `wf check`;
    - post-verify revert of a verified change on the task's branch is refused by `wf check`;
    - post-verify history rewrite (where `verify_from` is no longer an ancestor of `HEAD`) is refused by `wf check`;
    - `wf check` still passes on the default branch after merging a verified task and committing further changes on `main`;
    - `wf check` still passes on a different branch after a verified task is merged.

## Acceptance criteria

- AC-1: On a task branch with a `verified` task, committing a change to a code file after verification causes `sh .agents/wf.sh check` to exit non-zero and report `changed after verification` with the changed file path.
- AC-2: On a task branch with a `verified` task, committing a revert of a file the task modified after verification causes `sh .agents/wf.sh check` to exit non-zero and report `changed after verification` with that file path.
- AC-3: On a task branch with a `verified` task, rewriting history so `verify_from` is no longer an ancestor of `HEAD` causes `sh .agents/wf.sh check` to exit non-zero and report `no longer has the commit verification started from`.
- AC-4: After a `verified` task is merged into the default branch (`main`) and a later commit changes code on `main`, `sh .agents/wf.sh check` exits 0 on `main`.
- AC-5: Running `sh .agents/wf.sh check` on a new task's branch after a prior `verified` task was merged into `main` exits 0.
- AC-6: Running `sh scripts/check.sh` passes (including `sh` and `dash` test suites, `wf check`, `release-check.sh validate`, and the `0.8.0` upgrade tests).
- AC-7: Running `sh scripts/release-check.sh framework origin/main` passes with `WF_VERSION=0.8.2` and `Pinned version: 0.8.2`.

## Risks and out of scope

- **Detached `HEAD` (e.g. CI checking out `refs/pull/N/merge`)**: `current_branch` returns `HEAD`, so this guard intentionally skips detached `HEAD` to avoid false positives on detached checkouts of `main` or tags. Handling PR merge commits in detached `HEAD` is out of scope for this task.
- **`reverify` behavior**: When a user already committed a fix after verification and runs `sh .agents/wf.sh reverify`, `wf.sh` sets `fail_at=HEAD` and still requires a change after `reverify` before `wf done`. Changing `cmd_reverify` is out of scope.
- **No agent-guidance text changes**: Neither the `AGENTS.md` Workflow block nor any `next` guide text is modified, so no separate agent trial is needed.
