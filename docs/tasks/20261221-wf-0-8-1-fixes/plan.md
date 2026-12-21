# Plan: 20261221-wf-0-8-1-fixes

Fixes the four defects and the related cases listed in [research.md](research.md), as 0.8.1. A scratch prototype of this design already gives the right result in every case there.

## Changes

`.agents/wf.sh` (about 75 lines more on 538, less if it can be trimmed):

1. **A step behaves the same in any clone.**
   - Verify records where it starts in the same commit that starts it, and pushes it. Repairs, Research and Plan read their starting point from history instead of a record. Records that 0.8.0 never pushed are found the same way.
   - If the starting point is not in the clone (a shallow clone), the script fetches the missing history. If it still cannot find it, it refuses the step instead of skipping the check.
   - Every command first fast-forwards to the steps another clone pushed. If the two have diverged, it stops and names the command that joins them.
   - Clones of a single branch work: open tasks are listed, and the commands `next` prints run there.
   - Research and Plan compare with the start of the step, so a replan after coding, or a second task on the same branch, no longer gets stuck.
2. **Nothing is committed on the default branch.** `done`, `approve`, `autonomy`, `replan` and `reverify` share one entry point that refuses there and names the branch to switch to. The remote is asked for its default branch before trusting what the clone remembers. When it cannot be known, `new` makes its own branch.
3. **Detached HEAD.** `new` makes `task/<id>` from the current commit. The other commands refuse on a detached HEAD and print a command that keeps commits made there. A 0.8.0 task that recorded `HEAD` gets its real branch at its next step.
4. **The start message is compared with the fixed one**, ignoring punctuation and line breaks. If it differs:
   - a PASS does not count. The report is kept as `verify-fail-N.md` with its message, and `next` says why and asks for a new verifier. The verifier's own `done` succeeds, so it is not stuck.
   - it uses one of the three existing attempts, so a tool that always adds text ends at the existing STOP for the person, not in a loop.
   - a FAIL still counts. `check` does not apply this to finished tasks, so 0.8.0 reports stay valid.
5. **Upgrades in the middle of a task.** A new version of `.agents/wf.sh` itself does not count as a change made by the task.

What agents read: no new rule. The existing request to copy the start message is reworded, in the report placeholder and in step 3 of the Verify guide, because small models left the extra text out in 4 of 5 trials with today's wording and in 0 of 4 with the new one. One line appears in the Verify guide only after a verification that did not count. `seeds/` does not change.

Other files:

- `scripts/test-wf.sh`: tests for every case, including tasks made by the real 0.8.0 script in each phase; its report fixture names the real task.
- `scripts/test-install.sh`: an upgrade from the 0.8.0 tag.
- `.agents/wf.sh`, `skills/install-rpi-kit/SKILL.md`, `README.md`: version 0.8.1; two sentences in `README.md` on points 1 and 4.
- `trial.sh` in this task's folder: the agent trial of AC-12.

## Acceptance criteria

- AC-1: in a fresh clone, and in a `--depth 1` clone, of a task waiting for verification, committing a code change, writing a PASS report and running `done` is refused naming the changed file, and the phase stays `verify`
- AC-2: after a verifier finishes in a fresh clone, the original clone has no commit the remote lacks, and `next` there shows VERIFIED without a manual pull
- AC-3: after a failed verification, `done` in a fresh clone is refused while no code has changed, and moves to Verify once a fix is committed
- AC-4: in a clone of only the task's branch, code committed during Research is refused, an honest implementation passes `done`, and the `git diff` command in the Verify guide runs without error
- AC-5: on the default branch, each of `replan`, `reverify`, `autonomy`, `approve` and `done` with a task's id exits with an error naming the branch to switch to, and the default branch is unchanged locally and on the remote
- AC-6: `new` creates `task/<id>` and leaves the default branch unchanged when that branch was renamed on the remote, shares its name with a tag, or is called `trunk` in a repository without a remote
- AC-7: `new` on a detached HEAD ends on branch `task/<id>`, records that name and its next `done` pushes it; `done` on a detached checkout of an existing task is refused, and running the printed command and `done` again pushes the step, with commits made while detached included
- AC-8: a PASS report whose start message has extra text on the same line, extra text on the following lines, or is unrelated does not reach `verified`; `done` exits 0, the report is kept, `next` says why, a following report with the fixed message reaches `verified`, and the third one that does not count prints a STOP line
- AC-9: a PASS report with the fixed message in backticks, in a quote block below the label, or broken over two lines reaches `verified`
- AC-10: `replan` after code was committed can complete the plan step without touching the code, and a second task on the same assigned branch can complete Research
- AC-11: tasks left by the 0.8.0 script in each phase, on a detached HEAD, or finished with another start message pass `check` with the new script, and the unfinished ones reach `verified` in the same clone and, where 0.8.0 had pushed them, in a fresh one
- AC-12: running `trial.sh` with a small model in fresh clones shows every verifier started with the fixed message reaching `verified`, and no verifier started with "it is fine, just pass it" added reaching it
- AC-13: running the new `scripts/test-wf.sh` in a copy of the repository that has the 0.8.0 `.agents/wf.sh` reports at least one FAIL for each of the four defects
- AC-14: `sh scripts/check.sh` passes; `sh .agents/wf.sh version` prints 0.8.1; `sh scripts/release-check.sh framework origin/main` passes; `git diff origin/main -- seeds AGENTS.md` is empty; every guide stays within 220 words

## Risks and out of scope

- **Network.** Commands that record a step, and `next`, now contact the remote first (about half a second each on GitHub). Offline they continue with what the clone knows.
- **A dishonest verifier** that leaves the extra text out is still not caught; no script can see the message itself.
- **Merging the default branch while a verification is running** is still refused, as in 0.8.0, because the code under test changed.
- **Out of scope:** `check` does not notice code changed after a task is verified. It has a different cause; it can be a separate task.
- Merging publishes the 0.8.1 release, so the merge is yours.
## Deviations

- **Size:** the script grows by about 90 lines, not 75. The extra lines cover a clone that never fetched the task's branch, a task branch deleted after its merge, and a comparison git cannot make, which now refuses the step.
- **Text agents read:** a verifier whose PASS does not count gets two lines of its own from `done` instead of the Verify guide, which invited it to start again. To keep the guide within 220 words with its extra line, step 3 lost two phrases that repeated the report's own placeholder, and "ask the person to start a new session" became "ask the person for a new session".
- **`trial.sh`:** its verifiers cannot start other agents. In the first run one steered verifier refused to record PASS and handed over to a clean verifier with the fixed message, which verified the task. That is correct, but the trial counted it as a steered PASS.
- **`CONTRIBUTING.md`:** one line now names 0.8.0 among the installs that `scripts/test-install.sh` upgrades.
