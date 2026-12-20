# Research: Define and enforce spike and epic profiles

## Question

This is a dedicated workflow task to define and enforce two existing task profiles:

- `spike`: research or a report as the deliverable, with at most a disposable prototype.
- `epic`: a plan split into child tasks, each with its own branch, pull request, and Verify phase.

What does the repository currently say and enforce for `type`, `spike`, and `epic`, what constraints govern adding enforcement (schema, flat parser, offline checker, rule IDs, upgrade path, and doc budgets), and which design decisions must the human settle before planning?

## Findings

### Ownership

- All files involved in defining and enforcing profiles are framework-owned (`.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, and `scripts/test-rpi-check.sh`), per `.agents/rpi/WORKFLOW.md:144` and `.agents/rpi/export-paths.txt:1-8`.
- This is explicitly requested as a dedicated workflow task, satisfying `.agents/rpi/WORKFLOW.md:142`.
- Kit-only release/upgrade files (`scripts/upgrade.sh`, `scripts/test-upgrade.sh`, `README.md`, `docs/DEVELOPMENT.md`) are only needed if `schema` or `.agents/rpi/VERSION` changes (`docs/DEVELOPMENT.md:63,73`).

### Current `spike` and `epic` behavior

- `type` is already a closed set `change | trivial | spike | epic`:
  - `scripts/rpi-check.sh:362-365` validates `t_type` under `RPI-TYPE`.
  - `.agents/rpi/CHECKER.md:33` explicitly documents: "Only `trivial` may skip a phase; no behavior is specific to `spike` or `epic`."
  - `scripts/rpi-check.sh:417-428` enforces `RPI-SKIP-TRIVIAL` so only `trivial` may populate `research_skipped_reason` or `verify_skipped_reason`.
- No other file in `.agents/` or `scripts/` defines behavior for `spike` or `epic`. `WORKFLOW.md` does not explain any of the four profiles beyond `trivial` skips (`.agents/rpi/WORKFLOW.md:65`).
- The original workflow task recorded that `spike` and `epic` were deferred placeholders (`docs/tasks/20261220-workflow-rules/research.md:264` and `docs/tasks/20261220-workflow-rules/plan.md:20`).
- Existing checker tests assume `spike` and `epic` behave identically to `change`:
  - `scripts/test-rpi-check.sh:348-352` sets `type` to each of `change`, `trivial`, `spike`, and `epic` on the `verify/verified` baseline fixture and expects exit 0 (`profile-spike`, `profile-epic`).
  - `scripts/test-rpi-check.sh:353-357` checks invalid types (`feat`, blank).
  - `scripts/test-rpi-check.sh:358-367` confirms `spike` and `epic` fail `RPI-SKIP-TRIVIAL` for both skip reasons.
- All 11 real task folders currently on `main` use `type: "change"`, `schema: "2"`, `phase: "verify"`, and `status: "verified"`.

### State syntax, schema, and upgrade machinery

- `task.yaml` is the only structured task state, and Markdown files must have no YAML frontmatter (`.agents/rpi/WORKFLOW.md:28`, `scripts/rpi-check.sh:304-311`).
- The flat subset parser (`scripts/rpi-check.sh:44-125`) supports only single-line top-level `key: "value"` pairs. Block lists, flow lists, inline maps, nesting, multiline values, anchors, aliases, escapes, and inline comments are rejected (`.agents/rpi/WORKFLOW.md:30-37`). This means a variable-length list of child task IDs cannot live as a YAML list in `task.yaml` without changing the flat subset syntax (a major design change) or encoding it in a flat string or in Markdown prose (`plan.md`).
- Schema `"2"` is currently active (`.agents/rpi/task-schemas.txt:1-2` lists `1` and `2`; `scripts/rpi-check.sh:258` defines the 23 keys in `TASK_KEYS`; `docs/tasks/_template/task.yaml:1-25` has all 23 keys).
- Kit version is `0.2.0` (`.agents/rpi/VERSION:1`).
- Adding or renaming any key in `task.yaml` requires a new schema version (schema `"3"`), updating `.agents/rpi/task-schemas.txt`, `scripts/rpi-check.sh`, `docs/tasks/_template/task.yaml`, migrating all real tasks in `docs/tasks/*/task.yaml`, bumping `.agents/rpi/VERSION`, and adding staged migration logic to `scripts/upgrade.sh` (following `docs/DEVELOPMENT.md:73` and the precedent in `docs/tasks/20261220-independent-plan-review/plan.md:13-16`).
- `scripts/upgrade.sh:176-199` currently migrates schema `"1"` to schema `"2"`. Any schema `"3"` migration would also need to handle schema `"1"` and `"2"` targets cleanly.
- Minor doc drift observed: `.agents/rpi/WORKFLOW.md:39` still has the heading `### Schema "1" keys (21 required)` even though line 45 lists `plan_review_tool` and `plan_review_model` (23 keys total in schema `"2"`).

### Checker scope and rule ID contract

- `scripts/rpi-check.sh` is strictly offline and POSIX `sh` + standard utilities only (`scripts/rpi-check.sh:1-13`, `.agents/rpi/CHECKER.md:3`).
- `.agents/rpi/CHECKER.md:3` states: "The checker enforces exactly the rules in this reference, offline. It does not check branch names, PR readiness, merges, or the truth of evidence."
- Because `scripts/rpi-check.sh` runs offline against `[ROOT]` (and in `scripts/test-rpi-check.sh` against temporary directories that are not git repos), cross-file checks inside `docs/tasks/` are possible, whereas inspecting git history, branches, open/merged PRs, or diff contents is outside the current offline checker model.
- Existing lifecycle rules (`scripts/rpi-check.sh:367-499`):
  - `RPI-LIFECYCLE`: only `research/draft`, `plan/draft`, `implement/approved`, `verify/approved`, and `verify/verified` are valid pairs.
  - `RPI-APPROVAL-REQUIRED` / `RPI-DRAFT-UNAPPROVED`: `approved_by`, `approved_at`, and `pull_request` are required once `status` is `approved` or `verified`.
  - `RPI-ATTRIBUTION-COMPLETED` / `RPI-ATTRIBUTION-PENDING`: phases are strictly ordered `research`, `plan`, `implement`, `verify`; prior non-skipped phases need attribution, later or skipped phases must be blank.
  - `RPI-DOC-RESEARCH`, `RPI-DOC-PLAN`, `RPI-DOC-LOG`, `RPI-DOC-VERIFY`, `RPI-VERIFY-PHASE-ONLY`, `RPI-VERIFY-SKIP-EXCLUSIVE`, `RPI-VERIFY-NEEDS-PLAN`.
  - `RPI-AC-FORMAT`, `RPI-AC-UNIQUE`, `RPI-AC-REQUIRED`: canonical `- AC-N: <text>` lines under `## Acceptance criteria`.
  - `RPI-REPORT-IMPLEMENTED-BY`, `RPI-REPORT-TABLE`, `RPI-REPORT-ROW`, `RPI-REPORT-COVERAGE`, `RPI-REPORT-VERDICT`, `RPI-VERIFIED-PASS`.
- Rule ID coverage contract (`.agents/rpi/CHECKER.md:5`, `docs/DEVELOPMENT.md:45-53`, `scripts/test-rpi-check.sh:793-822`):
  - Every `RPI-...` token anywhere in `scripts/rpi-check.sh` (including comments) is treated as an enforced rule ID.
  - Every enforced ID must start a bullet in `.agents/rpi/CHECKER.md` in backticks and have at least one passing (`run_case 0`) and one failing (`run_case 1`) test case in `scripts/test-rpi-check.sh` matching under both `sh` and `dash`.
  - IDs are never renamed or reused; retired IDs move to the retired list in `.agents/rpi/CHECKER.md:7`.

### No task registry and ID rules

- `.agents/rpi/WORKFLOW.md:22` prohibits a task registry and sequential ID derivation from other tasks.
- Task folders must match `YYYYMMDD-slug` (`scripts/rpi-check.sh:334-337`, `RPI-TASK-FOLDER-NAME`).
- `task_branch` is not validated against `id` (`scripts/rpi-check.sh:407-408`, `.agents/rpi/CHECKER.md:36`).

### Document line budgets (guidance only)

Current physical line counts (`wc -l`) versus the guidance in `.agents/rpi/WORKFLOW.md:55` (160 lines for `WORKFLOW.md`, 80 lines for each `rpi-*/SKILL.md`):

- `.agents/rpi/WORKFLOW.md`: 147 lines (13 lines of headroom).
- `.agents/skills/rpi-research/SKILL.md`: 35 lines (45 lines of headroom).
- `.agents/skills/rpi-plan/SKILL.md`: 71 lines (9 lines of headroom).
- `.agents/skills/rpi-implement/SKILL.md`: 40 lines (40 lines of headroom).
- `.agents/skills/rpi-verify/SKILL.md`: 62 lines (18 lines of headroom).
- `.agents/rpi/CHECKER.md`: 87 lines (no line budget specified).

Because `WORKFLOW.md` and `rpi-plan/SKILL.md` are close to their guidance budgets, profile-specific rules should stay concise in `WORKFLOW.md` and `rpi-plan/SKILL.md`, with detailed checker rules in `CHECKER.md`.

### Existing test entry points

- `docs/DEVELOPMENT.md:28-39` lists eight checks to run under both `sh` and `dash`: `check.sh`, `test-rpi-check.sh`, `test-install.sh`, and `test-upgrade.sh`.
- `.agents/rpi/hooks/pre-push:1-60` blocks direct pushes to the resolved remote base branch and runs `sh "$ROOT/scripts/check.sh"` on all other pushes.

## Overlapping work

- Open pull requests (`gh pr list --state open --json number,title,headRefName,files`): `none` (returned `[]`).
- Remote branches (`git branch -a`): only `main` and `origin/main` (plus this task branch once pushed).
- Other open task folders on `main`: `none` (all 11 existing `docs/tasks/*/task.yaml` files are at `phase: "verify"` / `status: "verified"`).

## Open questions

Decisions needed from the human before writing `plan.md`:

1. **Schema `"2"` vs schema `"3"` (and kit version bump):**
   - Should `spike` and `epic` enforcement stay within schema `"2"` (relying on `type: "spike"` / `type: "epic"` plus structured Markdown sections/artifacts inside `docs/tasks/<id>/`), avoiding a schema bump and migration?
   - Or should we introduce schema `"3"` (e.g., adding a flat key like `parent_task` / `epic_id` on child tasks, bumping `.agents/rpi/VERSION` to `0.3.0`, and extending `scripts/upgrade.sh` to migrate schema `"1"` and `"2"` tasks)?
2. **`spike` deliverable and lifecycle:**
   - Does a `spike` follow the standard `research → plan → implement → verify` lifecycle (where `implement` writes the report/findings deliverable and any disposable prototype, and `verify` checks the report ACs), or should `spike` use a different lifecycle or dedicated deliverable file (e.g., `report.md` or `## Deliverable` / `## Findings` in `research.md`)?
   - Should `spike` remain unable to skip `research` or `verify` (keeping `trivial` as the only skip profile)?
3. **`spike` "at most a disposable prototype" enforcement:**
   - Since `scripts/rpi-check.sh` runs offline without inspecting git diffs (`.agents/rpi/CHECKER.md:3`), how strict should automated enforcement be? Options:
     - (a) Structural + process: require a declared deliverable/prototype disposition section in `plan.md` (and/or `verify.md`) and document in `WORKFLOW.md` / skills that a spike merges only the report (or keeps any prototype isolated under a disposable path such as `docs/tasks/<id>/prototype/` or discarded before PR ready) — enforced via Verify checklist and optional offline checker check on `plan.md`/`verify.md` structure.
     - (b) Strict path check (requires git diff awareness or a separate check outside the offline checker): fail if a `spike` branch modifies files outside `docs/tasks/<id>/` (and optionally a prototype directory). This would expand the checker beyond its current offline non-git contract.
4. **`epic` decomposition and child-task linking:**
   - How should an `epic` list its child tasks so the offline checker can enforce it without introducing a YAML list (forbidden by the flat parser) or a task registry (forbidden by `WORKFLOW.md:22`)?
     - Option A: a dedicated `## Child tasks` section in the epic's `plan.md` with strict line format (e.g., `- <YYYYMMDD-slug>: <summary>` or `- Child: <id> ...`) parsed like `## Acceptance criteria`.
     - Option B: schema `"3"` adding a flat `parent_task: ""` (or `epic: ""`) field to child `task.yaml` files, with or without the epic's `## Child tasks` section.
   - May an `epic` list a child task ID whose folder does not yet exist on disk (because children are created on their own branches after the epic plan is approved), or must every child folder exist before the epic advances past `plan` / `draft`?
   - Can an `epic` reach `verify` / `verified` once its plan and child task folders are created/linked, or only after every listed child task has `status: "verified"` in its own `task.yaml` (and its own `task_branch` and `pull_request` recorded)?
   - Should nested epics (a child task whose own `type` is `"epic"`) be allowed or rejected?
   - Should an `epic` have an `implement` phase (to create/coordinate children) or skip/repurpose `implement`? Note that skipping `implement` would change `RPI-LIFECYCLE` / `RPI-ATTRIBUTION-COMPLETED` / `RPI-SKIP-TRIVIAL`.
5. **Existing `type` test cases and `WORKFLOW.md:39` drift:**
   - Confirm updating `profile-spike` / `profile-epic` in `scripts/test-rpi-check.sh:348-352` to satisfy the new rules (keeping `spike`/`epic` skip-rejection cases at lines 358-367).
   - Should this task also fix the stale `### Schema "1" keys (21 required)` heading in `.agents/rpi/WORKFLOW.md:39` (if we edit `WORKFLOW.md`), or leave unrelated text untouched?
