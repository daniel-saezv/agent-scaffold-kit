# Research: A workflow as simple as it can be

## Question

Issue #46 ([P8]), a dedicated workflow task: make the RPI workflow as simple as it can be while still preventing the failures actually seen. Agents, including less capable models, should be able to follow it reliably. Every rule should earn its place. Rules for rare cases should be read only when they apply. Anything the checker already enforces should not need long explanations. The workflow should separate what must be true at each step from who drives it. The size of what an agent reads in each phase must be measured before and after.

This research answers five questions:

1. What does an agent read in each phase today, and where does that text go?
2. Which rules does the checker already enforce, and which exist only as prose?
3. Which failures have actually been seen, and which rule answers each one?
4. Which text mixes what must be true with who drives the step?
5. What constrains a restructure, and what does it change for projects that already have the kit installed?

## Findings

### 1. Baseline: what an agent reads in each phase

The read sets come from the instructions themselves:

- `AGENTS.md:3` tells every agent to read all of `.agents/rpi/WORKFLOW.md` before anything else.
- `.agents/rpi/WORKFLOW.md:9-14` names one skill per phase.
- Each skill's `## Inputs` names the templates and task files it uses.
- `.agents/rpi/CHECKER.md` is read only to interpret diagnostics (`.agents/rpi/WORKFLOW.md:53`).
- `.agents/skills/rpi-plan/SKILL.md` is read again from Implement or Verify on a scope change (`.agents/skills/rpi-implement/SKILL.md:24-26`, `.agents/skills/rpi-verify/SKILL.md:28,42`).

`docs/tasks/20261221-simple-workflow/measure-reads.sh` measures these sets. It is POSIX sh and gives the same output under `sh` and `dash`. It counts framework and instruction text only, not the task's own `research.md`, `plan.md` or `log.md`, which vary from task to task. Tokens are estimated as bytes / 4. Output at `main` 087f873 (version 0.4.4):

| Read set | Lines | Words | Bytes | ~Tokens |
|---|---|---|---|---|
| Research (routine) | 236 | 2805 | 19560 | 4890 |
| Plan (routine) | 273 | 3723 | 25012 | 6253 |
| Implement (routine) | 229 | 3385 | 23052 | 5763 |
| Verify (routine) | 244 | 3533 | 24117 | 6029 |
| + checker diagnostics (`CHECKER.md`) | 101 | 1457 | 10326 | 2581 |
| + scope change (`rpi-plan/SKILL.md`) | 71 | 1461 | 9313 | 2328 |
| Full task, all phases | 475 | 7003 | 46821 | 11705 |

`WORKFLOW.md` alone is 14467 bytes (about 3600 tokens). It makes up 58–74% of every routine read, because every phase loads all of it.

### 2. Where the words go

**About 56% of `WORKFLOW.md` is not needed in a routine phase.** These byte counts are by line range in `.agents/rpi/WORKFLOW.md`:

| Content | Lines | Bytes | Needed when |
|---|---|---|---|
| Flat-subset syntax, schema key list, plan-review pair rules | 30-51 | 2085 | Only on a checker failure. The template already has every key (`RPI-FLAT-SYNTAX`, `RPI-TASK-SCHEMA`, `RPI-PLAN-REVIEW-*`). |
| Maintainer line budgets | 55 | 211 | Only when maintaining the kit |
| Spike/epic/trivial profiles | 73 | 754 | Only for those task types |
| Backward transitions, defect loop, amendments | 85-108 | 2249 | Only after a `FAIL` or a scope change |
| Adoption-task exception | 119 | 383 | Once per repository |
| Git hooks and host enforcement | 121-130 | 555 | At install or setup |
| Framework ownership, upgrade, seeds, marked blocks | 146-154 | 1816 | Only in a workflow task or upgrade |
| **Total** | | **8053** | |

**The skills repeat the same rules.** Counted with `grep -ci` over `WORKFLOW.md` and the four skills:

- The adoption-task exception ("adoption task only") appears 7 times.
- The sync-check invocation and its `indeterminate` handling appear 6 times each. Plan, Implement and Verify each spell them out (`.agents/skills/rpi-plan/SKILL.md:16`, `.agents/skills/rpi-implement/SKILL.md:16,21-24`, `.agents/skills/rpi-verify/SKILL.md:23,25-28`).
- The "Preflight and closeout" pointer appears 7 times.
- "Informative reference" appears 8 times.

The backward-transition procedure is written three times:

- `.agents/rpi/WORKFLOW.md:85-108`
- `.agents/skills/rpi-plan/SKILL.md:46-58` (Scope changes)
- `.agents/skills/rpi-verify/SKILL.md:40-43`

The rarely used parts of the skills are large:

| Section | Bytes | When it is used |
|---|---|---|
| Plan, `## Scope changes` | 2273 | Read on every Plan round, used only on a scope change |
| Plan, Amendment bullet of `## Self-review` | (part of 2069) | Only after approval |
| Implement, step 5 (human requests) | 886-char single line | Only when the human asks for a change mid-Implement |
| Implement, `## Automatic Verify handoff` | 1525 | At the end of Implement; most of it is the failure loop |
| Verify, `## Blocked` | 944 | Only when Verify is blocked |
| Verify, step 3 (moved base), step 4 (trivial skip), step 7 FAIL routes | — | Only in those cases |

**The line budgets do not limit size.** `.agents/rpi/WORKFLOW.md:55` sets a budget of 160 lines for `WORKFLOW.md` and 80 lines per skill. The files meet it (154, 52, 71, 35 and 67 lines) only because single lines are very long:

| File | Lines over 600 characters | Longest line |
|---|---|---|
| `WORKFLOW.md` | 2 | 753 characters (line 73) |
| `rpi-implement/SKILL.md` | 3 | 886 characters (line 26) |
| `rpi-plan/SKILL.md` | 3 | 724 characters (line 27) |
| `rpi-research/SKILL.md` | 2 | 706 characters (line 17) |
| `rpi-verify/SKILL.md` | 2 | 727 characters (line 40) |

One-line paragraphs of 700–900 characters with nested conditions are what less capable models follow least reliably. Bytes or words measure the load better than physical lines.

### 3. What the checker enforces, and what only prose protects

`.agents/rpi/CHECKER.md` lists 48 rule IDs. The checker states that it does not check branch names, PR readiness, merges, or the truth of evidence (`.agents/rpi/CHECKER.md:3`).

**Prose that restates checker rules.** For each of these, the template already shows the right form, or the diagnostic states the fix:

| Prose | Enforcing rules |
|---|---|
| `task.yaml` syntax and its 23 keys (`WORKFLOW.md:30-49`) | `RPI-FLAT-SYNTAX`, `RPI-TASK-SCHEMA` |
| Valid phase/status pairs (lifecycle table) | `RPI-LIFECYCLE` |
| Approval fields | `RPI-APPROVAL-REQUIRED`, `RPI-DRAFT-UNAPPROVED`, `RPI-APPROVER-FORMAT` |
| "Clear implement and verify attribution" on every backward route (`WORKFLOW.md:96`, `rpi-plan/SKILL.md:54`, `rpi-verify/SKILL.md:28,40-42`) | `RPI-ATTRIBUTION-PENDING` fails if it is not cleared |
| Removing `verify.md` outside Verify | `RPI-VERIFY-PHASE-ONLY` |
| Trivial-only skips and the `Research: skipped - ` line | `RPI-SKIP-*` |
| Spike `Prototype:` line and `report.md` | `RPI-SPIKE-*` |
| Epic `- Child:` format and child status | `RPI-EPIC-*` |
| Verify report layout, one row per AC, verified = all PASS | `RPI-REPORT-*`, `RPI-VERIFIED-PASS` |
| AC line format and uniqueness | `RPI-AC-*` |

**Safeguards that only prose protects.** These must stay in what agents read routinely, stated briefly:

- Named human approval of `plan.md` in the current session. Publishing is not approval (`WORKFLOW.md:79-83`).
- Never push to the base branch; push only the task branch. The `pre-push` hook enforces this only where it is enabled (`WORKFLOW.md:121-130`).
- Dirty-start preflight: report and wait (`WORKFLOW.md:111-113`).
- Change only planned files. An edited plan invalidates approval (`WORKFLOW.md:83`).
- The sync result is three-valued (`in_sync` / `moved` / `indeterminate`). Never claim "out of sync" from `indeterminate`. A moved base reopens the plan only if it affects the plan (`rpi-implement/SKILL.md:21-24`).
- Verify is independent:
  - It runs in a fresh context.
  - Claims are not evidence.
  - The verifier never fixes code.
  - Only Verify marks the PR ready (`rpi-verify/SKILL.md:15-19,39`).
- The repair loop is capped at two automatic cycles (`WORKFLOW.md:63`, `rpi-implement/SKILL.md:39`).
- A human request mid-Implement that extends the plan goes back through Plan; it is not a defect fix (`rpi-implement/SKILL.md:26`).
- Overlap check. Do not load verified task Markdown (`WORKFLOW.md:69`).
- `sh scripts/check.sh` before closing any phase.

### 4. Failures actually seen, and the rule that answers each

Evidence comes from issue bodies and commit history. Following `.agents/rpi/WORKFLOW.md:69`, no Markdown from verified task folders was read.

| Seen failure | Evidence | Rule that answers it today |
|---|---|---|
| Copying the template made every new task fail the checker (`verify.md` copied in Research). | Issue #37; fixed in 0.4.4 (commit 4b2761e, PR #44) | `WORKFLOW.md:21`, `rpi-research/SKILL.md:17` |
| False "out of sync" reports in limited cloud environments blocked phases. | Issue #23; PR #29 | Three-valued `scripts/rpi-sync-check.sh` plus "never claim out of sync" (repeated 6 times) |
| The implementer's context and claims could sway the verifier. | Issue #24; PR #30 | Fresh-context Verify; claims are not evidence |
| Context grew with finished tasks. | Issue #25; PR #31 | `WORKFLOW.md:69` |
| ACs in an approved plan contradicted each other (AC-2 needed path-first diagnostics and unchanged messages at once), so Verify had to send the plan back. | Commit ded0bab message | Self-review Consistency check (PR #10), `rpi-plan/SKILL.md:42` |
| A human request during Implement was at risk of being applied as a "defect fix" outside the approved plan. | PR #8 title and its rules | `rpi-implement/SKILL.md:26` |
| Verify caught real code defects that went back to Implement or Plan. | Commits 0977009, a0731a8, 53a1ba9→24f1378, edfc222→e400fbe→2b49f87, 2ab7d28→a7ce6f7, e4cf00a→67ff663, 86ad41b | Independent Verify and the backward-transition routes |
| A Verify report cited wrong line numbers. | Commit 2a75007 | `path:line` evidence rule |
| Hosted sessions must work on a host-assigned branch, while §2 asks for `task/<id>`. This happens in this task too. | Issue #38 (open) | None yet; `task_branch` is not validated (`WORKFLOW.md:24`) |

**An earlier attempt in the same area lost safeguards.** The checker-context-budget task (PR #12) shortened `WORKFLOW.md`, failed Verify (commit d372732), and had to put rules back. Commit f070db2, "Restore workflow safeguards in checker context defect loop", adds 85 lines and removes 28 in `.agents/rpi/WORKFLOW.md`. The rules it restored were:

- leaving `verify.md` behavior to the checker rules;
- the "current session" approval wording;
- each pre-transition step;
- routing a human request mid-Implement;
- "the verifier never fixes code";
- merge-strategy neutrality;
- "`verified` is final".

The lesson for this task: shortening without a rule-by-rule inventory drops safeguards, and Verify then fails. A simplification needs a written inventory. Each current rule should map to one of:

- its new location;
- a checker rule that makes the prose unnecessary;
- an explicit retirement, with the reason.

That makes "every rule earns its place" objectively checkable.

### 5. "What must be true" mixed with "who drives"

Statements about who acts are spread across all five files:

- `WORKFLOW.md` lifecycle table (lines 61-65): "report, then wait", "automatically start Verify in a fresh subagent context when supported; otherwise stop", "require a human decision".
- `WORKFLOW.md:79-83` (named human approval) and `WORKFLOW.md:142-144` (non-interactive mode).
- `rpi-plan/SKILL.md:33` ("report … then stop").
- `rpi-implement/SKILL.md:26` (asking the human), `:36-39` (subagent or new-session prompt, repair cycles, "stop and ask the human").
- `rpi-verify/SKILL.md:17` (fresh subagent), `:40,43` (stop for a human decision).

Of the ~17 "stop"/"wait" occurrences and ~26 "human" occurrences counted in step 2, most say who acts, not what must hold.

Open issue #47 ([P9]) adds an autonomous driver that uses the same files. It says only two things should differ between controlled and autonomous mode: who starts each phase, and who grants each approval. That works only if each phase is written as an entry condition, the work to do, and exit conditions, with a single separate place that says who starts the phase and who approves. This task can create that place with today's single driver (a human starts each phase and approves the plan; Verify runs as a subagent or in a new session). Issue #47 can then add the policy-driven driver without rewriting the phases.

### 6. Constraints on a restructure

- **Section titles cited from skills.** The skills cite `WORKFLOW.md` sections by quoted title: "Preflight and closeout" 7 times, "Starting a new task and IDs", "Framework changes and ownership" 3 times, "Approval gate", "Backward transitions and defect loop". Renaming or moving those sections must update every citation (`grep -rn '" section' .agents/skills`).
- **The read-first text.** `scripts/install.sh:51` and `scripts/upgrade.sh:191` write this into adopters' instruction files as the `read-first` block: "Before doing anything else, read .agents/rpi/WORKFLOW.md…". `scripts/test-upgrade.sh:229` and `scripts/test-install.sh:256` assert that it names `WORKFLOW.md`. Keeping `WORKFLOW.md` as the single entry point avoids rewriting that block in every adopter's `AGENTS.md`, `CLAUDE.md`, and similar files.
- **New framework files.** New framework files under `.agents/rpi/` (for example, on-demand reference files) must be listed in `.agents/rpi/export-paths.txt`, which lists files one by one. Otherwise install and upgrade never ship them. Upgrade removes files the kit no longer ships inside exported paths (`scripts/upgrade.sh:8-9`).
- **Files the checker requires.** `RPI-SCAFFOLD-FILES` (`scripts/rpi-check.sh:750-765`, `scripts/test-rpi-check.sh:912`) requires `WORKFLOW.md`, `CHECKER.md` and the four `rpi-*` skills. Moving rules into new files does not require changing that list. Removing a required file does, and that would change a checker rule.
- **Checker-ID coverage.** `scripts/test-rpi-check.sh:1006-1027` checks that every ID in `CHECKER.md` is enforced and every enforced ID is documented there. Moving prose out of `WORKFLOW.md` into `CHECKER.md` is safe as long as notes stay as non-ID bullets.
- **`task.yaml` schema.** Changing the schema (for example, removing keys) needs schema 3, an entry in `.agents/rpi/task-schemas.txt`, and a migration in `scripts/upgrade.sh` (`docs/DEVELOPMENT.md:99`). Simplifying the text does not need any schema change.
- **Version bump.** CI requires a version bump for changes to framework-owned files (`docs/DEVELOPMENT.md:90`). PR #44 bumped 0.4.3→0.4.4 for a one-line template change. This restructure changes what every installed agent reads, so it is a minor release, 0.5.0. The bump touches `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md` (`Pinned version:`) and `README.md` (two places) (`docs/DEVELOPMENT.md:88-89`).
- **Docs that summarize the workflow.**
  - `README.md:25-47` summarizes the phases and links `WORKFLOW.md` (`README.md:47,87`).
  - `docs/DEVELOPMENT.md:17` describes framework ownership.
  - `.agents/rpi/seeds/AGENTS.md` points to the adoption exception in `WORKFLOW.md`.

### 7. Impact on projects with the kit installed

- `scripts/upgrade.sh` replaces `WORKFLOW.md`, `CHECKER.md`, the four skills and the templates wholesale, so the simplified text reaches adopters on upgrade with no manual step.
- If `WORKFLOW.md` stays the entry point and its read-first sentence is unchanged, adopters' marked blocks stay current and no consent prompt is triggered.
- With no schema change, real task folders need no migration. Open tasks in adopters' repositories continue under the same states and checker rules.
- Behaviour must not change, only how it is written. Otherwise an open task approved under 0.4.x could be judged by different rules mid-flight.

### 8. Options

1. **Trim in place.** Keep the file layout. Remove duplicated text and checker restatements, and split long lines.
   - Low risk; section titles stay stable.
   - Saves perhaps 25–35%.
   - Rare-case rules stay in every routine read, and "who drives" stays mixed in.
2. **Short core, phase cards, on-demand references** (recommended).
   - `WORKFLOW.md` becomes the short entry point: the invariants above, the lifecycle as entry → exit conditions, and one "Who drives" section.
   - It ends with a trigger table ("If X happens, read Y"). The table points to on-demand references for backward transitions and amendments, adoption, profiles (trivial/spike/epic), framework ownership and upgrade, and hooks. These references can be new framework-owned files under `.agents/rpi/`, with `task.yaml` format detail moved to `CHECKER.md`.
   - Each skill keeps only its entry conditions, steps and exit conditions, and uses one shared sync rule instead of repeating it.
   - The routine read drops by roughly half.
   - Separating "what" from "who" prepares #47.
   - Costs: more files, citations to update, a version bump, and the risk of losing safeguards. A rule inventory in the plan with one AC per safeguard group mitigates that risk.
3. **Single generated source** (rules in one data file, docs generated).
   - Removes duplication structurally.
   - Adds a build step and tooling for a dependency-free POSIX kit, and makes the text harder for adopters to read and change. Not recommended.

Either option 1 or 2 can turn the line budget (`WORKFLOW.md:55`) into a byte or word budget per routine read set. That budget can also be enforced: `measure-reads.sh` could become a test, so the size cannot grow back silently.

## Overlapping work

The check ran on 2026-12-21 against `origin` and found no conflicting branches or pull requests, but four open issues overlap:

- **Open pull requests:** none.
- **Remote branches:** only `main`.
- **Open task folders:** none (every `docs/tasks/*/task.yaml` has `status: "verified"`).
- **Open issues that touch the same paths** (none has a branch or task folder yet):
  - #47 [P9] Controlled and autonomous use of the same workflow: `.agents/rpi/WORKFLOW.md` and all four `.agents/skills/rpi-*/SKILL.md`. It depends on the "who drives" separation from this task, so it should start after this task merges.
  - #45 [P17] Research that reliably gives the planner what it needs: `.agents/skills/rpi-research/SKILL.md`. It asks that guidance "replace process detail rather than add to it", which agrees with this task. Doing #46 first gives #45 a smaller base.
  - #38 [P11] Accept host-assigned task branches: `.agents/rpi/WORKFLOW.md` §2 and the overlap check in `rpi-research/SKILL.md` and `rpi-plan/SKILL.md`. It touches the same lines this task would shorten.
  - #34 [P16] Use the product name in everything users see: user-visible "rpi-kit" strings, possibly in the same files.

## Open questions

1. **Task branch.** This session can push only to the host-assigned branch `claude/awesome-heisenberg-4vurto`, so that branch is recorded as `task_branch` instead of `task/20261221-simple-workflow`. This is allowed: `task_branch` is not validated (`WORKFLOW.md:24`). Issue #38 covers it properly. Please confirm.
2. **Behaviour.** Should the result keep behaviour identical, rewording only, or may it drop or merge rules that do not earn their place? Recommendation: keep the checker rules, schema and state machine unchanged. Allow retiring prose-only rules only when the plan's inventory names the reason.
3. **Layout.** Option 2 (short core, phase cards, on-demand references) or option 1 (trim in place)? Recommendation: option 2.
4. **Size target and enforcement.** Is a target such as "each routine phase read at most half of today's bytes" right? Should the per-phase budget be enforced by a test instead of guidance?
5. **Who drives.** Should this task include a "Who drives" section that describes today's human-driven mode only, leaving the autonomous driver to #47?
6. **History.** May the plan read the targeted failure records of the finished `20261220-checker-context-budget` task? These would be its failing Verify evidence in `log.md`, to see exactly which safeguards its verifier missed. `WORKFLOW.md:69` forbids loading verified task Markdown unless the human explicitly references the task. The commit diff (f070db2) gives the outline without it.
7. **Version.** Release as 0.5.0 (minor: what every agent reads changes; no schema or checker change)?

## Addendum (2026-12-21): the whole framework, not only the workflow and skills

The human widened the scope: "make all the framework more lightweight, with all the constraints specified on the issue (not the 50%)". They also chose to keep `trivial`, `spike`, `epic` and the optional plan review, moving their rules out of the routine reads instead of removing them.

**Framework-owned text beyond `WORKFLOW.md` and the skills** (bytes from `wc -c`):

| File | Bytes | Read by |
|---|---|---|
| `.agents/rpi/CHECKER.md` | 10326 | Agents fixing a checker failure. 9 of its lines are over 300 characters. |
| `.agents/rpi/seeds/README.md` | 3955 | People, and agents in an adopting project (it says "Read `AGENTS.md` and `.agents/rpi/WORKFLOW.md`"). |
| `.agents/rpi/seeds/AGENTS.md` | 536 | Agents in an adopting project |
| `docs/tasks/_template/*` | 2046 in total | Agents, every task |
| `.agents/rpi/hooks/pre-push` | 1568 | Code, not instruction text |
| `scripts/rpi-check.sh` | 29358 | Code, not instruction text |
| `scripts/rpi-sync-check.sh` | 5670 | Code, not instruction text |
| `scripts/test-rpi-check.sh` | 53704 | Code, not instruction text |

**The seed README restates the workflow, and has drifted.** Adopters get `.agents/rpi/seeds/README.md` as their `README.md` when they have none.

- It repeats the phases, task IDs, ownership and the adoption exception.
- It still says to copy all of `docs/tasks/_template/`, which is the step that issue #37 fixed (`seeds/README.md:20`).
- It describes the 0.2.0 schema migration (`:22`).
- It lists `scripts/test-rpi-check.sh` as framework-owned and replaced on upgrade (`:28`), but that script is not exported (`.agents/rpi/export-paths.txt`).

This is the cost of duplication: copies drift. A README that points to `WORKFLOW.md` instead of restating it removes that risk.

**Checker diagnostics already state the fix.** A sample run on a deliberately broken copy printed lines such as:

```text
FAIL: [RPI-APPROVER-FORMAT] …: approved_by "x" must be "<user> (<where approved>)", … e.g. "jane.doe_2 (chat)"
FAIL: [RPI-VERIFY-PHASE-ONLY] …: verify.md is only allowed in the verify phase
FAIL: [RPI-REPORT-COVERAGE] …/verify.md:8: missing row for AC-2
```

The format rules therefore need no long explanation in the routine text. `CHECKER.md` can stay the place where they are described, briefly.

**Feature usage.** These counts come from `task.yaml` fields only, without reading verified Markdown. All 26 task folders here have:

- `type: "change"`;
- blank `research_skipped_reason` and `verify_skipped_reason`;
- blank `plan_review_tool`.

The `trivial`, `spike` and `epic` profiles and the optional plan review were never used here. Adopters may use them. As decided, they stay working and move to on-demand text.

**The code stays out of scope.** The checker scripts and the hook are code that agents run, not text they read routinely. With every rule kept and the diagnostics already self-explanatory, changing that code would add risk without making anything lighter to read.

**The issue's constraints, as checkable outcomes:**

1. **Simple but still preventing seen failures:** every rule is kept and placed once.
2. **Followable by less capable models:** one action or condition per step, with at most one level of nesting, in the routine files.
3. **Every rule earns its place:** each inventory row names why the rule exists. That is a seen failure from §4, a core guarantee (approval gate, independent Verify, base-branch safety, files-only state), or a checker rule.
4. **Rare cases read only when they apply:** the trigger table plus the references.
5. **No long explanations of what the checker enforces:** the format details live only in `CHECKER.md`.
6. **What from who:** the `## Who drives` section.
7. **Measured before and after:** `measure-reads.sh`, extended to every framework text file.

## Addendum (2026-12-21): script weight, agent speed, and evals

The human widened the scope again, in two messages:

- "all the framework more lightweight, means all, aswell the weight of scripts on execution, the speed of the framework using it by and agent, and needs to be verified with varioUs AC with and agent using the framework from 0 on some repository for example and with evals"
- "The funcitional behaviour needs to be the same"

**Script run time at `main` 087f873.** Measured in this container (4 CPUs) with `date +%s.%N` around each command:

| Command | Time | Run by |
|---|---|---|
| `sh scripts/rpi-check.sh .` (27 task folders) | 0.62 s | `check.sh`, and the `pre-push` hook on every push |
| `dash scripts/rpi-check.sh .` | 0.60 s | Same |
| `sh scripts/rpi-sync-check.sh --base main --task <branch>` | 0.79 s | Plan, Implement and Verify; mostly `git ls-remote` and `git fetch` |
| `sh scripts/check.sh` (kit repo) | 3.60 s | Every phase closeout. It also runs the kit-only sync and release tests twice each. |
| `sh scripts/test-rpi-check.sh` | 27.94 s | Kit development and CI only |
| `sh scripts/test-install.sh` | 15.40 s | Kit development and CI only |
| `sh scripts/test-upgrade.sh` | 11.08 s | Kit development and CI only |

**The checker's cost grows with every finished task.**

- An export of the branch with 100 extra synthetic task folders (127 in total, copies of a verified folder with new IDs) took 2.70 s, against 0.62 s for 27 folders. That is about 21 ms per task folder, with a fixed cost of about 0.05 s.
- `strace -f -c -e trace=execve` counted 319 process starts for one run on the 27-folder repository, about 11 per task folder (`awk`, `sed`, `grep`, and so on).
- Every check and every push pays this, and the cost only grows. This is the same concern as the closed issue #41. A checker that reads all task files in fewer passes would make the cost nearly flat without changing what it reports.

**Functional equivalence can be proven with the existing tests.**

- `scripts/test-rpi-check.sh` runs 155 `run_case` calls under `sh` and `dash`. Each compares the checker's exit code, stdout and stderr byte for byte with the expected output (`cmp -s`, `scripts/test-rpi-check.sh:211`).
- The unchanged suite passing against a rewritten checker therefore proves identical behaviour on every documented failing and passing case.
- A golden comparison of the old and new checker on the repository and on the 127-folder copy covers real task data at scale.
- `scripts/rpi-sync-check.sh` is dominated by network calls, so it is left unchanged.
- The `pre-push` hook and `seeds/check.sh` only call `rpi-check.sh`, so they speed up with it.

**An agent can run the framework headless in this container.**

- `claude -p "Reply with the single word: ok" --max-turns 1 --output-format json` (Claude Code 2.1.353, `/opt/node22/bin/claude`) succeeded.
- It returned `duration_api_ms`, `num_turns`, `usage` (input, cache-creation, cache-read and output tokens) and `total_cost_usd` (USD 0.097 for this trivial call).
- So evals can drive real agent sessions through the phases and record speed and token use per run.
- Each run costs money. A full task run (Research to Verify) is many turns.

**What an eval run needs:**

- A fresh fixture repository with a local bare `origin`, so pushes work and the base branch can be checked afterwards.
- The kit installed with the installer from the kit revision under test.
- A pull-request stand-in. Without a host, the Plan phase would stop at "If pull request operations are unavailable, report the exact blocker and stop" (`WORKFLOW.md:140`). A small local `pr` command that records drafts and ready states in files gives both kit versions the same host.
- Scripted person turns: start the task, ask for the plan, approve the plan by name.
- A grader script that checks the resulting repository: `task.yaml` states, checker result, files present, approval quote, no push to `main`, draft then ready pull request, and `verify.md` all `PASS`.

These graders encode the functional behaviour, so the same graders must pass for 0.4.4 and for the new version. Running the evals with a less capable model than the one writing the change also tests the issue's "less capable models" constraint.

**Delivery constraint.** This session can push only to `claude/awesome-heisenberg-4vurto`. An `epic` needs a distinct branch and pull request per child (`RPI-EPIC-CHILD-VERIFIED`), so this work cannot be split into child tasks in this session. A single plan with one or two work items per session fits instead (`rpi-plan/SKILL.md:44`).
