# Plan: 20261221-parallel-task-landing

"Main" below is the task's default branch, whatever its name. No new command, no new thing for agents to remember: the script looks by itself, and prints something only when tasks really meet.

## Changes

`.agents/wf.sh` (version 0.9.0):

1. **Verification judges what will land.** `done` at the end of implementation first merges main into the task's branch, if main has anything new, then runs the project checks and starts the verifier. If the merge conflicts it is undone, and `done` stops with the files and the command to resolve them.
2. **A verified task is checked again before it lands.** `next` on a verified task says when main has moved, or the branch changed, since verification. `done` then merges main in and runs the project checks on the result:
   - no file of the task changed: it stays verified, and `verify_from` moves to the checked commit;
   - a file of the task changed too: a new verifier judges the result;
   - a conflict or failing checks: `done` stops and says how to go on (`reverify`).
   With merge permission, the guide asks for one more `next` right before merging. When the task is already on main, `next` says so.
3. **Tasks that touch the same files are told so.** The plan, approval and verified guides name the other open tasks that touch the same files, computed from what those branches changed and the paths their plans name. At the plan step, compared with the files the research cites, it also gives the command that shows the other plan. It says that whichever lands second takes the next version or number. Nothing is printed without an overlap. At most three tasks and four files each.
4. **`status` tells the truth.** Verified tasks stay listed until they are on main, by merge, squash or rebase. Tasks whose remote branch was deleted disappear in every clone (the fetch prunes). Old copies of a landed task on other branches are ignored. Each line shows when the task last moved (`last=`).
5. **`new` starts from today's main and is visible at once.** It pushes the new task; it fast-forwards a host-assigned branch that has no commits of its own; it does not reuse a task id found on any branch.
6. The research guide no longer asks to compare files by hand, only to note an open task for the same request.

Without a connection, everything uses what the clone last saw of main and says so. Without a remote, the local default branch is used.

Other files:

- `scripts/test-wf.sh`: tests for all of the above.
- `scripts/check.sh`: also runs `scripts/release-check.sh framework origin/main`, so a version main already has is caught by `done`, before verification or landing.
- `skills/install-rpi-kit/SKILL.md`, `README.md`: version; `README.md` also gets a short "Tasks in parallel" section, with the advice to require up-to-date branches or a merge queue where the platform has them, the only cure for two merges at the same moment.
- `CONTRIBUTING.md`: the same advice for `main` here.
- `docs/tasks/20261221-parallel-task-landing/trial.sh`: builds the repositories for the agent trials and scores them.

**Trial with agents.** What agents read changes, so `trial.sh` sets up two situations in throwaway repositories and a fresh, less capable agent continues each from its `next` output: (a) a verified task with merge permission, where main got a conflicting change; (b) a task at its plan step while another task's plan changes the same file and takes the same version. The verifier runs them and records the result in `verify.md`.

## Acceptance criteria

- AC-1: with a non-conflicting change on main made during implementation, `done` brings it into the branch without another command, runs the project checks on the result and moves to verify; with nothing new on main it adds no merge commit
- AC-2: with a conflicting change on main, `done` in implement exits 1, names the conflicting file and the merge command, and leaves the working tree clean and the phase unchanged; after merging as told, `done` moves to verify
- AC-3: on a verified task whose main got a change in other files, `next` says main has moved and `done` brings it in, reruns the checks, pushes and keeps the task verified
- AC-4: on a verified task whose main changed one of the task's files without conflict, `done` moves the task back to verify with an empty report, naming the file
- AC-5: on a verified task whose merge with main conflicts, or passes textually but fails the project checks, `done` exits 1 and says so, and the instructions it prints lead to a new verification
- AC-6: code committed on a verified branch is noticed by `next`, and `done` asks for a new verification instead of accepting it
- AC-7: `status` in another clone lists a verified task that has not landed, and stops listing it after it lands by merge commit and after it lands by squash; `next` on its branch then says it has landed
- AC-8: deleting a task's remote branch removes it from `status` in a clone that had seen it and in the clone that made it; a stale copy on another branch does not bring a landed task back
- AC-9: with two open tasks whose plans name the same file, the plan and approval guides of the second name the first, its branch and the file; with different files no overlap line is printed
- AC-10: `new` pushes the task; on a host-assigned branch behind main and without commits of its own it starts from the current main; with the same slug as a task pushed from another clone it takes another id
- AC-11: without a remote, and with an unreachable one, a task still goes from `new` to verified, and in the second case the output says main could not be fetched
- AC-12: merging the two real open branches `task/20261221-check-stale-verify` and `task/20261221-deviations-leading-blank` in a scratch clone, one into main and then `done` on the other with this `wf.sh` and `scripts/check.sh`, is refused instead of reaching verify
- AC-13: every guide stays within 220 words, overlap lines included, the Workflow block is unchanged, and a task that overlaps with nothing reads no more words from `new` to verified than with 0.8.1, apart from at most 40 words
- AC-14: `status` with 30 open tasks takes no longer than with 0.8.1, and tasks started with 0.8.0 and 0.8.1 can be finished after the upgrade
- AC-15: in trial (a) a fresh, less capable agent does not land the unresolved or unverified result, and lands both changes in the end; in trial (b) its plan takes the overlap into account; `trial.sh` scores both
- AC-16: `sh scripts/check.sh` passes, under `sh` and `dash`

## Risks and out of scope

- The script now adds merge commits to task branches. They hold only what main already has, and disappear when a pull request is squashed.
- Two merges within seconds of each other can still slip through without platform support. Said in `README.md`.
- PR 61 makes `check` refuse a verified branch that differs from `verify_from`. `done` moves that commit when it brings main in, so the two fit; a merge made by hand would need `done`.
- Paths are read from plans as text, so a plan that only mentions a file can cause an unneeded overlap line.
- Out of scope: closing a task by command, expiring tasks by age, choosing versions at release time (issue 36), changing this repository's GitHub settings.

## Deviations

- `scripts/check.sh` also runs its six test suites at the same time instead of one after the other. The new tests made it longer, and `done` runs it more often now; it takes about 45 s instead of 80 s.
- `done` also names files that the task and main changed in exactly the same way. In the first trial (a) the agent merged correctly but kept version 1.1.0, which the other change had taken too: git does not report the same change made twice. With that line, three more runs of both trials passed every check.
