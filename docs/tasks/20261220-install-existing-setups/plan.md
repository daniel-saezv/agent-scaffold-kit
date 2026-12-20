# Plan: Make install safe and effective in repositories that already have an agent setup

## Goal

Make `scripts/install.sh` (and the recognition side of `scripts/upgrade.sh`) safe and effective in repositories that already have an agent setup. Decisions (the human chose "use recommended" for all nine research questions):

- Flags: `--dry-run` and `--yes`, any order, plus exactly one target path. `--dry-run` only reports the plan. `--yes` is the explicit consent to edit existing files when there is no terminal.
- One planner computes everything first (new files, edits to existing files, hook action, conflicts) and runs before any write, including creating the target directory.
- Conflicts: refuse, changing nothing, when any of `rpi-research`, `rpi-plan`, `rpi-implement`, `rpi-verify` exists in the target's `.agents/skills/` or `.claude/skills/` and is not byte-identical to the kit's copy (identical copies keep reinstall idempotent).
- Instruction files: for each existing root `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`, `.cursorrules`, `.cursor/rules/*.md|*.mdc`, `.windsurfrules`, `.clinerules`, `.github/instructions/*.instructions.md`, `CONVENTIONS.md`, append a marked read-first block (`<!-- rpi-kit:begin read-first -->` ... `<!-- rpi-kit:end read-first -->`) pointing at `.agents/rpi/WORKFLOW.md`. Never create a tool-specific file. Symlinks are resolved and edited once through the real file. Line endings and a missing trailing newline are preserved.
- `scripts/check.sh`: if it exists, is a shell script, and does not already mention `rpi-check.sh`, add a self-contained marked block (`# rpi-kit:begin run-check` ... `# rpi-kit:end run-check`) that runs `scripts/rpi-check.sh` and fails the script on failure. It goes before a final top-level `exit`, else at the end. Other check scripts are reported with manual instructions.
- Consent: print one summary of all planned edits to existing files. With a terminal on stdin, ask once (default no). Without one, edit nothing unless `--yes`. New files are always installed. Skipped edits are reported as pending with the exact rerun command.
- Hooks: keep today's `core.hooksPath` behavior only when no other hook manager is detected (`core.hooksPath` set to something else, non-sample `.git/hooks/pre-push`, `.husky/`, `lefthook.yml`/`.yaml`, `.pre-commit-config.yaml`, husky or simple-git-hooks in `package.json`). Otherwise leave git config unchanged, say the framework hooks are not active, and print how to chain `pre-push` (forward stdin to `sh .agents/rpi/hooks/pre-push`, or at minimum run `sh scripts/check.sh`). Enabling `core.hooksPath` stays outside the consent prompt but appears in the summary.
- Idempotent and removable: a block is present when its begin marker exists; rerunning changes nothing. Malformed markers (unpaired, duplicate) are reported and the file is not edited. Removing the lines from begin marker to end marker inclusive restores the original bytes. A README recipe documents removal; no uninstall command.
- Upgrade recognition: `scripts/upgrade.sh` reports the marked blocks it finds, refuses (changing nothing) on malformed markers in candidate files, and never rewrites blocks.
- After install, list the instruction files found and recommend reconciling them with the workflow as the first RPI task in that repository.
- No `.agents/rpi/VERSION` bump and no checker rule.

Delivery: branch `claude/quirky-gauss-r3xrq5` (recorded as `task_branch`), base `main`. No pull request is open yet; none was requested.

## Overlapping work

none. No open pull requests (checked with `gh api repos/daniel-saezv/agent-scaffold-kit/pulls?state=open`); other task folders on `main` are all `verified`.

## Work items

1. **Planner, flags, preflight, dry-run, skill refusal.** Rework `scripts/install.sh` so argument parsing accepts `--dry-run`/`--yes` and one target; all checks and the full plan run before any write (no `mkdir` of the target in dry-run or on refusal); skill-name conflicts refuse. Files: `scripts/install.sh`. **AC-1, AC-2.**
2. **Marked blocks in instruction files and `scripts/check.sh`, with consent.** Implement candidate discovery, symlink handling, block insertion and recognition (idempotent, malformed reporting), the check.sh block, the summary, the terminal prompt (default no), the non-terminal rule, and `--yes`. Files: `scripts/install.sh`. **AC-3, AC-4, AC-5, AC-6, AC-7, AC-8, AC-9, AC-10, AC-11.**
3. **Hook-manager detection and post-install report.** Detect other hook managers, leave git config unchanged, print chain instructions, and finish with the instruction-file list and the reconcile recommendation. Files: `scripts/install.sh`. **AC-12, AC-13.**
4. **Upgrade recognition.** Make `scripts/upgrade.sh` report blocks and refuse on malformed markers before any change. Files: `scripts/upgrade.sh`. **AC-14.**
5. **Tests.** Extend `scripts/test-install.sh` (fixtures per AC, under `sh` and `dash`, plus a `script(1)` pty case that prints a visible skip notice if `script` is unavailable) and `scripts/test-upgrade.sh`. Existing cases 1-5 keep passing. Files: `scripts/test-install.sh`, `scripts/test-upgrade.sh`. **AC-1 to AC-14, AC-16.**
6. **Documentation.** Add to `.agents/rpi/WORKFLOW.md` section 10 a short statement that marked blocks are the only installer edits to project-owned files (keep at most 160 lines); document flags, markers, consent, hook chaining, and the removal recipe in `README.md` and `docs/DEVELOPMENT.md`. Files: `.agents/rpi/WORKFLOW.md`, `README.md`, `docs/DEVELOPMENT.md`. **AC-15.**

## Acceptance criteria

- AC-1: `install.sh --dry-run <target>` on a fixture with an existing setup prints every planned new file, edit, hook action, and conflict, exits 0, and leaves the target byte-identical (a nonexistent target directory is not created).
- AC-2: When any of the four skill names exists under `.agents/skills/` or `.claude/skills/` in the target and differs from the kit's copy, `install.sh` exits non-zero, names the conflict, and leaves the target byte-identical (also with `--yes`). A byte-identical copy does not cause refusal.
- AC-4: When an instruction file is a symlink to another file, the real file is edited once (one block) and the report names the link.
- AC-5: An existing shell `scripts/check.sh` gets a `run-check` block that runs `scripts/rpi-check.sh`, placed before a final top-level `exit` or else at the end, and a fixture where `rpi-check.sh` fails makes the edited `check.sh` exit non-zero. A `check.sh` that already mentions `rpi-check.sh` or is not a shell script is not edited, and the report says so.
- AC-6: Without a terminal on stdin and without `--yes`, every existing file stays byte-identical, new files are still installed, and the report lists the pending edits with the exact rerun command.
- AC-7: With `--yes`, edits apply without a prompt. With a terminal on stdin, one prompt appears; an empty answer applies no edits and `y` applies them all.
- AC-8: Before any edit or prompt, one summary lists every planned edit to an existing file (path and block name).
- AC-9: Rerunning `install.sh --yes` after a completed install changes nothing (target byte-identical) and reports the blocks as present.
- AC-10: A file with malformed markers (begin without end, duplicate begin, or end without begin) is reported and not edited, and the other planned work still follows the consent rules.
- AC-12: When another hook manager is detected (any signal listed in Goal), `git config core.hooksPath` is unchanged, the output says the framework hooks are not active and shows how to chain `pre-push`; when none is detected, `core.hooksPath` is set as today.
- AC-13: After a run that found instruction files, the output lists them and recommends reconciling them with the workflow as the first RPI task in that repository.
- AC-14: `upgrade.sh` run on a target with well-formed blocks reports them and leaves every block byte-identical; with a malformed marker in a candidate file it exits non-zero and changes nothing.
- AC-15: `.agents/rpi/WORKFLOW.md` states the marked-block exception and has at most 160 lines; `README.md` and `docs/DEVELOPMENT.md` document `--dry-run`, `--yes`, the markers, consent, hook chaining, and the removal recipe.
- AC-16: `scripts/test-install.sh` cases 1-5 (as of base commit `d14a9aa`) still pass unchanged, and all eight commands in `docs/DEVELOPMENT.md` ("Framework development") exit 0.
- AC-17: With consent, each existing candidate instruction file gets exactly one `read-first` block that names `.agents/rpi/WORKFLOW.md`, except a file that already names `.agents/rpi/WORKFLOW.md` outside the markers, which gets no block and is reported with a `points:` note; a candidate file that did not exist before (for example `CLAUDE.md`, `GEMINI.md`, `.cursorrules`) is not created.
- AC-18: Deleting the lines from a begin marker to its end marker inclusive restores each edited file byte-for-byte when the file ended with a newline (LF or CRLF); for a file that had no final newline the installer ends its last line before the block, and deleting the marker lines restores the original plus exactly that one final newline. `README.md` states this.
- AC-19: The `Pending:` rerun command printed when edits were not applied is correct when pasted into a shell for a target path containing spaces (the path is quoted).
- AC-20: Another hook manager is also detected through `core.hooksPath` set in any git config scope (global or system, not only the repository's own), in which case git config is unchanged and the chain instructions are printed; a global or system value equal to `.agents/rpi/hooks` counts as already set.
- AC-21: A shell `scripts/check.sh` with CRLF line endings is not edited and is reported with manual instructions to run `sh scripts/rpi-check.sh`; `README.md` states this.

## Risks and out of scope

- Risk: editing user files. Mitigated by consent, dry-run, markers, and tests of byte-exact removal.
- Risk: `scripts/check.sh` forms we cannot parse (sourced scripts, functions ending in `exit`). The block is only inserted for plain shell scripts; anything unclear is reported for manual wiring.
- Risk: terminal detection is `[ -t 0 ]`; a CI runner with a pty could prompt. `--yes` or `--dry-run` avoids it.
- Risk: size is large (see Self-review); implement work items one session each if needed.
- Out of scope: an uninstall command, refreshing block text on upgrade, editing nested or per-directory instruction files, a `VERSION` bump, new checker rules, and creating any pull request.

## Self-review

- **Dependencies:** pass. WI-1 (planner) precedes WI-2 and WI-3, which extend it; WI-4 is independent; WI-5 follows the behavior it tests; WI-6 documents the final behavior.
- **Non-circular ACs:** pass (16 checked); none depends on Verify running or a pull request becoming ready. AC-16 depends only on commands that can be run before Verify.
- **Coverage:** pass.
  - WI-1: flags/dry-run -> AC-1; pre-write planner and skill refusal -> AC-2.
  - WI-2: instruction blocks -> AC-3; symlinks -> AC-4; check.sh block -> AC-5; non-terminal rule -> AC-6; `--yes` and prompt -> AC-7; summary -> AC-8; idempotence -> AC-9; malformed markers -> AC-10; removability -> AC-11.
  - WI-3: hook manager -> AC-12; report and recommendation -> AC-13.
  - WI-4: upgrade recognition -> AC-14.
  - WI-5: tests for AC-1 to AC-14 and existing cases -> AC-16.
  - WI-6: docs and WORKFLOW budget -> AC-15.
  - Every AC is named by at least one work item.
- **Consistency:** all 120 pairs of the 16 ACs checked, 0 conflicts found. Points examined: AC-2's refusal vs AC-9's idempotent rerun (reconciled by the byte-identical exemption); AC-6 vs AC-16 case 4 (existing `AGENTS.md`/`check.sh` stay byte-identical without consent); AC-10's non-edit vs AC-14's non-zero refusal (install reports and continues, upgrade refuses, as stated in Goal).
- **Size:** 6 work items, 7 distinct repository files (`scripts/install.sh`, `scripts/upgrade.sh`, `scripts/test-install.sh`, `scripts/test-upgrade.sh`, `.agents/rpi/WORKFLOW.md`, `README.md`, `docs/DEVELOPMENT.md`), 16 ACs. Borderline: one pull request is kept, but implementation should run one work item per session with a check after each.

## Amendments

### 2026-12-20: Verify attempt 1 failed (AC-3, AC-11, AC-15)

Trigger: independent Verify of `32a78dc` returned FAIL (see `log.md`); the human replied `"Amend the plan"`.

What changes (these override the approved body where they differ):

- **Goal, instruction files:** a candidate file that already names `.agents/rpi/WORKFLOW.md` outside the markers gets no block (reported as `points:`). This keeps rerunning idempotent for an `AGENTS.md` the installer seeded itself, and avoids duplicate pointers in files that already have one.
- **Goal, removal:** deleting the marker lines restores the original bytes for files that ended with a newline. A file without a final newline gets its last line ended by the installer, so removal restores it plus that one newline. The README says so.
- **Goal, hooks:** "another hook manager" includes `core.hooksPath` from any git config scope, not only the repository's own.
- **Goal, `scripts/check.sh`:** a CRLF shell script is never edited; it is reported for manual wiring. This is an exception to AC-5's first sentence.
- **WI-2** (`scripts/install.sh`) now satisfies AC-17, AC-18, AC-19 and AC-21 in place of AC-3 and AC-11 (and still AC-4 to AC-10): the exemption, the end-of-line behavior, the quoted pending command, the CRLF note.
- **WI-3** (`scripts/install.sh`) also satisfies AC-20: read the effective `core.hooksPath` with `git config --get` instead of `--local`.
- **WI-5** (tests) covers AC-1, AC-2, AC-4 to AC-10, AC-12 to AC-14, and AC-17 to AC-21, and AC-16, in place of its approved list.
- **WI-6** (docs) satisfies AC-15, which is unchanged but was not met: `docs/DEVELOPMENT.md` must also document hook chaining and the removal recipe, and `README.md` must state the AC-18 and AC-21 behavior.

Criteria: retired AC-3 (replaced by AC-17, which adds the exemption that the implementation already needed) and AC-11 (replaced by AC-18, which states the achievable byte-restoration rule). Added AC-17 to AC-21. AC-15 is kept as approved.

#### Self-review

- **(a) Approved body unchanged:** checked with `git diff 2e2d4c2 -- docs/tasks/20261220-install-existing-setups/plan.md` (the approval commit); the only differences are in `## Acceptance criteria` and `## Amendments`.
- **(b) AC set:** current set is the approved AC-1 to AC-16 minus retired AC-3 and AC-11, plus AC-17 to AC-21: 19 ACs; no ID reused.
- **(c) Overrides named:** the Goal items above, WI-2, WI-3, WI-5, and WI-6 are each named; no unchanged work item names a retired AC (WI-1 names AC-1, AC-2; WI-4 names AC-14).
- **(d) Coverage with amendments applied:** WI-1: dry-run -> AC-1, refusal -> AC-2. WI-2: instruction blocks and exemption -> AC-17; symlinks -> AC-4; check.sh block -> AC-5; CRLF check.sh -> AC-21; non-terminal -> AC-6; `--yes` and prompt -> AC-7; summary -> AC-8; idempotence -> AC-9; malformed -> AC-10; removability -> AC-18; quoted pending command -> AC-19. WI-3: hook manager incl. all scopes -> AC-12, AC-20; report -> AC-13. WI-4: -> AC-14. WI-5: tests -> AC-1, AC-2, AC-4 to AC-10, AC-12 to AC-14, AC-17 to AC-21 and AC-16. WI-6: docs -> AC-15. Every AC is named by a work item.
- **(d) Consistency:** all 171 pairs of the 19 ACs checked, 0 conflicts. Pairs examined with care: AC-17 vs AC-9 (exemption makes rerun a no-op); AC-21 vs AC-5 (explicit exception stated above); AC-20 vs AC-12 (AC-20 widens the detection scope, AC-12's listed signals still apply); AC-18 vs AC-9 and AC-16 (no interaction).
- **Size:** 6 work items, 7 repository files, 19 ACs. The changes touch `scripts/install.sh`, `scripts/test-install.sh`, `README.md` and `docs/DEVELOPMENT.md` only.
