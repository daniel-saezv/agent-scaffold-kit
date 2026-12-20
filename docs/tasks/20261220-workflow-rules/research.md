---
status: done
task: 20261220-workflow-rules
phase: research
tool: copilot-cli
model: gemini-helium
updated: 2026-12-20
---

# Research: workflow rules, template hygiene, and checker hardening

## Question

What is the current behaviour of each requested adjustment (sections A–E, items 1–20), what options exist for template history hygiene (item 9) and parallel task-number collisions (item 10), and what conflicts exist with tasks `0001-bootstrap` and `0002-review-frontmatter`?

## Findings

### Baseline environment

- Remote `origin` points to `https://github.com/daniel-saezv/agent-scaffold-kit`. `refs/remotes/origin/HEAD` is unset locally; `git ls-remote --symref origin HEAD` resolves the default branch to `main` (`e58ce90fa5324ddbfbbe1f5c4302c3213d248a6d`).
- Both `sh` and `dash` (`/usr/bin/dash`) are installed, along with `gh` (`/usr/bin/gh`). `shellcheck` is not installed in `PATH`.
- Baseline `sh scripts/check.sh` and `dash scripts/check.sh` both print `OK` and exit `0`.
- Current line counts: `AGENTS.md` is 62 lines (budget: `<= 80`), `README.md` is 19 lines, `scripts/check.sh` is 251 lines.

### Current behaviour by item

#### A. Workflow rules (`AGENTS.md` + skills)

1. **Approval gate**: `AGENTS.md:33-35` requires `status: approved` before implementation, and `AGENTS.md:37-39` tells non-interactive runs to leave `plan.md` at `status: draft` and stop. Neither requires stopping unconditionally after writing a plan, nor requires explicit human approval referring to that plan in the current session, nor defines `approved_by`/`approved_at`, nor requires quoting the approval message in `log.md`. `rpi-plan/SKILL.md:21` says "stop and wait for human approval" without the explicit-reference rule. `rpi-implement/SKILL.md:15` checks only for `status: approved`.
2. **Invalidating approval on content edits**: Not documented anywhere in `AGENTS.md` or `.agents/skills/`.
3. **Defect loop**: Not documented anywhere in `AGENTS.md`, `.agents/skills/`, or `README.md`.
4. **Definition of done vs. status values**: `AGENTS.md:9` defines `scripts/check.sh` as the definition of "done". `rpi-implement/SKILL.md:19,24-25,32` tells agents to set both `log.md` and `plan.md` to `status: done` immediately when checks pass, with no pull-request merge gate.
5. **Plan-wrong halt in `rpi-implement`**: `rpi-implement/SKILL.md:17` only tells agents to record deviations in `log.md` with rationale; it does not stop implementation, revert `plan.md` to `draft`, or add an amendment when the plan is wrong or scope changes.
6. **Skipping research**: `rpi-plan/SKILL.md:10` says "(with `status: done` when research is applicable)". Nothing restricts skipping to trivial tasks or requires `"Research: skipped"` with a reason in `plan.md`.
7. **Duplication between `AGENTS.md` and skills**:
   - Plan-mode rule is repeated verbatim in `AGENTS.md:29-31` and `rpi-plan/SKILL.md:19`.
   - Approval-gate check is repeated in `AGENTS.md:33-35` and `rpi-implement/SKILL.md:15`.
   - Six-key frontmatter list is repeated in `AGENTS.md:43-60`, `rpi-research/SKILL.md:17,23`, `rpi-plan/SKILL.md:20,25`, and `rpi-implement/SKILL.md:24`.
   - Fixing files rather than loosening `scripts/check.sh` is repeated in `AGENTS.md:9` and `rpi-implement/SKILL.md:18`.

#### B. Templates

8. **`docs/tasks/_template/plan.md`**: Lines `1-7` have only the six basic frontmatter keys (no `approved_by` or `approved_at`), and lines `9-20` have `Goal`, `Files`, `Acceptance criteria`, `Risks`, and `Out of scope` (no `## Amendments` section).

#### C. Template hygiene

9. **Task history in template repo**: `docs/tasks/` currently contains `_template/`, `0001-bootstrap/`, `0002-review-frontmatter/`, and now `0003-workflow-rules/`. `README.md:7` instructs users to click **Use this template** or clone and remove `.git`, which copies all existing `000*` task folders into the new project. `AGENTS.md:62` says to copy `_template/` using the next sequential 4-digit number, and `scripts/check.sh:211-223` checks every `*.md` file under `docs/tasks/`.
10. **Parallel task-number collisions**: `AGENTS.md:62` and `README.md:11` say only to use the next sequential 4-digit number. There is no rule for two parallel branches/PRs selecting the same `NNNN` number.

#### D. `scripts/check.sh`

11. **YAML escape decoder**: `scripts/check.sh:41-103` implements a full double-quoted escape decoder (`\x`, `\u`, `\U`, `\a`, `\b`, `\t`, `\n`, `\N`, `\_`, `\L`, `\P`, etc.) and single-quoted `''` escaping (`scripts/check.sh:59-63`). It accepts `status: "draft"`, `status: 'draft'`, and `status: draft # comment`, and rejects trailing garbage after closing quotes (`scripts/check.sh:64-65`).
12. **Missing syntax rejections and BOM**:
    - `scripts/check.sh:107-108` uses `index(line, key ":") == 1` and passes `substr(line, length(key) + 2)` to `scalar()`, so `status:draft` (no space after `:`) is silently accepted as `draft`.
    - `scripts/check.sh:111-112` exits on the first matching key, so duplicate keys are silently ignored.
    - `scalar()` at `scripts/check.sh:47-54` does not reject block scalars (`>`, `|`, `>-`, `|+`, etc.) — `status: |` is treated as the plain string `|`.
    - `extract_frontmatter()` at `scripts/check.sh:22-26` checks `$0 != "---"` on `NR == 1` without stripping a leading UTF-8 BOM (`\xef\xbb\xbf`), so a BOM-prefixed file fails as missing frontmatter.
13. **Outside `_template/` validations**: `check_artifact()` (`scripts/check.sh:121-152`) validates only that all six keys exist and are non-empty and that `status` ∈ `{draft, approved, done}` (`scripts/check.sh:141-148`). It does not validate `phase` enum or filename match, `updated` ISO date format, `task` matching the folder name, or remaining template placeholders (`<tool>`, `<model>`, `NNNN-slug`, `YYYY-MM-DD`).
14. **Cross-file coherence**: `scripts/check.sh:211-220` checks each file independently inside a loop. There are no checks for:
    - `approved_by` and `approved_at` on `approved`/`done` `plan.md`;
    - `log.md` `status: done` requiring `plan.md` `status: done`;
    - `plan.md` `status: approved|done` requiring `research.md` `status: done` (when `research.md` exists) unless the plan states research was skipped.
15. **POSIX `sh` / `dash` and failure accumulation**: `scripts/check.sh:1-2` uses `#!/bin/sh` and `set -eu` with no external dependencies beyond standard POSIX utilities (`awk`, `find`, `sort`, `basename`, `dirname`, `printf`). Failures are accumulated via `fail()` (`scripts/check.sh:7-10`) and `loop_bad` (`scripts/check.sh:213-218`, `228-233`) before exiting at `scripts/check.sh:246-249`.

#### E. Delivery rules

16–20. **Branching and PR delivery**: None of `AGENTS.md`, `README.md`, or `.agents/skills/` mention branches, base-branch resolution from the remote, one branch per task, pull requests, PR description contents, or stopping when push/PR creation is unavailable.

### Options and recommendation for item 9 (template history hygiene)

- **Option 1 — Remove `docs/tasks/000*` from the default branch (`main`) and rely on git history / merged PRs (Recommended)**:
  - Keep only `docs/tasks/_template/` inside `docs/tasks/` on `main`.
  - GitHub **Use this template** gives downstream projects zero inherited task history and starts cleanly at `0001`.
  - `rpi-kit`'s own task history (`0001`–`0003`) remains preserved in git commits, closed/merged PRs, and (optionally) a tag.
  - `AGENTS.md` and `README.md` document that `rpi-kit` itself tracks workflow tasks on task branches/PRs and keeps `docs/tasks/` clean on the default branch (removing finished `000*` folders before or after merge — note: removing in a cleanup commit on a task's PR vs. keeping on the branch until review finishes; during review of task `0003`, `0003-workflow-rules/` stays in the PR so reviewers see it, and `0001`/`0002` are removed in task `0003`).
  - Trade-off: `0001`–`0003` are no longer browsable as files on `main` (only via git history/PRs). Note: to also keep `0003` out of `main` once merged, a tiny cleanup PR or pre-merge commit after review approval can remove `docs/tasks/0003-workflow-rules/` — documented as part of the template-repo rule.
- **Option 2 — Move `rpi-kit`'s tasks to a separate directory (e.g. `meta/tasks/`)**:
  - `docs/tasks/` stays clean on `main` so downstream tasks start at `0001`, and `rpi-kit`'s artifacts remain readable files.
  - Trade-off: Projects created via **Use this template** *still inherit* `meta/tasks/` and have to delete it manually. Also requires deciding whether `scripts/check.sh` validates `meta/tasks/`.
- **Option 3 — Document a post-clone cleanup step in `README.md` (e.g. `rm -rf docs/tasks/[0-9][0-9][0-9][0-9]-*`)**:
  - Keeps all files on `main` and preserves dogfooding artifacts in place.
  - Trade-off: Projects created via **Use this template** inherit `0001`–`0003` until a human remembers to run the cleanup command; fails the strict requirement that new projects must not inherit `rpi-kit`'s task history.

**Recommendation**: Option 1, because it is the only option where GitHub **Use this template** delivers a clean `docs/tasks/` with no inherited task history and no manual cleanup step. For `0001` and `0002`, task `0003` removes them from `docs/tasks/` on `main` (they remain in git history and PRs). `0003-workflow-rules/` itself stays on this PR branch for review and can be removed in a final cleanup commit/PR once reviewed, keeping the rule explicit in `AGENTS.md` and `README.md`.

### Options and recommendation for item 10 (task-number collisions)

- **Option 1 — Rebase and renumber on collision (Recommended)**:
  - Always pick the next sequential 4-digit number from the up-to-date base branch when starting a task.
  - If two parallel PRs choose the same `NNNN` number, the first PR merged keeps the number; the second PR rebases onto the updated base branch and renames its `docs/tasks/<NNNN-slug>/` folder and `task:` frontmatter field to the next free 4-digit number before merging.
  - Simple, human-readable, zero extra tooling or state files.
- **Option 2 — Date/timestamp or random-hash task IDs (e.g. `20261220-a1b2-slug`)**:
  - Virtually eliminates collisions without rebasing.
  - Trade-off: Breaks the existing 4-digit sequential `NNNN-slug` convention across `AGENTS.md`, `README.md`, templates, and existing tasks.
- **Option 3 — Central reservation issue/file**:
  - Trade-off: Adds coordination overhead and a shared-file merge conflict hotspot.

**Recommendation**: Option 1 (first merged keeps the number; second rebases and renumbers).

### Conflicts with existing tasks `0001-bootstrap` and `0002-review-frontmatter`

- **`docs/tasks/0001-bootstrap/`**:
  - `plan.md:2` has `status: done` with no `approved_by` or `approved_at` → **conflicts** with new rule 14.
  - `research.md` is absent and `plan.md` does not contain `Research: skipped` → coherent with rule 14 (which checks `research.md` only when it exists), though older than rule 6.
  - `log.md:2` is `status: done`, coherent with `plan.md:2`.
  - No placeholders remain in `plan.md` or `log.md`.
- **`docs/tasks/0002-review-frontmatter/`**:
  - `plan.md:2` has `status: done` with no `approved_by` or `approved_at` → **conflicts** with new rule 14.
  - `research.md:2` is `status: done` and `log.md:2` is `status: done` → coherent with rule 14.
  - `research.md:5`, `plan.md:5`, and `log.md:5` use `model: unspecified` → **passes** if item 13 allows non-placeholder values such as `unknown`/`unspecified` (recommended), or fails if those are disallowed.
- **Resolution**: Under item 9 Option 1, `docs/tasks/0001-bootstrap/` and `docs/tasks/0002-review-frontmatter/` are removed from `docs/tasks/` (preserving them in git history/PRs), so no migration of old approval metadata is required. If Option 2 or 3 were chosen instead, both `0001-bootstrap/plan.md` and `0002-review-frontmatter/plan.md` would need backfilled `approved_by`/`approved_at` (with e.g. `unknown` or git history lookup) to pass `scripts/check.sh`.

## Open questions

- **Item 9 confirmation**: Does removing `0001-bootstrap/` and `0002-review-frontmatter/` in task `0003` (and noting in `README.md`/`AGENTS.md` that `rpi-kit` removes merged `000*` folders to keep the template clean) match your intent for Option 1, or do you prefer keeping them under a separate folder like `meta/tasks/`?
- **Item 13 (`tool`/`model` values)**: Proposed policy is to allow `unknown` and `unspecified` for `tool`/`model` and reject only literal template placeholders (`<tool>`, `<model>`, `NNNN-slug`, `YYYY-MM-DD`). Confirm during plan review.
- **Item 4 (`done` timing)**: Proposed mapping sets `plan.md` and `log.md` to `status: done` in the final commit on the PR branch *after* review and QA pass and right before merge (so nothing is ever committed directly to `main`). Confirm during plan review.

## Addendum (2026-12-20): structured `task.yaml` state and scope-change procedure

### Impact on existing findings and work items

1. **Markdown frontmatter → `docs/tasks/<NNNN-slug>/task.yaml` (new flat YAML subset)**:
   - Previously, `AGENTS.md:43-60`, all three templates (`docs/tasks/_template/{research,plan,log}.md`), and `scripts/check.sh:121-152` stored structured state in YAML frontmatter inside each `.md` file.
   - Under the scope change, `research.md`, `plan.md`, and `log.md` contain only prose (no frontmatter). All structured task state lives in one file per task: `docs/tasks/<NNNN-slug>/task.yaml`.
   - Flat YAML subset rules (no external dependencies):
     - One `key: "value"` per line (`^[a-z][a-z0-9_]*: "[^"\\]*"$`).
     - Every value is double-quoted with no escape sequences (`\` rejected inside quotes), no nesting, no lists, no anchors/aliases, no multi-line values, no trailing inline comments after a value.
     - Comment lines (`# ...`, optionally indented) and blank lines are allowed on their own lines.
     - UTF-8 BOM on line 1 is stripped before parsing.
     - Duplicate keys, missing space after colon, unquoted values, single-quoted values, block scalars (`>`, `|`), and trailing garbage are all rejected with clear error messages.
   - Minimum `task.yaml` fields (18 keys):
     - `schema` (`"1"`), `id`, `type`, `status`, `phase`
     - `research_tool`, `research_model`, `plan_tool`, `plan_model`, `implement_tool`, `implement_model`
     - `research_skipped_reason` (empty `""` unless research was skipped)
     - `approved_by`, `approved_at`
     - `base_branch`, `task_branch`, `pull_request`
     - `updated`

2. **Impact on `SKILL.md` files (Agent Skills standard)**:
   - All three skills keep YAML frontmatter (`name`, `description`) as required by the Agent Skills standard.
   - Currently `.agents/skills/rpi-research/SKILL.md:2-3` and `.agents/skills/rpi-plan/SKILL.md:2-3` have unquoted values; `.agents/skills/rpi-implement/SKILL.md:2` has unquoted `name` (line `3` `description` is already double-quoted).
   - Quoting all values in all three `SKILL.md` files lets `scripts/check.sh` share a single flat-subset parser between `task.yaml` and `SKILL.md` frontmatter — eliminating the previous quoted/single-quoted/inline-comment scalar parser (`scripts/check.sh:39-119`) entirely.

3. **Impact on `scripts/check.sh` (section D reworked)**:
   - Replaces `frontmatter_value()`'s escape/quote/comment logic (`scripts/check.sh:39-119`) with one strict `parse_flat_yaml()` validator shared by `task.yaml` and `SKILL.md` frontmatter.
   - `extract_frontmatter()` (`scripts/check.sh:19-37`) strips an optional leading UTF-8 BOM and is used only for `SKILL.md` (and to reject stray frontmatter in task `.md` files).
   - Task `.md` files (`research.md`, `plan.md`, `log.md`) must NOT start with `---` frontmatter.
   - `schema` must be present and equal to `"1"`; missing or unknown values fail.
   - Outside `_template/`:
     - `id` matches the task folder name (`<NNNN-slug>`).
     - `phase` ∈ `{research, plan, implement}`.
     - `status` ∈ `{draft, approved, in_review, done}`.
     - `updated` matches ISO date `YYYY-MM-DD` (and `approved_at` matches `YYYY-MM-DD` when non-empty).
     - No template placeholders remain (`<tool>`, `<model>`, `<name> (chat)`, `<type>`, `NNNN-slug`, `YYYY-MM-DD`, etc.). Non-placeholder values like `unknown` and `unspecified` remain allowed.
     - Required `.md` files exist for the current phase/status (e.g., `research.md` unless `research_skipped_reason` is non-empty; `plan.md` when `phase` is `plan` or `implement`; `log.md` when `phase` is `implement`).
     - Approval fields: when `status` is `approved`, `in_review`, or `done`, `approved_by` must be non-empty, and `approved_at` must be a valid ISO date — except for migrated pre-0003 tasks where `approved_by` is `"unrecorded (pre-0003)"` and `approved_at` may be `""`.
     - If `research_skipped_reason` is empty and `phase` is `plan` or `implement` (or `status` is `approved`/`in_review`/`done`), `research.md` must exist.
     - `pull_request` must be non-empty when `status` is `in_review` or `done` (except migrated tasks with `approved_by: "unrecorded (pre-0003)"` where no PR could be verified).

4. **Impact on templates (`docs/tasks/_template/`)**:
   - Add `docs/tasks/_template/task.yaml` with `schema: "1"` and double-quoted placeholder values.
   - Remove YAML frontmatter from `docs/tasks/_template/{research,plan,log}.md`.
   - `docs/tasks/_template/plan.md` gains `## Amendments` and uses stable acceptance-criteria IDs (`AC-1`, `AC-2`, …).

5. **Verifiable metadata for migrating `0001-bootstrap` and `0002-review-frontmatter`**:
   - From `gh pr list --state all --limit 10` and `git log --all --oneline -n 20`:
     - **`0001-bootstrap`**: PR `#1` (`rpi-kit-bootstrap-plan`, merged `2026-12-20T00:05:45Z`) and PR `#2` (`rpi-kit-bootstrap-implement`, merged `2026-12-20T08:42:53Z` into `main` at `e58ce90`). Verifiable values: `base_branch: "main"`, `task_branch: "rpi-kit-bootstrap-implement"`, `pull_request: "#2"`. No `research.md` exists (`research_tool: ""`, `research_model: ""`). `plan_tool: "copilot-cli"`, `plan_model: "claude-sonnet-5.5"`; `implement_tool: "copilot-cli"`, `implement_model: "gemini-helium"`; `updated: "2026-12-20"`; `approved_by: "unrecorded (pre-0003)"`; `approved_at: ""`.
     - **`0002-review-frontmatter`**: No branch or PR exists in git log or `gh pr list`. Verifiable values: `base_branch: ""`, `task_branch: ""`, `pull_request: ""`. `research_tool`/`research_model`, `plan_tool`/`plan_model`, and `implement_tool`/`implement_model` are `"copilot-coding-agent"` / `"unspecified"` (copied verbatim from its existing frontmatter). `updated: "2026-12-20"`; `approved_by: "unrecorded (pre-0003)"`; `approved_at: ""`.

6. **Impact on item 9 (template hygiene)**:
   - The earlier recommendation (delete `0001`/`0002` inside task `0003`) conflicts with the new instruction to migrate `0001` and `0002` in place during task `0003`.
   - Revised options for item 9:
     - **Option A (Recommended)**: Migrate `0001` and `0002` in `docs/tasks/` in task `0003` so the migration and checker exception are verified on real artifacts; then remove `0001`–`0003` in a separate post-0003 cleanup PR before publishing template releases (and document `rm -rf docs/tasks/[0-9][0-9][0-9][0-9]-*` in `README.md` for immediate clones).
     - **Option B**: After migrating `0001` and `0002`, move them out of `docs/tasks/` into a separate directory (e.g. `meta/tasks/`). Trade-off: downstream template users still inherit that folder.

7. **Scope-change procedure (new item)**:
   - Not previously documented in `AGENTS.md` or `.agents/skills/rpi-plan/SKILL.md`.
   - Putting the full procedure in `rpi-plan/SKILL.md` with a single-line pointer in `AGENTS.md` keeps `AGENTS.md <= 80` lines and avoids duplication.

8. **Impact on `0003-workflow-rules/` itself**:
   - Once the new format is approved and implemented, `0003-workflow-rules/` itself will be migrated to `task.yaml` + frontmatter-free `.md` files as part of implementing the plan.

## Addendum (2026-12-20): Verify phase (Research → Plan → Implement → Verify)

### Impact on existing work items

1. **Workflow phases & `AGENTS.md`**:
   - The workflow becomes four phases: **Research → Plan → Implement → Verify**.
   - `AGENTS.md` gets one concise line describing the Verify phase (independent check of every AC with evidence, never fixing code) and pointing to `.agents/skills/rpi-verify/SKILL.md`, keeping `AGENTS.md <= 80` lines.

2. **`task.yaml` schema `"1"` (18 → 21 keys)**:
   - Add `"verify"` to the allowed `phase` values: `{"research", "plan", "implement", "verify"}`.
   - Add three double-quoted keys: `verify_tool`, `verify_model`, `verify_skipped_reason` (`""` unless skipped).
   - Skipping verify is allowed only when `type` is `"trivial"` and `verify_skipped_reason` is non-empty.

3. **New skill `.agents/skills/rpi-verify/SKILL.md`**:
   - No verify skill currently exists under `.agents/skills/`.
   - Full procedure lives in `.agents/skills/rpi-verify/SKILL.md` with flat-subset double-quoted frontmatter (`name: "rpi-verify"`, `description: "..."`) and `Inputs`, `Steps`, `Output`, `Exit criteria` sections:
     - Inputs: approved `plan.md`, `task.yaml`, and task branch diff/changes (`log.md` is explicitly *not* evidence).
     - Independence: preferably a different session, ideally a different tool or model provider; record `verify_tool`/`verify_model` in `task.yaml`. If the same session or model implemented the task, state that explicitly in `verify.md`.
     - Output: `docs/tasks/<NNNN-slug>/verify.md` (prose-only, no frontmatter) with one table row per AC (`AC ID | Method | Evidence | Result` where Result is `PASS` or `FAIL`) plus an overall verdict.
     - Never fixes code: any `FAIL` triggers the defect loop (code doesn't meet plan → back to implement; plan wrong/incomplete → plan back to `draft` + `## Amendments` + stop for approval).
     - Adds the AC table to the PR description and marks the PR ready for review only when every AC passes.

4. **Templates (`docs/tasks/_template/`)**:
   - Add `docs/tasks/_template/verify.md` (no frontmatter) containing the AC verification table skeleton and verdict section.
   - Add `verify_tool`, `verify_model`, and `verify_skipped_reason` placeholders to `docs/tasks/_template/task.yaml`.

5. **Delivery / PR flow & status mapping**:
   - When `implement` finishes and `check.sh` passes, push `task/<NNNN-slug>` and open the PR as a **draft** (not ready for review; if the platform lacks draft PRs, mark it clearly in the title), record `pull_request` in `task.yaml`, and set `phase: "verify"` (keeping `status: "approved"`).
   - Once `verify.md` records `PASS` for every AC (or `type: "trivial"` with `verify_skipped_reason`), Verify adds the AC table to the PR description, marks the PR ready for review, and sets `status: "in_review"`.
   - `status: "done"` is allowed only when verify has passed (or was validly skipped for `trivial`) and the PR is merged after review/QA (final commit right before merge).

6. **`scripts/check.sh` checks for Verify**:
   - Required files list adds `.agents/skills/rpi-verify/SKILL.md` and `docs/tasks/_template/verify.md`.
   - Flat-subset parser and `task.yaml` schema check add `verify_tool`, `verify_model`, `verify_skipped_reason`, and allow `phase: "verify"`.
   - New coherence rules (outside `_template/`):
     - Once a task is past `implement` (`phase: "verify"`, or `status: "in_review"` / `"done"`), `verify.md` must exist unless `type: "trivial"` and `verify_skipped_reason` is non-empty (exempt pre-0003 migrated tasks).
     - If `verify_skipped_reason` is non-empty and `type` is not `"trivial"`, fail.
     - If `verify.md` exists, `plan.md` must also exist (a `verify.md` with no matching `plan.md` fails).
     - Every AC ID defined in `plan.md` (e.g. `AC-1`, `AC-2`, …) must appear in `verify.md`.
     - Any `FAIL` result row in `verify.md` blocks `status: "done"` (and `status: "in_review"`).
   - Task `.md` frontmatter rejection covers `verify.md` as well.

7. **Migration of `0001-bootstrap` and `0002-review-frontmatter`**:
   - Neither task has a `verify.md` or recorded verification run. Do NOT fabricate `verify.md` files or invent verification results.
   - Populate `verify_tool: ""`, `verify_model: ""`, `verify_skipped_reason: ""` in both `task.yaml` files.
   - Keep `phase: "implement"` (or note pre-0003 tasks predate the verify phase) and scope the pre-0003 migrated-task exception strictly to `approved_by: "unrecorded (pre-0003)"` so missing `verify.md` does not fail for `0001` or `0002`. Any new task must have `verify.md` (or valid `trivial` skip).

## Addendum (2026-12-20): concurrency rules for parallel work

### Open tasks and open PRs touching the same files (baseline check)

- Open pull requests (`gh pr list --state open`): none.
- Existing task folders: `0001-bootstrap` (`done`) and `0002-review-frontmatter` (`done`). No open tasks overlap with `0003-workflow-rules`.

### Impact on existing work items

1. **Item 10 resolved — non-derived task IDs**:
   - Supersedes the earlier rebase-and-renumber recommendation.
   - New tasks use non-derived IDs formatted as `YYYYMMDD-<4hex>-<slug>` (matching `^[0-9]{8}-[a-z0-9][a-z0-9-]*$`, so `YYYYMMDD-<slug>` also validates). Never compute a task ID from existing task numbers in `docs/tasks/`.
   - **Impact on `AGENTS.md` and `docs/tasks/_template/`**: Replace `NNNN-slug` / "next sequential 4-digit number" with `YYYYMMDD-xxxx-slug` (e.g. `20261220-a1b2-short-slug`).
   - **Impact on `scripts/check.sh`**: Outside `_template/`, validate `id` matches `^[0-9]{8}-[a-z0-9][a-z0-9-]*$` (and equals the containing folder name), rejecting sequential `NNNN-slug` IDs on new tasks.
   - **Impact on migration of `0001`/`0002` (and transition task `0003`)**: Existing folders `0001-bootstrap`, `0002-review-frontmatter`, and `0003-workflow-rules` already have sequential `NNNN-slug` names referenced in PRs `#1`/`#2` and this branch. To avoid breaking history/links, keep their folder names and allow legacy `^[0-9]{4}-[a-z0-9][a-z0-9-]*$` IDs in `scripts/check.sh` strictly for pre-0003 migrated tasks (`approved_by: "unrecorded (pre-0003)"`) — plus flag for review whether `0003-workflow-rules` itself should be renamed to `20261220-workflow-rules` during implementation or exempted as the transition task.
2. **Dedicated tasks for workflow/meta files**:
   - `AGENTS.md`, `.agents/skills/`, `docs/tasks/_template/`, and `scripts/check.sh` may change only in tasks dedicated to that purpose; agents never edit them as a side effect of another task. Recorded in `AGENTS.md`.
3. **No central task index or registry**:
   - Explicitly prohibited in `AGENTS.md` so parallel tasks never contend on a shared list/index file.
4. **Overlap check in Research and Plan**:
   - `rpi-research/SKILL.md`: add step to list open tasks and open pull requests touching the same files as the current task.
   - `rpi-plan/SKILL.md`: add step to record any file overlap (or state "none") in `plan.md`.
5. **Sync task branch before Implement and Verify**:
   - `rpi-implement/SKILL.md` and `rpi-verify/SKILL.md`: sync the task branch with the up-to-date base branch before starting the phase. If any file listed in `plan.md` changed upstream, stop and apply the scope-change procedure.
6. **Base branch always passes `check.sh`**:
   - Documented in `AGENTS.md` and `README.md`. `README.md` notes this should be enforced by CI on every pull request; CI configuration itself remains out of scope.

## Addendum (2026-12-20): delivery at every phase boundary

- `AGENTS.md:7-9,33-39` requires checks and an approval stop but does not define a clean-worktree preflight, a commit/push boundary, or a closing report. Make these global rules in `AGENTS.md`, covering Research, Plan, Implement, Verify and every plan revision, including non-interactive runs. A dirty start is a separate exception: report the existing paths and wait without altering, staging, or pushing them.
- `.agents/skills/rpi-research/SKILL.md:15-19` ends at the local check. `.agents/skills/rpi-plan/SKILL.md:19-21` ends at a local draft and approval stop. Apply the shared preflight and closeout to both. Plan now opens the draft PR after the first plan push, records its reference, and uses the same PR for subsequent revisions. Visibility in the PR is not approval; the named-plan approval gate still applies.
- `.agents/skills/rpi-implement/SKILL.md:15-19` has no remote handoff. Implement now pushes to the existing draft PR, and Verify posts independent evidence there. Readiness follows successful verification, not the plan or implementation push. A scope change that invalidates verification puts an existing PR back into draft until re-verified.
- This supersedes the earlier addendum's implement-time PR creation. The existing planning PR is open against `main` for this task branch and was not marked draft when inspected; reuse it and mark it draft rather than opening a duplicate.
- The schema and templates need no new fields: `pull_request` is blank before the first plan push and populated once the PR exists. That two-step handoff must be checkable without a network dependency. `check.sh` can validate a recorded reference's presence where required, not worktree ownership, remote publication, merge, or PR readiness. Keep the two legacy migrations unchanged.
- Phase closeout order: run checks, commit phase-owned files, push only the task branch, report the commit hash and push outcome, then wait when a gate requires it. On push failure, report the exact error and retain the commit; do not proceed or fall back to the base branch.

## Addendum (2026-12-20): review corrections and task identity

- The merged PR's changed-file list (`gh pr view 2 --json files`) includes all three `docs/tasks/0002-review-frontmatter/` artifacts, despite the title naming bootstrap. This corrects the earlier inference that `0002` had no attributable PR. Delete the `0001` and `0002` task folders upon implementation, preserving their history in PR #2. This replaces migration: no legacy IDs, approval markers, or exemptions are needed in schema v1. The active task also needs to stay out of new-project exports; the draft chooses a clean template distribution rather than claiming that a copy of the development base excludes it.
- Rename the active folder and its task identity to `20261220-workflow-rules` during this draft round. Keep the existing branch and planning PR; the branch string is a delivery reference, not a second copy of the task ID. Continue using existing Markdown frontmatter until the approved format cutover.
- The previous plan's `in_review`/`done` mapping and post-merge bookkeeping would duplicate hosting state. Use `draft`, `approved`, and `verified`; a verified task on the base branch is complete. For regressions, explicitly invalidate verification, return the existing PR to draft, and route to Implement or Plan according to whether the plan was correct.
- Split general workflow validation from project checks: `scripts/rpi-check.sh` owns the portable parser and artifact rules, and `scripts/check.sh` runs it plus project-specific checks and combines their exit results. Existing invocations of `sh scripts/check.sh` remain valid. Within verification tables, only the Result cell carries a verdict; words in the Method or Evidence cells are not statuses.
- A closed `change | trivial | spike | epic` type field describes profiles; only `trivial` changes behavior in this task. Split the broad prior AC-1 into independently checkable criteria; exclude verification of a criterion's own result or subsequent PR promotion from the AC prerequisites.
- Put a `## Self-review` procedure in the planning skill. The size check evaluates the plan itself by counting work items, distinct touched files, and ACs; it should fail for a plan too broad to implement and review in one session, even if each change looks small in isolation.

## Addendum (2026-12-20): clean export, framework ownership, and checker test runner

- The human confirmed the clean export. The previous draft inlined a broad path list in the README work item; `README.md:5-7` currently recommends copying the whole repository. Use a single machine-readable, repository-relative path manifest in `.agents/rpi/export-paths.txt`, consumed by the documented clean export and reserved for a future installer. Export only the named framework paths and initial project seeds; do not export task folders or unrelated skills/scripts. Export and upgrade are different: the export includes project seeds, but inclusion grants no permission to overwrite them on upgrade.
- `AGENTS.md:7-39` currently owns verification, phase entry, and approval rules. Put framework rules in `.agents/rpi/WORKFLOW.md` and have the short project-owned `AGENTS.md` direct agents there first. Skills must reference the new authority; README must explain which files upgrades replace and which they never touch. The planned checker should recognize the new framework files without treating project-owned content as framework-owned.
- `scripts/check.sh:193-251` checks scaffold files and runs project checks but has no repeatable fixture runner. Replace the draft's hand-run checker matrix with framework-owned `scripts/test-rpi-check.sh`, which generates isolated fixtures, checks exact exit codes and expected diagnostics for `rpi-check.sh` under both shells, cleans up, and fails on mismatches. Verify runs the harness itself for AC-10. Keep project-wrapper aggregation as a separate check so a framework test does not depend on downstream `scripts/check.sh` customizations.

## Addendum (2026-12-20): generic export seeds and compulsory workflow read

- The previous draft treated `AGENTS.md` as a place for project notes and put the framework repository's export instructions in `README.md`. The root `AGENTS.md:5` and `README.md:1-7` currently describe rpi-kit itself; exporting those unchanged would carry framework repository context into every new project. Keep the three exported root seeds generic and move framework development and release/export instructions to non-exported `docs/DEVELOPMENT.md`. Retain generic project-facing usage and ownership guidance in `README.md`.
- The existing project-check extension points (`scripts/check.sh:240-244`) are generic. Preserve that property in the exported wrapper: no rpi-kit-specific test commands or assumptions. The checker harness remains a separate framework command documented for contributors and run for AC-10.
- Replace the suggested workflow pointer with the human's exact imperative text so reading `WORKFLOW.md` is a prerequisite to editing or running Git commands in downstream projects. The manifest still exports the root seeds for now. Record dedicated seed files under `.agents/rpi/seeds/` as a follow-up for the future installer task, not work for this plan.



