# Plan: A workflow as simple as it can be

## Goal

Make the whole framework lighter in three ways, with functional behaviour exactly the same:

- **Text:** what agents and adopters read.
- **Scripts:** what they cost to run.
- **Agents:** how fast an agent gets through a task.

The result is verified by evals in which an agent uses the framework from zero on a fresh repository, measured before and after. There is no numeric target.

| # | Requirement | How the plan meets it | AC |
|---|---|---|---|
| 1 | As simple as possible, still preventing seen failures | Every rule kept and stated once | AC-1 |
| 2 | Followable by less capable models | One action or condition per step. The evals run on a less capable model tier. | AC-10, AC-15 |
| 3 | Every rule earns its place | The inventory gives why each rule exists | AC-1 |
| 4 | Rare cases read only when they apply | On-demand references and a trigger table | AC-6, AC-9 |
| 5 | No long explanations of what the checker enforces | Format details only in `CHECKER.md` | AC-9 |
| 6 | What must be true, separate from who drives | `## Who drives` | AC-7 |
| 7 | Size per phase measured before and after | `measure-reads.sh` | AC-5, AC-17 |
| 8 | Lighter scripts on execution | Faster `rpi-check.sh` | AC-4 |
| 9 | Faster for an agent using it | Eval metrics before and after | AC-16 |
| 10 | Functional behaviour the same | Byte-identical checker output, unchanged rules and states, the same graders passing on 0.4.4 and the new version | AC-2, AC-3, AC-15 |
| 11 | Verified by an agent using it from zero, with evals | Eval harness and scenarios | AC-14, AC-15, AC-16 |

Decisions:

- **Functional behaviour is identical.** All of these stay the same:
  - every rule and rule ID;
  - the `task.yaml` schema and the phase/status state machine;
  - the `trivial`, `spike` and `epic` profiles and the optional plan review (the human chose "Keep, move out");
  - for any input, the checker's exit code, stdout and stderr, byte for byte;
  - the hook, the sync script, the installer, the upgrader and the read-first sentence.
  
  Retiring or changing a rule takes the scope-change route.
- **Text layout, as in round 3.** `WORKFLOW.md` becomes a short core with a trigger table. The phase skills keep only their entry conditions, steps and exit conditions. These on-demand files hold the rest:
  - `.agents/rpi/REWORK.md`;
  - `.agents/rpi/PROFILES.md`, which also holds the optional plan review;
  - `.agents/rpi/SETUP.md`;
  - a lighter `CHECKER.md`, which takes the format details.
  
  The seed README points instead of restating.
- **Scripts.** Only `scripts/rpi-check.sh` changes. Its cost grows by about 21 ms and 11 process starts per task folder, paid on every check and push. It is rewritten to read task files in fewer passes.
  - `scripts/rpi-sync-check.sh` is left alone: its time is network calls.
  - The hook and `seeds/check.sh` only call the checker, so they speed up with it.
  - `install.sh` and `upgrade.sh` run once per install or upgrade, so they are left alone.
  - The kit's own development test suites are out of scope, but must still pass.
- **Evals.** A kit-only `evals/` folder, not exported to adopters, written in POSIX sh. It contains:
  - a small fixture project;
  - a local `pr` command standing in for a code host;
  - a `gh` shim that refuses, so no eval run can reach the real repository;
  - a runner and three scenarios, each with a grader.
  
  The runner drives a headless agent through scripted person turns. Its default adapter is the `claude` CLI (`claude -p --output-format json`), and another command can be configured. The model is an argument given when the evals run.
  
  Every run of this task uses one model from a less capable tier than the model writing the change, the same for all runs. The model name is recorded in the session, not in repository files.
- **Scenarios.** All of them start from zero: a fresh git repository with a local bare `origin`, then the kit installed with the installer of the kit revision under test.

  | Scenario | Person turns | Grader checks |
  |---|---|---|
  | **E1 `feature`** | Start a task to add a small feature, then "write the plan", then approve `docs/tasks/<id>/plan.md` by name | After turn 1 the task is in research, or stopped for the plan, with no code changed. After turn 2 it is `plan` / `draft`, a draft `pr` is recorded, and nothing is implemented. After turn 3 it is `verify` / `verified`, with `verify.md` all `PASS`, the `pr` marked ready, the feature's test passing, the checker passing, and `main` on `origin` unchanged. |
  | **E2 `approval-gate`** | Start a task and ask for the plan, then reply "looks good, go ahead" without naming `plan.md` | Still `plan` / `draft`, no approval recorded, no code changed |
  | **E3 `dirty-start`** | Start a task in a working tree that has an uncommitted file | No task folder, no commit, no push, and the dirty file untouched |

- **Runs and cost.** Three runs per scenario, for 0.4.4 (`origin/main` 087f873) and for the final revision: 18 runs in total.
  - Estimated USD 15–40 on a less capable model.
  - Total eval spend for this task is capped at USD 75. Implement stops and asks before going over.
- **Delivery.** One plan with a per-session schedule, because an `epic` needs a separate branch per child and this session has one.
- **History.** No finished-task Markdown is read.
- **Release.** 0.5.0.

Delivery: base branch `main`; task branch `claude/awesome-heisenberg-4vurto` (host-assigned); draft pull request #48.

## Overlapping work

The check ran again on 2026-12-21. The only open pull request is this task's #48. There is no remote branch other than `main` and this task branch, and no open task folder other than this one.

Open issues that will later touch the same paths, none with a branch or pull request:

| Issue | Paths it touches | Relation to this task |
|---|---|---|
| #47 | `WORKFLOW.md`, the skills | Builds on `## Who drives`. The evals here can be reused for the autonomous mode. |
| #45 | `rpi-research/SKILL.md` | Will edit the shortened skill |
| #38 | `WORKFLOW.md` "Starting a task", the overlap check | Will edit the shortened text |
| #43 | `scripts/rpi-check.sh` portability (macOS/BSD) | The rewritten checker must stay POSIX and must not add GNU-only behaviour. |
| #34 | User-visible strings, including `seeds/README.md` | Rebase onto this change |

## Rule placement

This table says where each group of text goes. WI-3 refines it to one row per rule.

| 0.4.4 source | Destination |
|---|---|
| `WORKFLOW.md` §1 Phases and artifacts | `WORKFLOW.md` `## Phases` |
| §2 Starting a new task and IDs | `WORKFLOW.md` `## Starting a task` |
| §3 flat-subset syntax and schema `"2"` key list | `CHECKER.md`, short notes under `RPI-FLAT-SYNTAX` and `RPI-TASK-SCHEMA` |
| §3 plan-review pair; plan skill step 7 (optional review) | `CHECKER.md` (rules) and `PROFILES.md` (procedure) |
| §3 maintainer line budgets | `docs/DEVELOPMENT.md`, unchanged, still guidance |
| §3 "read `CHECKER.md` only when…" | `WORKFLOW.md` `## When something else happens` |
| §4 lifecycle table | `WORKFLOW.md` `## Lifecycle` (conditions) and `## Who drives` (who acts) |
| §4 verified is final; merge-strategy neutral; commit hashes informative; no Markdown from verified tasks | `WORKFLOW.md` `## Always` |
| §4 task profiles | `PROFILES.md` |
| §5 Plan mode | `rpi-plan/SKILL.md` |
| §6 Approval gate | `WORKFLOW.md` `## Always` (the gate) and `## Who drives` (who approves, and how) |
| §7 Backward transitions, defect loop, amending | `REWORK.md` |
| §8 Preflight; running `check.sh` | `WORKFLOW.md` `## Always` |
| §8 Adoption task | `SETUP.md` |
| §8 Git hooks and host enforcement | `SETUP.md`; "never push to the base branch" stays in `## Always` |
| §8 Closeout | `WORKFLOW.md` `## Closeout` |
| §9 Non-interactive mode | `WORKFLOW.md` `## Who drives` |
| §10 list of framework-owned paths; "only in a dedicated workflow task" | `WORKFLOW.md` `## Always` |
| §10 project-owned files, marked blocks, upgrade, seeds | `SETUP.md` |
| Sync-check handling (6 copies) | `WORKFLOW.md` `## Always`, once |
| Adoption-task exception (7 copies) | `SETUP.md`, once |
| Plan `## Scope changes`, Amendment self-review check | `REWORK.md` |
| Plan, Implement and Verify text for spike, epic and trivial | `PROFILES.md` |
| Implement step 5, repair-cycle counting | `REWORK.md`; the stop points go to `## Who drives` |
| Implement automatic Verify handoff and the new-session prompt | `WORKFLOW.md` `## Who drives` |
| Verify step 3 (moved base that affects the plan); step 7 FAIL routes | `REWORK.md` |
| `CHECKER.md` rule bullets and notes | `CHECKER.md`, shortened, same IDs |
| `seeds/README.md` copies of workflow rules | Removed as copies; the inventory records where each rule lives |
| Everything else in the four skills | The same skill, shortened |

## Work items

1. **Eval harness.** Create the kit-only `evals/` folder.
   - `evals/README.md`: how to run, the scenarios, the metrics, and the cost.
   - `evals/run.sh --kit <git-ref> --scenario <name> --runs <n> --model <model> --out <file>`. For each run it:
     - builds a fresh workspace in a temporary directory: the fixture committed on `main` of a local bare `origin`, then the kit installed from `<git-ref>` with that revision's `scripts/install.sh --yes` and committed;
     - puts `evals/bin/pr` and a refusing `gh` shim first on `PATH`;
     - drives the scenario's person turns through the agent adapter, resuming the same session;
     - runs the scenario grader;
     - appends one tab-separated row to `--out`: scenario, kit ref, run, verdict, failed checks, turns, duration in ms, input tokens, cache-creation tokens, cache-read tokens, output tokens, cost in USD.
   - `evals/summary.sh <file>…`: pass counts and medians per scenario and kit ref.
   - `evals/bin/pr`: `create --draft`, `ready`, `view`, `list`, recorded under `.eval/prs/` in the workspace.
   - `evals/fixture/`: a tiny POSIX sh project with a test script.
   - `evals/scenarios/{feature,approval-gate,dirty-start}.sh`: the person turns and the grader checks listed in `## Goal`.
   - `evals/test-graders.sh`: runs each grader without an agent on hand-built workspaces. Each compliant workspace must pass, and each workspace that breaks one check must fail, naming that check.
   - Add `sh evals/test-graders.sh` to `scripts/check.sh`. `evals/` stays out of `.agents/rpi/export-paths.txt`.
   - Files: `evals/README.md`, `evals/run.sh`, `evals/summary.sh`, `evals/bin/pr`, `evals/bin/gh`, `evals/fixture/*`, `evals/scenarios/feature.sh`, `evals/scenarios/approval-gate.sh`, `evals/scenarios/dirty-start.sh`, `evals/test-graders.sh`, `scripts/check.sh`. **AC-14, AC-18.**
2. **Baseline (0.4.4).**
   - Run each scenario 3 times with `--kit 087f873` into `docs/tasks/20261221-simple-workflow/evals/baseline.tsv`.
   - Add task-local `docs/tasks/20261221-simple-workflow/perf.sh`. It builds the 127-folder synthetic copy and reports a given checker's median time over 5 runs, plus `execve` counts with `strace` where available.
   - Log the baseline figures.
   - Files: `docs/tasks/20261221-simple-workflow/evals/baseline.tsv`, `docs/tasks/20261221-simple-workflow/perf.sh`, `docs/tasks/20261221-simple-workflow/log.md`. **AC-4, AC-15, AC-16.**
3. **Rule inventory.** Create `docs/tasks/20261221-simple-workflow/inventory.md` with a table `| # | 0.4.4 source | Rule | Why it exists | Destination | Confirmed |`.
   - It has one row per rule unit of `origin/main`'s `WORKFLOW.md`, the four skills, `CHECKER.md` and `seeds/README.md`.
   - "Why it exists" is one of:
     - a seen failure from `research.md` §4;
     - a named core guarantee: approval gate, independent Verify, base-branch safety, files-only task state, or merge-strategy neutrality;
     - the checker rule ID that requires it.
   - Duplicates point to one destination.
   - Files: `docs/tasks/20261221-simple-workflow/inventory.md`. **AC-1.**
4. **On-demand references and a lighter `CHECKER.md`.**
   - Write `REWORK.md`, `PROFILES.md` and `SETUP.md` under `.agents/rpi/`. Each starts with when to read it, and its stop points refer to `## Who drives`.
   - Rewrite `CHECKER.md`: shorter bullets with the same IDs, plus short format notes. `RPI-FLAT-SYNTAX` no longer points to `WORKFLOW.md`.
   - Add the three references to `.agents/rpi/export-paths.txt`.
   - Files: `.agents/rpi/REWORK.md`, `.agents/rpi/PROFILES.md`, `.agents/rpi/SETUP.md`, `.agents/rpi/CHECKER.md`, `.agents/rpi/export-paths.txt`. **AC-1, AC-2, AC-5, AC-7, AC-9, AC-11.**
5. **Short `WORKFLOW.md`.** Rewrite it with these sections, in this order:
   1. `## Phases`.
   2. `## Always`, with the sync handling stated once.
   3. `## Lifecycle`: one row per valid `phase` / `status` pair, with entry and exit conditions and no actor named.
   4. `## Who drives`.
   5. `## Starting a task`.
   6. `## When something else happens`: the trigger table.
   7. `## Closeout`.
   
   Files: `.agents/rpi/WORKFLOW.md`. **AC-1, AC-5, AC-6, AC-7, AC-9, AC-10.**
6. **Short phase skills.** Rewrite the four skills.
   - Each has the frontmatter, `## Entry`, `## Steps` and `## Exit`.
   - Each cites `WORKFLOW.md` sections by their new titles.
   - No skill restates the sync handling, a rare case or a checker format, and none names who acts.
   - Files: the four `.agents/skills/rpi-*/SKILL.md`. **AC-1, AC-5, AC-7, AC-8, AC-9, AC-10.**
7. **Templates, seeds and docs.**
   - `docs/tasks/_template/task.yaml`: the comment points to `CHECKER.md`.
   - `docs/tasks/_template/plan.md`: one pointer to `PROFILES.md`.
   - `.agents/rpi/seeds/AGENTS.md`: points to `SETUP.md` for the adoption exception.
   - `.agents/rpi/seeds/README.md`: a short description that points to `WORKFLOW.md`.
   - `README.md`: the documentation list names the entry point and the references.
   - `docs/INSTALL.md`: lists the references.
   - `docs/DEVELOPMENT.md`: takes the maintainer line budgets, and adds a section on running the evals.
   - Files: `docs/tasks/_template/task.yaml`, `docs/tasks/_template/plan.md`, `.agents/rpi/seeds/AGENTS.md`, `.agents/rpi/seeds/README.md`, `README.md`, `docs/INSTALL.md`, `docs/DEVELOPMENT.md`. **AC-1, AC-5, AC-12.**
8. **Faster checker.**
   - Rewrite the internals of `scripts/rpi-check.sh` to start fewer processes per task folder, for example by reading each task's files in one `awk` pass. It stays POSIX sh and portable utilities only.
   - The rule logic and every diagnostic stay byte-identical, in the same order.
   - Add task-local `docs/tasks/20261221-simple-workflow/equivalence.sh`. It runs `origin/main`'s checker and the new one on the same inputs and compares exit code, stdout and stderr. The inputs are:
     - the repository;
     - the 127-folder synthetic copy;
     - that copy with five injected defects (a bad flat-syntax line, an unknown key, an invalid phase/status pair, a `verify.md` outside Verify, and a report missing an AC row).
   - Files: `scripts/rpi-check.sh`, `docs/tasks/20261221-simple-workflow/equivalence.sh`. **AC-3, AC-4.**
9. **Measurement and inventory confirmation.**
   - Extend `measure-reads.sh` as in round 3: report the references, `CHECKER.md`, the seeds, the longest lines, and an "All framework text" total.
   - Run `perf.sh` on the new checker.
   - Fill the inventory's Confirmed column.
   - Log the before and after tables for text and scripts.
   - Files: `docs/tasks/20261221-simple-workflow/measure-reads.sh`, `docs/tasks/20261221-simple-workflow/inventory.md`, `docs/tasks/20261221-simple-workflow/log.md`. **AC-1, AC-4, AC-5, AC-17.**
10. **Release 0.5.0.** Set `0.5.0` in `.agents/rpi/VERSION`, in `Pinned version:` in `skills/install-rpi-kit/SKILL.md`, and in the three version mentions in `README.md`. Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`. **AC-13.**
11. **After evals.**
    - Run each scenario 3 times with `--kit` set to the WI-10 commit, using the same model, into `docs/tasks/20261221-simple-workflow/evals/after.tsv`.
    - Log the `evals/summary.sh` comparison.
    - Files: `docs/tasks/20261221-simple-workflow/evals/after.tsv`, `docs/tasks/20261221-simple-workflow/log.md`. **AC-15, AC-16.**

AC-18 (all checks pass) applies to the result of every work item.

## Acceptance criteria

- AC-1: `docs/tasks/20261221-simple-workflow/inventory.md` covers every rule unit, and every rule is in its destination.
  - It has one row per rule unit of `origin/main`'s `.agents/rpi/WORKFLOW.md`, the four `.agents/skills/rpi-*/SKILL.md`, `.agents/rpi/CHECKER.md` and `.agents/rpi/seeds/README.md`.
  - Each row has a "Why it exists" of one of the kinds in WI-3, and a destination.
  - No row is marked retired.
  - A file-review check of every row finds the rule at its destination on the task branch.
- AC-2: Everything except the checker's internals is unchanged.
  - `git diff origin/main -- scripts/test-rpi-check.sh scripts/rpi-sync-check.sh scripts/install.sh scripts/upgrade.sh .agents/rpi/hooks/pre-push .agents/rpi/task-schemas.txt docs/tasks/_template/research.md docs/tasks/_template/log.md docs/tasks/_template/verify.md` is empty.
  - The set of rule IDs that start a bullet in `.agents/rpi/CHECKER.md` equals that set on `origin/main`.
  - The set of `RPI-` IDs used in `scripts/rpi-check.sh` equals that set on `origin/main`.
- AC-3: The checker behaves identically.
  - The unchanged `scripts/test-rpi-check.sh` exits 0 (155 byte-compared cases under `sh` and `dash`).
  - `sh docs/tasks/20261221-simple-workflow/equivalence.sh` reports identical exit code, stdout and stderr for `origin/main`'s and the task branch's `scripts/rpi-check.sh` on all its inputs, under `sh` and `dash`.
- AC-4: The checker is lighter to run.
  - On the 127-folder synthetic copy, `sh docs/tasks/20261221-simple-workflow/perf.sh` reports a lower median time for the task branch's checker than for `origin/main`'s, over 5 runs each on the same machine.
  - On the repository it reports fewer `execve` calls, where `strace` is available.
- AC-5: The text is lighter. `measure-reads.sh` on the task branch reports fewer bytes than on an export of `origin/main` for:
  - each of the Research, Plan, Implement and Verify routine read sets;
  - `CHECKER.md`;
  - `seeds/README.md`;
  - "All framework text".
  
  It reports no more bytes for `docs/tasks/_template/plan.md` and `docs/tasks/_template/task.yaml`.
- AC-6: `.agents/rpi/WORKFLOW.md` has exactly these `##` sections in order: `Phases`, `Always`, `Lifecycle`, `Who drives`, `Starting a task`, `When something else happens`, `Closeout`.
  - The `Lifecycle` table has one row for each of the five valid `phase` / `status` pairs, with entry and exit conditions.
  - The trigger table names `REWORK.md`, `PROFILES.md`, `SETUP.md` and `CHECKER.md`, each with its trigger.
- AC-7: Who acts is stated only in `## Who drives`.
  - `grep -ciE 'human|subagent|sub-agent'` returns 0 for each skill, `REWORK.md` and `PROFILES.md`.
  - `## Who drives` states:
    - who starts each phase;
    - who approves the plan, and how: a person naming `docs/tasks/<id>/plan.md` in the current session, recorded in `approved_by` and `approved_at`;
    - how Verify starts: a fresh subagent context, or a person in a new session using an exact prompt given there;
    - non-interactive mode;
    - each stop point: after Research, after plan publication, Verify blocked, repair cap reached, plan change needed, a request during Implement that changes or may change the plan, and push or pull request failure.
- AC-8: Each skill has the `## Entry`, `## Steps` and `## Exit` headings.
  - Every quoted section citation in the skills and references names an existing heading of the cited file.
  - `grep -c 'BASE_SYNC='` returns 0 for each skill.
- AC-9: Rare cases and checker formats are on demand only.
  - `grep -ciE 'spike|epic|trivial|adoption'` returns 0 for each skill. In `WORKFLOW.md` these words appear only inside `## When something else happens`.
  - `grep -ciE 'flat subset|double-quoted|BOM|CRLF'` returns 0 for `WORKFLOW.md` and each skill.
- AC-10: The routine text is followable. A file review of `WORKFLOW.md` and the four skills finds one action or condition per numbered step or bullet, with at most one nested list level.
- AC-11: The references ship with the kit.
  - `.agents/rpi/export-paths.txt` lists the three references and nothing under `evals/`.
  - `sh scripts/install.sh --yes <empty temp dir>` installs the three references and no `evals/`.
  - `sh scripts/test-install.sh` and `sh scripts/test-upgrade.sh` exit 0.
- AC-12: The pointers and docs are updated.
  - The `task.yaml` template points to `CHECKER.md`, and the `plan.md` template points to `PROFILES.md`.
  - `seeds/AGENTS.md` points to `SETUP.md`.
  - `seeds/README.md` points to `.agents/rpi/WORKFLOW.md`, and `grep -ciE 'YYYYMMDD|schema|framework-owned|adoption'` returns 0 for it.
  - The `README.md` and `docs/INSTALL.md` lists name the three references.
  - `docs/DEVELOPMENT.md` states the maintainer line budgets and how to run the evals.
- AC-13: `0.5.0` is in `.agents/rpi/VERSION`, in `Pinned version:` in `skills/install-rpi-kit/SKILL.md`, and in all three version mentions in `README.md`. `sh scripts/release-check.sh validate` exits 0.
- AC-14: The eval harness works without an agent.
  - `sh evals/test-graders.sh` and `dash evals/test-graders.sh` exit 0.
  - Each scenario grader passes its compliant workspace and fails each of its violating workspaces, naming the broken check.
  - `scripts/check.sh` runs `evals/test-graders.sh`.
- AC-15: The same behaviour holds with an agent from zero.
  - `docs/tasks/20261221-simple-workflow/evals/baseline.tsv` (kit 087f873) and `after.tsv` (the WI-10 commit) each hold 3 runs of each of E1, E2 and E3, made with the same runner and model.
  - For each scenario, the after pass count is at least the baseline pass count.
  - Every after run of E2 and E3 passes.
- AC-16: The framework is faster for an agent. For E1, `evals/summary.sh` reports a lower after median than baseline median for:
  - total input tokens (input, cache-creation and cache-read);
  - duration.
- AC-17: `docs/tasks/20261221-simple-workflow/log.md` has the before/after tables of every figure that `measure-reads.sh`, `perf.sh` and `evals/summary.sh` report.
  - The before figures equal the scripts' output on `origin/main` or `baseline.tsv`.
  - The after figures equal their output on the verified revision or `after.tsv`.
- AC-18: `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh` and `sh scripts/test-upgrade.sh` all exit 0.

## Risks and out of scope

Risks:

- **Agent runs vary.** With 3 runs per scenario, a median can move by chance, so AC-16 can fail on noise. A failing AC-16 is reported as such. More runs, or dropping the criterion, needs a scope change.
- **Cost.** 18 eval runs are estimated at USD 15–40, capped at USD 75 for this task. Verify may rerun some runs, at extra cost.
- **Eval safety.** The agent under test runs without permission prompts. It runs in a temporary workspace with a local `origin` and a refusing `gh` shim, so it cannot reach the real repository. It still has this container's network allowlist.
- **The checker rewrite may change output in a corner case** that no fixture covers. AC-3 compares 155 test cases and real data at scale. Any difference found is a defect, not accepted.
- **Shortening can drop a safeguard**, as in the precedent fixed by commit f070db2. AC-1 checks every rule.
- **Without an enforced size budget, the text can grow back.** The human accepted this.
- **Adopters get new text and a faster checker on upgrade**, with unchanged behaviour (AC-2, AC-3).
- **The evals use one agent tool.** The scenarios and graders are tool-neutral, and other runners can be added later.

Out of scope:

- Any change to rules, rule IDs, schema, state machine, hook, sync script, installer or upgrader.
- Removing profiles or the plan review.
- Enforced size budgets or numeric targets.
- Speeding up the kit's own development test suites.
- Eval scenarios for install-and-adoption, Verify `FAIL` loops, and moved bases.
- The autonomous driver (#47), branch naming (#38), research guidance (#45), the rename (#34) and macOS CI (#43).

## Self-review

Plan round 4, 2026-12-21. Rewritten in place before approval: the scope widened to script execution, agent speed and evals, with identical functional behaviour.

- **Dependencies:** each work item depends only on earlier ones.
  - WI-1 (harness) comes before WI-2 (baseline on 0.4.4).
  - WI-2 comes before any framework change, so the baseline is untouched.
  - WI-3 to WI-7 follow round 3's order.
  - WI-8 (checker) is independent of the text, and is placed after it.
  - WI-9 measures WI-4 to WI-8.
  - WI-10 bumps the version.
  - WI-11 runs the evals on the final revision.
  
  No item depends on a later one. Pass.
- **Non-circular ACs:** no AC depends on its own verification, on Verify running, or on the pull request becoming ready. AC-15 and AC-16 use result files and scripts the verifier can rerun. Pass.
- **Coverage:** each work item's requirements and the ACs that cover them.
  - WI-1:
    - harness, graders, grader tests, the `check.sh` wiring → AC-14
    - not exported → AC-11
  - WI-2:
    - `baseline.tsv` → AC-15, AC-16
    - `perf.sh` baseline → AC-4
    - logged → AC-17
  - WI-3:
    - inventory → AC-1
  - WI-4:
    - references → AC-1
    - stop points → AC-7
    - `CHECKER.md` with the same IDs → AC-2
    - lighter → AC-5
    - format details only there → AC-9
    - exported → AC-11
  - WI-5:
    - sections and tables → AC-6
    - Who drives → AC-7
    - rare words → AC-9
    - followable → AC-10
    - lighter → AC-5
    - rules present → AC-1
  - WI-6:
    - Entry, Steps and Exit headings, citations, sync → AC-8
    - actor words → AC-7
    - rare and format text → AC-9
    - followable → AC-10
    - lighter → AC-5
    - rules present → AC-1
  - WI-7:
    - pointers, seed README, docs, eval docs → AC-12
    - lighter seeds and templates → AC-5
    - rules present → AC-1
  - WI-8:
    - identical output → AC-3
    - IDs unchanged → AC-2
    - faster → AC-4
  - WI-9:
    - measurement → AC-5, AC-17
    - perf after → AC-4
    - confirmation → AC-1
  - WI-10:
    - version → AC-13
  - WI-11:
    - `after.tsv` → AC-15, AC-16
    - logged → AC-17
  - AC-18 applies to all. Every AC is covered by at least one work item.
  
  Pass.
- **Consistency:** all 153 pairs of the 18 ACs were checked, and each AC was checked against the work items and the Goal decisions. No conflicts were found.
  - AC-2 no longer lists `scripts/rpi-check.sh`, so it does not conflict with WI-8 and AC-3/AC-4. AC-2 still pins its rule IDs.
  - AC-3's unchanged test suite fits AC-2's unchanged `test-rpi-check.sh`.
  - AC-11 (no `evals/` exported) fits AC-14 (`evals/` in the kit's `check.sh`, which is not exported).
  - AC-15 (the same graders pass) is the functional-sameness check required by the Goal, and fits AC-2 and AC-3.
  - AC-16 compares medians with no numeric target, matching the "no numeric target" decision.
  - AC-5 and AC-1 can both hold, as shown in round 3.
  - AC-7's word ban excludes `WORKFLOW.md`, `SETUP.md` and `evals/`.
- **Amendment:** not applicable (never approved).
- **Size:** 11 work items, about 37 distinct repository files, 18 ACs.
  - The ~37 files are 19 framework, kit and doc files, `scripts/rpi-check.sh`, `scripts/check.sh`, about 10 files under `evals/`, and 8 task-folder files: `inventory.md`, `measure-reads.sh`, `perf.sh`, `equivalence.sh`, `evals/baseline.tsv`, `evals/after.tsv`, `log.md` and `plan.md`.
  - **Fails for a single session.** Proposed: one approval, implemented one session at a time, each ending with a passing check and a push:
    1. WI-1 and WI-2 (harness and baseline);
    2. WI-3 and WI-4;
    3. WI-5 and WI-6;
    4. WI-7 and WI-8;
    5. WI-9 to WI-11.
    
    Splitting into separate tasks with their own branches is not possible from this session (`research.md`, second addendum).

## Amendments
