---
status: draft
task: 0003-workflow-rules
phase: plan
tool: copilot-cli
model: gemini-helium
updated: 2026-12-20
---

# Plan: structured `task.yaml`, verify phase, workflow rules, scope-change procedure, and checker hardening

## Branch and target

- Base branch (resolved from `git ls-remote --symref origin HEAD`): `main`
- Task branch: `task/0003-workflow-rules`
- Planning PR: `#3`; reuse it throughout this task and keep it draft until Verify passes.
- Upstream overlap at the concurrency research baseline: none; `0001-bootstrap` and `0002-review-frontmatter` are both `done`.

## Goal

Evolve the workflow to **Research → Plan → Implement → Verify**, move all structured task state out of Markdown frontmatter into a flat-subset `docs/tasks/<id>/task.yaml` (`schema: "1"`, 21 keys), switch to non-derived task IDs, add concurrency rules, the scope-change procedure, and `.agents/skills/rpi-verify/SKILL.md`, apply the approval/defect-loop/draft-PR delivery rules, migrate tasks `0001`–`0003`, update templates/skills/`README.md`, and replace `scripts/check.sh`'s YAML decoder with a single POSIX `sh`/`dash` flat-subset validator shared by `task.yaml` and `SKILL.md` frontmatter.

## Decisions

### `task.yaml` schema `"1"` (21 keys)

Every line in `task.yaml` (and in `SKILL.md` frontmatter) uses the flat YAML subset:
- One `key: "value"` per line (`^[a-z][a-z0-9_]*: "[^"\\]*"$`).
- Every value is double-quoted, including dates, schema version, and numbers. No escape sequences (`\` rejected inside quotes), no nesting, no lists, no anchors (`&`), no aliases (`*`), no multi-line values, no trailing inline comments after values.
- Blank lines and standalone comment lines (`^[ \t]*#`) are allowed.
- An optional leading UTF-8 BOM (`\xef\xbb\xbf`) on line 1 is stripped.

Keys for `task.yaml`:
- Identity & lifecycle: `schema` (`"1"`), `id` (`<NNNN-slug>`), `type` (e.g. `"feat"`, `"fix"`, `"docs"`, `"chore"`, `"refactor"`, `"trivial"`), `status` (`"draft"` | `"approved"` | `"in_review"` | `"done"`), `phase` (`"research"` | `"plan"` | `"implement"` | `"verify"`).
- Attribution per phase: `research_tool`, `research_model`, `plan_tool`, `plan_model`, `implement_tool`, `implement_model`, `verify_tool`, `verify_model` (`""` before that phase runs; `"unknown"` / `"unspecified"` allowed).
- Skip reasons: `research_skipped_reason` (`""` unless research skipped for a trivial task), `verify_skipped_reason` (`""` unless verify skipped for `type: "trivial"`).
- Approval: `approved_by` (e.g. `"<name> (chat)"`, or `"unrecorded (pre-0003)"` only for migrated pre-0003 tasks), `approved_at` (`"YYYY-MM-DD"`, or `""` only when `approved_by` is `"unrecorded (pre-0003)"`).
- Delivery: `base_branch`, `task_branch`, `pull_request` (e.g. `"#3"`; blank before Plan opens the draft PR or if unverifiable for a migrated task).
- Timestamp: `updated` (`"YYYY-MM-DD"`).

### Status & phase lifecycle (with `verify` and `in_review`)

Allowed statuses: `"draft" | "approved" | "in_review" | "done"`.
Allowed phases: `"research" | "plan" | "implement" | "verify"`.

- `phase: "research"`, `status: "draft"`: exploring and writing `research.md`.
- `phase: "plan"`, `status: "draft"`: publish the plan and open or reuse its **draft PR** (clearly mark the title not ready if the host lacks drafts). Record the PR reference and push it before reporting and waiting for explicit approval. Push later plan revisions to the same PR.
- `phase: "implement"`, `status: "approved"`: explicit human approval recorded; implement and log the changes, run checks, then push the handoff to the existing draft PR. Keep this phase until the verifier can publish evidence or a valid skip.
- `phase: "verify"`, `status: "approved"`: Verify records its findings in `verify.md` and pushes them to the draft PR; a FAIL invokes the defect loop without marking the PR ready.
- `phase: "verify"`, `status: "in_review"`: every AC in `verify.md` is `PASS` (or `type: "trivial"` with `verify_skipped_reason`); AC table added to PR description and PR marked **ready for review**.
- `phase: "verify"`, `status: "done"`: record only after confirming Verify passed (or was validly skipped), review and QA passed, and the delivery PR merged. If the completion record must be updated on the base branch, land that metadata through a follow-up PR, never a direct push. Until merge, keep `in_review`.

*Note for review*: Confirm `status: "in_review"` separating the verified, ready-for-review PR from the draft PR used for planning and implementation.

### Phase entry and closeout

- At each phase start and before each plan revision, check for staged, unstaged, and untracked changes before editing or syncing. On a dirty start, report the paths and wait without discarding, stashing, staging, or publishing them.
- Close every phase and plan revision with `check.sh`, a commit of its artifacts, a push to the remote task branch, and a report with the commit hash and push outcome. **Stop** means commit, push, report, then wait. A push failure must be reported with the exact error; retain the local commit and stop. No completed phase leaves its own work uncommitted.
- Task-branch pushes are allowed in non-interactive mode too, but do not grant approval. Never commit or push directly to the base branch.

### Item 9 (template hygiene) — Revised Option A

Because task `0003` migrates `0001-bootstrap` and `0002-review-frontmatter` in place so both pass the new checker as live artifacts:
- Keep `0001-bootstrap` and `0002-review-frontmatter` migrated in `docs/tasks/` for this PR.
- Document in `README.md` and `AGENTS.md` that downstream projects created from `rpi-kit` start with only `docs/tasks/_template/` (with cleanup command `rm -rf docs/tasks/[0-9][0-9][0-9][0-9]-*`), and that `rpi-kit` removes completed `000*` folders in a dedicated cleanup PR after `0003` merges (preserving history in git/PRs).

*Note for review*: Confirm this split (migrate in `0003`, clean up `0001`–`0003` in a follow-up PR) vs. moving them to `meta/tasks/`.

### Item 10 (task IDs & concurrency) — Non-derived IDs

- **Non-derived task IDs**: New tasks use `YYYYMMDD-<4hex>-<slug>` (e.g. `20261220-a1b2-auth`), matching `^[0-9]{8}-[a-z0-9][a-z0-9-]*$` (so `YYYYMMDD-<slug>` is also valid). Never derive an ID from existing task numbers in `docs/tasks/`.
- **Legacy pre-0003 IDs**: Keep `0001-bootstrap` and `0002-review-frontmatter` folder names untouched so git history and PR links stay intact; `scripts/check.sh` allows `^[0-9]{4}-[a-z0-9][a-z0-9-]*$` only for migrated pre-0003 tasks (`approved_by: "unrecorded (pre-0003)"`).
- **Transition task `0003-workflow-rules`**: Recommended to keep `0003-workflow-rules` during this PR (exempted as the transition task via an explicit check, or rename to `20261220-workflow-rules` on approval — flagged for review).
- **No central index/registry**: Never maintain a shared task list or index file.
- **Dedicated workflow tasks**: `AGENTS.md`, `.agents/skills/`, `docs/tasks/_template/`, and `scripts/check.sh` change only in tasks dedicated to that purpose.
- **Overlap & sync**: Research lists open tasks and open PRs touching the same files; Plan records any overlap. Sync the task branch with the base branch before `implement` and again before `verify`; if files listed in `plan.md` changed upstream, apply the scope-change procedure.
- **CI note**: The base branch must always pass `scripts/check.sh`; `README.md` notes this should be enforced by CI on every PR (CI config itself is out of scope).

*Note for review*: Confirm keeping `0003-workflow-rules` vs. renaming it to `20261220-workflow-rules` when implementing.

### Item 13 (`tool`/`model` values)

Non-placeholder values like `"unknown"` and `"unspecified"` are allowed for `*_tool` and `*_model`; explicit template placeholders (`<tool>`, `<model>`, `<name> (chat)`, `<type>`, `<reason>`, `NNNN-slug`, `YYYYMMDD-xxxx-slug`, `YYYY-MM-DD`) are rejected outside `_template/`.

### Migrated pre-0003 tasks (`0001`, `0002`)

Do not fabricate `verify.md` or invent verification results. Leave `verify_tool`, `verify_model`, and `verify_skipped_reason` as `""` and `phase: "implement"`. Strictly scope the pre-0003 exception in `scripts/check.sh` to `approved_by: "unrecorded (pre-0003)"` so empty `approved_at`, empty `pull_request`, missing `research.md`, and missing `verify.md` do not fail for `0001` or `0002`.

## Work items (in dependency order)

### 1. Define rules, 21-key `task.yaml` schema, and lifecycle in `AGENTS.md`
- **Files**: `AGENTS.md`
- **Changes**: Rewrite `AGENTS.md` (`<= 80` lines) as the single source of truth covering:
  - Four phases: **Research → Plan → Implement → Verify** (`research.md`, `plan.md`, `code + log.md`, `verify.md`) plus `task.yaml` (`schema: "1"`, flat `key: "value"` subset, prose-only `.md` files).
  - Status/phase lifecycle (`draft` | `approved` | `in_review` | `done`), with `done` only when verify has passed and the PR is merged after review and QA.
  - Verification (`scripts/check.sh` must pass before finishing any phase; fix files rather than loosening it).
  - Plan-mode rule (kept once here, removed from `rpi-plan`).
  - Approval gate: always stop after writing `plan.md`; set `approved` only after explicit human approval in the current session naming that plan (never non-interactively); record `approved_by`/`approved_at` in `task.yaml` and quote the approval message in `log.md`; any content edit to an approved plan resets `status` to `draft`.
  - One-line pointer to the scope-change procedure in `.agents/skills/rpi-plan/SKILL.md`.
  - One-line pointer to the Verify phase (independent check of every AC with evidence, never fixes code) in `.agents/skills/rpi-verify/SKILL.md`.
  - Defect loop (plan right/code wrong → same task/branch/PR, no re-approval; plan wrong/incomplete → `draft` + `## Amendments`, stop for approval; merged/out-of-scope → new task/branch/PR).
  - Phase entry and closeout: define the dirty-worktree guard, define **stop**, require commit and push of phase artifacts and all plan revisions, and require the closing report with hash and push result or exact failure reason. Allow non-interactive task-branch pushes and forbid base-branch pushes.
  - PR delivery: branch `task/<id>` from the remote default branch (different target only if explicitly named in chat and recorded in `plan.md`). Plan opens the draft PR; Implement pushes to it; Verify marks it ready only after passing. If PR operations are unavailable, report the blocker and stop.
  - Starting a task with non-derived IDs (`YYYYMMDD-xxxx-slug`, never derived from existing numbers), no central task index/registry, dedicated tasks for workflow/meta files (`AGENTS.md`, skills, templates, `scripts/check.sh`), base branch always passes `check.sh`, template hygiene (item 9), and `unknown`/`unspecified` allowance.
- **Acceptance criteria**: `AC-1`, `AC-2`.

### 2. Migrate tasks `0001-bootstrap`, `0002-review-frontmatter`, and `0003-workflow-rules`
- **Files**:
  - `docs/tasks/0001-bootstrap/task.yaml` (new) + strip frontmatter from `plan.md`, `log.md` (no other content edits)
  - `docs/tasks/0002-review-frontmatter/task.yaml` (new) + strip frontmatter from `research.md`, `plan.md`, `log.md` (no other content edits)
  - `docs/tasks/0003-workflow-rules/task.yaml` (new) + strip frontmatter from `research.md`, `plan.md`, `log.md` (preserve `## Addendum`s, `## Amendments`, and `approved_by`/`approved_at` in `task.yaml`)
- **Exact migration values**:
  - `0001-bootstrap/task.yaml`: `schema: "1"`, `id: "0001-bootstrap"`, `type: "chore"`, `status: "done"`, `phase: "implement"`, `research_tool: ""`, `research_model: ""`, `plan_tool: "copilot-cli"`, `plan_model: "claude-sonnet-5.5"`, `implement_tool: "copilot-cli"`, `implement_model: "gemini-helium"`, `verify_tool: ""`, `verify_model: ""`, `research_skipped_reason: ""`, `verify_skipped_reason: ""`, `approved_by: "unrecorded (pre-0003)"`, `approved_at: ""`, `base_branch: "main"`, `task_branch: "rpi-kit-bootstrap-implement"`, `pull_request: "#2"`, `updated: "2026-12-20"`.
  - `0002-review-frontmatter/task.yaml`: `schema: "1"`, `id: "0002-review-frontmatter"`, `type: "fix"`, `status: "done"`, `phase: "implement"`, `research_tool: "copilot-coding-agent"`, `research_model: "unspecified"`, `plan_tool: "copilot-coding-agent"`, `plan_model: "unspecified"`, `implement_tool: "copilot-coding-agent"`, `implement_model: "unspecified"`, `verify_tool: ""`, `verify_model: ""`, `research_skipped_reason: ""`, `verify_skipped_reason: ""`, `approved_by: "unrecorded (pre-0003)"`, `approved_at: ""`, `base_branch: ""`, `task_branch: ""`, `pull_request: ""`, `updated: "2026-12-20"`.
  - Record the migration in `docs/tasks/0003-workflow-rules/log.md` only (do NOT edit `0001` or `0002` log bodies; do NOT fabricate `verify.md` for `0001` or `0002`).
- **Acceptance criteria**: `AC-3`, `AC-4`.

### 3. Update `docs/tasks/_template/`
- **Files**:
  - `docs/tasks/_template/task.yaml` (new, 21 keys, `schema: "1"`, double-quoted placeholders including `id: "YYYYMMDD-xxxx-slug"`)
  - `docs/tasks/_template/research.md` (remove frontmatter; add `Open tasks / PRs overlap` subsection)
  - `docs/tasks/_template/plan.md` (remove frontmatter; add `Overlap`, `## Amendments`, and `AC-1`/`AC-2` acceptance-criteria skeleton)
  - `docs/tasks/_template/log.md` (remove frontmatter; reference `AC-1`/`AC-2`)
  - `docs/tasks/_template/verify.md` (new, no frontmatter, AC verification table `AC ID | Method | Evidence | Result` + independence note + overall verdict)
- **Acceptance criteria**: `AC-5`.

### 4. Update existing skills and create `.agents/skills/rpi-verify/SKILL.md`
- **Files**:
  - `.agents/skills/rpi-research/SKILL.md`
  - `.agents/skills/rpi-plan/SKILL.md`
  - `.agents/skills/rpi-implement/SKILL.md`
  - `.agents/skills/rpi-verify/SKILL.md` (new)
- **Changes**:
  - Double-quote both `name` and `description` in all four `SKILL.md` frontmatters so they share the exact flat YAML subset as `task.yaml`.
  - Remove rules duplicated from `AGENTS.md` (plan-mode sentence, full `task.yaml` key list, fixing-checker phrasing); point to `AGENTS.md`.
  - All four skills invoke the shared dirty-worktree preflight and closing report in `AGENTS.md`; they do not restate the policy.
  - `rpi-research`: branch from resolved default branch; list open tasks and open PRs touching the same files; update `task.yaml` (`research_tool`, `research_model`, `updated`); prose-only `research.md`.
  - `rpi-plan`: remove "when applicable"; research may be skipped only for trivial tasks (`research_skipped_reason` in `task.yaml` and `"Research: skipped"` with reason in `plan.md`). Record any upstream file overlap (or "none") from research. Require stable `AC-1`, `AC-2`… IDs in `plan.md`, `## Amendments`, resolved base/task branch. Add the **full scope-change procedure**:
    - If a scope change invalidates/extends findings, append a dated `## Addendum` to `research.md`; otherwise note in `log.md` that research is unaffected.
    - Before approval: rewrite affected work items in `plan.md` in place, re-checking dependency order and acceptance criteria (do not just append).
    - After approval: reset `task.yaml` `status` to `"draft"` and describe the delta under `## Amendments`.
    - In both cases, publish the revised draft to the same PR and stop for approval. Restore draft PR status if a revision invalidates verification on a previously ready PR.
    - First plan: commit and push the checked draft, then open the draft PR with a task-folder link, AC IDs, and check results. Record the PR reference in `task.yaml`, check again, commit and push the reference, and report the resulting hash. On later rounds, reuse the existing draft PR. Stop for explicit approval; publishing the draft does not approve it.
  - `rpi-implement`: After preflight, sync with the base branch (if files listed in `plan.md` changed upstream, apply the scope-change procedure). Require `status: "approved"` and recorded approval, quote the approval in `log.md`, and reference AC IDs there. If the plan is wrong or scope changes, reset it to draft and stop through the amendment procedure. After checks pass, commit and push to the **existing draft PR**, report the handoff hash, and leave the PR not ready.
  - `rpi-verify` (new):
    - **Sync the task branch with the base branch first** (if files listed in `plan.md` changed upstream, stop and apply the scope-change procedure).
    - Inputs: approved `plan.md`, `task.yaml`, and task branch diff/changes (`log.md` is explicitly **not** evidence).
    - Independence: preferably a different session, ideally a different tool or model provider; record `verify_tool` and `verify_model` in `task.yaml`. If the same session or model implemented the task, state that explicitly in `verify.md`.
    - Output: `docs/tasks/<id>/verify.md` with one row per AC (`AC ID | Method | Evidence | Result` with `PASS`/`FAIL`) and an overall verdict.
    - Never fixes code: any `FAIL` triggers the defect loop (code vs. plan → implement; plan wrong/incomplete → plan `draft` + `## Amendments` + stop for approval).
    - Skip only when `type: "trivial"` with non-empty `verify_skipped_reason` in `task.yaml`.
    - If every AC is `PASS`, publish the evidence and AC table to the existing PR before marking it ready for review and recording `status: "in_review"`. Follow the documented trivial-only skip path without inventing evidence. If a push fails, stop and leave the PR not ready.
    - Leave the task `in_review` at Verify closeout; record `done` only as specified in the post-merge lifecycle.
- **Acceptance criteria**: `AC-6`, `AC-7`.

### 5. Update `README.md`
- **Files**: `README.md`
- **Changes**: Document project setup and template hygiene, non-derived IDs (`YYYYMMDD-xxxx-slug`) and `task.yaml`, and the four-phase flow: Plan opens the draft PR, Implement updates it, Verify makes it ready, and merge follows. Explain phase publication/closeout and note that CI should enforce `sh scripts/check.sh` on every PR; CI configuration stays out of scope.
- **Acceptance criteria**: `AC-8`.

### 6. Rework `scripts/check.sh` around the flat YAML subset parser and Verify checks
- **Files**: `scripts/check.sh`
- **Changes**:
  - Keep `#!/bin/sh`, `set -eu`, POSIX-only utilities, `sh` and `dash` compatibility, and full failure accumulation before exit.
  - Strip optional leading UTF-8 BOM (`\xef\xbb\xbf`) on line 1 for both `task.yaml` and `SKILL.md` (and when checking task `.md` files for stray frontmatter).
  - Single flat-subset parser shared by `task.yaml` and `SKILL.md` frontmatter:
    - Accept only blank lines, standalone comment lines (`^[ \t]*#`), and `key: "value"` (`^[a-z][a-z0-9_]*: "[^"\\]*"$`).
    - Reject with clear error messages: missing space after colon, unquoted values, single-quoted values, escape sequences (`\` inside quotes), unclosed quotes, trailing inline comments/garbage, nesting/indented keys, lists (`- `), anchors (`&`), aliases (`*`), block scalars (`>`, `|`), multi-line values, and duplicate keys.
  - Required files list adds `.agents/skills/rpi-verify/SKILL.md`, `docs/tasks/_template/task.yaml`, and `docs/tasks/_template/verify.md`.
  - Reject any `*.md` file inside `docs/tasks/<task>/` starting with `---` frontmatter.
  - Validate every `docs/tasks/<task>/task.yaml` (including `_template`):
    - All 21 required keys present; `schema` must be `"1"` (missing or unknown fails).
    - `status` ∈ `{draft, approved, in_review, done}`; `phase` ∈ `{research, plan, implement, verify}`.
  - Additional checks outside `_template/`:
    - `id` equals containing folder name and matches non-derived format `^[0-9]{8}-[a-z0-9][a-z0-9-]*$` (legacy `^[0-9]{4}-[a-z0-9][a-z0-9-]*$` allowed strictly for pre-0003 migrated tasks where `approved_by: "unrecorded (pre-0003)"`, and optionally transition task `0003-workflow-rules`).
    - `updated` matches ISO date `^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$`.
    - `approved_at`, if non-empty, matches ISO date.
    - No template placeholders remain (`<tool>`, `<model>`, `<name> (chat)`, `<type>`, `<reason>`, `NNNN-slug`, `YYYYMMDD-xxxx-slug`, `YYYY-MM-DD`). Non-placeholders `unknown` and `unspecified` are allowed.
    - Expected `.md` files exist for current phase (exempt pre-0003 migrated tasks where `approved_by: "unrecorded (pre-0003)"`):
      - `research.md` required when `phase` is `research`, OR when `phase` is `plan`/`implement`/`verify` and `research_skipped_reason` is empty.
      - `plan.md` required when `phase` is `plan`, `implement`, or `verify`.
      - `log.md` required when `phase` is `implement` or `verify`.
      - `verify.md` required when `phase` is `verify` (or `status` is `in_review`/`done`) unless `type` is `"trivial"` and `verify_skipped_reason` is non-empty.
    - Skip-verify rule: if `verify_skipped_reason` is non-empty and `type` is not `"trivial"`, fail.
    - Orphan `verify.md`: if `verify.md` exists, `plan.md` must exist.
    - AC coverage: when `verify.md` exists, extract every AC ID (`AC-[0-9]+`) defined in `plan.md`'s Acceptance criteria section and verify each appears in `verify.md`.
    - `FAIL` blocks `done` (and `in_review`): if `verify.md` contains a table row with result `FAIL`, fail when `status` is `"done"` or `"in_review"`.
    - Approval coherence: when `status` is `approved`, `in_review`, or `done`, `approved_by` must be non-empty and `approved_at` must be a valid ISO date — except `approved_by: "unrecorded (pre-0003)"` with `approved_at: ""`.
    - PR coherence: allow an empty `pull_request` during Research and the first draft Plan push. Require it from Implement onward and for `approved`, `in_review`, or `done`, subject to the migrated-task exception. Check recorded state only; do not query remote PR status.
  - Validate `.agents/skills/*/SKILL.md` frontmatter with the same flat-subset parser; `name` and `description` non-empty and `name` matches folder name.
- **Acceptance criteria**: `AC-9`, `AC-10`.

### 7. Exercise the checker and hand off through the existing draft PR
- **Files**: `docs/tasks/0003-workflow-rules/log.md`, `docs/tasks/0003-workflow-rules/verify.md` (during verify phase)
- **Changes**:
  - Run the full 29-row negative-test matrix in a temporary copy (`mktemp -d`) under both `sh` and `dash`; record results in `log.md`; delete temp dir.
  - Run `sh scripts/check.sh`, `dash scripts/check.sh`, `wc -l AGENTS.md`, and vendor-neutral grep check.
  - Commit each work item separately to `task/0003-workflow-rules` with `log.md` entries referencing `AC-*` IDs. Run both shells before each commit; preserve checks at each work-item boundary.
  - Reuse the planning PR against `main`. At Implement closeout, push the AC and check summary and report its hash. Do not open a second PR or mark the existing one ready.
  - Verify independently where possible; otherwise disclose the shared session or model. Publish the evidence commit, post the AC table, mark the existing PR ready only on a pass, and record and push `status: "in_review"`. Report the resulting hash and push outcome.
- **Acceptance criteria**: `AC-11`, `AC-12`.

## Acceptance criteria

- `AC-1`: `AGENTS.md` stays vendor-neutral and `<= 80` lines, and covers the four-phase workflow and existing rules, including a clean-worktree guard, the definition of stop, task-only pushes including non-interactive runs, and phase closeout reports with hash and exact push failure reason if applicable.
- `AC-2`: No duplication of the plan-mode rule, full `task.yaml` field list, full scope-change procedure, or full verify procedure between `AGENTS.md` and `.agents/skills/*/SKILL.md`.
- `AC-3`: `docs/tasks/0001-bootstrap/task.yaml` and `docs/tasks/0002-review-frontmatter/task.yaml` exist with `schema: "1"` (21 keys), accurate verifiable metadata (`0001`: `main`/`rpi-kit-bootstrap-implement`/`#2`; `0002`: `""` for branch/PR; both `approved_by: "unrecorded (pre-0003)"`, `approved_at: ""`, empty verify fields, no fabricated `verify.md`, legacy IDs preserved), and all `.md` files in `0001`/`0002` have zero frontmatter and unchanged body prose.
- `AC-4`: `docs/tasks/0003-workflow-rules/task.yaml` exists with `schema: "1"` (21 keys), and its `.md` files have zero frontmatter; migration is recorded in `0003`'s `log.md` only.
- `AC-5`: `docs/tasks/_template/` has `task.yaml` (21 keys, `schema: "1"`, double-quoted placeholders including `id: "YYYYMMDD-xxxx-slug"`), frontmatter-free `{research,plan,log,verify}.md`, overlap sections in `research.md`/`plan.md`, `## Amendments` and `AC-1`/`AC-2` criteria in `plan.md`, and the AC verification table in `verify.md`.
- `AC-6`: All four `SKILL.md` files (including new `.agents/skills/rpi-verify/SKILL.md`) have double-quoted `name` and `description` frontmatter passing the shared flat-subset parser, and retain `Inputs`, `Steps`, `Output`, `Exit criteria`.
- `AC-7`: All skills invoke shared preflight and closeout. Research lists overlap; Plan records it, removes "when applicable" and duplicate plan-mode wording, defines scope changes and opens or reuses the draft PR; Implement and Verify sync after preflight and use the same PR. Verify excludes `log.md` as evidence, records independence and AC results, never fixes code, and permits only trivial skips.
- `AC-8`: `README.md` matches `AGENTS.md` and `scripts/check.sh` on `task.yaml`, non-derived task IDs, four-phase RPIV, draft PR → verify → ready-for-review, CI enforcement note for the base branch, and template hygiene.
- `AC-9`: `sh scripts/check.sh` and `dash scripts/check.sh` exit `0` on the finished repo with zero external dependencies beyond POSIX utilities.
- `AC-10`: Every row in the 29-row negative-test matrix below fails/passes as specified in a temporary copy under both `sh` and `dash`, with no fixtures left in the repo.
- `AC-11`: The original planning PR targets `main`, links the task folder, and receives the checked implementation commit on the same task branch; the handoff reports its hash and push result and leaves that PR draft.
- `AC-12`: Review of the Verify procedure and template confirms one method, evidence, and result per AC, an independence disclosure, an overall verdict, and rules for publishing the table and promoting the same PR only after a pass. Actual recording and promotion are phase exit steps, not prerequisites for verifying this criterion.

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
| 14 | Stray frontmatter in task `.md` | `---\nstatus: draft\n---` at top of `research.md` or `verify.md` | FAIL | prose starting with `# Research:` / `# Verify:` | OK |
| 15 | `SKILL.md` uses same flat subset | unquoted `name: rpi-verify` or single-quoted `description: '...'` | FAIL | double-quoted `name` and `description` | OK |
| 16 | `id` matches folder name | `id: "9999-other"` in `0003-workflow-rules/task.yaml` | FAIL | `id: "0003-workflow-rules"` | OK |
| 17 | `status` and `phase` enums | `status: "foo"` or `phase: "review"` | FAIL | `status: "in_review"`, `phase: "verify"` | OK |
| 18 | ISO date checks | `updated: "2026-13-01"` or `approved_at: "20-12-2026"` | FAIL | `updated: "2026-12-20"`, `approved_at: "2026-12-20"` | OK |
| 19 | Placeholders outside `_template/` | `verify_tool: "<tool>"` or `updated: "YYYY-MM-DD"` | FAIL | `verify_tool: "unknown"`, `verify_model: "unspecified"` | OK |
| 20 | Required `.md` files for phase | `phase: "plan"` with `plan.md` deleted; or `phase: "verify"` with `verify.md` deleted and no trivial skip | FAIL | `phase: "verify"` with `verify.md` (or `type: "trivial"` + `verify_skipped_reason`) | OK |
| 21 | Approval coherence | `status: "approved"` with `approved_by: ""` or `approved_at: ""` | FAIL | `status: "approved"` with `approved_by: "alice (chat)"`, `approved_at: "2026-12-20"` | OK |
| 22 | Migrated pre-0003 task exception | `status: "done"` with `approved_by: "unrecorded (pre-0003)"` AND invalid `approved_at: "not-a-date"` | FAIL | `0001-bootstrap` & `0002-review-frontmatter` with `approved_by: "unrecorded (pre-0003)"`, `approved_at: ""`, no `verify.md` | OK |
| 23 | PR required after the initial plan handoff | non-legacy task in Implement or Verify, or in `approved`, `in_review`, or `done`, with `pull_request: ""` | FAIL | draft Research or first draft Plan with an empty reference; approved Implement with `pull_request: "#3"` | OK |
| 24 | Missing AC row in `verify.md` | `plan.md` defines `AC-1`, `AC-2` and `verify.md` lists only `AC-1` | FAIL | `verify.md` lists both `AC-1` and `AC-2` | OK |
| 25 | `FAIL` row blocks `status: "done"` | `verify.md` contains a row with `FAIL` and `task.yaml` has `status: "done"` (or `"in_review"`) | FAIL | all rows `PASS` and `status: "in_review"` / `"done"` | OK |
| 26 | Verify skipped on non-trivial task | `type: "feat"` with `verify_skipped_reason: "quick"` | FAIL | `type: "trivial"` with `verify_skipped_reason: "typo fix"` | OK |
| 27 | `verify.md` with no matching `plan.md` | `verify.md` exists while `plan.md` is deleted | FAIL | both `plan.md` and `verify.md` exist | OK |
| 28 | Non-derived task ID format | new task folder `0099-sequential` with `id: "0099-sequential"` | FAIL | `20261220-a1b2-feature` with `id: "20261220-a1b2-feature"` | OK |
| 29 | Failure accumulation | multiple invalid keys/files in same run | FAIL listing all errors | valid repo | OK |

## Risks

- **Tight `AGENTS.md` line budget (`<= 80` lines)**: Keep wording crisp and push procedural detail (scope-change procedure, verify procedure) into `.agents/skills/*/SKILL.md`.
- **Template hygiene split (item 9)**: Migrated `0001`/`0002` stay in `docs/tasks/` on this PR; downstream users before a follow-up cleanup PR see them until the documented cleanup runs.
- **POSIX `awk` regexes**: Avoid `\d` and 3-arg `match()`; test every row under both `sh` and `dash`.
- **Pre-0003 exception scoping**: Only `approved_by: "unrecorded (pre-0003)"` exempts empty `approved_at`, empty `pull_request`, missing `research.md`, and missing `verify.md`. New tasks never qualify.
- **Same-session verification**: Prefer a different session/model for Verify; if unavailable for `0003`, record that explicitly in `verify.md` per the rule.

## Out of scope

- GitHub Actions / CI workflows.
- Permanent test-fixture directory in the repository.
- Tool-specific configuration files or integrations.
- Deleting `0001-bootstrap` / `0002-review-frontmatter` in this task (deferred to a post-`0003` template-hygiene cleanup PR).

## Amendments


