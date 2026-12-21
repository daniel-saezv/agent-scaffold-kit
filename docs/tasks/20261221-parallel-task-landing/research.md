# Research: 20261221-parallel-task-landing

## Request

> Read AGENTS.md. New task: issue #62

During the task the person added: "use autonomous mode" and "merge it aswell".

[Issue 62](https://github.com/daniel-saezv/agent-scaffold-kit/issues/62), word for word:

> Read AGENTS.md. New task.
> 
> ## Problem
> 
> People run several tasks at once on the same repository, in different sessions, tools and machines. The workflow isolates those tasks from each other, but does nothing to help them land together safely. A task learns about the others at most once, at the start of research, and nothing looks again.
> 
> ## What was observed with 0.8.1
> 
> - A task reached verified while its branch already had a merge conflict with the default branch, which had moved during the task. Nothing reported it. Two changes that are incompatible without a textual conflict would go equally unnoticed.
> - A task that is verified but not yet merged is invisible to every other session: `status` answers "no open tasks", although it is the work closest to changing the default branch.
> - Of two tasks running at the same time, the one that started first never learned about the other, which began while the first was still in research. Both planned to change the same files.
> - Both also planned to release the same version, which only one of them can do.
> - A task whose session was cancelled stays listed as open in every session until someone deletes its branch by hand.
> 
> ## Goal
> 
> Working in parallel should be safe and stay easy, in human and in autonomous mode, including when the agent is allowed to merge. Find out which of these problems matter in practice, what else goes wrong when tasks overlap, and what is the lightest way for the workflow to help. Compare real alternatives, including leaving some of it to git or the hosting platform, or doing nothing.
> 
> ## Limits
> 
> - Overlapping work must stay possible.
> - Agents should not have to read more than they do today, and tasks that do not overlap should not become slower.
> - It must work with any hosting platform, and without a connection to one.
> 
> 

## Findings

### Two tasks open now show the whole problem

`task/20261221-check-stale-verify` (PR 61) and `task/20261221-deviations-leading-blank` both started at 22:07, both wait for verification, and both change `.agents/wf.sh`, `scripts/test-wf.sh` and `skills/install-rpi-kit/SKILL.md`. Merged one after the other in a scratch clone:

- git reports **no conflict**, also for the version: both write the same line, `WF_VERSION=0.8.2`.
- `sh scripts/release-check.sh framework <main before the second merge>` fails ("require a new WF_VERSION"). `publish` runs that same guard after the merge, so the second change would sit on `main` unreleased, with a red release job.
- `scripts/test-wf.sh` has 0 failures on each branch and **3 failures on the merged result**: one task makes `check` refuse edits after verification, the other's tests make such edits.

Nothing reports any of this today. GitHub shows PR 61 as `clean`, `main` has no required checks (the ruleset has an empty list and the non-strict policy), and `.github/workflows/ci.yml` runs only when the pull request itself changes.

A third branch, `task/20261221-deviations-blank-line`, is the abandoned first try of the second task: empty research, still listed.

### Each problem reproduced with 0.8.1 in throwaway repositories

| Problem | Result |
|---|---|
| `main` gets a conflicting change during the task | `done` answers VERIFIED and mentions nothing; `git merge-tree` finds the conflict in `app.sh` |
| `main` gets a caller of a file the task renames | merge is clean, the task's own checks pass, the merged checks fail |
| Verified, not merged | `status`: "no open tasks" (`open_tasks` in `.agents/wf.sh` skips `phase=verified`) |
| Cancelled task whose remote branch **was** deleted | still listed in every clone that fetched it once: `open_tasks` fetches without pruning, so deleting the branch does not help either |
| A branch made from an unfinished task that later landed | the landed task stays listed as open, from the old copy of its status |
| `new` on a host-assigned branch behind `main` | starts from the old commit without saying so; only the default-branch route fetches |

### Where the workflow could look, and what depends on it

- `cmd_done` in `implement` runs `scripts/check.sh` on the branch as it is, then starts verification. Both the checks and the verifier therefore judge code that is not what will land.
- `done` on a `verified` task does nothing today except print the guide, so it is free to mean "check again before landing".
- `changed`, `no_code` and `merge_base` already ignore what a merge of the default branch brought in. A repair (`entered implement`) does not: a merge would count as the repair, so that test must come before any merge.
- `verify_from` is the commit the verifier judged. PR 61 makes `check` refuse a verified branch that differs from `verify_from`. Reproduced: with PR 61, merging `main` into a verified branch by hand makes `check` fail and name files of others. Whatever brings `main` in after verification must move `verify_from` with it.
- `cmd_next` and `cmd_status` are read by agents; `scripts/test-wf.sh` caps each guide at 220 words and the Workflow block at 300.
- `cited_paths` already extracts paths from a Markdown file, so what a task plans to change can be read from its `plan.md` without a new format.

### Baseline cost

In a local repository with 30 open tasks: `status` 0.76 s; fetching all branches 0.01 s; listing the changed files of 30 branches 0.06 s. Against GitHub a fetch takes 0.4 s. `scripts/test-wf.sh` takes about 26 s for one shell.

### What git and hosting platforms offer

- GitHub: with "loose" required checks, "Status checks may fail after you merge your branch if there are incompatible changes with the base branch"; "strict" needs the branch up to date ([source](https://github.com/github/docs/blob/main/content/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches.md)). Merge queues exist only for repositories owned by an organization ([source](https://github.com/github/docs/blob/main/data/reusables/gated-features/merge-queue.md)); this one belongs to a person.
- GitLab merge trains test each change on top of those ahead of it, in the Premium and Ultimate tiers ([source](https://gitlab.com/gitlab-org/gitlab/-/blob/master/doc/ci/pipelines/merge_trains.md)).
- `git merge-tree --write-tree` merges without touching the working tree, but older git lacks it. A plain `git merge`, undone with `git merge --abort`, works everywhere.

### Earlier decisions

- Issue 38: open work must be found whatever its branch is called, so branches are scanned, not names.
- `CONTRIBUTING.md`: a rule in prose should become a check in the script where it can.
- Issue 36 (open) is about versions in general; choosing the version at release time belongs there.

## Options

What matters in practice, in this order: incompatible work landing unnoticed (seen live); not seeing work that is about to land; stale entries, which cost a line of reading.

**Landing**

1. Nothing. Conflicts surface at the merge button, silent incompatibilities on `main`.
2. Leave it to the platform. Strict checks or a queue are the best protection against two merges at the same moment, but depend on host, plan and settings, and never tell the agent what to do. Worth a recommendation, not enough alone.
3. Tell agents in the guide to update the branch. Costs reading and a turn in every task, and is easily skipped.
4. **The script brings the default branch in by itself** when `done` ends implementation, before the checks and the verifier. With nothing new it does nothing; a clean merge costs no agent turn; a conflict stops `done` with the files to resolve. `done` on a verified task does the same again before landing. Chosen.
   - After verification: a conflict, or failing checks on the merged code, reopens the task. If both sides changed the same file, a new verifier judges the result, since that is where the verified behaviour can have changed without a conflict. If not, the checks are enough and it stays verified, so tasks that do not overlap are not slower.
   - Rebasing instead would rewrite pushed history, which verification refuses.
   - Remaining gap: two merges within the same seconds. Only the platform can close it.

**Seeing each other**

1. Reserve files or lock them: blocks overlap, which must stay possible.
2. A declared file list in the plan: a new format to keep true.
3. **The script compares files itself**: what each open task has changed plus the paths in its plan's Changes section, and prints a line only when they meet. Shown when the plan is ready, and again when verified. The later of two plans always sees the earlier one; the earlier one sees the later at landing. Chosen.
4. `status` lists verified tasks until their record is on the default branch. That test works after merge, squash and rebase alike. Chosen.

**Same version (or migration number)**

A reservation needs shared state. The overlap line can say that the one that lands second takes the next number, and here `scripts/check.sh` can run the existing version guard against `origin/main`, so that `done` catches a taken version once `main` has it. Chosen.

**Cancelled tasks**

1. Expire them by age: a slow approval is not a cancelled task.
2. A command to close them: more to learn, and it needs the same push permission as deleting the branch.
3. **Make deleting the branch enough** (it is not today), and show when each task last moved, so old ones are recognisable. Chosen.

## Open questions

None that block. The person granted autonomy and merging.
