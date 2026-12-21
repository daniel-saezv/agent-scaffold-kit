# Plan: A workflow as simple as it can be

## Goal

Make the whole framework lighter: every framework-owned text that agents or adopters read. The work must meet every constraint of issue #46. There is no numeric size target.

| # | Constraint from issue #46 | How the plan meets it | AC |
|---|---|---|---|
| 1 | As simple as it can be, while still preventing the failures actually seen | Every rule is kept and stated once. Duplicated copies are removed. | AC-1 |
| 2 | Followable by agents, including less capable models | In the routine files, each step or bullet states one action or condition, with at most one level of nesting. | AC-8 |
| 3 | Every rule earns its place | The rule inventory gives the reason each rule exists. | AC-1 |
| 4 | Rare-case rules read only when they apply | They move to on-demand references, reached through a trigger table. | AC-4, AC-7 |
| 5 | No long explanations of what the checker enforces | Format details live only in `CHECKER.md`, briefly. Diagnostics already state the fix. | AC-7 |
| 6 | "What must be true" separate from "who drives" | One `## Who drives` section | AC-5 |
| 7 | Size per phase measured before and after | `measure-reads.sh`, logged | AC-3, AC-12 |

Decisions:

- **Behaviour is unchanged.** These stay as they are:
  - the checker scripts and every rule ID;
  - the `task.yaml` schema and the phase/status state machine;
  - the hook and the sync script;
  - the read-first sentence written by `scripts/install.sh` and `scripts/upgrade.sh`.
  
  No rule is retired. The `trivial`, `spike` and `epic` profiles and the optional plan review keep working exactly as now, but their rules leave the routine reads. The human chose this ("Keep, move out") over removing them. Retiring a rule found necessary during Implement takes the scope-change route.
- **Layout.** `WORKFLOW.md` stays the single entry point and becomes a short core. Each phase skill keeps only its entry conditions, steps and exit conditions. Three new on-demand references are named by their trigger:
  - `.agents/rpi/REWORK.md`: going back, scope changes, amendments, the defect loop;
  - `.agents/rpi/PROFILES.md`: `trivial`, `spike` and `epic` tasks, and the optional plan review;
  - `.agents/rpi/SETUP.md`: adoption task, hooks, framework ownership, upgrade, seeds, marked blocks.
- **`CHECKER.md` gets lighter too.** It takes the `task.yaml` format details from `WORKFLOW.md` in short form, and its own bullets are shortened. All rule IDs are kept.
- **The seeds point instead of restating.**
  - `seeds/README.md` describes the workflow in a few lines and points to `WORKFLOW.md`, which removes its stale copies of rules.
  - `seeds/AGENTS.md` points to `SETUP.md` for the adoption exception.
- **Size.** Size is measured, not enforced. No test and no numeric target, per the human's round-2 instruction. The maintainer line budgets move unchanged from `WORKFLOW.md` to `docs/DEVELOPMENT.md`, still as guidance.
- **Who drives.** The `## Who drives` section describes today's controlled mode only. The autonomous driver is #47.
- **History.** No Markdown from finished tasks is read; none was named by the human.
- **Release.** 0.5.0.

Delivery:

- Base branch: `main`.
- Task branch: `claude/awesome-heisenberg-4vurto` (host-assigned).
- Pull request: draft pull request #48.

## Overlapping work

The check ran again on 2026-12-21. The only open pull request is this task's #48. There is no remote branch other than `main` and this task branch, and no open task folder other than this one.

Open issues that will later touch the same paths, none with a branch or pull request:

| Issue | Paths it touches | Relation to this task |
|---|---|---|
| #47 | `WORKFLOW.md`, the skills | Builds on `## Who drives` |
| #45 | `rpi-research/SKILL.md` | Will edit the shortened skill |
| #38 | `WORKFLOW.md` "Starting a task", the overlap check | Will edit the shortened text |
| #34 | User-visible "rpi-kit" strings, including `seeds/README.md` | Rebase onto this change |

## Rule placement

This table says where each group of text goes. WI-1 refines it to one row per rule.

| 0.4.4 source | Destination |
|---|---|
| `WORKFLOW.md` §1 Phases and artifacts | `WORKFLOW.md` `## Phases` |
| §2 Starting a new task and IDs | `WORKFLOW.md` `## Starting a task` |
| §3 flat-subset syntax and schema `"2"` key list | `CHECKER.md`, short notes under `RPI-FLAT-SYNTAX` and `RPI-TASK-SCHEMA` |
| §3 plan-review pair; plan skill step 7 (optional review) | `CHECKER.md` (rules) and `PROFILES.md` (procedure) |
| §3 maintainer line budgets | `docs/DEVELOPMENT.md`, unchanged, still guidance |
| §3 "read `CHECKER.md` only when…" | `WORKFLOW.md` `## When something else happens` |
| §4 lifecycle table | `WORKFLOW.md` `## Lifecycle` (entry and exit conditions) and `## Who drives` (who acts) |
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
| Sync-check handling (6 copies in the skills) | `WORKFLOW.md` `## Always`, once |
| Adoption-task exception (7 copies) | `SETUP.md`, once |
| Plan `## Scope changes`, Amendment self-review check | `REWORK.md` |
| Plan, Implement and Verify text for spike, epic and trivial | `PROFILES.md` |
| Implement step 5 (requests during Implement), repair-cycle counting | `REWORK.md`; the stop points go to `## Who drives` |
| Implement automatic Verify handoff and the new-session prompt | `WORKFLOW.md` `## Who drives` |
| Verify step 3 (moved base that affects the plan); step 7 FAIL routes | `REWORK.md` |
| `CHECKER.md` rule bullets and notes | `CHECKER.md`, shortened, same IDs |
| `seeds/README.md` copies of workflow rules | Removed as copies. Each rule already lives in `WORKFLOW.md` or a reference, and the inventory records where. |
| Everything else in the four skills | The same skill, shortened |

## Work items

1. **Rule inventory.** Create `docs/tasks/20261221-simple-workflow/inventory.md` with a table `| # | 0.4.4 source | Rule | Why it exists | Destination | Confirmed |`.
   - It has one row per rule unit of `origin/main`'s:
     - `.agents/rpi/WORKFLOW.md`;
     - the four `.agents/skills/rpi-*/SKILL.md`;
     - `.agents/rpi/CHECKER.md`;
     - `.agents/rpi/seeds/README.md`.
   - A rule unit is a numbered step, sub-step, bullet, table row or normative paragraph. The source is cited as `path:line`.
   - "Why it exists" is one of:
     - a seen failure from `research.md` §4;
     - a named core guarantee: approval gate, independent Verify, base-branch safety, files-only task state, or merge-strategy neutrality;
     - the checker rule ID that requires it.
   - The destination follows `## Rule placement`. Duplicates point to one destination.
   - Files: `docs/tasks/20261221-simple-workflow/inventory.md`. **AC-1.**
2. **On-demand references and a lighter `CHECKER.md`.**
   - Write `.agents/rpi/REWORK.md`, `.agents/rpi/PROFILES.md` and `.agents/rpi/SETUP.md` with the rules the inventory sends there.
   - Each starts with one line saying when to read it. Stop points refer to `## Who drives`.
   - Rewrite `.agents/rpi/CHECKER.md`:
     - shorter bullets, with the same rule IDs and meaning;
     - the flat-subset syntax and schema key list added as short notes;
     - `RPI-FLAT-SYNTAX` no longer points to `WORKFLOW.md`.
   - Add the three references to `.agents/rpi/export-paths.txt`.
   - Files: `.agents/rpi/REWORK.md`, `.agents/rpi/PROFILES.md`, `.agents/rpi/SETUP.md`, `.agents/rpi/CHECKER.md`, `.agents/rpi/export-paths.txt`. **AC-1, AC-2, AC-3, AC-5, AC-7, AC-9.**
3. **Short `WORKFLOW.md`.** Rewrite it with these sections, in this order:
   1. `## Phases`.
   2. `## Always`: short numbered invariants, with the sync handling stated once here.
   3. `## Lifecycle`: one table row per valid `phase` / `status` pair, with entry and exit conditions and no actor named.
   4. `## Who drives`.
   5. `## Starting a task`.
   6. `## When something else happens`: a trigger → file table for `REWORK.md`, `PROFILES.md`, `SETUP.md` and `CHECKER.md`.
   7. `## Closeout`.
   
   Files: `.agents/rpi/WORKFLOW.md`. **AC-1, AC-3, AC-4, AC-5, AC-7, AC-8.**
4. **Short phase skills.** Rewrite the four skills.
   - Each has the frontmatter, `## Entry`, `## Steps` and `## Exit`.
   - Each cites `WORKFLOW.md` sections by their new titles.
   - No skill restates the sync handling, a rare-case procedure or a checker format, and none names who acts.
   - Files: the four `.agents/skills/rpi-*/SKILL.md`. **AC-1, AC-3, AC-5, AC-6, AC-7, AC-8.**
5. **Templates, seeds and docs.**
   - `docs/tasks/_template/task.yaml`: the comment points to `CHECKER.md`.
   - `docs/tasks/_template/plan.md`: the three profile comments become one pointer to `PROFILES.md`.
   - `.agents/rpi/seeds/AGENTS.md`: points to `SETUP.md` for the adoption exception.
   - `.agents/rpi/seeds/README.md`: becomes a short description that points to `WORKFLOW.md` instead of restating rules.
   - `README.md`: the documentation list names the entry point and the references.
   - `docs/INSTALL.md`: "What gets installed" lists the references.
   - `docs/DEVELOPMENT.md`: takes the maintainer line budgets.
   - Files: `docs/tasks/_template/task.yaml`, `docs/tasks/_template/plan.md`, `.agents/rpi/seeds/AGENTS.md`, `.agents/rpi/seeds/README.md`, `README.md`, `docs/INSTALL.md`, `docs/DEVELOPMENT.md`. **AC-1, AC-3, AC-10.**
6. **Measurement and inventory confirmation.**
   - Extend the task-local `measure-reads.sh` to also report:
     - each reference (`REWORK.md`, `PROFILES.md`, `SETUP.md`) when present;
     - `CHECKER.md`, `seeds/README.md` and `seeds/AGENTS.md` individually;
     - the longest line in `WORKFLOW.md` and the skills;
     - an "All framework text" total of `AGENTS.md`, `WORKFLOW.md`, the four skills, `CHECKER.md`, the five `_template` files, `seeds/AGENTS.md`, `seeds/README.md`, and whichever references exist.
   - The routine read sets stay as defined, so before and after compare like for like. The script only reports, and nothing runs it automatically.
   - Fill the inventory's Confirmed column.
   - Log a before/after table: before on an export of `origin/main`, after on the task branch.
   - Files: `docs/tasks/20261221-simple-workflow/measure-reads.sh`, `docs/tasks/20261221-simple-workflow/inventory.md`, `docs/tasks/20261221-simple-workflow/log.md`. **AC-1, AC-3, AC-12.**
7. **Release 0.5.0.** Set `0.5.0` in `.agents/rpi/VERSION`, the `Pinned version:` line of `skills/install-rpi-kit/SKILL.md`, and the three version mentions in `README.md`. Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`. **AC-11.**

AC-13 (all checks pass) applies to the result of every work item.

## Acceptance criteria

- AC-1: `docs/tasks/20261221-simple-workflow/inventory.md` covers every rule unit, and every rule is in its destination.
  - It has one row per rule unit of `origin/main`'s `.agents/rpi/WORKFLOW.md`, the four `.agents/skills/rpi-*/SKILL.md`, `.agents/rpi/CHECKER.md` and `.agents/rpi/seeds/README.md`.
  - Each row has a nonblank "Why it exists" of one of the three kinds defined in WI-1, and a destination.
  - No row is marked retired.
  - A file-review check of every row finds the rule present at its destination on the task branch.
- AC-2: The checker and the scripts are unchanged.
  - `git diff origin/main -- scripts/rpi-check.sh scripts/test-rpi-check.sh scripts/rpi-sync-check.sh scripts/install.sh scripts/upgrade.sh .agents/rpi/hooks/pre-push .agents/rpi/task-schemas.txt docs/tasks/_template/research.md docs/tasks/_template/log.md docs/tasks/_template/verify.md` is empty.
  - The set of rule IDs that start a bullet in `.agents/rpi/CHECKER.md` equals that set on `origin/main`.
- AC-3: The framework is lighter. `sh docs/tasks/20261221-simple-workflow/measure-reads.sh` on the task branch reports fewer bytes than on an export of `origin/main` for:
  - each of the Research, Plan, Implement and Verify routine read sets;
  - `CHECKER.md`;
  - `seeds/README.md`;
  - the "All framework text" total.
  
  It also reports no more bytes than `origin/main` for `docs/tasks/_template/plan.md` and `docs/tasks/_template/task.yaml`.
- AC-4: `.agents/rpi/WORKFLOW.md` has exactly these `##` sections in order: `Phases`, `Always`, `Lifecycle`, `Who drives`, `Starting a task`, `When something else happens`, `Closeout`.
  - The `Lifecycle` table has one row for each of the five valid `phase` / `status` pairs, with entry and exit conditions.
  - The trigger table names `REWORK.md`, `PROFILES.md`, `SETUP.md` and `CHECKER.md`, each with its trigger.
- AC-5: Who acts is stated only in `## Who drives`.
  - `grep -ciE 'human|subagent|sub-agent'` returns 0 for each of the four skills, `REWORK.md` and `PROFILES.md`.
  - `## Who drives` in `WORKFLOW.md` states:
    - who starts each phase;
    - who approves the plan, and how: a person naming `docs/tasks/<id>/plan.md` in the current session, recorded in `approved_by` and `approved_at`;
    - how Verify starts: in a fresh subagent context, or by a person in a new session using an exact prompt given there;
    - non-interactive mode;
    - each stop point: after Research, after the plan is published, Verify blocked, repair cap reached, plan change needed, a request during Implement that changes or may change the plan, and push or pull request failure.
- AC-6: Each `.agents/skills/rpi-*/SKILL.md` has the `## Entry`, `## Steps` and `## Exit` headings.
  - Every quoted section citation (`"<title>" section`) in the skills and references names an existing heading of the cited file.
  - `grep -c 'BASE_SYNC='` returns 0 for each skill.
- AC-7: Rare cases and checker formats are on demand only.
  - `grep -ciE 'spike|epic|trivial|adoption'` returns 0 for each skill. In `WORKFLOW.md` these words appear only inside `## When something else happens`.
  - `grep -ciE 'flat subset|double-quoted|BOM|CRLF'` returns 0 for `WORKFLOW.md` and each skill.
- AC-8: The routine text is followable. A file review of `WORKFLOW.md` and the four skills finds that each numbered step and bullet states one action or condition, with at most one nested list level. The longest line of each, before and after, is recorded in `log.md` for information only.
- AC-9: The references ship with the kit.
  - `.agents/rpi/export-paths.txt` lists `.agents/rpi/REWORK.md`, `.agents/rpi/PROFILES.md` and `.agents/rpi/SETUP.md`.
  - `sh scripts/install.sh --yes <empty temp dir>` installs all three.
  - `sh scripts/test-install.sh` and `sh scripts/test-upgrade.sh` exit 0.
- AC-10: The pointers and docs are updated.
  - `docs/tasks/_template/task.yaml` points to `CHECKER.md`, and `docs/tasks/_template/plan.md` points to `PROFILES.md`.
  - `.agents/rpi/seeds/AGENTS.md` points to `SETUP.md` for the adoption exception.
  - `.agents/rpi/seeds/README.md` points to `.agents/rpi/WORKFLOW.md`, and `grep -ciE 'YYYYMMDD|schema|framework-owned|adoption'` returns 0 for it.
  - The `README.md` documentation list and the `docs/INSTALL.md` "What gets installed" list name the three references.
  - `docs/DEVELOPMENT.md` states the maintainer line budgets.
- AC-11: `0.5.0` is in `.agents/rpi/VERSION`, in `Pinned version:` in `skills/install-rpi-kit/SKILL.md`, and in all three version mentions in `README.md`. `sh scripts/release-check.sh validate` exits 0.
- AC-12: `docs/tasks/20261221-simple-workflow/log.md` has a before/after table of every figure `measure-reads.sh` reports.
  - The before figures equal its output on an export of `origin/main`.
  - The after figures equal its output on the verified revision.
- AC-13: `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh` and `sh scripts/test-upgrade.sh` all exit 0.

## Risks and out of scope

Risks:

- **Lighter must not mean fewer rules.** No rule is cut to save size. Retiring a rule takes the scope-change route, for fresh approval.
- **A shortening can drop a safeguard**, as in the precedent fixed by commit f070db2. AC-1 checks every rule one by one.
- **Without an enforced budget, the text can grow back** in later tasks. The human accepted this in round 2.
- **Adopters get the new text on upgrade**, also in the middle of open tasks. Rules, states and the checker are unchanged (AC-2), so in-flight tasks remain valid.
- **Issues #47, #45, #38 and #34** will need to work against the new structure.

Out of scope:

- Any change to the checker scripts, rule IDs, `task.yaml` schema, state machine, hook or sync script.
- Removing the `trivial`, `spike` or `epic` profiles or the plan review. The human chose to keep them.
- An enforced size budget, a size test, or a numeric size target.
- The autonomous driver (#47), branch naming (#38), research guidance content (#45) and the product rename (#34).

## Self-review

Plan round 3, 2026-12-21. Rewritten in place before approval, because the scope widened to the whole framework under all of the issue's constraints.

- **Dependencies:** each work item depends only on earlier ones.
  - WI-1 needs only `origin/main`.
  - WI-2 and WI-3 use WI-1's destinations.
  - WI-4 cites WI-3 headings and WI-2 files.
  - WI-5 points to WI-2 and WI-3 files.
  - WI-6 measures the WI-2 to WI-5 results and confirms WI-1.
  - WI-7 is last.
  
  No item depends on a later one. Pass.
- **Non-circular ACs:** no AC depends on its own verification, on Verify running, or on the pull request becoming ready. AC-3 and AC-12 use a script the verifier reruns. Pass.
- **Coverage:** each work item's requirements and the ACs that cover them.
  - WI-1:
    - inventory rows and "Why it exists" → AC-1
  - WI-2:
    - reference contents → AC-1
    - stop points refer to Who drives → AC-5
    - lighter `CHECKER.md` with the same IDs → AC-2, AC-3
    - format details only in `CHECKER.md` → AC-7
    - export-paths → AC-9
  - WI-3:
    - sections, lifecycle and trigger tables → AC-4
    - Who drives → AC-5
    - rare words only in the trigger section; no format details → AC-7
    - followable → AC-8
    - lighter → AC-3
    - rules present → AC-1
  - WI-4:
    - Entry, Steps and Exit headings, citations, no sync text → AC-6
    - no actor words → AC-5
    - no rare or format text → AC-7
    - followable → AC-8
    - lighter → AC-3
    - rules present → AC-1
  - WI-5:
    - pointers, seed README, line budgets moved → AC-10
    - lighter seed README and templates → AC-3
    - moved rules present → AC-1
  - WI-6:
    - measurement → AC-3, AC-12
    - confirmation → AC-1
  - WI-7:
    - version → AC-11
  - AC-13 applies to all work items. Every AC is covered.
  
  Pass.
- **Consistency:** all 78 pairs of the 13 ACs were checked, and each AC was checked against the work items and the Goal decisions. No conflicts were found.
  - AC-2 (scripts and three templates unchanged) leaves the two templates that AC-10 edits outside its file list.
  - AC-2 keeps `install.sh` and `upgrade.sh` unchanged, which keeps the read-first sentence. That fits AC-4, which keeps `WORKFLOW.md` as the entry point.
  - AC-3 (lighter) and AC-1 (every rule present) can be met together:
    - the research measured about 8 KB of duplicated and restated text in `WORKFLOW.md` alone;
    - `CHECKER.md` can absorb the ~2 KB of format details and still shrink, because its bullets are shortened (AC-3 requires it to shrink);
    - the seed README loses only copies.
  - AC-5's word ban excludes `WORKFLOW.md` and `SETUP.md`, which is consistent with AC-4 and AC-10.
  - AC-7 allows the profile words in `WORKFLOW.md`'s trigger section, which is consistent with AC-4's trigger table.
  - AC-8 has no numeric limit, which matches the Goal's size decision.
- **Amendment:** not applicable (never approved).
- **Size:** 7 work items, 22 distinct repository files, 13 ACs.
  - The 22 files are 19 framework, kit and doc files, plus `inventory.md`, `measure-reads.sh` and `log.md` in the task folder.
  - The work is almost all documentation rewriting, but it is broad. Recommended split: session 1 does WI-1 to WI-3, session 2 does WI-4 to WI-7. Each session ends with a passing check.
  
  Pass.

## Amendments
