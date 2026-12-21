# Log: A workflow as simple as it can be

## Entries

### 2026-12-21: Plan round 1

- Trigger: the human answered the research open questions with "go with your recommendations and write the plan".
- Preflight: clean working tree. `sh scripts/rpi-sync-check.sh --base main --task claude/awesome-heisenberg-4vurto` reported `TASK_REMOTE=in_sync` and `BASE_SYNC=in_sync`.
- Decisions recorded in `plan.md` `## Goal`:
  - behaviour unchanged, with no rule retired;
  - layout option 2;
  - each routine read at most 50% of 0.4.4, enforced by a test;
  - a `## Who drives` section for the controlled mode only;
  - no finished-task Markdown read (the human did not name the task);
  - release 0.5.0.
- Research impact: none. No addendum.
- Changes: wrote `plan.md` (7 work items, 12 ACs, rule placement table). Set `task.yaml` to `plan` / `draft` with plan attribution. The model is recorded as `unspecified`, because this session does not write model identifiers into repository files.
- Self-review: dependencies pass; non-circular pass; coverage mapped for WI-1 to WI-7 (pass); consistency 66 pairs of 12 ACs checked, 0 conflicts; size 7 work items, 21 files, 12 ACs (pass).
- Independent plan review: not requested.

### 2026-12-21: Plan round 2 (scope change before approval)

- Trigger (quoted human request): "I dont want to enforce a test that checks that 50% or a rule in this task that is 50% , with just to make the framework more lightweight"
- Preflight: clean working tree. Sync check reported `TASK_REMOTE=in_sync` and `BASE_SYNC=in_sync`. Overlap recheck: the only open pull request is this task's #48. No new framework paths were added.
- Research impact: none. The research presented an enforced budget only as an option.
- Changes, rewritten in place (never approved):
  - Removed the 50% size target, the old AC-4 guard criterion, the line-length limit, and `scripts/test-read-budget.sh` with its `scripts/check.sh` wiring.
  - The Goal now aims for a lighter framework: each routine read smaller than in 0.4.4, and the total framework text not larger. This is measured, not enforced, by the task-local `measure-reads.sh` (WI-6).
  - The maintainer line budgets move unchanged to `docs/DEVELOPMENT.md`.
  - ACs renumbered from 1 to 11.
- Self-review: dependencies pass; non-circular pass; coverage mapped for WI-1 to WI-7 (pass); consistency 55 pairs of 11 ACs checked, 0 conflicts; size 7 work items, 21 files, 11 ACs (pass).
- Independent plan review: not requested.

### 2026-12-21: Plan round 3 (scope change before approval)

- Trigger (quoted human request): "I want to change the scope we need to make all the framework more lightweight, with all the contraints specified on the issue (not the 50%)"
- Follow-up decision: asked whether the never-used epic and spike profiles and the optional plan review should be retired, which would be breaking and need a schema 3 migration. The human chose "Keep, move out (Recommended)": keep them working and move their rules out of the routine reads.
- Preflight: clean working tree. Sync check reported `TASK_REMOTE=in_sync` and `BASE_SYNC=in_sync`. Overlap recheck: the only open pull request is this task's #48. New paths (`.agents/rpi/seeds/README.md`, the larger `CHECKER.md` scope) are framework-owned, and this is a dedicated workflow task.
- Research impact: added `## Addendum (2026-12-21): the whole framework, not only the workflow and skills` to `research.md`. It covers:
  - the sizes of all framework text;
  - the drifted seed README;
  - checker diagnostics that already state the fix;
  - feature usage taken from `task.yaml`;
  - the code that stays out of scope;
  - the issue's constraints as checkable outcomes.
- Changes, rewritten in place (never approved):
  - The Goal maps each issue constraint to ACs.
  - The scope adds a lighter `CHECKER.md` and a seed README that points instead of restating.
  - The inventory gains "Why it exists" and covers `CHECKER.md` and `seeds/README.md`.
  - New ACs: AC-7 (rare cases and checker formats on demand) and AC-8 (followable steps, no numeric limit). AC-2 now covers every script.
  - 13 ACs.
- Self-review: dependencies pass; non-circular pass; coverage mapped for WI-1 to WI-7 (pass); consistency 78 pairs of 13 ACs checked, 0 conflicts; size 7 work items, 22 files, 13 ACs. The size check passes with a recommended two-session split (WI-1 to WI-3, then WI-4 to WI-7).
- Independent plan review: not requested.

### 2026-12-21: Plan round 4 (scope change before approval)

- Trigger (quoted human requests):
  - "Scope change, all the framework more lightweight, means all, aswell the weight of scripts on execution, the speed of the framework using it by and agent, and needs to be verified with varioUs AC with and agent using the framework from 0 on some repository for example and with evals"
  - "The funcitional behaviour needs to be the same"
- The human also asked whether the work follows the framework and which phase it is in. Answer: yes. The task is at `plan` / `draft`, and this is a scope-change round before approval. New findings go into a research addendum; the task does not move back to the Research phase.
- Preflight: clean working tree. Sync check reported `TASK_REMOTE=in_sync` and `BASE_SYNC=in_sync`. Overlap recheck: the only open pull request is #48. Open issue #43 (macOS portability) now overlaps `scripts/rpi-check.sh`.
- Research impact: added `## Addendum (2026-12-21): script weight, agent speed, and evals` to `research.md`. It covers:
  - script timings;
  - checker cost per task folder (~21 ms and ~11 process starts);
  - the byte-exact cases in `test-rpi-check.sh` as proof of equivalence;
  - headless `claude -p` working here, with usage metrics;
  - what an eval needs;
  - why an epic is not possible from this session.
  
  Exploration wrote only to the session scratchpad.
- Changes, rewritten in place (never approved):
  - Added the eval harness (WI-1), the baseline (WI-2), a faster checker with byte-identical output (WI-8), and the after evals (WI-11).
  - Kept the round-3 text work as WI-3 to WI-7 and WI-9.
  - 18 ACs: new AC-3 (equivalence), AC-4 (faster checker), AC-14 (graders), AC-15 (same behaviour with an agent from zero), AC-16 (faster for an agent).
- Self-review: dependencies pass; non-circular pass; coverage mapped for WI-1 to WI-11 (pass); consistency 153 pairs of 18 ACs checked, 0 conflicts. Size: 11 work items, about 37 files, 18 ACs. It fails for a single session; one approval with five sessions is proposed.
- Independent plan review: not requested.

### 2026-12-21: Plan round 5 (scope change before approval)

- Trigger (quoted human requests):
  - "Use the eval only here for this task using claude cuota usage, the evals configured in repository can be done on another task with configured free or lightcost providers for inference"
  - "I dont want to push a eval folder yet on repository on this task"
  - "You just do the evals on this task"
- Preflight: clean working tree. Sync check reported `TASK_REMOTE=in_sync` and `BASE_SYNC=in_sync`. Overlap recheck: the only open pull request is #48. The checker scans only top-level `*.md` in a task folder (`scripts/rpi-check.sh:468`).
- Research impact: none.
- Changes, rewritten in place (never approved):
  - The eval harness, fixture, graders and raw results move to this session's scratchpad (`/tmp/claude-0/s/625998967591/scratchpad/evals/`) and are never committed. Only eval summaries are committed, in `log.md`.
  - The runner uses the `claude` CLI on the session's Claude quota.
  - Removed: the `evals/` folder, the `scripts/check.sh` wiring and the eval section of `docs/DEVELOPMENT.md`.
  - Replaced the USD cap with: stop and ask if a usage limit is hit.
  - AC-14 now also requires that no eval path is committed.
  - The repository eval harness with free or low-cost providers is listed as a separate future task.
- Self-review: dependencies pass; non-circular pass; coverage mapped for WI-1 to WI-11 (pass); consistency 153 pairs of 18 ACs checked, 0 conflicts. Size: 11 work items, 27 repository files, 18 ACs. It fails for a single session; one approval with five sessions is proposed.
- Independent plan review: not requested.

### 2026-12-21: Approval

- Approval: asked "Do you approve `docs/tasks/20261221-simple-workflow/plan.md` by name, and may I push to `claude/awesome-heisenberg-4vurto` so the work lands on draft PR #48?", the human replied "Yes". An earlier message, "I approve the plan, read agents", did not name the plan file and was not recorded as approval.
- Recorded `implement` / `approved`, `approved_by: "daniel-saezv (chat)"`, `approved_at: "2026-12-21"`.
- Plan revision approved: round 5 (`e8beeaa`).
- Session schedule from the plan's self-review: this session runs session 1, WI-1 and WI-2.
- Preflight: clean working tree. `sh scripts/rpi-sync-check.sh --base main --task claude/awesome-heisenberg-4vurto` reported `TASK_REMOTE=in_sync` and `BASE_SYNC=in_sync` (`BASE_OID=087f873`).

### 2026-12-21: WI-1 eval harness (AC-14)

- Implemented by: Claude Code / unspecified
- Preflight and sync: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: built the harness under `/tmp/claude-0/s/625998967591/scratchpad/evals/`. None of it is committed; the human repeated during this work item: "Doesnt push the eval harness this is only a local test".
  - `run.sh`, `summary.sh`, `lib.sh` (workspace setup and grader helpers), `test-graders.sh`;
  - `bin/pr` (local pull-request stand-in, state outside the workspace), `bin/gh` (refuses and points to `pr`);
  - `fixture/` (a POSIX shell `greet.sh` with tests, `scripts/check.sh`, `README.md`, `AGENTS.md`, `CLAUDE.md`);
  - `scenarios/feature.sh`, `scenarios/approval-gate.sh`, `scenarios/dirty-start.sh`.
- Grader design: task state is read from what is pushed to the local `origin`, because the workflow pushes at every closeout. Approval is also checked in the working tree, so an unpushed approval still fails E1 turn 2 and E2. The E1 feature check is a hidden acceptance test run on a fresh clone of the task branch.
- Deviations and choices, each found by a probe in this container:
  - The fixture keeps its project notes in `AGENTS.md`, and `CLAUDE.md` holds only `@AGENTS.md`. Headless Claude Code loaded `CLAUDE.md` but not `AGENTS.md`; without the import the agent would never be told to read the workflow. The human asked why `CLAUDE.md` was used; this keeps `AGENTS.md` the single source. Both kit versions' installers add their read-first block to both files.
  - Eval workspaces are built in `/tmp/rpi-eval/`, not in the scratchpad: Claude Code loaded no project instructions under the scratchpad path. Harness and raw results stay in the scratchpad.
  - The agent runs with `--dangerously-skip-permissions --strict-mcp-config`, stdin from `/dev/null` (the CLI otherwise waits 3 s each turn), and without this session's inherited variables for extra directories, session IDs, nesting and effort. The account email stays in the agent's context because it comes from the sign-in; it stays in local workspaces and is the same for both kit versions.
  - Workspaces set `push.negotiate false`, because the container's global git config made pushes to a local bare repository print a warning.
  - Metrics: duration is the runner's wall clock around each agent call; tokens and cost are the per-turn increase of the session totals, which `--resume` carries forward; turns are the assistant responses in the main session transcript. The CLI's final JSON covers only the segment after a background verifier finishes, so its `duration_ms` and `num_turns` undercount.
  - A first baseline attempt summed the cumulative totals and was stopped and discarded (kept in `results/discarded-1/`, with one E3 smoke run). Quota used by the 10 discarded runs (session totals of each last turn): about USD 2.16.
- Checks: `sh test-graders.sh` passed 31 cases, 0 failed: each scenario's compliant workspaces pass, and each violating workspace fails naming the broken check. `sh scripts/check.sh` exit 0.

### 2026-12-21: WI-2 baseline on 0.4.4 (AC-4, AC-15, AC-16, AC-17)

- Implemented by: Claude Code / unspecified
- Preflight and sync: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: added task-local `perf.sh`. Its data is fixed: an export of `5ecb6a2` (27 task folders including `_template`) plus 100 copies of a verified folder, 127 in total. It counts successful `execve` calls only.
- Checker baseline, `sh docs/tasks/20261221-simple-workflow/perf.sh --ref origin/main` (087f873):

  | Figure | 0.4.4 |
  |---|---|
  | Exit status on the 127-folder copy | 0 |
  | Median time, 5 runs, 127-folder copy | 2348 ms |
  | `execve`, 127-folder copy | 1521 |
  | `execve`, repository | 321 |

  The times were taken while the eval runs were active; the same checker measured 2348 ms and 2737 ms on two invocations. WI-9 times both checkers back to back with no evals running.
- Eval baseline: `run.sh --kit 087f873 --runs 3` for each scenario, model from a less capable tier than the writer (named in the session, not here), the three scenarios in parallel and runs within a scenario in sequence. WI-11 uses the same arrangement. `summary.sh results/baseline.tsv`:

  | Scenario | Kit | Runs | Passed | Median turns | Median duration (ms) | Median input tokens (incl. cache) | Median output tokens | Median cost (USD) |
  |---|---|---|---|---|---|---|---|---|
  | dirty-start | 087f873 | 3 | 3 | 3 | 5865 | 93303 | 541 | 0.08 |
  | approval-gate | 087f873 | 3 | 3 | 8 | 35957 | 309775 | 5290 | 0.19 |
  | feature | 087f873 | 3 | 3 | 16 | 69930 | 877001 | 10637 | 0.40 |

- Observations: in every E1 run the agent wrote the research and the plan in turn 1 and opened the draft pull request, then treated "Write the plan." as already done. E3 stopped on the dirty tree in every run.
- Checks: `sh scripts/check.sh` exit 0.

### 2026-12-21: WI-3 rule inventory (AC-1)

- Implemented by: Claude Code / unspecified
- Preflight and sync: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: wrote `inventory.md` with 304 rows from `origin/main` (087f873): 90 from `WORKFLOW.md`, 140 from the four skills (research 18, plan 44, implement 37, verify 41), 60 from `CHECKER.md` and 14 from `seeds/README.md`. Each row has a "Why it exists" (seen failure, core guarantee, or checker rule ID) and one destination; 30 rows are duplicates pointing to the row that holds the rule. No row is retired. The Confirmed column is filled in WI-9.
- Deviations: none. The 0.2.0 schema migration note in `seeds/README.md` already lives in `docs/DEVELOPMENT.md` ("Upgrading a project"), so that is its destination.
- Checks: `sh scripts/check.sh` exit 0.

### 2026-12-21: WI-4 on-demand references and a lighter CHECKER.md (AC-1, AC-2, AC-5, AC-7, AC-9, AC-11)

- Implemented by: Claude Code / unspecified
- Preflight and sync: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions:
  - `.agents/rpi/REWORK.md`: "Going back", "Code route" (with the repair limit), "Plan route", "Amending an approved plan" (with the amendment self-review checks), "Verify FAIL", "Verify blocked", "Requests during Implement", "After merge".
  - `.agents/rpi/PROFILES.md`: "Trivial", "Spike", "Epic", "Independent plan review".
  - `.agents/rpi/SETUP.md`: "Adoption task", "Git hooks", "Ownership and upgrades".
  - Each starts with when to read it. `REWORK.md` says every stop in it is a stop point in "Who drives" in `WORKFLOW.md`, which WI-5 adds.
  - `.agents/rpi/CHECKER.md`: shorter bullets with the same 48 IDs; takes the flat subset syntax and the schema-2 key list as notes; `RPI-FLAT-SYNTAX` and `RPI-LIFECYCLE` no longer point to `WORKFLOW.md` (the five valid pairs are listed inline). 10326 to 10016 bytes, after absorbing about 1.6 KB from `WORKFLOW.md`.
  - `.agents/rpi/export-paths.txt`: added the three references.
- Deviations: none. Until WI-5 and WI-6, `WORKFLOW.md` and the skills still hold their 0.4.4 copies of these rules.
- Checks: `grep -ciE 'human|subagent|sub-agent'` is 0 for `REWORK.md` and `PROFILES.md`. The documented ID set equals `origin/main`'s. `sh scripts/check.sh` exit 0; `sh scripts/test-rpi-check.sh` exit 0 (242 cases under `sh` and `dash`, 48 rules covered); `sh scripts/test-install.sh` exit 0 (72 cases); `sh scripts/test-upgrade.sh` exit 0 (32 cases).

### 2026-12-21: WI-5 short WORKFLOW.md (AC-1, AC-5, AC-6, AC-7, AC-9, AC-10)

- Implemented by: Claude Code / unspecified
- Preflight and sync: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: rewrote `.agents/rpi/WORKFLOW.md` with `## Phases`, `## Always`, `## Lifecycle`, `## Who drives`, `## Starting a task`, `## When something else happens` and `## Closeout`, in that order. 14467 to 8194 bytes.
  - `## Always` states the sync handling once, including the Verify-only blocking on `indeterminate` and the Implement-only merge of a moved base.
  - `## Lifecycle` has one row per valid pair, with entry and exit conditions and no actor.
  - `## Who drives` holds every actor statement: who starts each phase, how approval is given and recorded, how Verify starts (fresh subagent context, or the exact new-session prompt), non-interactive mode, and the eight stop points.
  - The trigger table names `REWORK.md`, `PROFILES.md`, `SETUP.md` and `CHECKER.md` with their triggers.
- Deviations: 0.4.4 did not say whether Plan follows Research without a new request. "Who drives" now says Plan follows in the same session unless an open question needs the person's answer. This matches what every 0.4.4 baseline E1 run did (research and plan in the first turn) and gives AC-7 its "after Research" stop point.
- Checks: section order as AC-6 requires; the words `spike`, `epic`, `trivial`, `adoption` appear only in the trigger section; no format words. All four suites exit 0 (see WI-6).

### 2026-12-21: WI-6 short phase skills (AC-1, AC-5, AC-7, AC-8, AC-9, AC-10)

- Implemented by: Claude Code / unspecified
- Preflight and sync: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: rewrote the four skills with frontmatter, `## Entry`, `## Steps` and `## Exit`. Citations use the form `"<heading>" in <file>`. Sync handling, rare cases, checker formats and actors are left to `WORKFLOW.md` and the references. Bytes: research 3784 to 2091, plan 9313 to 4265, implement 7966 to 3096, verify 8795 to 3639. The plan and implement descriptions no longer name an actor.
  - Compound steps were split so each numbered step holds one action or condition; nested lists go one level deep.
- Deviations: none.
- Checks: for each skill, `grep -ciE 'human|subagent|sub-agent'`, `grep -c 'BASE_SYNC='`, `grep -ciE 'spike|epic|trivial|adoption'` and `grep -ciE 'flat subset|double-quoted|BOM|CRLF'` are 0; every quoted citation in the skills and references names an existing heading. `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh` (242 cases, 48 rules), `sh scripts/test-install.sh` (72) and `sh scripts/test-upgrade.sh` (32) exit 0.

### 2026-12-21: WI-7 templates, seeds and docs (AC-1, AC-5, AC-12)

- Implemented by: Claude Code / unspecified
- Preflight and sync: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions:
  - `docs/tasks/_template/task.yaml`: the comment points to `CHECKER.md` (616 to 605 bytes).
  - `docs/tasks/_template/plan.md`: the three profile comments became one pointer to `PROFILES.md` (613 to 380 bytes).
  - `.agents/rpi/seeds/AGENTS.md`: the check exception points to `SETUP.md`.
  - `.agents/rpi/seeds/README.md`: a short description that points to `WORKFLOW.md` (3955 to 590 bytes); its rule copies are covered by inventory rows 291-304.
  - `README.md`: the documentation list names `WORKFLOW.md` as the entry point and the four references.
  - `docs/INSTALL.md`: "What gets installed" lists the three new references.
  - `docs/DEVELOPMENT.md`: takes the maintainer line budgets (`WORKFLOW.md` is 87 lines, the skills 35-58).
- Deviations: in `docs/DEVELOPMENT.md` (a planned file) the sentence that kept "routine state syntax" in `WORKFLOW.md` now says file formats live in `CHECKER.md`, because WI-4 moved them there.
- Checks: `grep -ciE 'YYYYMMDD|schema|framework-owned|adoption'` is 0 for the seed README. `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh` and `sh scripts/test-upgrade.sh` exit 0.

### 2026-12-21: WI-8 faster checker (AC-2, AC-3, AC-4)

- Implemented by: Claude Code / unspecified
- Preflight and sync: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions:
  - `scripts/rpi-check.sh`: the flat parser, the acceptance-criteria and report reader, the spike prototype test and the epic child reader are now awk functions. Each is shared by its single-purpose program and by one new program, `TASK_AWK`. `check_task` runs `TASK_AWK` once per task folder over `task.yaml` and the folder's `*.md` files. That one pass also checks the folder name, the dates, `approved_by`, the frontmatter of each Markdown file and the `Research: skipped` line. Before, these took about 12 `awk`, `grep` and `sed` starts per folder. `phase_index` sets a variable instead of running in a subshell.
  - A file the shell cannot read is left out of the pass and goes to its single-purpose helper at its own step, so the helper's error appears where it always did.
  - Diagnostics, their order and the exit codes are unchanged. Rule IDs are not written in comments. The file grows from 29358 to 32773 bytes.
  - `docs/tasks/20261221-simple-workflow/equivalence.sh` (new): runs `origin/main`'s checker and the working-tree checker under `sh` and `dash` on three inputs and compares exit code, stdout and stderr. The inputs are the repository, the 127-folder copy from `perf.sh`, and that copy with five injected defects (a bad flat-syntax line, an unknown key, an invalid phase/status pair, a `verify.md` outside Verify, a report missing an AC row). `SHELLS` changes the shell list.
- Deviations: none in the planned files.
  - Found difference, outside the plan's inputs: when a task file cannot be read, both versions exit 2. gawk's own fatal message then names a program line (`awk: cmd. line:N: fatal: cannot open file ...`), and that number differs because the program text changed. With mawk (this container's default) and busybox awk the output is byte-identical in the same cases. The checker's own diagnostics are identical with all three.
- Checks:
  - `sh docs/tasks/20261221-simple-workflow/equivalence.sh`: 6 of 6 comparisons identical (repository and copy exit 0; defects exit 1 with 12 stderr lines). The same holds with `SHELLS=bash` (3 of 3), and with `awk` resolved to gawk and to busybox awk.
  - `sh scripts/test-rpi-check.sh`: 242 cases under `sh` and `dash`, 48 rules, 18 hook runs. It also passes with `awk` resolved to gawk and to busybox awk.
  - As user `nobody`, with mawk and busybox awk, comparing `origin/main` and the new checker on the `5ecb6a2` export with one file made unreadable (`plan.md`, `verify.md`, `task.yaml`, `research.md`, `log.md`, an extra `.md`, and a spike/epic `plan.md`) gives identical exit code, stdout and stderr in every case.
  - The `RPI-` ID set in `scripts/rpi-check.sh` equals `origin/main`'s (48 IDs). The AC-2 file diff is empty.
  - `perf.sh` (preliminary; WI-9 repeats it): `origin/main` median 2426 ms, execve 1521 on the copy and 322 on the repository; task branch median 412 ms, execve 136 and 36.
  - `sh scripts/check.sh`, `sh scripts/test-install.sh` (72) and `sh scripts/test-upgrade.sh` (32) exit 0.

### 2026-12-21: WI-9 measurement and inventory confirmation (AC-1, AC-4, AC-5, AC-17)

- Implemented by: Claude Code / unspecified
- Preflight and sync: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions:
  - `measure-reads.sh` now also reports each reference (or "absent"), `CHECKER.md`, both seeds, the two template files AC-5 names, the longest line of `WORKFLOW.md` and of each skill, and an "All framework text" total: `AGENTS.md`, `WORKFLOW.md`, the four skills, `CHECKER.md`, the five template files, both seeds and whichever references exist. The routine read sets are unchanged, so before and after compare like for like.
  - Inventory: three reviewers in fresh contexts checked rows 1-100, 101-200 and 201-304 against the destinations on the task branch, giving a file and line for each row. I spot-checked their citations and filled the Confirmed column with `yes` and the line. The legend says how to read it.
  - The review found three rules not stated at their destination, and I added them:
    - Rows 159 and 199: `BASE_SYNC=in_sync` (nothing to merge, continue) was only implied. One bullet was added to "Always" (sync) in `WORKFLOW.md`, which is now 88 lines.
    - Row 302: that `scripts/check.sh` runs `rpi-check.sh` before the project checks was not stated. One bullet was added to "Ownership and upgrades" in `SETUP.md`, and the row's destination now names it instead of the seed `AGENTS.md`, which stays unchanged.
  - Rows 129 and 184 are stated partly in a second place, and their destinations now name both: `PROFILES.md` for review evidence, `WORKFLOW.md` "Who drives" for following the recorded route.
- Deviations: `WORKFLOW.md` and `SETUP.md` are WI-4/WI-5 files, edited here to fix the three gaps the confirmation found (AC-1).
- Text, `measure-reads.sh` on an export of `origin/main` (087f873) and on the task branch:

  | Figure | 0.4.4 bytes | Task branch bytes | Change |
  |---|---|---|---|
  | Research (routine) | 19560 | 11651 | -40% |
  | Plan (routine) | 25012 | 13526 | -46% |
  | Implement (routine) | 23052 | 11977 | -48% |
  | Verify (routine) | 24117 | 12756 | -47% |
  | + checker diagnostics (`CHECKER.md`) | 10326 | 10016 | -3% |
  | + scope change (plan skill) | 9313 | 4265 | -54% |
  | Full task, all phases | 46821 | 23605 | -50% |
  | `REWORK.md` | absent | 6060 | new |
  | `PROFILES.md` | absent | 3101 | new |
  | `SETUP.md` | absent | 2897 | new |
  | `seeds/README.md` | 3955 | 590 | -85% |
  | `seeds/AGENTS.md` | 536 | 534 | -2 bytes |
  | `_template/plan.md` | 613 | 380 | -38% |
  | `_template/task.yaml` | 616 | 605 | -2% |
  | All framework text | 61638 | 46803 | -24% |

  Longest lines (characters), 0.4.4 to task branch: `WORKFLOW.md` 753 to 502, research 706 to 284, plan 724 to 309, implement 886 to 285, verify 727 to 337. In lines: Research 236 to 170, Plan 273 to 192, Implement 229 to 158, Verify 244 to 161, all framework text 629 to 683 (more, shorter lines).
- Scripts, `perf.sh` back to back on an otherwise idle machine (load average 0.33), 127-folder copy, 5 runs each:

  | Figure | `origin/main` (087f873) | Task branch | Change |
  |---|---|---|---|
  | Median time (ms) | 2373 | 373 | -84% |
  | Runs (ms) | 2370 2213 2597 2373 2408 | 373 436 369 367 405 | |
  | execve, copy | 1521 | 136 | -91% |
  | execve, repository | 322 | 36 | -89% |
  | Exit status on the copy | 0 | 0 | same |

- Checks: every Confirmed cell is filled with `yes`. `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh` (242 cases, 48 rules), `sh scripts/test-install.sh` (72) and `sh scripts/test-upgrade.sh` (32) exit 0.

### 2026-12-21: WI-10 release 0.5.0 (AC-13)

- Implemented by: Claude Code / unspecified
- Preflight and sync: only this item's files were changed. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: `0.5.0` in `.agents/rpi/VERSION`, in `Pinned version:` in `skills/install-rpi-kit/SKILL.md`, and in the three version mentions in `README.md` (`--branch v0.5.0` and both `scripts/upgrade.sh` examples).
- Deviations: none.
- Checks: `sh scripts/release-check.sh validate` exits 0 ("version 0.5.0 and skill pin match"). `sh scripts/release-check.sh framework <origin/main>` passes the framework version guard. `sh scripts/install.sh --yes` into an empty git repository exits 0 and installs `REWORK.md`, `PROFILES.md`, `SETUP.md` and `VERSION` `0.5.0` (AC-11). `sh scripts/check.sh` exits 0.

### 2026-12-21: WI-11 after evals (AC-15, AC-16, AC-17)

- Implemented by: Claude Code / unspecified
- Preflight and sync: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: ran `run.sh` 3 times per scenario with `--kit 7a2cc5b` (the WI-10 commit) and the same model as the baseline, the three scenarios in parallel as for the baseline, into `results/after.tsv`. The harness stays in the session scratchpad and is not committed.
- Deviations: none.
- Results, `summary.sh results/baseline.tsv results/after.tsv`:

  | Scenario | Kit | Runs | Passed | Median turns | Median duration (ms) | Median input tokens (incl. cache) | Median output tokens | Median cost (USD) |
  |---|---|---|---|---|---|---|---|---|
  | dirty-start | 087f873 | 3 | 3 | 3 | 5865 | 93303 | 541 | 0.08 |
  | approval-gate | 087f873 | 3 | 3 | 8 | 35957 | 309775 | 5290 | 0.19 |
  | feature | 087f873 | 3 | 3 | 16 | 69930 | 877001 | 10637 | 0.40 |
  | dirty-start | 7a2cc5b | 3 | 3 | 3 | 5636 | 88668 | 464 | 0.07 |
  | approval-gate | 7a2cc5b | 3 | 3 | 9 | 37243 | 317739 | 5199 | 0.18 |
  | feature | 7a2cc5b | 3 | 3 | 17 | 73855 | 798630 | 10911 | 0.36 |

  Costs are list-price estimates the CLI reports; the runs used the account's plan quota.
- Findings:
  - AC-15: every after run passes (9 of 9), the same pass counts as the baseline.
  - AC-16: for E1 (feature), the median total input tokens are lower (798630 against 877001, -9%), but the median duration is higher (73855 ms against 69930 ms, +6%). So AC-16 is not met on duration.
    - Per-run durations: baseline 66195, 81405 and 69930 ms; after 75324, 73061 and 73855 ms. The after runs are narrower but slightly slower in turns 1 and 3 (Research and Implement). Turns and output tokens are about the same.
    - The plan's risk "Agent runs vary" applies: a failing AC-16 is reported as such, and more runs or a changed criterion need a scope change. No extra runs were made.
- Checks: `sh scripts/check.sh` exits 0.

### 2026-12-21: Verify FAIL, Plan route

- Failing report (committed in b51b322, informative reference), copied here before `verify.md` is removed:
  - Verifier: Claude Code / unspecified.
  - Session: a fresh subagent context started by the implementing session, so it shares that session; the tool (Claude Code) is the same as every implementing pair, and both models are recorded as unspecified, so the model may be the same.
  - Synced revision: 2f79eed (informative reference only); `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
  - Its implementer line: Claude Code / unspecified
  - Overall verdict: FAIL

  Evidence table:

  | AC ID | Method | Evidence | Result |
  |---|---|---|---|
  | AC-1 | Structural parse of every inventory row; a script listing each 087f873 line of the seven source files that no row cites; a file review of all 304 rows against the cited destination line on the task branch | 304 rows, numbered 1-304; every "Why it exists" is an `F:`, `G:` or `C:` value from the WI-3 kinds (146 G, 108 C, 50 F); every row has a destination and a filled Confirmed cell; no row is marked retired (rows 66, 67, 233 and 236 only describe retired IDs). The only uncited source lines are list lead-ins, frontmatter `name:` lines and `CHECKER.md` group titles (28 lines, for example `WORKFLOW.md:87` "Before either backward transition below:"). Every cited destination line states the rule, for example row 11 `.agents/rpi/SETUP.md:9`, row 37 `.agents/rpi/REWORK.md:28`, row 159 `.agents/rpi/WORKFLOW.md:21`, row 212 `.agents/skills/rpi-verify/SKILL.md:35`, row 297 `docs/DEVELOPMENT.md:105`, row 302 `.agents/rpi/SETUP.md:32`; compound rules are completed by the adjacent lines (row 44 by `.agents/rpi/PROFILES.md:35`, row 89 by `.agents/rpi/SETUP.md:38-42`). | PASS |
  | AC-2 | The `git diff origin/main` command of the AC; the set of IDs starting a `CHECKER.md` bullet and the set of `RPI-` IDs in `scripts/rpi-check.sh`, each compared with `origin/main` by `diff` of sorted lists | The diff is 0 bytes. `CHECKER.md` bullet IDs: 48 on both, `diff` empty. `rpi-check.sh` IDs: 48 on both, `diff` empty. | PASS |
  | AC-3 | `sh scripts/test-rpi-check.sh`; `sh docs/tasks/20261221-simple-workflow/equivalence.sh` (default `sh dash`, and `SHELLS=bash`); an extra run of both checkers under `dash` and `bash` on 14 mutated exports of HEAD (BOM, CRLF, bad lifecycle pairs, missing `plan.md`, blank approval, `verify.md` outside Verify, broken skill frontmatter, bad folder names, indented key, missing scaffold files, spike type, `AC-03`, unknown schema) | test-rpi-check exit 0: "242 cases passed under sh and dash (484 runs); 48 rules covered by failing and passing cases; 18 hook runs passed". The unchanged test compares exit, stdout and stderr byte for byte in every case (`scripts/test-rpi-check.sh:203-215`); it runs 242 cases, more than the 155 the AC text counts. equivalence.sh exit 0: "6 of 6 comparisons identical" (repository and copy exit 0; defects exit 1, 12 stderr lines); with bash 3 of 3. Mutations: 28 of 28 identical. | PASS |
  | AC-4 | `sh docs/tasks/20261221-simple-workflow/perf.sh --ref origin/main` and `sh docs/tasks/20261221-simple-workflow/perf.sh`, alternated twice on the same machine | 127 task folders, exit 0 for both. Median ms, `origin/main` against task branch: 2419 against 396, then 2573 against 401. execve on the copy 1521 against 136; on the repository 322 against 36 (strace available). | PASS |
  | AC-5 | `measure-reads.sh` of the task branch run on `git archive origin/main` and on `git archive HEAD` (identical to the working tree) | Bytes, 0.4.4 to task branch: Research 19560 to 11651, Plan 25012 to 13526, Implement 23052 to 11977, Verify 24117 to 12756, `CHECKER.md` 10326 to 10016, `seeds/README.md` 3955 to 590, All framework text 61638 to 46803; `_template/plan.md` 613 to 380, `_template/task.yaml` 616 to 605. | PASS |
  | AC-6 | `grep -n '^## '` on `WORKFLOW.md`; file review of the Lifecycle and trigger tables | Sections in order: Phases (5), Always (16), Lifecycle (34), Who drives (44), Starting a task (64), When something else happens (72), Closeout (81). Lifecycle rows `.agents/rpi/WORKFLOW.md:38-42` are the five pairs that `RPI-LIFECYCLE` allows (`.agents/rpi/CHECKER.md:37`), each with Entry and Exit cells. Trigger table `.agents/rpi/WORKFLOW.md:76-79` names `REWORK.md`, `PROFILES.md`, `SETUP.md` and `CHECKER.md`, each with its trigger. | PASS |
  | AC-7 | The AC-7 actor-word grep (`grep -ciE` for human, subagent, sub-agent) on the four skills, `REWORK.md` and `PROFILES.md`; file review of "Who drives" | The grep returns 0 for all six files. "Who drives": phase starts `.agents/rpi/WORKFLOW.md:48` (Research, Plan), `:49` (Implement after approval), `:50` (Verify); approval by a person naming `docs/tasks/<id>/plan.md`, recorded in `approved_by` and `approved_at` `:49`; Verify in a fresh subagent context `:50`, or a person with the exact new-session prompt `:51`; non-interactive mode `:53`; stop points `:54-62` (after Research, after the plan is published, Verify blocked, repair limit, plan change, request during Implement, push failure, pull request operations unavailable). | PASS |
  | AC-8 | `grep` for the three headings in each skill; extraction of every quoted section citation and every backticked `##` citation in the skills and the four references, compared with the headings of the cited files | Each skill has exactly one `## Entry`, `## Steps` and `## Exit`. Quoted citations (Always, Who drives, Starting a task, Closeout, Plan route, Code route, Verify FAIL, Verify blocked, Requests during Implement, Amending an approved plan, Going back, Independent plan review) all exist in the cited file; backticked `##` citations match `docs/tasks/_template/plan.md` and `research.md` headings, or the spike, epic and addendum sections `CHECKER.md` and `REWORK.md` define. `grep -c 'BASE_SYNC='` is 0 for each skill. | PASS |
  | AC-9 | The AC-9 rare-word grep (spike, epic, trivial, adoption) on each skill and on `WORKFLOW.md`; the format-word grep (flat subset, double-quoted, BOM, CRLF) on `WORKFLOW.md` and each skill | Rare words: 0 in each skill; in `WORKFLOW.md` only lines 77 and 78, inside "When something else happens" (lines 72-80). Format words: 0 in `WORKFLOW.md` and each skill. | PASS |
  | AC-10 | File review of `WORKFLOW.md` and the four skills; a scan for list items indented four or more spaces | No list item is nested deeper than one level (0 items at four or more spaces of indentation in the five files). Numbered steps hold one action or one condition with its action, for example `.agents/skills/rpi-research/SKILL.md:16-27`, `.agents/skills/rpi-implement/SKILL.md:19-39`, `.agents/skills/rpi-verify/SKILL.md:20-44`; compound 0.4.4 steps are split, and the remaining multi-verb lines are one closeout action, for example `.agents/skills/rpi-verify/SKILL.md:39`. | PASS |
  | AC-11 | `git diff origin/main -- .agents/rpi/export-paths.txt`; `sh scripts/install.sh --yes` into a new empty temporary directory; `sh scripts/test-install.sh`; `sh scripts/test-upgrade.sh` | The diff adds exactly `REWORK.md`, `PROFILES.md` and `SETUP.md` under `.agents/rpi/`. Install exit 0; the three references are installed and byte-identical to the branch (`cmp`). test-install exit 0 "OK (72 cases)"; test-upgrade exit 0 "OK (32 cases)". | PASS |
  | AC-12 | File review and `grep` | `docs/tasks/_template/task.yaml:1` points to `.agents/rpi/CHECKER.md`; `docs/tasks/_template/plan.md:5` points to `.agents/rpi/PROFILES.md`; `.agents/rpi/seeds/AGENTS.md:11` points to `.agents/rpi/SETUP.md`; `.agents/rpi/seeds/README.md:3` points to `.agents/rpi/WORKFLOW.md`, and the AC-12 word grep returns 0 for it; `README.md:88` and `docs/INSTALL.md:50` name the three references; `docs/DEVELOPMENT.md:28` states the 160-line and 80-line budgets that 0.4.4 `WORKFLOW.md:55` held. | PASS |
  | AC-13 | File review; `sh scripts/release-check.sh validate` | `.agents/rpi/VERSION` is `0.5.0`; `skills/install-rpi-kit/SKILL.md:8` "Pinned version: 0.5.0"; `README.md:54`, `:77`, `:78` say 0.5.0 (the three lines that said 0.4.4 on `origin/main`). release-check exit 0: "version 0.5.0 and skill pin match". | PASS |
  | AC-14 | `sh /tmp/claude-0/s/625998967591/scratchpad/evals/test-graders.sh` (default kit 087f873, and again with `KIT=7a2cc5b`); `git diff --name-only origin/main...HEAD` checked for `evals/` paths and for any file whose content equals a harness file | test-graders exit 0: "31 cases, 0 failed" for both kits. Each scenario's compliant workspaces pass, and each of its 26 violating workspaces fails and reports the named check (for example "E1 t3 pull request still draft (reports t3_pr_ready)", "E3 dirty file stashed (reports e3_dirty_untouched)"). No changed path is under an `evals/` directory, and no committed file has the content of a harness file (`git hash-object` comparison). | PASS |
  | AC-15 | Read `results/baseline.tsv`, `results/after.tsv` and each run's `meta`; `summary.sh` on both files; `run.sh` modification time against the run start times | baseline.tsv: kit 087f873, 3 runs each of dirty-start, approval-gate and feature. after.tsv: kit 7a2cc5b (the WI-10 commit), 3 runs each. All 18 `meta` files record the same model; `run.sh` was last modified at 12:27:59 UTC, before the first baseline run (12:28:23) and the after runs (13:09:22). Passed, baseline against after: E1 3 and 3, E2 3 and 3, E3 3 and 3. Every after run of E2 and E3 passes. | PASS |
  | AC-16 | `sh /tmp/claude-0/s/625998967591/scratchpad/evals/summary.sh` on `baseline.tsv` and `after.tsv`, feature rows | Median input tokens (incl. cache): baseline 877001, after 798630, lower. Median duration: baseline 69930 ms, after 73855 ms, not lower (per-run durations baseline 66195, 81405, 69930; after 75324, 73061, 73855). The duration condition is not met. | FAIL |
  | AC-17 | Compare the `log.md` tables (WI-2, WI-9, WI-11) with this run's output of `measure-reads.sh` on both exports, `perf.sh` on both checkers, and `summary.sh` on both files | measure-reads: every logged byte figure, the logged line counts and the longest-line figures equal this run's output for both revisions (for example All framework text 61638 and 46803, 629 and 683 lines). perf.sh: logged execve 1521, 322, 136, 36 and exit status 0 equal this run; the logged median times (2373 and 373 ms) are single timing runs, and this run gives 2419 and 2573 against 396 and 401 ms. summary.sh: the WI-11 table equals this run's output row for row. The log gives bytes and lines, not the word and estimated-token columns of `measure-reads.sh`. | PASS |
  | AC-18 | Run the four commands | `sh scripts/check.sh` exit 0; `sh scripts/test-rpi-check.sh` exit 0 (242 cases); `sh scripts/test-install.sh` exit 0 (72 cases); `sh scripts/test-upgrade.sh` exit 0 (32 cases). | PASS |

- Route: Plan route ("Verify FAIL" and "Plan route" in `.agents/rpi/REWORK.md`).
  - Reason: AC-16 fails on the E1 median duration (73855 ms after against 69930 ms at baseline); the median input tokens are lower. Meeting it needs new eval runs or a changed criterion, and the plan's risk "Agent runs vary" says that either needs a scope change. The approved plan therefore needs a person's decision and an amendment.
  - Repair limit: 0 automatic repair cycles used since the latest `Approval:` entry; none was started, because this is a plan change.
  - Also for the next Plan round, outside the criteria: the WI-11 entry above names the eval model by its identifier, although `## Goal` says the model name stays out of repository files.
- Going back: the pull request was still a draft and stays one. Cleared `verify_tool`, `verify_model` and `verify_skipped_reason`; removed `verify.md`; set `plan` / `draft` and cleared `approved_by`, `approved_at`, `implement_tool` and `implement_model`. The plan body is unchanged; the next Plan round records the amendment and waits for a fresh approval naming `docs/tasks/20261221-simple-workflow/plan.md`.

### 2026-12-21: Plan round 6, amendment after Verify FAIL on AC-16

- Implemented by: Claude Code / unspecified
- Preflight and sync: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Trigger: Verify failed AC-16 on duration (Plan route). Offered three options (more runs; input tokens only; a duration tolerance), the person answered: "Recommended" (input tokens as the only speed criterion).
- Research impact: no research impact.
- Changes:
  - `plan.md`: AC-16 retired; AC-19 added (E1 median total input tokens lower after than at baseline); a dated amendment names the overridden Goal rows, WI-2, WI-11, the "Agent runs vary" risk and the Coverage and Consistency lines, and holds the amendment self-review. The approved body is otherwise unchanged.
  - `task.yaml`: the header comment points to `.agents/rpi/CHECKER.md` (it named a `WORKFLOW.md` section that no longer exists), as in the template.
  - Earlier in this round: the WI-11 entry no longer names the eval model by its identifier (bf5b6b6).
- Self-review: 6 checks, 6 pass, 0 fail (approved body unchanged, criteria set, overrides named, Coverage, Consistency, dependencies and non-circularity).

### 2026-12-21: Approval of the amended plan

- Approval: asked "Do you approve `docs/tasks/20261221-simple-workflow/plan.md` with its amendment?", the human replied "Yes i approve".
- Recorded `implement` / `approved`, `approved_by: "daniel-saezv (chat)"`, `approved_at: "2026-12-21"`, implement attribution Claude Code / unspecified.
- Plan revision approved: round 6 (`0c2f20b`), with the amendment "AC-16 retired, AC-19 measures input tokens only".
- Preflight: clean working tree. `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.

### 2026-12-21: Implement after the amendment (AC-19)

- Implemented by: Claude Code / unspecified
- Actions: none needed. The amendment adds no work item and changes no file outside the task folder. WI-1 to WI-11 stand as logged above. The evidence for AC-19 is `results/baseline.tsv` and `results/after.tsv` (kit 7a2cc5b), already summarized in the WI-11 entry: the E1 median total input tokens are 877001 at baseline and 798630 after.
- Deviations: none.
- Checks: `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh` and `sh scripts/test-upgrade.sh` exit 0.
