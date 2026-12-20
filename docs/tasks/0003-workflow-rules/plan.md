---
status: draft
task: 0003-workflow-rules
phase: plan
tool: copilot-cli
model: gemini-helium
updated: 2026-12-20
---

# Plan: structured `task.yaml`, workflow rules, scope-change procedure, and checker hardening

## Branch and target

- Base branch (resolved from `git ls-remote --symref origin HEAD`): `main`
- Task branch: `task/0003-workflow-rules`

## Goal

Move all structured task state out of Markdown frontmatter into a strict, flat-subset `docs/tasks/<NNNN-slug>/task.yaml` (`schema: "1"`), add the scope-change procedure, apply the workflow/approval/defect-loop/PR-delivery rules, migrate tasks `0001`–`0003`, update templates/skills/`README.md`, and replace `scripts/check.sh`'s YAML decoder with a single POSIX `sh`/`dash` flat-subset validator shared by `task.yaml` and `SKILL.md` frontmatter.

## Decisions

### `task.yaml` schema `"1"` (18 keys)

Every line in `task.yaml` (and in `SKILL.md` frontmatter) uses the flat YAML subset:
- One `key: "value"` per line (`^[a-z][a-z0-9_]*: "[^"\\]*"$`).
- Every value is double-quoted, including dates, schema version, and numbers. No escape sequences (`\` rejected inside quotes), no nesting, no lists, no anchors (`&`), no aliases (`*`), no multi-line values, no trailing inline comments after values.
- Blank lines and standalone comment lines (`^[ \t]*#`) are allowed.
- An optional leading UTF-8 BOM (`\xef\xbb\xbf`) on line 1 is stripped.

Keys for `task.yaml`:
- Identity & lifecycle: `schema` (`"1"`), `id` (`<NNNN-slug>`), `type` (e.g. `"feat"`, `"fix"`, `"docs"`, `"chore"`, `"refactor"`), `status` (`"draft"` | `"approved"` | `"in_review"` | `"done"`), `phase` (`"research"` | `"plan"` | `"implement"`).
- Attribution per phase: `research_tool`, `research_model`, `plan_tool`, `plan_model`, `implement_tool`, `implement_model` (`""` before that phase runs; `"unknown"` / `"unspecified"` allowed).
- Research skip: `research_skipped_reason` (`""` unless research was skipped for a trivial task).
- Approval: `approved_by` (e.g. `"<name> (chat)"`, or `"unrecorded (pre-0003)"` only for migrated pre-0003 tasks), `approved_at` (`"YYYY-MM-DD"`, or `""` only when `approved_by` is `"unrecorded (pre-0003)"`).
- Delivery: `base_branch`, `task_branch`, `pull_request` (e.g. `"#2"` or `""` until opened / unverifiable on pre-0003 migrated tasks).
- Timestamp: `updated` (`"YYYY-MM-DD"`).

### Status lifecycle (adds `in_review`)

Recommended enum: `"draft" | "approved" | "in_review" | "done"`.
- `"draft"`: exploring (`phase: "research"`), writing the plan (`phase: "plan"`), or amending the plan after a scope change or wrong-plan defect.
- `"approved"`: explicit human approval recorded (`approved_by`, `approved_at`); implementation in progress (`phase: "implement"`). Remains `"approved"` when running `check.sh` just before opening the PR (avoids a chicken-and-egg with `pull_request`).
- `"in_review"`: PR opened (`pull_request` non-empty) and awaiting review/QA, or addressing review/QA fixes on the same branch/PR.
- `"done"`: review and QA passed; set in the final commit right before merging the PR into the base branch (never committed directly to the base branch).

*Note for review*: Adding `"in_review"` distinguishes "implementing" from "PR open awaiting review/QA" in `task.yaml`. Confirm during plan review if you prefer keeping only three values (`draft` | `approved` | `done`).

### Item 9 (template hygiene) — Revised Option A

Because task `0003` migrates `0001-bootstrap` and `0002-review-frontmatter` in place so both pass the new checker as live artifacts:
- Keep `0001-bootstrap` and `0002-review-frontmatter` migrated in `docs/tasks/` for this PR.
- Document in `README.md` and `AGENTS.md` that downstream projects created from `rpi-kit` start with only `docs/tasks/_template/` (with cleanup command `rm -rf docs/tasks/[0-9][0-9][0-9][0-9]-*`), and that `rpi-kit` removes completed `000*` folders in a dedicated cleanup PR after `0003` merges (keeping history in git/PRs).

*Note for review*: Confirm this split (migrate in `0003`, clean up `0001`–`0003` in a follow-up template-hygiene PR) vs. moving them to `meta/tasks/`.

### Item 10 (task-number collisions) — Option 1

When starting a task, pick the next sequential 4-digit number from the up-to-date base branch. If two parallel PRs pick the same number, the first merged PR keeps it; the second rebases onto the updated base branch and renames its folder and `id` in `task.yaml` to the next free 4-digit number before merging.

### Item 13 (`tool`/`model` values)

Non-placeholder values like `"unknown"` and `"unspecified"` are allowed for `*_tool` and `*_model`; explicit template placeholders (`<tool>`, `<model>`, `<name> (chat)`, `<type>`, `NNNN-slug`, `YYYY-MM-DD`) are rejected outside `_template/`.

## Work items (in dependency order)

### 1. Define rules, schema, and lifecycle in `AGENTS.md`
- **Files**: `AGENTS.md`
- **Changes**: Rewrite `AGENTS.md` (`<= 80` lines) as the single source of truth covering:
  - `task.yaml` flat-subset format (`key: "value"`, `schema: "1"`) and prose-only `research.md`, `plan.md`, `log.md`.
  - Status lifecycle (`draft` | `approved` | `in_review` | `done`), with `done` only when the PR is merged after review and QA.
  - Verification (`scripts/check.sh` must pass before finishing any phase; fix files rather than loosening it).
  - Plan-mode rule (kept once here, removed from `rpi-plan`).
  - Approval gate: always stop after writing `plan.md`; set `approved` only after explicit human approval in the current session naming that plan (never non-interactively); record `approved_by` and `approved_at` in `task.yaml` and quote the approval message in `log.md`; any content edit to an approved plan resets `status` to `draft`.
  - One-line pointer to the scope-change procedure in `.agents/skills/rpi-plan/SKILL.md`.
  - Defect loop (plan right/code wrong → same task/branch/PR, no re-approval; plan wrong/incomplete → `draft` + `## Amendments`, stop for approval; merged/out-of-scope → new task/branch/PR).
  - PR delivery: branch `task/<NNNN-slug>` from remote default branch (never hard-coded; never commit directly to base branch; different target only if explicitly named in chat and recorded in `plan.md`); open PR after implement passes `check.sh`; if push/PR is unavailable, stop and report what is missing.
  - Starting a task, collision rule (item 10), template hygiene (item 9), and `unknown`/`unspecified` allowance.
- **Acceptance criteria**: `AC-1`, `AC-2`.

### 2. Migrate tasks `0001-bootstrap`, `0002-review-frontmatter`, and `0003-workflow-rules`
- **Files**:
  - `docs/tasks/0001-bootstrap/task.yaml` (new) + strip frontmatter from `plan.md`, `log.md` (no other content edits)
  - `docs/tasks/0002-review-frontmatter/task.yaml` (new) + strip frontmatter from `research.md`, `plan.md`, `log.md` (no other content edits)
  - `docs/tasks/0003-workflow-rules/task.yaml` (new) + strip frontmatter from `research.md`, `plan.md`, `log.md` (preserve `## Addendum`, `## Amendments`, and `approved_by`/`approved_at` in `task.yaml`)
- **Exact migration values**:
  - `0001-bootstrap/task.yaml`: `schema: "1"`, `id: "0001-bootstrap"`, `type: "chore"`, `status: "done"`, `phase: "implement"`, `research_tool: ""`, `research_model: ""`, `plan_tool: "copilot-cli"`, `plan_model: "claude-sonnet-5.5"`, `implement_tool: "copilot-cli"`, `implement_model: "gemini-helium"`, `research_skipped_reason: ""` (Wait: `0001` has no `research.md`! Either set `research_skipped_reason: "pre-0003 task (no research.md recorded)"` or exempt migrated pre-0003 tasks from the `research.md` check — prefer exempting pre-0003 migrated tasks cleanly in `check.sh` rather than inventing a reason, keeping `research_skipped_reason: ""`!), `approved_by: "unrecorded (pre-0003)"`, `approved_at: ""`, `base_branch: "main"`, `task_branch: "rpi-kit-bootstrap-implement"`, `pull_request: "#2"`, `updated: "2026-12-20"`.
  - `0002-review-frontmatter/task.yaml`: `schema: "1"`, `id: "0002-review-frontmatter"`, `type: "fix"`, `status: "done"`, `phase: "implement"`, `research_tool: "copilot-coding-agent"`, `research_model: "unspecified"`, `plan_tool: "copilot-coding-agent"`, `plan_model: "unspecified"`, `implement_tool: "copilot-coding-agent"`, `implement_model: "unspecified"`, `research_skipped_reason: ""`, `approved_by: "unrecorded (pre-0003)"`, `approved_at: ""`, `base_branch: ""`, `task_branch: ""`, `pull_request: ""`, `updated: "2026-12-20"`.
  - Record the migration in `docs/tasks/0003-workflow-rules/log.md` only (do NOT edit `0001` or `0002` log bodies).
- **Acceptance criteria**: `AC-3`, `AC-4`.

### 3. Update `docs/tasks/_template/`
- **Files**:
  - `docs/tasks/_template/task.yaml` (new)
  - `docs/tasks/_template/research.md` (remove frontmatter)
  - `docs/tasks/_template/plan.md` (remove frontmatter; add `## Amendments` and `AC-1`/`AC-2` acceptance-criteria skeleton)
  - `docs/tasks/_template/log.md` (remove frontmatter; reference `AC-1`/`AC-2`)
- **Acceptance criteria**: `AC-5`.

### 4. Update `.agents/skills/*/SKILL.md` (quote frontmatter + scope-change procedure + deduplicate)
- **Files**:
  - `.agents/skills/rpi-research/SKILL.md`
  - `.agents/skills/rpi-plan/SKILL.md`
  - `.agents/skills/rpi-implement/SKILL.md`
- **Changes**:
  - Double-quote both `name` and `description` in all three `SKILL.md` frontmatters so they use the exact same flat YAML subset as `task.yaml`.
  - Remove rules duplicated from `AGENTS.md` (plan-mode sentence, full frontmatter spec list, fixing-checker phrasing); point to `AGENTS.md`.
  - `rpi-research`: branch from resolved default branch; update `task.yaml` (`research_tool`, `research_model`, `updated`); prose-only `research.md`.
  - `rpi-plan`: remove "when applicable"; research may be skipped only for trivial tasks (`research_skipped_reason` in `task.yaml` and `"Research: skipped"` with reason in `plan.md`). Require stable `AC-1`, `AC-2`… IDs in `plan.md`, `## Amendments`, resolved base/task branch. Add the **full scope-change procedure**:
    - If a scope change invalidates/extends findings, append a dated `## Addendum` to `research.md`; otherwise note in `log.md` that research is unaffected.
    - Before approval: rewrite affected work items in `plan.md` in place, re-checking dependency order and acceptance criteria (do not just append).
    - After approval: reset `task.yaml` `status` to `"draft"` and describe the delta under `## Amendments`.
    - In both cases, stop for approval.
  - `rpi-implement`: verify `task.yaml` has `status: "approved"`, `approved_by`, and `approved_at`, and quote the approval message in `log.md`. Reference `AC-*` IDs in `log.md` and the PR. If implementation reveals the plan is wrong or changes scope, stop, set `status` back to `"draft"`, and add an amendment (do not continue past a scope-changing deviation). Open PR while `status` is `"approved"`, then set `"in_review"` with `pull_request`; set `"done"` only after review and QA pass, right before merge.
- **Acceptance criteria**: `AC-6`, `AC-7`.

### 5. Update `README.md`
- **Files**: `README.md`
- **Changes**: Document creating a project (Use this template / clone without `.git`), template hygiene (removing `docs/tasks/[0-9][0-9][0-9][0-9]-*` when cloning before post-0003 cleanup), starting a task with `task.yaml`, collision rule (rebase/renumber), RPI flow + approval gate + PR delivery, and `sh scripts/check.sh`. Keep concise and vendor-neutral.
- **Acceptance criteria**: `AC-8`.

### 6. Rework `scripts/check.sh` around the flat YAML subset parser
- **Files**: `scripts/check.sh`
- **Changes**:
  - Keep `#!/bin/sh`, `set -eu`, POSIX-only utilities, `sh` and `dash` compatibility, and full failure accumulation before exit.
  - Strip optional leading UTF-8 BOM (`\xef\xbb\xbf`) on line 1 for both `task.yaml` and `SKILL.md`.
  - Implement a single `check_flat_yaml()` / `flat_yaml_get()` parser shared by `task.yaml` and `SKILL.md` frontmatter:
    - Accept only blank lines, standalone comment lines (`^[ \t]*#`), and `key: "value"` (`^[a-z][a-z0-9_]*: "[^"\\]*"$`).
    - Reject with clear error messages: missing space after colon, unquoted values, single-quoted values, escape sequences (`\` inside quotes), unclosed quotes, trailing inline comments/garbage after closing quote, nesting/indented keys, lists (`- `), anchors (`&`), aliases (`*`), block scalars (`>`, `|`), multi-line values, and duplicate keys.
  - Required files list adds `docs/tasks/_template/task.yaml`.
  - Reject any `*.md` file inside `docs/tasks/<task>/` that starts with `---` frontmatter (after optional BOM strip).
  - Validate every `docs/tasks/<task>/task.yaml` (including `_template`):
    - All 18 required keys present; `schema` must be `"1"` (missing or unknown fails).
    - `status` ∈ `{draft, approved, in_review, done}`; `phase` ∈ `{research, plan, implement}`.
  - Additional checks outside `_template/`:
    - `id` equals containing folder name.
    - `updated` matches ISO date `^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$`.
    - `approved_at`, if non-empty, matches ISO date.
    - No template placeholders remain (`<tool>`, `<model>`, `<name> (chat)`, `<type>`, `NNNN-slug`, `YYYY-MM-DD`, `<reason>`). Non-placeholders `unknown` and `unspecified` are allowed.
    - Expected `.md` files exist for current phase:
      - `research.md` required when `phase` is `research`, OR when `phase` is `plan`/`implement` and `research_skipped_reason` is empty (exempt pre-0003 migrated tasks where `approved_by` is `"unrecorded (pre-0003)"`).
      - `plan.md` required when `phase` is `plan` or `implement`.
      - `log.md` required when `phase` is `implement`.
    - Approval coherence: when `status` is `approved`, `in_review`, or `done`, `approved_by` must be non-empty, and `approved_at` must be a valid ISO date — except when `approved_by` is `"unrecorded (pre-0003)"` (migrated pre-0003 tasks).
    - Review/PR coherence: when `status` is `in_review` or `done`, `pull_request` must be non-empty — except when `approved_by` is `"unrecorded (pre-0003)"`.
  - Validate `.agents/skills/*/SKILL.md` frontmatter with the same flat-subset parser; `name` and `description` non-empty and `name` matches folder name.
- **Acceptance criteria**: `AC-9`, `AC-10`.

### 7. Verify negative-test matrix and open PR
- **Files**: `docs/tasks/0003-workflow-rules/log.md` (and PR description)
- **Changes**:
  - Run the full negative-test matrix in a temporary copy (`mktemp -d`) under both `sh` and `dash`, record results in `log.md`, and remove the temp dir.
  - Run `sh scripts/check.sh`, `dash scripts/check.sh`, `wc -l AGENTS.md`, and vendor-neutral grep check.
  - Commit each work item separately to `task/0003-workflow-rules` with `log.md` entries referencing `AC-*` IDs.
  - Push `task/0003-workflow-rules` and open PR against `main` linking `docs/tasks/0003-workflow-rules/` and summarizing acceptance criteria (`AC-1`–`AC-11`) and check results. Update `task.yaml` `pull_request` and set `status: "in_review"`.
- **Acceptance criteria**: `AC-11`.

## Acceptance criteria

- `AC-1`: `wc -l AGENTS.md` is `<= 80`, vendor-neutral (no tool-specific names/paths), and defines all workflow rules (flat `task.yaml`, status lifecycle with `done` after PR merge, plan mode once, approval gate, scope-change pointer, defect loop, PR delivery, collision rule, template hygiene).
- `AC-2`: No duplication of the plan-mode rule, full `task.yaml` field list, or full scope-change procedure between `AGENTS.md` and `.agents/skills/*/SKILL.md`.
- `AC-3`: `docs/tasks/0001-bootstrap/task.yaml` and `docs/tasks/0002-review-frontmatter/task.yaml` exist with `schema: "1"`, accurate verifiable metadata (`0001`: `main`/`rpi-kit-bootstrap-implement`/`#2`; `0002`: `""` for branch/PR; both `approved_by: "unrecorded (pre-0003)"`, `approved_at: ""`), and all `.md` files in `0001`/`0002` have zero frontmatter and unchanged body prose.
- `AC-4`: `docs/tasks/0003-workflow-rules/task.yaml` exists with `schema: "1"`, and its `.md` files have zero frontmatter; migration is recorded in `0003`'s `log.md` only.
- `AC-5`: `docs/tasks/_template/task.yaml` exists with `schema: "1"` and double-quoted placeholders; `_template/{research,plan,log}.md` have no frontmatter; `_template/plan.md` has `## Amendments` and `AC-1`/`AC-2` style criteria.
- `AC-6`: All three `SKILL.md` files have double-quoted `name` and `description` frontmatter passing the shared flat-subset parser, and retain `Inputs`, `Steps`, `Output`, `Exit criteria`.
- `AC-7`: `rpi-plan/SKILL.md` removes "when applicable", removes the plan-mode sentence, and contains the full scope-change procedure; `rpi-implement/SKILL.md` stops on scope-changing deviations and does not mark `done` when `check.sh` first passes.
- `AC-8`: `README.md` matches `AGENTS.md` and `scripts/check.sh` on `task.yaml`, PR delivery, collision handling, and template hygiene.
- `AC-9`: `sh scripts/check.sh` and `dash scripts/check.sh` exit `0` on the finished repo with zero external dependencies beyond POSIX utilities.
- `AC-10`: Every row in the negative-test matrix below fails/passes as specified in a temporary copy under both `sh` and `dash`, with no fixtures left in the repo.
- `AC-11`: `task/0003-workflow-rules` is pushed and a PR is opened against `main` linking `docs/tasks/0003-workflow-rules/`, with `task.yaml` recording `pull_request` and `status: "in_review"`.

## Negative-test matrix for `scripts/check.sh`

Each row runs in an isolated temporary copy (`mktemp -d`) under both `sh` and `dash` (fixtures never committed):

| # | Rule | Failing fixture | Expected | Passing fixture | Expected |
|---|------|-----------------|----------|-----------------|----------|
| 1 | Unquoted value | `status: draft` in `task.yaml` | FAIL | `status: "draft"` | OK |
| 2 | Single-quoted value | `status: 'draft'` in `task.yaml` | FAIL | `status: "draft"` | OK |
| 3 | Escape sequence in double quotes | `implement_tool: "foo\nbar"` | FAIL | `implement_tool: "copilot-cli"` | OK |
| 4 | Unclosed quote | `status: "draft` | FAIL | `status: "draft"` | OK |
| 5 | Trailing inline comment | `status: "draft" # note` | FAIL | `# note` on its own line | OK |
| 6 | Missing space after colon | `status:"draft"` | FAIL | `status: "draft"` | OK |
| 7 | Duplicate key | two `status:` lines in `task.yaml` | FAIL | single `status:` line | OK |
| 8 | Nesting / indented key | `  child: "val"` | FAIL | top-level `key: "val"` | OK |
| 9 | List item | `- "item"` | FAIL | flat `key: "val"` | OK |
| 10 | Anchor / alias | `id: &a "0003-workflow-rules"` or `type: *a` | FAIL | `type: "chore"` | OK |
| 11 | Block scalar / multi-line | `research_skipped_reason: \|` or `>` | FAIL | `research_skipped_reason: ""` | OK |
| 12 | UTF-8 BOM tolerance | N/A (accepted) | — | `\xef\xbb\xbfschema: "1"` in `task.yaml` and `\xef\xbb\xbf---` in `SKILL.md` | OK |
| 13 | Missing / unknown `schema` | omit `schema` or `schema: "2"` | FAIL | `schema: "1"` | OK |
| 14 | Stray frontmatter in task `.md` | `---\nstatus: draft\n---` at top of `research.md` | FAIL | prose starting with `# Research:` | OK |
| 15 | `SKILL.md` uses same flat subset | unquoted `name: rpi-plan` or single-quoted `description: '...'` | FAIL | double-quoted `name` and `description` | OK |
| 16 | `id` matches folder name | `id: "9999-other"` in `0003-workflow-rules/task.yaml` | FAIL | `id: "0003-workflow-rules"` | OK |
| 17 | `status` and `phase` enums | `status: "foo"` or `phase: "review"` | FAIL | `status: "in_review"`, `phase: "implement"` | OK |
| 18 | ISO date checks | `updated: "2026-13-01"` or `approved_at: "20-12-2026"` | FAIL | `updated: "2026-12-20"`, `approved_at: "2026-12-20"` | OK |
| 19 | Placeholders outside `_template/` | `plan_tool: "<tool>"` or `updated: "YYYY-MM-DD"` | FAIL | `plan_tool: "unknown"`, `plan_model: "unspecified"` | OK |
| 20 | Required `.md` files for phase | `phase: "plan"` with `plan.md` deleted; or `phase: "plan"` with `research.md` deleted and `research_skipped_reason: ""` | FAIL | `phase: "plan"` with `plan.md` and `research_skipped_reason: "trivial"` | OK |
| 21 | Approval coherence | `status: "approved"` with `approved_by: ""` or `approved_at: ""` | FAIL | `status: "approved"` with `approved_by: "alice (chat)"`, `approved_at: "2026-12-20"` | OK |
| 22 | Migrated pre-0003 task exception | `status: "done"` with `approved_by: "unrecorded (pre-0003)"` AND invalid `approved_at: "not-a-date"` | FAIL | `0001-bootstrap` & `0002-review-frontmatter` with `approved_by: "unrecorded (pre-0003)"`, `approved_at: ""` | OK |
| 23 | `in_review`/`done` require `pull_request` | new task `status: "in_review"` with `pull_request: ""` | FAIL | `status: "in_review"` with `pull_request: "#3"` | OK |
| 24 | Failure accumulation | multiple invalid keys/files in same run | FAIL listing all errors | valid repo | OK |

## Risks

- **Tight `AGENTS.md` line budget (`<= 80` lines)**: Keep wording crisp and push procedural detail (scope-change procedure, step-by-step phase guides) into `.agents/skills/*/SKILL.md`.
- **Template hygiene split (item 9)**: Keeping migrated `0001`/`0002` in `docs/tasks/` on this PR means downstream users clicking **Use this template** before a follow-up cleanup PR would still see them; documented cleanup command in `README.md` mitigates this until the cleanup PR runs.
- **POSIX `awk` regexes**: Avoid `\d` and 3-arg `match()`; test every fixture under both `sh` and `dash`.
- **Pre-0003 exception scoping**: Only `approved_by: "unrecorded (pre-0003)"` enables the migrated-task exception for empty `approved_at`, `pull_request`, and missing `research.md`; new tasks must still satisfy all coherence checks.
- **No external `yaml` dependency**: `task.yaml` is intentionally a flat subset (`key: "value"`), which is valid YAML 1.2 for standard parsers as well.

## Out of scope

- GitHub Actions / CI workflows.
- Permanent test-fixture directory in the repository.
- Tool-specific configuration files or integrations.
- Deleting `0001-bootstrap` / `0002-review-frontmatter` in this task (deferred to a post-`0003` template-hygiene cleanup PR).

## Amendments


