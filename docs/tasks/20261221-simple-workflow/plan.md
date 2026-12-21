# Plan: A workflow as simple as it can be

## Goal

Rewrite the framework text so that the routine read of each phase is at most half its 0.4.4 size, without losing any rule. Rare-case rules move to files that are read only when their trigger happens. Text the checker already enforces stays in `CHECKER.md`. "What must be true" is separated from "who drives". A kit test keeps the sizes from growing back. Released as 0.5.0.

Decisions, taken from the human's answer "go with your recommendations" to the open questions in `research.md`:

- **Behaviour is unchanged.** These stay as they are:
  - `scripts/rpi-check.sh`, every checker rule ID, `.agents/rpi/task-schemas.txt` and the `task.yaml` schema;
  - the phase/status state machine;
  - the read-first sentence that `scripts/install.sh` and `scripts/upgrade.sh` write.
  
  Every 0.4.4 rule keeps a home. This plan retires none. A retirement found necessary during Implement takes the scope-change route.
- **Layout: option 2 from the research.** `WORKFLOW.md` stays the single entry point, but becomes a short core. Each phase skill keeps only its own entry conditions, steps and exit conditions. Three new on-demand references, named by their trigger, hold the rare cases:
  - `.agents/rpi/REWORK.md`: going back, scope changes, amendments, the defect loop;
  - `.agents/rpi/PROFILES.md`: `trivial`, `spike` and `epic` tasks;
  - `.agents/rpi/SETUP.md`: adoption task, hooks, framework ownership, upgrade, seeds, marked blocks.
- **Size target and enforcement.** Each routine read set is at most 50% of its 0.4.4 bytes. The total of all framework instruction text does not grow. No line in the routine and reference files is longer than 400 characters. The new kit-only test `scripts/test-read-budget.sh` enforces all three, run from `scripts/check.sh`. It replaces the unenforced line budgets.
- **Who drives.** One `## Who drives` section in `WORKFLOW.md` describes today's controlled mode only: who starts each phase, who grants approval, how Verify is started, and every point where work stops for a person. The autonomous driver is left to #47.
- **History.** The finished `20261220-checker-context-budget` task was not explicitly referenced, so its Markdown is not read. The rule inventory (WI-1) is the guard against the safeguard loss that commit f070db2 repaired.
- **Release.** 0.5.0.

Delivery:

- Base branch: `main`, resolved with `git ls-remote --symref origin HEAD`.
- Task branch: `claude/awesome-heisenberg-4vurto`, assigned by the host session (see `research.md`, open question 1).
- Pull request: one draft pull request from the task branch to `main`.

## Overlapping work

The check ran again on 2026-12-21. It found no open pull request, no remote branch other than `main` and this task branch, and no open task folder other than this one.

Open issues that will touch the same paths later:

| Issue | Paths it touches | Relation to this task |
|---|---|---|
| #47 | `WORKFLOW.md`, all four skills | Builds on `## Who drives`, so it starts after this merges. |
| #45 | `rpi-research/SKILL.md` | Will edit the shortened skill. |
| #38 | `WORKFLOW.md` "Starting a task", the overlap check | Will edit the shortened text. |
| #34 | User-visible "rpi-kit" strings | Should be rebased onto this change. |

None has a branch or pull request.

## Rule placement

This table says where each group of 0.4.4 text goes. WI-1 refines it to one row per rule.

| 0.4.4 source | Destination |
|---|---|
| `WORKFLOW.md` §1 Phases and artifacts | `WORKFLOW.md` `## Phases` |
| §2 Starting a new task and IDs | `WORKFLOW.md` `## Starting a task` |
| §3 flat-subset syntax and schema `"2"` key list | `CHECKER.md`, as notes under `RPI-FLAT-SYNTAX` and `RPI-TASK-SCHEMA` |
| §3 plan-review pair | `CHECKER.md` (already there) and `rpi-plan/SKILL.md` (optional review step) |
| §3 maintainer line budgets | Replaced by `scripts/test-read-budget.sh`, documented in `docs/DEVELOPMENT.md` |
| §3 "read CHECKER.md only when…" | `WORKFLOW.md` `## When something else happens` |
| §4 lifecycle table | `WORKFLOW.md` `## Lifecycle`, with entry and exit conditions, and `## Who drives` for who acts |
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
| §10 the list of framework-owned paths; "only in a dedicated workflow task" | `WORKFLOW.md` `## Always` |
| §10 project-owned files, marked blocks, upgrade, seeds | `SETUP.md` |
| Sync-check handling (6 copies in the skills) | `WORKFLOW.md` `## Always`, once |
| Adoption-task exception (7 copies) | `SETUP.md`, once |
| Plan skill `## Scope changes`, Amendment self-review check | `REWORK.md` |
| Plan, Implement and Verify text for spike, epic and trivial | `PROFILES.md` |
| Implement step 5 (requests during Implement), repair-cycle counting | `REWORK.md`; the stop points go to `## Who drives` |
| Implement automatic Verify handoff and the new-session prompt | `WORKFLOW.md` `## Who drives` |
| Verify step 3 moved base that affects the plan; step 7 FAIL routes | `REWORK.md` |
| Everything else in the four skills | The same skill, shortened |

## Work items

1. **Rule inventory.** Create `docs/tasks/20261221-simple-workflow/inventory.md` with a table `| # | 0.4.4 source | Rule | Destination |`.
   - It has one row per rule unit of `origin/main`'s `.agents/rpi/WORKFLOW.md` and the four `.agents/skills/rpi-*/SKILL.md`. A rule unit is a numbered step, sub-step, bullet, table row or normative paragraph. The source is cited as `path:line`.
   - The destination is the target file and heading, following `## Rule placement`, or a `CHECKER.md` rule ID when the checker alone fully enforces the rule.
   - Duplicates point to the one destination.
   - WI-6 confirms each destination after the rewrite.
   - Files: `docs/tasks/20261221-simple-workflow/inventory.md`. **AC-1.**
2. **On-demand references and checker detail.**
   - Write `.agents/rpi/REWORK.md`, `.agents/rpi/PROFILES.md` and `.agents/rpi/SETUP.md` with the rules the inventory sends there.
   - Each starts with one line saying when to read it.
   - Each states the stop points by referring to `## Who drives` in `WORKFLOW.md`.
   - Move the flat-subset syntax and schema key list into `CHECKER.md` as notes (bullets without an ID). `RPI-FLAT-SYNTAX` then refers to them instead of to `WORKFLOW.md`. No rule ID is added, removed or renamed.
   - Add the three new files to `.agents/rpi/export-paths.txt`.
   - Files: `.agents/rpi/REWORK.md`, `.agents/rpi/PROFILES.md`, `.agents/rpi/SETUP.md`, `.agents/rpi/CHECKER.md`, `.agents/rpi/export-paths.txt`. **AC-1, AC-2, AC-6, AC-8.**
3. **Short `WORKFLOW.md`.** Rewrite it with these sections, in this order:
   1. `## Phases`.
   2. `## Always`: the routine invariants, each a short numbered item.
   3. `## Lifecycle`: a table with one row per valid `phase` / `status` pair, giving what must be true on entry and on exit, with no actor named.
   4. `## Who drives`.
   5. `## Starting a task`.
   6. `## When something else happens`: a trigger → file table naming `REWORK.md`, `PROFILES.md`, `SETUP.md` and `CHECKER.md`.
   7. `## Closeout`.
   
   Files: `.agents/rpi/WORKFLOW.md`. **AC-1, AC-3, AC-5, AC-6.**
4. **Short phase skills.** Rewrite the four skills.
   - Each skill has the frontmatter, `## Entry` (conditions that must hold), `## Steps`, and `## Exit` (conditions that must hold, and the outputs).
   - Each skill refers to `WORKFLOW.md` sections by their new titles.
   - No skill restates the sync handling, the adoption exception, or rare-case procedures. A skill points to the trigger table instead.
   - No skill names who acts.
   - Files: the four `.agents/skills/rpi-*/SKILL.md`. **AC-1, AC-3, AC-6, AC-7.**
5. **Templates, seed and docs.**
   - `docs/tasks/_template/task.yaml`: the comment points to `CHECKER.md` for the format.
   - `docs/tasks/_template/plan.md`: the three profile comments become one pointer to `PROFILES.md`.
   - `.agents/rpi/seeds/AGENTS.md`: points to `SETUP.md` for the adoption exception.
   - `README.md`: the documentation list names the workflow entry point and the three references.
   - `docs/INSTALL.md`: "What gets installed" lists the three references.
   - `docs/DEVELOPMENT.md`: describes the read budgets and `scripts/test-read-budget.sh`, in place of the line budgets.
   - Files: `docs/tasks/_template/task.yaml`, `docs/tasks/_template/plan.md`, `.agents/rpi/seeds/AGENTS.md`, `README.md`, `docs/INSTALL.md`, `docs/DEVELOPMENT.md`. **AC-9.**
6. **Read-budget test and inventory confirmation.**
   - Add kit-only `scripts/test-read-budget.sh`, which is not exported. It is POSIX sh and takes an optional repository root.
   - It prints the lines, words, bytes and ~tokens of each read set: the four routine sets defined as in `measure-reads.sh`, each conditional reference, and the total.
   - It fails, naming the set or file, when a budget in AC-3 is exceeded or a checked line is longer than 400 characters.
   - It includes its own failing cases, run on a temporary copy: an inflated routine file, and a long line.
   - Run it from `scripts/check.sh` under `sh` and `dash`.
   - Fill the inventory's confirmation column.
   - Log the before table (`measure-reads.sh` on `origin/main`) and the after table (`scripts/test-read-budget.sh`) in `log.md`.
   - Files: `scripts/test-read-budget.sh`, `scripts/check.sh`, `docs/tasks/20261221-simple-workflow/inventory.md`, `docs/tasks/20261221-simple-workflow/log.md`. **AC-1, AC-3, AC-4, AC-11.**
7. **Release 0.5.0.** Set `0.5.0` in `.agents/rpi/VERSION`, the `Pinned version:` line of `skills/install-rpi-kit/SKILL.md`, and the three version mentions in `README.md`. Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`. **AC-10.**

AC-12 (all checks pass) applies to the result of every work item.

## Acceptance criteria

- AC-1: `docs/tasks/20261221-simple-workflow/inventory.md` covers every rule unit, and every rule is in its destination.
  - It has one row per rule unit of `origin/main`'s `.agents/rpi/WORKFLOW.md` and the four `.agents/skills/rpi-*/SKILL.md`.
  - No row is marked retired.
  - Each row's destination is a file and heading on the task branch that states the rule, or a rule ID in `.agents/rpi/CHECKER.md` that enforces it.
  - A file-review check of every row finds the rule present at its destination.
- AC-2: The checker is unchanged.
  - `git diff origin/main -- scripts/rpi-check.sh scripts/test-rpi-check.sh .agents/rpi/task-schemas.txt docs/tasks/_template/research.md docs/tasks/_template/log.md docs/tasks/_template/verify.md` is empty.
  - The set of rule IDs that start a bullet in `.agents/rpi/CHECKER.md` equals that set on `origin/main`.
- AC-3: `sh scripts/test-read-budget.sh` and `dash scripts/test-read-budget.sh` exit 0 on the task branch and check:
  - routine read sets at most Research 9780, Plan 12506, Implement 11526 and Verify 12058 bytes (50% of 0.4.4);
  - the total of `AGENTS.md`, `WORKFLOW.md`, the four skills, `REWORK.md`, `PROFILES.md`, `SETUP.md`, `CHECKER.md` and the five `_template` files at most 57147 bytes;
  - no line over 400 characters in `WORKFLOW.md`, the four skills, `REWORK.md`, `PROFILES.md` and `SETUP.md`.
- AC-4: The guard works and runs on every check.
  - `scripts/test-read-budget.sh` exits non-zero and names the offending set or file when run against a copy of the task branch where a routine file is inflated past its budget, and when a line of 401 characters is added.
  - `scripts/check.sh` runs it under both `sh` and `dash`.
- AC-5: `.agents/rpi/WORKFLOW.md` has exactly these `##` sections in order: `Phases`, `Always`, `Lifecycle`, `Who drives`, `Starting a task`, `When something else happens`, `Closeout`.
  - The `Lifecycle` table has one row for each of the five valid `phase` / `status` pairs, with entry and exit conditions.
  - The trigger table names `REWORK.md`, `PROFILES.md`, `SETUP.md` and `CHECKER.md`, each with its trigger.
  - `git diff origin/main -- scripts/install.sh scripts/upgrade.sh` is empty, so the read-first sentence still names `WORKFLOW.md`.
- AC-6: Who acts is stated only in `## Who drives`.
  - `grep -ciE 'human|subagent|sub-agent'` returns 0 for each of the four `.agents/skills/rpi-*/SKILL.md`, `.agents/rpi/REWORK.md` and `.agents/rpi/PROFILES.md`.
  - `## Who drives` in `WORKFLOW.md` states:
    - who starts each phase;
    - who approves the plan, and how: a person naming `docs/tasks/<id>/plan.md` in the current session, recorded in `approved_by` and `approved_at`;
    - how Verify starts: in a fresh subagent context, or by a person in a new session using an exact prompt given there;
    - non-interactive mode;
    - each stop point: after Research, after the plan is published, Verify blocked, repair cap reached, plan change needed, a request during Implement that changes or may change the plan, and push or pull request failure.
- AC-7: Each `.agents/skills/rpi-*/SKILL.md` has the `## Entry`, `## Steps` and `## Exit` headings.
  - Every quoted section citation (`"<title>" section`) in the skills and the new references names an existing heading of the cited file.
  - `grep -c 'BASE_SYNC='` returns 0 for each skill; the sync handling is stated once in `WORKFLOW.md`.
  - `grep -ci 'adoption'` returns 0 for each skill.
- AC-8: The new references ship with the kit.
  - `.agents/rpi/export-paths.txt` lists `.agents/rpi/REWORK.md`, `.agents/rpi/PROFILES.md` and `.agents/rpi/SETUP.md`.
  - `sh scripts/install.sh --yes <empty temp dir>` installs all three.
  - `sh scripts/test-install.sh` and `sh scripts/test-upgrade.sh` exit 0.
- AC-9: The pointers and docs are updated.
  - `docs/tasks/_template/task.yaml` points to `CHECKER.md` for the format.
  - `docs/tasks/_template/plan.md` points to `PROFILES.md` for profile lines.
  - `.agents/rpi/seeds/AGENTS.md` points to `SETUP.md` for the adoption exception.
  - The `README.md` documentation list and the `docs/INSTALL.md` "What gets installed" list name the three references.
  - `docs/DEVELOPMENT.md` describes `scripts/test-read-budget.sh` and no longer states the 160-line and 80-line budgets.
- AC-10: `0.5.0` is in `.agents/rpi/VERSION`, in `Pinned version:` in `skills/install-rpi-kit/SKILL.md`, and in all three version mentions in `README.md`. `sh scripts/release-check.sh validate` exits 0.
- AC-11: `docs/tasks/20261221-simple-workflow/log.md` has a before/after table of bytes and ~tokens for the Research, Plan, Implement and Verify routine reads, and for each conditional reference.
  - The before figures equal the output of `sh docs/tasks/20261221-simple-workflow/measure-reads.sh` on an export of `origin/main`.
  - The after figures equal the output of `sh scripts/test-read-budget.sh` on the verified revision.
- AC-12: `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh` and `sh scripts/test-upgrade.sh` all exit 0.

## Risks and out of scope

Risks:

- **The 50% target may conflict with keeping every rule.** If a rule cannot fit, Implement does not cut it. It stops, and the scope-change route raises the budget or retires the rule with a stated reason, for fresh approval.
- **A shortening can drop a safeguard**, as in the precedent fixed by commit f070db2. AC-1 checks every rule one by one.
- **Adopters with open tasks** get new text mid-task on upgrade. Their rules, states and checker are unchanged (AC-2), so in-flight tasks remain valid.
- **Issues #47, #45, #38 and #34** will need to work against the new structure.

Out of scope:

- Any change to checker rules, the `task.yaml` schema or the state machine.
- The autonomous driver (#47).
- Branch-naming rules (#38).
- Research guidance content (#45).
- The product rename (#34).
- Shortening `CHECKER.md` lines.

## Self-review

Plan round 1, 2026-12-21.

- **Dependencies:** each work item depends only on earlier ones.
  - WI-1 needs only `origin/main`.
  - WI-2 and WI-3 use WI-1's destinations.
  - WI-4 cites the WI-3 headings and the WI-2 files.
  - WI-5 points to WI-2 and WI-3 files.
  - WI-6 measures the WI-2 to WI-5 results and confirms WI-1.
  - WI-7 is last.
  
  No item depends on a later one. Pass.
- **Non-circular ACs:** no AC depends on its own verification, on Verify running, or on the pull request becoming ready. AC-11 compares logged figures with commands the verifier reruns. Pass.
- **Coverage:** each work item's requirements and the ACs that cover them.
  - WI-1:
    - inventory rows → AC-1
  - WI-2:
    - REWORK, PROFILES and SETUP contents → AC-1
    - stop points refer to Who drives → AC-6
    - syntax and schema detail into CHECKER, with IDs unchanged → AC-1, AC-2
    - export-paths → AC-8
  - WI-3:
    - section order, lifecycle table, trigger table → AC-5
    - Who drives content → AC-6
    - sync handling stated once → AC-7
    - budgets and line length → AC-3
    - rules present → AC-1
  - WI-4:
    - Entry, Steps and Exit headings, citations, no sync or adoption text → AC-7
    - no actor words → AC-6
    - budgets → AC-3
    - rules present → AC-1
  - WI-5:
    - template, seed and doc pointers → AC-9
  - WI-6:
    - the test's budgets and line length → AC-3
    - its failing cases and the `check.sh` wiring → AC-4
    - inventory confirmation → AC-1
    - before/after log → AC-11
  - WI-7:
    - version → AC-10
  - AC-12 applies to all work items. Every AC is covered by at least one work item.
  
  Pass.
- **Consistency:** all 66 pairs of the 12 ACs were checked, and each AC was checked against the work items and the Goal decisions. No conflicts were found.
  - AC-2 (`_template` research, log and verify unchanged) does not conflict with AC-9, which edits only the `task.yaml` and `plan.md` templates. AC-2 does not cover those two, and neither is read by the checker beyond syntax and schema.
  - AC-3's 57147-byte total and AC-1's "every rule present" can be met together, because the research measured about 8 KB of duplication and checker restatement.
  - AC-5 keeps the `Lifecycle` heading that `RPI-LIFECYCLE` refers to.
  - AC-6's word ban does not apply to `WORKFLOW.md` or `SETUP.md`, which keeps it consistent with AC-5 and AC-9.
- **Amendment:** not applicable (never approved).
- **Size:** 7 work items, 21 distinct repository files (17 framework, kit and doc files, plus `inventory.md`, `log.md`, `task.yaml` and `plan.md` in the task folder, counted once), 12 ACs.
  - The changes are mostly a rewrite of documentation plus one small test script, so one Implement session is feasible.
  - If the session runs short, split at WI-4/WI-5, with one work item per session.
  
  Pass.

## Amendments
