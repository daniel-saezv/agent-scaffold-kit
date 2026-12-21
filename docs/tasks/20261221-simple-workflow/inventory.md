# Rule inventory: 0.4.4 to 0.5.0

Every rule unit of `origin/main` (087f873) in `.agents/rpi/WORKFLOW.md`, the four `.agents/skills/rpi-*/SKILL.md`, `.agents/rpi/CHECKER.md` and `.agents/rpi/seeds/README.md`, with why it exists and where it lives now. No rule is retired. A duplicate points to the row that holds its single destination.

## Legend

Sources (line numbers on 087f873): `W` `WORKFLOW.md`, `RS` `rpi-research/SKILL.md`, `PS` `rpi-plan/SKILL.md`, `IS` `rpi-implement/SKILL.md`, `VS` `rpi-verify/SKILL.md`, `CK` `CHECKER.md`, `SR` `seeds/README.md`.

Why it exists:

- `F:` a seen failure from `research.md` §4: `#37` (template `verify.md` copied in Research), `#23` (false "out of sync"), `#24` (verifier swayed by implementer claims), `#25` (context grew with finished tasks), `ded0bab` (contradicting ACs), `PR#8` (a request applied as a defect fix), `defects` (Verify caught real defects), `2a75007` (wrong line numbers), `f070db2` (shortening lost safeguards).
- `G:` a named core guarantee: `approval` (approval gate), `verify` (independent Verify), `base` (base-branch safety), `files` (files-only task state), `merge` (merge-strategy neutrality).
- `C:` the checker rule ID that requires it.

Destinations: `W "<heading>"` is a section of `.agents/rpi/WORKFLOW.md`; `REWORK`, `PROFILES`, `SETUP` and `CHECKER` are the files under `.agents/rpi/`; `research`, `plan`, `implement` and `verify` are the four skills (`Entry`, `Steps`, `Exit`, or `frontmatter`). `DEVELOPMENT` is `docs/DEVELOPMENT.md`; `seed README` and `seed AGENTS` are under `.agents/rpi/seeds/`.

Confirmed: filled in WI-9 after a file review of the destination on the task branch: `yes` and the file and line where the rule is stated (`W` is `WORKFLOW.md`, the other names as in Destinations).

## Inventory

| # | 0.4.4 source | Rule | Why it exists | Destination | Confirmed |
|---|---|---|---|---|---|
| 1 | W:3 | Everything works by reading and writing repository files; no tool-specific files, folders or syntax. | G:files | W intro | yes, W:3 |
| 2 | W:7 | All task state lives under `docs/tasks/<id>/`, never in a tool's memory or task list. | G:files | W "Phases" | yes, W:7 |
| 3 | W:9-14 | Each phase's artifacts and phase skill. | G:files | W "Phases" | yes, W:9 |
| 4 | W:16 | The Verify skill holds the full verification procedure. | G:verify | duplicate of 3 | yes, W:14 |
| 5 | W:20 | Resolve the base branch with `git ls-remote --symref origin HEAD`; do not assume `main`. | G:base | W "Starting a task" | yes, W:66 |
| 6 | W:20 | Another target branch only if named in the chat, recorded in `plan.md`. | G:base | W "Starting a task" | yes, W:66 |
| 7 | W:21 | Copy `task.yaml`, `research.md`, `plan.md`, `log.md` from the template to `docs/tasks/<YYYYMMDD-slug>/` (today's date, lowercase hyphenated slug). | C:RPI-TASK-FOLDER-NAME | W "Starting a task" | yes, W:68 |
| 8 | W:21 | Leave `verify.md` out until Verify, then create it from the template. | F:#37 | W "Starting a task" | yes, W:68 |
| 9 | W:22 | On a collision use a short random suffix; never derive IDs sequentially; no task registry. | G:files | W "Starting a task" | yes, W:67 |
| 10 | W:23 | Create `task/<id>` from the up-to-date base branch at task start. | G:base | W "Starting a task" | yes, W:69 |
| 11 | W:23 | The adoption task starts on the install branch (install is its first commit) and reuses its draft PR. | G:base | SETUP "Adoption task" | yes, SETUP:9 |
| 12 | W:24 | Record `base_branch` and `task_branch`; `task_branch` is not validated against `id`. | C:RPI-BRANCHES | W "Starting a task" | yes, W:70 |
| 13 | W:28 | `task.yaml` is the only structured state; the Markdown files are prose without frontmatter. | C:RPI-MD-FRONTMATTER | W "Phases" | yes, W:7 |
| 14 | W:32 | Flat syntax: one top-level `key: "value"` per line, column 1, one space after the colon. | C:RPI-FLAT-SYNTAX | CHECKER `RPI-FLAT-SYNTAX` | yes, CHECKER:12 |
| 15 | W:33 | Flat syntax: key character set. | C:RPI-FLAT-SYNTAX | CHECKER `RPI-FLAT-SYNTAX` | yes, CHECKER:12 |
| 16 | W:34 | Flat syntax: double-quoted one-line values, no backslashes, control characters, trailing text or inline comments; `""` is blank. | C:RPI-FLAT-SYNTAX | CHECKER `RPI-FLAT-SYNTAX` | yes, CHECKER:12 |
| 17 | W:35 | Flat syntax: blank and `#` comment lines allowed; BOM and CRLF tolerated. | C:RPI-FLAT-SYNTAX | CHECKER `RPI-FLAT-SYNTAX` | yes, CHECKER:12 |
| 18 | W:36 | Flat syntax: everything else rejected with path and line. | C:RPI-FLAT-SYNTAX | CHECKER `RPI-FLAT-SYNTAX` | yes, CHECKER:12 |
| 19 | W:37 | Skill frontmatter delimiters, same parser, `name` equals folder, nonblank `description`; project skills unchecked. | C:RPI-SKILL-FRONTMATTER | CHECKER `RPI-SKILL-FRONTMATTER`, `RPI-SKILL-NAME`, `RPI-SKILL-DESCRIPTION` and note | yes, CHECKER:20 |
| 20 | W:41 | Unknown schema versions and unknown keys are rejected. | C:RPI-TASK-SCHEMA | CHECKER `RPI-TASK-SCHEMA` | yes, CHECKER:13 |
| 21 | W:41 | A task with a schema, syntax or key error gets no further state checks until fixed. | C:RPI-TASK-SCHEMA | CHECKER `RPI-TASK-SCHEMA` note | yes, CHECKER:14 |
| 22 | W:43-49 | The 23 schema-2 keys. | C:RPI-TASK-SCHEMA | CHECKER `RPI-TASK-SCHEMA` | yes, CHECKER:14 |
| 23 | W:51 | Plan review fields both blank or both nonblank. | C:RPI-PLAN-REVIEW-PAIR | CHECKER `RPI-PLAN-REVIEW-PAIR` | yes, CHECKER:56 |
| 24 | W:51 | A populated review pair is allowed from Plan onward and describes the current draft. | C:RPI-PLAN-REVIEW-PHASE | CHECKER `RPI-PLAN-REVIEW-PHASE`; PROFILES "Independent plan review" | yes, CHECKER:57 |
| 25 | W:51 | A plan content change clears the active pair, after keeping the reviewed revision and findings in `log.md`. | G:approval | PROFILES "Independent plan review" | yes, PROFILES:46 |
| 26 | W:53 | Read `CHECKER.md` only for diagnostics or checker changes. | F:#25 | W "When something else happens" | yes, W:79 |
| 27 | W:55 | Maintainer line budgets (guidance only). | F:#25 | DEVELOPMENT | yes, DEVELOPMENT:28 |
| 28 | W:59-65 | The five valid `phase` / `status` pairs. | C:RPI-LIFECYCLE | W "Lifecycle" | yes, W:36 |
| 29 | W:61 | Research: explore, record findings and overlapping tasks and PRs, commit, push. | G:files | W "Lifecycle"; research Steps | yes, W:38 |
| 30 | W:62 | Plan: write or revise the plan and self-review it. | F:ded0bab | W "Lifecycle"; plan Steps | yes, W:39 |
| 31 | W:62 | Optional independent review before approval: record revision, reviewer and findings in `log.md`, address findings, clear attribution after an edit. | G:approval | PROFILES "Independent plan review" | yes, PROFILES:40 |
| 32 | W:62 | Commit, push, open or reuse the draft PR, record its reference in a checked, pushed commit, report, wait. | G:approval | W "Lifecycle" (exit); W "Who drives" (wait); plan Steps | yes, W:39 |
| 33 | W:63 | Record the explicit approval and quote it in `log.md`. | G:approval | W "Who drives"; implement Steps | yes, W:49 |
| 34 | W:63 | Implement: sync, implement, check, commit, push to the draft PR. | G:files | W "Lifecycle"; implement Steps | yes, W:40 |
| 35 | W:63 | After implementation start Verify in a fresh subagent context, else stop with the exact new-session prompt. | F:#24 | W "Who drives" | yes, W:50 |
| 36 | W:63 | Never change or reinterpret a Verify result. | G:verify | W "Always" | yes, W:28 |
| 37 | W:63 | At most two automatic repair cycles (three Verify attempts), each followed by a fresh Verify, counted in `log.md` since the latest approval. | F:defects | REWORK "Code route" | yes, REWORK:28 |
| 38 | W:63 | Plan changes, blockers or the cap need a decision by a person. | G:approval | W "Who drives" | yes, W:54 |
| 39 | W:64 | Verify: check sync, independently produce and push evidence. | G:verify | W "Lifecycle"; verify Steps | yes, W:41 |
| 40 | W:64 | Exercise any new check or guard against the current task branch. | F:defects | verify Steps | yes, verify:26 |
| 41 | W:64 | A `FAIL` cannot make the PR ready; a code defect goes to Implement under the bounded loop; never fix code. | G:verify | REWORK "Verify FAIL"; W "Always" | yes, REWORK:64 |
| 42 | W:65 | `verified` needs every Result `PASS` or a valid skip; publish the evidence or skip reason and mark the PR ready only after the checked state is pushed. | C:RPI-VERIFIED-PASS | W "Lifecycle" | yes, W:42 |
| 43 | W:67 | `verified` is final; merged means complete; no `done` status, no post-merge bookkeeping PR. | G:merge | W "Always" | yes, W:30 |
| 44 | W:69 | Do not read Markdown from `verified` task folders; use only `task.yaml` `status`, unless a finished task is referenced or an epic inspects its children. | F:#25 | W "Always"; PROFILES "Epic" (children) | yes, W:31 |
| 45 | W:71 | Works with merge commits, squash merges and rebase merges. | G:merge | W "Always" | yes, W:29 |
| 46 | W:71 | Anything needed after merge lives in files under `docs/tasks/<id>/`. | G:files | W "Always" | yes, W:29 |
| 47 | W:71 | Commit hashes are informative references only. | G:merge | W "Always" | yes, W:29 |
| 48 | W:73 | `change` is the standard lifecycle. | C:RPI-TYPE | PROFILES intro | yes, PROFILES:3 |
| 49 | W:73 | Only `trivial` may skip Research or Verify, with a nonblank `*_skipped_reason`. | C:RPI-SKIP-TRIVIAL | PROFILES "Trivial" | yes, PROFILES:7 |
| 50 | W:73 | `spike`: standard lifecycle, `Prototype:` line, `report.md`, no production edits outside the task folder (only `prototype/` if disposable). | C:RPI-SPIKE-PROTOTYPE | PROFILES "Spike" | yes, PROFILES:19 |
| 51 | W:73 | `epic`: `## Child tasks` entries, no nested epics, each child on its own branch, PR and Verify, verified only when every child is verified as listed. | C:RPI-EPIC-CHILD-VERIFIED | PROFILES "Epic" | yes, PROFILES:31 |
| 52 | W:77 | A tool's plan mode output is saved to `plan.md`. | G:files | plan Steps | yes, plan:21 |
| 53 | W:81 | Nothing is implemented unless a person approves by naming `docs/tasks/<id>/plan.md` in the current session and `task.yaml` records `approved`, `approved_by`, `approved_at`. | G:approval | W "Always" (gate); W "Who drives" (how) | yes, W:27 |
| 54 | W:81 | Publishing a draft does not approve it. | G:approval | W "Always" | yes, W:27 |
| 55 | W:83 | Any content edit to an approved plan invalidates approval: back to `plan` / `draft` for fresh approval. | G:approval | W "Always"; REWORK "Plan route" | yes, W:27 |
| 56 | W:89 | Before going back: restore the PR to draft if it was ready. | G:verify | REWORK "Going back" | yes, REWORK:9 |
| 57 | W:90 | Before going back: invalidate the verification state, verifier attribution and skip reason. | C:RPI-ATTRIBUTION-PENDING | REWORK "Going back" | yes, REWORK:10 |
| 58 | W:91 | Before removing `verify.md`, keep the failing evidence in `log.md`: verifier, session, revision, table, verdict, route and reason. | F:defects | REWORK "Going back" | yes, REWORK:11 |
| 59 | W:95 | Code route: `implement` / `approved`, same branch and PR, log the defect, keep approval, fix, rerun Verify. | F:defects | REWORK "Code route" | yes, REWORK:18 |
| 60 | W:95 | A defect-loop fix logs its own `- Implemented by:` line. | C:RPI-REPORT-IMPLEMENTED-BY | REWORK "Code route" | yes, REWORK:20 |
| 61 | W:96 | Plan route: `plan` / `draft`, clear approval and implement and verify attribution, amend, wait for fresh approval. | C:RPI-ATTRIBUTION-PENDING | REWORK "Plan route" | yes, REWORK:42 |
| 62 | W:96 | A moved base that does not affect the plan does not reopen it and is never a failed verification. | F:#23 | W "Always" (sync) | yes, W:23 |
| 63 | W:98 | A request during Implement that contradicts or extends the plan is not a defect; it takes the plan route. | F:PR#8 | REWORK "Requests during Implement" | yes, REWORK:89 |
| 64 | W:100 | The verifier never fixes code. | G:verify | W "Always" | yes, W:28 |
| 65 | W:100 | A defect found after merge or outside the task's scope starts a new task and PR. | G:merge | REWORK "After merge" | yes, REWORK:101 |
| 66 | W:104 | `## Acceptance criteria` holds the current set; retired IDs removed, new added; an ID is never reused. | C:RPI-AC-UNIQUE | REWORK "Amending an approved plan" | yes, REWORK:51 |
| 67 | W:105 | `## Amendments` holds the dated delta with each retired ID and reason; the rest of the approved body stays unchanged. | G:approval | REWORK "Amending an approved plan" | yes, REWORK:52 |
| 68 | W:106 | The amendment takes precedence; Implement and Verify read the plan with amendments applied. | G:approval | REWORK "Amending an approved plan"; implement Entry; verify Entry | yes, REWORK:54 |
| 69 | W:107 | Each amendment's self-review goes in a `#### Self-review` subsection inside it. | F:ded0bab | REWORK "Amending an approved plan" | yes, REWORK:55 |
| 70 | W:113 | Preflight: before any phase or revision inspect `git status`; if dirty, report the paths and wait without altering them. | G:files | W "Always" | yes, W:18 |
| 71 | W:117 | Run `sh scripts/check.sh` before finishing any phase or plan round. | G:files | W "Always" | yes, W:25 |
| 72 | W:117 | If a check fails, fix the files rather than loosening the script. | G:verify | W "Always" | yes, W:25 |
| 73 | W:119 | Adoption task: reconciles existing instructions, the only task that may close Research, Plan or Implement while project checks fail; `rpi-check.sh` must pass; its Verify needs every check. | G:verify | SETUP "Adoption task" | yes, SETUP:7 |
| 74 | W:123-127 | The `pre-push` hook ships; enable it with `git config core.hooksPath .agents/rpi/hooks`. | G:base | SETUP "Git hooks" | yes, SETUP:21 |
| 75 | W:129 | The hook blocks direct pushes and deletions on the base branch and runs `rpi-check.sh` on other pushes. | G:base | SETUP "Git hooks" | yes, SETUP:24 |
| 76 | W:129 | Hooks are not activated automatically and can be bypassed; host enforcement is optional and never assumed. | G:base | SETUP "Git hooks" | yes, SETUP:26 |
| 77 | W:135 | Closeout 1: run the check (adoption exception: `rpi-check.sh`, noting failing project checks). | G:files | W "Closeout"; SETUP "Adoption task" | yes, W:85 |
| 78 | W:136 | Closeout 2: commit only the changes the phase or work item owns, on the task branch; never commit or push to the base branch. | G:base | W "Closeout"; W "Always" | yes, W:86 |
| 79 | W:137 | Closeout 3: push only the task branch, also in non-interactive mode. | G:base | W "Closeout" | yes, W:87 |
| 80 | W:138 | Closeout 4: report the commit hash (informative) and push outcome. | G:merge | W "Closeout" | yes, W:88 |
| 81 | W:140 | Stop means commit, push, report, then wait. | G:approval | W "Who drives" | yes, W:54 |
| 82 | W:140 | On push failure keep the local commit, report the exact error, stop. | G:files | W "Who drives" | yes, W:61 |
| 83 | W:140 | If PR operations are unavailable, report the exact blocker and stop. | G:approval | W "Who drives" | yes, W:62 |
| 84 | W:144 | Non-interactive without an approved plan: write `plan.md` at `draft`, commit, push only the task branch, report, stop. | G:approval | W "Who drives" | yes, W:53 |
| 85 | W:148 | Change framework-owned files only in a dedicated workflow task. | G:approval | W "Always" | yes, W:32 |
| 86 | W:150 | The framework-owned paths. | G:files | W "Always" | yes, W:32 |
| 87 | W:151 | The project-owned paths, never overwritten or removed on upgrade. | G:files | SETUP "Ownership and upgrades" | yes, SETUP:31 |
| 88 | W:152 | Marked blocks: limits, consent rules, upgrader behaviour, removal. | G:files | SETUP "Ownership and upgrades" | yes, SETUP:34 |
| 89 | W:153 | Upgrade command, what it replaces and migrates, when it refuses, same-version reruns, git config untouched. | G:files | SETUP "Ownership and upgrades" | yes, SETUP:38 |
| 90 | W:154 | Fresh-install seeds are copied only when absent, never overwritten. | G:files | SETUP "Ownership and upgrades" | yes, SETUP:33 |
| 91 | RS:3 | Research skill description. | C:RPI-SKILL-DESCRIPTION | research frontmatter | yes, research:3 |
| 92 | RS:10-12 | Inputs: the task goal, `WORKFLOW.md`, `AGENTS.md`, the repository, base branch and open PRs. | G:files | research Entry | yes, research:10 |
| 93 | RS:16 | Run the preflight. | G:files | duplicate of 70 | yes, W:18 |
| 94 | RS:17 | New task: follow the starting rules. | G:base | duplicate of 5-12 | yes, W:66 |
| 95 | RS:17 | Fill `task.yaml` with `research` / `draft`, the branches and research attribution. | C:RPI-ATTRIBUTION-COMPLETED | research Steps | yes, research:19 |
| 96 | RS:17 | Existing task: check out `task_branch`, run the sync check; `indeterminate` is reported, never called out of sync. | F:#23 | W "Always" (sync) | yes, W:19 |
| 97 | RS:18 | Framework paths only in a dedicated workflow task; otherwise record a separate task in `## Open questions`. | G:approval | research Steps | yes, research:20 |
| 98 | RS:19 | Explore read-only; write only inside `docs/tasks/<id>/`. | G:approval | research Steps | yes, research:21 |
| 99 | RS:20 | Answer in `## Findings`, citing file paths for every factual finding. | F:2a75007 | research Steps | yes, research:22 |
| 100 | RS:20 | Spike: frame the question and the prototype boundary. | C:RPI-SPIKE-PROTOTYPE | PROFILES "Spike" | yes, PROFILES:21 |
| 101 | RS:20 | Epic: decomposition boundaries and candidate non-epic children. | C:RPI-EPIC-CHILD-REQUIRED | PROFILES "Epic" | yes, PROFILES:31 |
| 102 | RS:21 | Overlap check: open PRs, pushed `task/*` branches and open task folders (by `status`) on the likely paths. | G:files | research Steps | yes, research:23 |
| 103 | RS:21 | Do not read Markdown of `verified` task folders. | F:#25 | duplicate of 44 | yes, W:31 |
| 104 | RS:21 | `## Overlapping work` lists each overlap, `none`, or `unavailable` with the reason; never `none` for a check that did not run. | G:files | research Steps | yes, research:24 |
| 105 | RS:22 | Unknowns, assumptions and decisions go under `## Open questions`. | G:approval | research Steps | yes, research:25 |
| 106 | RS:23 | Close out: check, commit only the task folder, push only the task branch, report hash, push outcome and overlap result. | G:base | research Steps; W "Closeout" | yes, research:26 |
| 107 | RS:27-28 | Output: `task.yaml` at `research` / `draft`; `research.md` with its four sections. | C:RPI-DOC-RESEARCH | research Exit | yes, research:31 |
| 108 | RS:32-35 | Exit criteria: cited findings, overlap result, no files outside the task folder, check passes and pushed. | G:files | research Exit | yes, research:33 |
| 109 | PS:3 | Plan skill description. | C:RPI-SKILL-DESCRIPTION | plan frontmatter | yes, plan:3 |
| 110 | PS:10 | Without `research.md` the task must be `trivial` with a nonblank `research_skipped_reason`. | C:RPI-DOC-RESEARCH | PROFILES "Trivial"; plan Entry | yes, PROFILES:7 |
| 111 | PS:11-12 | Inputs: `WORKFLOW.md`, `AGENTS.md`, repository, base branch, open PRs. | G:files | plan Entry | yes, plan:11 |
| 112 | PS:16 | Preflight, check out the task branch, sync check, `indeterminate` handling. | F:#23 | duplicate of 70, 96 | yes, W:19 |
| 113 | PS:17 | Use `research.md` as the basis of the plan. | G:approval | plan Steps | yes, plan:19 |
| 114 | PS:17 | Skipped research needs the `Research: skipped - <reason>` line. | C:RPI-SKIP-RESEARCH-LINE | PROFILES "Trivial" | yes, PROFILES:11 |
| 115 | PS:18 | Set `plan` / `draft` and plan attribution. | C:RPI-ATTRIBUTION-COMPLETED | plan Steps | yes, plan:20 |
| 116 | PS:18 | Another target branch only if named in the chat, recorded in `plan.md`. | G:base | duplicate of 6 | yes, W:66 |
| 117 | PS:20 | `## Goal`: outcome, scope, delivery branch and PR. | G:files | plan Steps | yes, plan:23 |
| 118 | PS:20 | Spike Goal: `Prototype:` line and `report.md` target. | C:RPI-SPIKE-PROTOTYPE | duplicate of 50 | yes, PROFILES:22 |
| 119 | PS:20 | Epic: `## Child tasks` entries. | C:RPI-EPIC-CHILD-FORMAT | duplicate of 51 | yes, PROFILES:32 |
| 120 | PS:21 | `## Overlapping work`: repeat the overlap check for the planned paths; list, `none` or `unavailable` with reason. | G:files | plan Steps | yes, plan:24 |
| 121 | PS:22 | `## Work items` in dependency order, each with files and AC IDs. | G:approval | plan Steps | yes, plan:25 |
| 122 | PS:23 | `## Acceptance criteria`: one `- AC-N: <criterion>` line per objectively checkable criterion. | C:RPI-AC-FORMAT | plan Steps | yes, plan:26 |
| 123 | PS:24 | `## Risks and out of scope`. | G:approval | plan Steps | yes, plan:27 |
| 124 | PS:25 | A framework-owned planned path outside a dedicated workflow task is taken out and proposed as a separate task. | G:approval | plan Steps | yes, plan:29 |
| 125 | PS:26 | Self-review and record it under `## Self-review`. | F:ded0bab | plan Steps | yes, plan:30 |
| 126 | PS:27 | Optional independent review: separate session or tool, after self-review, before approval; checks scope, dependencies, testable ACs. | G:approval | PROFILES "Independent plan review" | yes, PROFILES:40 |
| 127 | PS:27 | Record reviewer tool and model in `task.yaml`, revision and findings or no-findings in `log.md`; address findings before approval. | G:approval | PROFILES "Independent plan review" | yes, PROFILES:43 |
| 128 | PS:27 | An edit makes the review stale: keep revision and findings in the log, clear the pair; a matching pair is valid in a separate session. | C:RPI-PLAN-REVIEW-PHASE | PROFILES "Independent plan review" | yes, PROFILES:46 |
| 129 | PS:28 | Log the round: what changed and the self-review counts, plus review evidence when used. | G:files | plan Steps; PROFILES "Independent plan review" | yes, plan:31; PROFILES:44 |
| 130 | PS:30 | Publish 1: check, commit the task folder, push. | G:base | plan Steps | yes, plan:32 |
| 131 | PS:31 | Publish 2: open or reuse the draft PR, never a second; without draft PRs mark it not ready in the title. | G:approval | plan Steps | yes, plan:33 |
| 132 | PS:32 | Publish 3: record the reference in `pull_request`, check, commit, push. | C:RPI-APPROVAL-REQUIRED | plan Steps | yes, plan:35 |
| 133 | PS:33 | Publish 4: report hash, push outcome, PR and self-review counts, then stop. | G:approval | plan Steps; W "Who drives" | yes, plan:36 |
| 134 | PS:33 | Publishing is not approval; only a message naming the plan approves; Implement records it. | G:approval | duplicate of 53, 54 | yes, W:27 |
| 135 | PS:37 | Self-review before every publication, including after an amendment. | F:ded0bab | plan Steps | yes, plan:42 |
| 136 | PS:39 | Dependencies check. | G:approval | plan Steps | yes, plan:44 |
| 137 | PS:40 | Non-circular ACs check. | G:verify | plan Steps | yes, plan:45 |
| 138 | PS:41 | Coverage check with a requirement-to-AC mapping per work item. | G:verify | plan Steps | yes, plan:46 |
| 139 | PS:42 | Consistency check of every AC pair and against work items and Goal; record conflicts or the count; a conflict fails. | F:ded0bab | plan Steps | yes, plan:47 |
| 140 | PS:43 | Amendment check (a)-(d), recorded in the amendment's `#### Self-review`; the approved `## Self-review` stays unchanged. | G:approval | REWORK "Amending an approved plan" | yes, REWORK:55 |
| 141 | PS:44 | Size check: count work items, files and ACs; if too large, fail it and propose a split or one work item per session. | F:f070db2 | plan Steps | yes, plan:48 |
| 142 | PS:48 | When the scope-change procedure applies. | F:PR#8 | REWORK "Plan route" | yes, REWORK:35 |
| 143 | PS:50 | Scope change 1: preflight, recheck overlap, ownership of new paths. | G:files | REWORK "Plan route" | yes, REWORK:37 |
| 144 | PS:51 | Scope change 2: dated research addendum, or `no research impact` in the log. | G:files | REWORK "Plan route" | yes, REWORK:39 |
| 145 | PS:53 | Scope change 3, before approval: rewrite in place. | G:approval | REWORK "Plan route" | yes, REWORK:41 |
| 146 | PS:54 | Scope change 3, after approval: going-back steps, `plan` / `draft`, clear attribution, current AC set, dated delta. | G:approval | duplicate of 56-58, 61, 66, 67 | yes, REWORK:42 |
| 147 | PS:55 | Amendment precedence. | G:approval | duplicate of 68 | yes, REWORK:54 |
| 148 | PS:56 | Scope change 4: redo the self-review with the Amendment check. | F:ded0bab | duplicate of 140 | yes, REWORK:43 |
| 149 | PS:57 | Scope change 5: log the trigger (quoted request), research impact, what changed. | G:files | REWORK "Plan route" | yes, REWORK:44 |
| 150 | PS:58 | Scope change 6: publish to the same draft PR, report, wait for fresh approval. | G:approval | REWORK "Plan route" | yes, REWORK:45 |
| 151 | PS:62-64 | Output: `plan.md` sections, `task.yaml` at `plan` / `draft` with PR, a pushed log entry per round. | G:files | plan Exit | yes, plan:53 |
| 152 | PS:68-71 | Exit criteria: unique checkable ACs, filled overlap and self-review, check passes, pushed, draft PR recorded, waiting. | G:approval | plan Exit | yes, plan:54 |
| 153 | IS:3 | Implement skill description. | C:RPI-SKILL-DESCRIPTION | implement frontmatter | yes, implement:3 |
| 154 | IS:10-12 | Inputs: `task.yaml`, approved `plan.md`, `log.md`, `WORKFLOW.md`, `AGENTS.md`, the draft PR. | G:files | implement Entry | yes, implement:10 |
| 155 | IS:16 | Preflight, check out, sync check; `TASK_REMOTE` `indeterminate` is reported, not blocking. | F:#23 | duplicate of 70, 96 | yes, W:20 |
| 156 | IS:18 | From `plan` / `draft` with a named approval: set `implement` / `approved`, `approved_by`, `approved_at`; quote the approval in `log.md`. | G:approval | implement Steps | yes, implement:21 |
| 157 | IS:19 | Already `implement` / `approved`: confirm no plan content edits since approval; an edit takes the plan route. | G:approval | implement Entry | yes, implement:15 |
| 158 | IS:20 | Otherwise stop without changing files. | G:approval | implement Entry | yes, implement:13 |
| 159 | IS:22 | `BASE_SYNC=in_sync`: no merge. | F:#23 | W "Always" (sync) | yes, W:21 |
| 160 | IS:23 | `BASE_SYNC=indeterminate`: report the reason in `log.md`; never claim out of sync or block. | F:#23 | W "Always" (sync); implement Steps (log) | yes, W:20 |
| 161 | IS:24 | `moved`: inspect the upstream diff of planned files; reopen the plan only if it affects work items or ACs. | F:#23 | W "Always" (sync) | yes, W:22 |
| 162 | IS:24 | Otherwise merge `FETCH_HEAD`, never rebase or force-push the open task branch, and run the check. | G:merge | W "Always" (sync) | yes, W:23 |
| 163 | IS:24 | This sync does not restrict the PR merge strategy. | G:merge | W "Always" (sync) | yes, W:24 |
| 164 | IS:25 | Change only the files the plan names for the work items in scope; framework paths only in a dedicated workflow task. | G:approval | implement Steps | yes, implement:24 |
| 165 | IS:25 | An unplanned file, or a wrong or incomplete plan: stop and take the plan route. | G:approval | implement Steps | yes, implement:26 |
| 166 | IS:26 | A request is a defect fix only if the approved plan with amendments already requires it. | F:PR#8 | REWORK "Requests during Implement" | yes, REWORK:87 |
| 167 | IS:26 | A request that contradicts or extends the plan: change no files, name the conflicting work items or ACs, say confirming returns to `plan` / `draft`. | F:PR#8 | REWORK "Requests during Implement" | yes, REWORK:89 |
| 168 | IS:26 | Confirmed: plan route with the quoted request as trigger and fresh approval; withdrawn: unchanged. | F:PR#8 | REWORK "Requests during Implement" | yes, REWORK:94 |
| 169 | IS:26 | Unsure whether the plan requires it: ask and change no files until answered. | F:PR#8 | REWORK "Requests during Implement" | yes, REWORK:97 |
| 170 | IS:27 | Implement the work items in scope in dependency order. | G:approval | implement Steps | yes, implement:28 |
| 171 | IS:27 | If the plan or the session limits scope, implement only that. | G:approval | implement Steps | yes, implement:28 |
| 172 | IS:27 | Spike: write `report.md`, no production edits, isolate or discard the prototype. | C:RPI-SPIKE-REPORT | PROFILES "Spike" | yes, PROFILES:23 |
| 173 | IS:27 | Epic: coordinate child tasks on their own branches and PRs, log them, no child changes on the epic branch. | C:RPI-EPIC-CHILD-VERIFIED | PROFILES "Epic" | yes, PROFILES:34 |
| 174 | IS:27 | Each implementing session sets `implement_tool` / `implement_model`, overwriting; `unknown` or `unspecified` when unavailable. | C:RPI-ATTRIBUTION-COMPLETED | implement Steps | yes, implement:23 |
| 175 | IS:28 | A `log.md` entry per work item and defect loop: work item and ACs, preflight and sync, actions, deviations with reasons, checks. | G:files | implement Steps | yes, implement:30 |
| 176 | IS:28 | One `- Implemented by:` line per tool and model pair that changed files, delegated agents included; no other entry type uses it. | C:RPI-REPORT-IMPLEMENTED-BY | implement Steps | yes, implement:36 |
| 177 | IS:28 | Defect-loop entries record `Automatic repair cycle: N of 2` when automatic. | F:defects | REWORK "Code route" | yes, REWORK:21 |
| 178 | IS:28 | A defect is behaviour the approved plan requires but the code misses; one found in earlier work is fixed and logged as a defect loop. | F:PR#8 | REWORK "Code route" | yes, REWORK:15 |
| 179 | IS:29 | Close out: check, commit only this work item, push to the existing draft PR; open no other PR and do not mark it ready. | G:verify | implement Steps | yes, implement:37 |
| 180 | IS:30 | After the final push, hand off to Verify; report hash and push outcome. | F:#24 | implement Steps; W "Who drives" | yes, implement:38 |
| 181 | IS:36 | With subagents: start Verify in a fresh context, wait; pass only the task ID, branch and file paths. | F:#24 | W "Who drives" | yes, W:50 |
| 182 | IS:37 | Without subagents: stop with the exact new-session prompt. | F:#24 | W "Who drives" | yes, W:51 |
| 183 | IS:38 | On `PASS` stop; Verify alone publishes and marks the PR ready. | G:verify | W "Who drives" | yes, W:52 |
| 184 | IS:38 | On `FAIL` follow the recorded route without editing or reinterpreting; repair only what the plan requires. | G:verify | REWORK "Verify FAIL"; W "Who drives" | yes, REWORK:64; W:52 |
| 185 | IS:39 | Count repair markers since the latest `Approval:` entry; start a fresh Verify after each repair push. | F:defects | REWORK "Code route" | yes, REWORK:29 |
| 186 | IS:39 | Two cycles used, a plan change, or a blocked Verify: stop for a decision; no further repair or phase change. | G:approval | W "Who drives" | yes, W:54 |
| 187 | IS:39 | A new approval starts a new count. | F:defects | REWORK "Code route" | yes, REWORK:30 |
| 188 | IS:43-45 | Output: planned changes, `log.md` with the approval quote and entries, `task.yaml` at `implement` / `approved`. | G:files | implement Exit | yes, implement:43 |
| 189 | IS:49-52 | Exit criteria: check passes, only planned files, deviations logged, no plan-changing request applied, pushed, PR still draft. | G:approval | implement Exit | yes, implement:43 |
| 190 | VS:3 | Verify skill description. | C:RPI-SKILL-DESCRIPTION | verify frontmatter | yes, verify:3 |
| 191 | VS:10 | Inputs: `task.yaml`, the approved plan read with amendments; `## Acceptance criteria` is the current set. | G:approval | verify Entry | yes, verify:11 |
| 192 | VS:11-12 | Inputs: the branch diff against the base; `WORKFLOW.md`. | G:verify | verify Entry | yes, verify:13 |
| 193 | VS:13 | Not evidence: claims in `log.md`, commits or the PR; read `log.md` only for attribution and repair markers. | F:#24 | verify Entry | yes, verify:15 |
| 194 | VS:17 | Automatic Verify runs in a fresh context; read everything yourself; a separate tool or provider is preferred. | F:#24 | W "Who drives" (fresh context); verify Steps | yes, W:50 |
| 195 | VS:18 | Record `verify_tool` / `verify_model`. | C:RPI-ATTRIBUTION-COMPLETED | verify Steps | yes, verify:30 |
| 196 | VS:19 | Compare the verifier with every implementing pair; disclose any shared session, tool or model on the `Session:` line. | F:#24 | verify Steps | yes, verify:33 |
| 197 | VS:23 | Preflight, check out, sync check; `TASK_REMOTE` `indeterminate` is a blocker, not out of sync or `FAIL`. | F:#23 | W "Always" (sync); REWORK "Verify blocked" | yes, W:20 |
| 198 | VS:24 | Entry state: `implement` / `approved` (or `verify` / `approved` on a rerun), approval recorded, plan unedited since approval; an edit takes the plan route. | G:approval | verify Entry | yes, verify:10 |
| 199 | VS:25-27 | Base sync: a moved base is never `FAIL`; `in_sync` proceeds; `indeterminate` is a blocker. | F:#23 | W "Always" (sync) | yes, W:21 |
| 200 | VS:28 | `moved` affecting the plan: plan route without a failing `verify.md` or `FAIL`; not affecting it: stop without changes and report that Implement should merge. | F:#23 | W "Always" (sync); REWORK "Plan route" | yes, W:22 |
| 201 | VS:29 | Trivial skip procedure. | C:RPI-VERIFY-SKIP-EXCLUSIVE | PROFILES "Trivial" | yes, PROFILES:12 |
| 202 | VS:30 | Check every AC independently before changing any file. | G:verify | verify Steps | yes, verify:23 |
| 203 | VS:31 | Choose a method from the criterion, the plan and the diff. | G:verify | verify Steps | yes, verify:24 |
| 204 | VS:31 | Spike verification. | C:RPI-SPIKE-REPORT | PROFILES "Spike" | yes, PROFILES:25 |
| 205 | VS:31 | Epic verification. | C:RPI-EPIC-CHILD-VERIFIED | PROFILES "Epic" | yes, PROFILES:36 |
| 206 | VS:32 | Run every checkable command yourself: at least `sh scripts/check.sh` with every check passing, and every command the plan names. | G:verify | verify Steps | yes, verify:25 |
| 207 | VS:33 | Exercise a new check or guard against this branch and record the result. | F:defects | duplicate of 40 | yes, verify:26 |
| 208 | VS:34 | File-review criteria cite `path:line`. | F:2a75007 | verify Steps | yes, verify:27 |
| 209 | VS:35 | Record the actual output or a concise reference. | G:verify | verify Steps | yes, verify:28 |
| 210 | VS:36 | `FAIL` means checked and not met; data that cannot be obtained is a blocker. | G:verify | verify Steps | yes, verify:29 |
| 211 | VS:37 | Set `phase: "verify"`, record attribution, write `verify.md`: verifier, `Session:`, synced revision, one row per AC, `Overall verdict:` `PASS` only if all pass. | C:RPI-REPORT-TABLE | verify Steps | yes, verify:30 |
| 212 | VS:37 | One `Implemented by:` line with every distinct pair from the log markers in first-appearance order, `; `-separated; older entries use the named pair or `unknown`. | C:RPI-REPORT-IMPLEMENTED-BY | verify Steps | yes, verify:35 |
| 213 | VS:39 | All `PASS`: `verified`, check, commit, push; only then the evidence table in the PR description and the PR marked ready; only Verify makes it ready. | C:RPI-VERIFIED-PASS | verify Steps | yes, verify:38 |
| 214 | VS:40 | Any `FAIL`: check, commit and push the failing report at `verify` / `approved`; the PR stays a draft. | G:verify | REWORK "Verify FAIL" | yes, REWORK:64 |
| 215 | VS:40 | Never fix code or edit the plan body. | G:verify | duplicate of 64; W "Always" | yes, W:28 |
| 216 | VS:40 | Keep the failing report in `log.md` before removing `verify.md`. | F:defects | duplicate of 58 | yes, REWORK:11 |
| 217 | VS:40 | At the cap keep the pushed report at `verify` / `approved` and stop. | F:defects | REWORK "Verify FAIL" | yes, REWORK:66 |
| 218 | VS:40 | Otherwise a second commit: remove `verify.md`, clear verify attribution and skip reason, choose the route. | C:RPI-VERIFY-PHASE-ONLY | REWORK "Verify FAIL" | yes, REWORK:67 |
| 219 | VS:41 | Code route from Verify. | F:defects | duplicate of 59 | yes, REWORK:18 |
| 220 | VS:42 | Plan route from Verify: clear approval and implement attribution, log the reason; the next Plan round amends and waits. | G:approval | duplicate of 61 | yes, REWORK:42 |
| 221 | VS:43 | Automatic loop: count markers since the latest `Approval:` (not evidence); under two and required by the plan, route to Implement; plan changes and blockers stop. | F:defects | duplicate of 185, 186 | yes, REWORK:29 |
| 222 | VS:44 | Check, commit, push, report verdict, hashes and push outcome, stop. | G:files | REWORK "Verify FAIL"; verify Steps | yes, REWORK:70 |
| 223 | VS:48 | Blocked: needed data cannot be obtained; retry once. | G:verify | REWORK "Verify blocked" | yes, REWORK:76 |
| 224 | VS:50 | Blocked: no verdict or `verify.md`, no change to `task.yaml` or the PR; discard this run's uncommitted task-folder changes. | G:verify | REWORK "Verify blocked" | yes, REWORK:79 |
| 225 | VS:51 | Blocked: report the exact blocker and stop. | G:verify | REWORK "Verify blocked"; W "Who drives" | yes, REWORK:81 |
| 226 | VS:53 | Blocked is not `FAIL`: no backward transition; rerun once resolved. | G:verify | REWORK "Verify blocked" | yes, REWORK:83 |
| 227 | VS:53 | Push or PR failure during closeout: keep the commit, report, stop. | G:files | duplicate of 82, 83 | yes, W:61 |
| 228 | VS:55 | Results bind to the synced revision; a later code change needs a new Verify run. | G:verify | verify Exit | yes, verify:48 |
| 229 | VS:59-61 | Output: `verify.md` or published skip; `task.yaml` at `verify` / `verified` or routed back with evidence kept; evidence in the PR and PR ready on success. | G:verify | verify Exit | yes, verify:47 |
| 230 | VS:65-67 | Exit criteria: check passes at every pushed commit; `verified` only with all `PASS` or a valid skip; no code or plan change by the verifier. | G:verify | verify Exit | yes, verify:49 |
| 231 | CK:3 | The checker enforces exactly these rules offline, and not branch names, PR readiness, merges or the truth of evidence. | G:files | CHECKER intro | yes, CHECKER:3 |
| 232 | CK:5 | Stable `RPI-` IDs, one per bullet, named in every diagnostic; diagnostic shape. | G:files | CHECKER intro | yes, CHECKER:5 |
| 233 | CK:5 | An ID is never renamed or reused; removed rules go to the retired list. | G:files | CHECKER intro | yes, CHECKER:5 |
| 234 | CK:5 | `test-rpi-check.sh` enforces the ID coverage contract. | G:files | CHECKER intro | yes, CHECKER:5 |
| 235 | CK:5 | Notes explain rules and are not checked on their own. | G:files | CHECKER intro | yes, CHECKER:5 |
| 236 | CK:7 | Retired rule IDs: none. | G:files | CHECKER intro | yes, CHECKER:7 |
| 237 | CK:11 | `RPI-FLAT-SYNTAX` | C:RPI-FLAT-SYNTAX | CHECKER `RPI-FLAT-SYNTAX` | yes, CHECKER:11 |
| 238 | CK:12 | `RPI-TASK-SCHEMA` | C:RPI-TASK-SCHEMA | CHECKER `RPI-TASK-SCHEMA` | yes, CHECKER:13 |
| 239 | CK:16 | `RPI-SCAFFOLD-FILES` | C:RPI-SCAFFOLD-FILES | CHECKER `RPI-SCAFFOLD-FILES` | yes, CHECKER:18 |
| 240 | CK:17 | `RPI-HOOK-EXECUTABLE` | C:RPI-HOOK-EXECUTABLE | CHECKER `RPI-HOOK-EXECUTABLE` | yes, CHECKER:19 |
| 241 | CK:18 | `RPI-SKILL-FRONTMATTER` | C:RPI-SKILL-FRONTMATTER | CHECKER `RPI-SKILL-FRONTMATTER` | yes, CHECKER:20 |
| 242 | CK:19 | `RPI-SKILL-NAME` | C:RPI-SKILL-NAME | CHECKER `RPI-SKILL-NAME` | yes, CHECKER:21 |
| 243 | CK:20 | `RPI-SKILL-DESCRIPTION` | C:RPI-SKILL-DESCRIPTION | CHECKER `RPI-SKILL-DESCRIPTION` | yes, CHECKER:22 |
| 244 | CK:21 | Note: project-owned skills are not validated. | C:RPI-SKILL-FRONTMATTER | CHECKER note | yes, CHECKER:23 |
| 245 | CK:22 | Note: the template `task.yaml` is checked only for syntax and schema; placeholders allowed. | C:RPI-PLACEHOLDER | CHECKER note | yes, CHECKER:24 |
| 246 | CK:26 | `RPI-TASK-STATE-FILE` | C:RPI-TASK-STATE-FILE | CHECKER `RPI-TASK-STATE-FILE` | yes, CHECKER:28 |
| 247 | CK:27 | `RPI-TASK-FOLDER-NAME` | C:RPI-TASK-FOLDER-NAME | CHECKER `RPI-TASK-FOLDER-NAME` | yes, CHECKER:29 |
| 248 | CK:28 | `RPI-TASK-ID` | C:RPI-TASK-ID | CHECKER `RPI-TASK-ID` | yes, CHECKER:30 |
| 249 | CK:29 | `RPI-MD-FRONTMATTER` | C:RPI-MD-FRONTMATTER | CHECKER `RPI-MD-FRONTMATTER` | yes, CHECKER:31 |
| 250 | CK:30 | `RPI-PLACEHOLDER` | C:RPI-PLACEHOLDER | CHECKER `RPI-PLACEHOLDER` | yes, CHECKER:32 |
| 251 | CK:34 | `RPI-TYPE` | C:RPI-TYPE | CHECKER `RPI-TYPE` | yes, CHECKER:36 |
| 252 | CK:35 | `RPI-LIFECYCLE` | C:RPI-LIFECYCLE | CHECKER `RPI-LIFECYCLE` | yes, CHECKER:37 |
| 253 | CK:36 | `RPI-DATES` | C:RPI-DATES | CHECKER `RPI-DATES` | yes, CHECKER:38 |
| 254 | CK:37 | `RPI-BRANCHES` | C:RPI-BRANCHES | CHECKER `RPI-BRANCHES` | yes, CHECKER:39 |
| 255 | CK:41 | `RPI-APPROVAL-REQUIRED` | C:RPI-APPROVAL-REQUIRED | CHECKER `RPI-APPROVAL-REQUIRED` | yes, CHECKER:43 |
| 256 | CK:42 | `RPI-DRAFT-UNAPPROVED` | C:RPI-DRAFT-UNAPPROVED | CHECKER `RPI-DRAFT-UNAPPROVED` | yes, CHECKER:44 |
| 257 | CK:43 | `RPI-APPROVER-FORMAT` | C:RPI-APPROVER-FORMAT | CHECKER `RPI-APPROVER-FORMAT` | yes, CHECKER:45 |
| 258 | CK:47 | `RPI-ATTRIBUTION-COMPLETED` | C:RPI-ATTRIBUTION-COMPLETED | CHECKER `RPI-ATTRIBUTION-COMPLETED` | yes, CHECKER:49 |
| 259 | CK:48 | `RPI-ATTRIBUTION-PENDING` | C:RPI-ATTRIBUTION-PENDING | CHECKER `RPI-ATTRIBUTION-PENDING` | yes, CHECKER:50 |
| 260 | CK:49 | Note: the current phase's attribution may be blank or filled. | C:RPI-ATTRIBUTION-COMPLETED | CHECKER note | yes, CHECKER:51 |
| 261 | CK:50 | Note: implement attribution names the last implementing session; the log lines are the complete record. | C:RPI-REPORT-IMPLEMENTED-BY | CHECKER note | yes, CHECKER:52 |
| 262 | CK:54 | `RPI-PLAN-REVIEW-PAIR` | C:RPI-PLAN-REVIEW-PAIR | CHECKER `RPI-PLAN-REVIEW-PAIR` | yes, CHECKER:56 |
| 263 | CK:55 | `RPI-PLAN-REVIEW-PHASE` | C:RPI-PLAN-REVIEW-PHASE | CHECKER `RPI-PLAN-REVIEW-PHASE` | yes, CHECKER:57 |
| 264 | CK:59 | `RPI-SKIP-TRIVIAL` | C:RPI-SKIP-TRIVIAL | CHECKER `RPI-SKIP-TRIVIAL` | yes, CHECKER:61 |
| 265 | CK:60 | `RPI-SKIP-RESEARCH-PHASE` | C:RPI-SKIP-RESEARCH-PHASE | CHECKER `RPI-SKIP-RESEARCH-PHASE` | yes, CHECKER:62 |
| 266 | CK:61 | `RPI-SKIP-RESEARCH-LINE` | C:RPI-SKIP-RESEARCH-LINE | CHECKER `RPI-SKIP-RESEARCH-LINE` | yes, CHECKER:63 |
| 267 | CK:65 | `RPI-DOC-RESEARCH` | C:RPI-DOC-RESEARCH | CHECKER `RPI-DOC-RESEARCH` | yes, CHECKER:67 |
| 268 | CK:66 | `RPI-DOC-PLAN` | C:RPI-DOC-PLAN | CHECKER `RPI-DOC-PLAN` | yes, CHECKER:68 |
| 269 | CK:67 | `RPI-DOC-LOG` | C:RPI-DOC-LOG | CHECKER `RPI-DOC-LOG` | yes, CHECKER:69 |
| 270 | CK:68 | `RPI-DOC-VERIFY` | C:RPI-DOC-VERIFY | CHECKER `RPI-DOC-VERIFY` | yes, CHECKER:70 |
| 271 | CK:69 | `RPI-VERIFY-PHASE-ONLY` | C:RPI-VERIFY-PHASE-ONLY | CHECKER `RPI-VERIFY-PHASE-ONLY` | yes, CHECKER:71 |
| 272 | CK:70 | `RPI-VERIFY-SKIP-EXCLUSIVE` | C:RPI-VERIFY-SKIP-EXCLUSIVE | CHECKER `RPI-VERIFY-SKIP-EXCLUSIVE` | yes, CHECKER:72 |
| 273 | CK:71 | `RPI-VERIFY-NEEDS-PLAN` | C:RPI-VERIFY-NEEDS-PLAN | CHECKER `RPI-VERIFY-NEEDS-PLAN` | yes, CHECKER:73 |
| 274 | CK:75 | `RPI-AC-FORMAT` | C:RPI-AC-FORMAT | CHECKER `RPI-AC-FORMAT` | yes, CHECKER:77 |
| 275 | CK:76 | `RPI-AC-UNIQUE` | C:RPI-AC-UNIQUE | CHECKER `RPI-AC-UNIQUE` | yes, CHECKER:78 |
| 276 | CK:77 | `RPI-AC-REQUIRED` | C:RPI-AC-REQUIRED | CHECKER `RPI-AC-REQUIRED` | yes, CHECKER:79 |
| 277 | CK:78 | Note: IDs are never reused after approval; the checker cannot see history. | C:RPI-AC-UNIQUE | CHECKER note | yes, CHECKER:80 |
| 278 | CK:82 | `RPI-REPORT-IMPLEMENTED-BY` | C:RPI-REPORT-IMPLEMENTED-BY | CHECKER `RPI-REPORT-IMPLEMENTED-BY` | yes, CHECKER:84 |
| 279 | CK:83 | `RPI-REPORT-TABLE` | C:RPI-REPORT-TABLE | CHECKER `RPI-REPORT-TABLE` | yes, CHECKER:85 |
| 280 | CK:84 | `RPI-REPORT-ROW` | C:RPI-REPORT-ROW | CHECKER `RPI-REPORT-ROW` | yes, CHECKER:86 |
| 281 | CK:85 | `RPI-REPORT-COVERAGE` | C:RPI-REPORT-COVERAGE | CHECKER `RPI-REPORT-COVERAGE` | yes, CHECKER:87 |
| 282 | CK:86 | `RPI-REPORT-VERDICT` | C:RPI-REPORT-VERDICT | CHECKER `RPI-REPORT-VERDICT` | yes, CHECKER:88 |
| 283 | CK:87 | Note: the `Overall verdict:` value is not checked. | C:RPI-REPORT-VERDICT | CHECKER note | yes, CHECKER:89 |
| 284 | CK:88 | `RPI-VERIFIED-PASS` | C:RPI-VERIFIED-PASS | CHECKER `RPI-VERIFIED-PASS` | yes, CHECKER:90 |
| 285 | CK:92 | `RPI-SPIKE-REPORT` | C:RPI-SPIKE-REPORT | CHECKER `RPI-SPIKE-REPORT` | yes, CHECKER:94 |
| 286 | CK:93 | `RPI-SPIKE-PROTOTYPE` | C:RPI-SPIKE-PROTOTYPE | CHECKER `RPI-SPIKE-PROTOTYPE` | yes, CHECKER:95 |
| 287 | CK:97 | `RPI-EPIC-CHILD-FORMAT` | C:RPI-EPIC-CHILD-FORMAT | CHECKER `RPI-EPIC-CHILD-FORMAT` | yes, CHECKER:99 |
| 288 | CK:98 | `RPI-EPIC-CHILD-UNIQUE` | C:RPI-EPIC-CHILD-UNIQUE | CHECKER `RPI-EPIC-CHILD-UNIQUE` | yes, CHECKER:100 |
| 289 | CK:99 | `RPI-EPIC-CHILD-REQUIRED` | C:RPI-EPIC-CHILD-REQUIRED | CHECKER `RPI-EPIC-CHILD-REQUIRED` | yes, CHECKER:101 |
| 290 | CK:100 | `RPI-EPIC-CHILD-VERIFIED` | C:RPI-EPIC-CHILD-VERIFIED | CHECKER `RPI-EPIC-CHILD-VERIFIED` | yes, CHECKER:102 |
| 291 | SR:3 | The project uses RPI; read `AGENTS.md` and `WORKFLOW.md` before starting. | G:files | seed README | yes, seed README:3 |
| 292 | SR:7 | Task state under `docs/tasks/<id>/`, `task.yaml` the only structured state, prose Markdown. | G:files | duplicate of 2, 13 | yes, W:7 |
| 293 | SR:9-12 | The four phases and their `phase` / `status`. | C:RPI-LIFECYCLE | duplicate of 28-42 | yes, W:36 |
| 294 | SR:14 | `verified` is final; merging completes the task. | G:merge | duplicate of 43 | yes, W:30 |
| 295 | SR:16 | Merge strategies, files after merge, informative hashes. | G:merge | duplicate of 45-47 | yes, W:29 |
| 296 | SR:20 | Task ID format, random suffix, no registry. | G:files | duplicate of 7, 9 | yes, W:67 |
| 297 | SR:22 | Version 0.2.0 migrates schema-1 task states to schema 2. | C:RPI-TASK-SCHEMA | DEVELOPMENT ("Upgrading a project") | yes, DEVELOPMENT:105 |
| 298 | SR:28 | Framework-owned paths. | G:files | duplicate of 86 | yes, W:32 |
| 299 | SR:29 | Project-owned paths. | G:files | duplicate of 87 | yes, SETUP:31 |
| 300 | SR:30 | Seeds are copied on fresh install only; the export list is not permission to overwrite. | G:files | duplicate of 90 | yes, SETUP:33 |
| 301 | SR:34 | Run `sh scripts/check.sh` before finishing a phase or opening a PR, with the adoption exception. | G:files | duplicate of 71, 73 | yes, W:25 |
| 302 | SR:34 | `scripts/check.sh` runs `rpi-check.sh` then the project checks; add project commands there. | G:files | SETUP "Ownership and upgrades" | yes, SETUP:32 |
| 303 | SR:36-40 | Enable the `pre-push` hook and what it blocks. | G:base | duplicate of 74, 75 | yes, SETUP:18 |
| 304 | SR:42 | Host enforcement is optional; CI may run `sh scripts/check.sh`. | G:base | SETUP "Git hooks" | yes, SETUP:27 |
