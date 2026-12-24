# Plan: 20261224-macos-ci-and-wf-bugs

## Changes

`.agents/wf.sh` (version 0.9.1; numbers are those of the table in research.md):

- 1: `cmd_check` keeps its result and its count in variables no other function sets.
- 2: `records` escapes quotes in ref names before `xargs`.
- 3: failing check output is printed with `printf`, not `echo`.
- 4, 5: a step works on the task folder with a copy of it kept inside `.git`. When git refuses the commit, the folder is put back as it was, and the command fails saying so. `new` also removes the branch it made.
- 6: when a verification is recorded, the verdict line must be exactly `Verdict: PASS` or `Verdict: FAIL`. `check` reads finished records as before.
- 7: git is told not to quote non-ASCII paths, and quotes left around names with spaces are removed.
- 8: a task belongs to a branch only when the names are equal.
- 9: a word counts as a path only if it has a letter or a digit.
- 10: a slug is one line.
- 11: a staged move is read as a removal and an addition.

`scripts/test-wf.sh`: a test for each of the eleven, failing on 0.9.0.

`.github/workflows/ci.yml`: a second job, `Checks (macOS)`, runs `sh scripts/check.sh` on `macos-latest`, with the release tags. `Checks` and `Release guard` keep their names. Whatever fails there is fixed in the script or test that fails (`.agents/wf.sh`, `scripts/*.sh`), without dropping a check.

`skills/install-rpi-kit/SKILL.md`, `README.md`, `CONTRIBUTING.md`: the version, that macOS is tested, and the new job among those to require.

The guides and the Workflow block that agents read do not change, only error messages, so no separate agent trial is needed.

## Acceptance criteria

- AC-1: with a broken task record that is not the last one, `sh .agents/wf.sh check` prints its problem and exits 1; in this repository as it is, `check` exits 0 and counts every folder of `docs/tasks` that has a `status` file
- AC-2: with an open task and another branch called `fix/don't-crash` or `fix/a"b`, `status` still lists the task
- AC-3: when `scripts/check.sh` prints `C:\new\code` and then `real reason` and fails, `done` in the implement phase shows both lines unchanged
- AC-4: with a pre-commit hook that refuses, `new` exits non-zero and leaves no task folder, no new branch and a clean working tree; without the hook the same `new` then works
- AC-5: with a pre-commit hook that refuses, `done` exits non-zero and leaves the task files as they were; without the hook, `done` then records the step
- AC-6: `done` refuses a report whose last line is `Verdict: PASS or FAIL`, and accepts it with `Verdict: PASS`; `check` still accepts a finished task whose last line is `Verdict: PASS (all rows)`
- AC-7: in the research phase, files called `my notes.txt` and `notas-ñ.txt` in the task folder do not stop `done`; a task that adds `señal.txt` gets no "made the same change" note when the default branch changed only another file
- AC-8: on a new branch `fix`, `next` does not pick up a task recorded on `fix/one`
- AC-9: `done` refuses a research.md whose only path-like word is the slash of `yes / no`
- AC-10: `new` with a slug of two lines fails with the "short slug" message and creates nothing
- AC-11: in the implement phase, a file moved into the task folder with `git mv` and not committed makes `done` say "commit your changes first"
- AC-12: `sh scripts/check.sh` passes, with the release tags fetched so that no upgrade test is skipped
- AC-13: on GitHub, the jobs `Checks`, `Checks (macOS)` and `Release guard` of the pull request succeed on its latest commit, and the log of `Checks (macOS)` shows that it ran `sh scripts/check.sh` on macOS

## Risks and out of scope

- A repository with an older broken record will see its check fail after the upgrade. That record was broken all along; the release makes it visible.
- macOS may show problems nobody has seen yet. If one needs more than a local fix, the task goes back to planning.
- Out of scope: Windows line endings, the speed of `check`, criteria under a `###` subheading, the three open tasks of 20261221, and making the jobs required in the repository settings (only the owner can).
