# Plan: Prepare the first published release (0.3.0)

## Goal

Make the repository ready for release `0.3.0`. The human creates and pushes tag `v0.3.0` on the merge result after merge; this task creates no tag. Scope:

- Bump `.agents/rpi/VERSION` and the install skill's `Pinned version:` to `0.3.0`, and update the places that must follow (the `README.md` upgrade example and the hardcoded literal in `scripts/test-upgrade.sh`).
- Make `scripts/test-install.sh` independent of the caller's global git configuration so it passes when `GIT_CONFIG_GLOBAL` is set.
- Document the release steps in `docs/DEVELOPMENT.md`.

Delivery: base branch `main`, task branch `claude/sleepy-turing-4bxqze` (designated by the session; no pull request until the human asks for one). No schema change and no installer behavior change.

## Overlapping work

none. No open pull requests, and `main` is the only other remote branch. The planned paths are touched by no open work.

## Work items

1. Bump the version: write `0.3.0` to `.agents/rpi/VERSION`, set `Pinned version: 0.3.0` in `skills/install-rpi-kit/SKILL.md`, change the upgrade example in `README.md` to `0.3.0`, and replace the literal `"0.2.0"` assertion in `scripts/test-upgrade.sh` with `"$version"`. Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`, `scripts/test-upgrade.sh`. **AC-1, AC-2.**
2. Isolate git config in `scripts/test-install.sh`: near the top, before any fixture runs, unset `GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM`, `GIT_CONFIG_COUNT`, and `GIT_DIR`/`GIT_WORK_TREE`-style overrides that affect config lookup as needed, export `GIT_CONFIG_NOSYSTEM=1`, and point `HOME` and `XDG_CONFIG_HOME` at an empty directory inside the suite's temporary directory (removed by the existing cleanup). The AC-20 case keeps setting its own `HOME` per command. Files: `scripts/test-install.sh`. **AC-3, AC-4.**
3. Document the release in `docs/DEVELOPMENT.md`: replace the one-sentence release note with a `## Releasing` step list (bump `VERSION`; set the skill pin and the `README.md` upgrade example; run the eight commands; merge; the human creates and pushes the annotated tag `v<version>` on the merged commit; check that `git clone --depth 1 --branch v<version>` yields `VERSION` equal to the tag), state that the agent never creates the tag, and note that `scripts/test-install.sh` isolates global git config. Keep the "Install skill" section consistent. Files: `docs/DEVELOPMENT.md`. **AC-5.**
4. Run the eight commands in `docs/DEVELOPMENT.md`, plus `sh scripts/test-install.sh` with `GIT_CONFIG_GLOBAL` set to a file that sets `core.hooksPath`. Files: none. **AC-6, AC-7.**

## Acceptance criteria

- AC-1: `.agents/rpi/VERSION` is exactly `0.3.0`; `skills/install-rpi-kit/SKILL.md` contains `Pinned version: 0.3.0` and no `0.2.0`; the upgrade example in `README.md` reads `upgrade.sh /path/to/your-repo 0.3.0`.
- AC-2: `scripts/test-upgrade.sh` contains no literal `0.2.0`, and its fresh-install version assertion compares against the value read from `.agents/rpi/VERSION`; `sh` and `dash` runs of it pass.
- AC-3: With `GIT_CONFIG_GLOBAL` set to a file containing `[core] hooksPath = /nonexistent`, `sh scripts/test-install.sh` and `dash scripts/test-install.sh` exit 0 and report all cases OK.
- AC-4: `scripts/test-install.sh` passes without `GIT_CONFIG_GLOBAL` set (all 70 cases OK, as before), and no run of it reads or writes the caller's real global git config (`HOME` and `XDG_CONFIG_HOME` point inside its temporary directory while fixtures run, except where a case sets its own).
- AC-5: `docs/DEVELOPMENT.md` has a `## Releasing` section listing, in order: bump `.agents/rpi/VERSION`; set the skill's `Pinned version:` and the `README.md` upgrade example to the same value; run the eight commands; merge; the human pushes tag `v<version>` on the merged commit; verify the tag by cloning it and comparing `VERSION`. It states that tags are created by the human after merge, and that `scripts/test-install.sh` ignores the caller's global git config.
- AC-6: `sh scripts/check.sh`, `dash scripts/check.sh`, `sh`/`dash scripts/test-rpi-check.sh`, `sh`/`dash scripts/test-install.sh`, and `sh`/`dash scripts/test-upgrade.sh` all exit 0.
- AC-7: The change touches only the files named in work items 1-3 and `docs/tasks/20261220-first-release/`; no tag is created and no framework-owned file other than `.agents/rpi/VERSION` changes.

## Risks and out of scope

- Out of scope: creating or pushing the tag, a GitHub release, opening a pull request, changelog files, any installer or upgrader behavior change, a task schema change, and `scripts/test-rpi-check.sh`.
- Risk: other tests may hide environment dependence beyond `GIT_CONFIG_GLOBAL`; AC-6 runs all of them, and AC-3 covers the reported failure.
- Risk: until the human pushes `v0.3.0`, the install skill's default fetch reports a missing tag (documented skill behavior).

## Self-review

- Dependencies: WI-1 and WI-2 are independent; WI-3 documents both; WI-4 runs last. No work item depends on a later one.
- Non-circular ACs: AC-1 to AC-5 are file/behavior checks; AC-6 and AC-7 do not depend on Verify or on pull request state.
- Coverage: WI-1 version bump -> AC-1; skill pin -> AC-1; README example -> AC-1; test-upgrade literal -> AC-2. WI-2 isolation -> AC-3, AC-4. WI-3 release steps and notes -> AC-5. WI-4 full run -> AC-6, AC-7 (scope). Every AC is covered by a work item.
- Consistency: all pairs of the 7 current ACs were checked and no conflicts were found.
- Amendment: not applicable (never approved).
- Size: 4 work items, 7 distinct repository files (`.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`, `scripts/test-upgrade.sh`, `scripts/test-install.sh`, `docs/DEVELOPMENT.md`, plus the task folder files), 7 ACs. Fits one session.

## Amendments
