---
status: approved
task: 20261220-workflow-rules
phase: plan
tool: copilot-cli
model: gpt-6.2-sol
updated: 2026-12-20
---

# Plan: workflow state, independent verification, and parallel delivery

## Goal and delivery

Update the vendor-neutral workflow to Research → Plan → Implement → Verify. Keep the existing branch `task/0003-workflow-rules` and draft PR #3 against `main` (the remote default resolved via `git ls-remote --symref origin HEAD`). The task ID and folder are now `20261220-workflow-rules`; the branch name intentionally differs and the log records why. At the concurrency research baseline, no other open task or PR overlapped. Recheck overlap and upstream planned-file changes at the phase boundaries below.

This plan is draft. Only explicit human approval naming `docs/tasks/20261220-workflow-rules/plan.md` in the current session unlocks implementation. Publishing the draft does not approve it.

## Clean export and ownership

- **Human decision (2026-12-20):** Use a clean export, not a full repository copy. Keep the sole framework file manifest at `.agents/rpi/export-paths.txt`, one literal repository-relative file or directory per line, with no globs. List the framework-owned paths below (name each RPI skill directory explicitly), plus `README.md`, `AGENTS.md`, and `scripts/check.sh` as clean-export seeds. A future installer can consume this manifest; implementing the installer is out of scope.
- **Framework-owned, replaced on upgrade:** `.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, and `scripts/test-rpi-check.sh`.
- **Project-owned, never overwritten or removed by a framework upgrade:** `AGENTS.md`, `scripts/check.sh`, and real `docs/tasks/<id>/` folders. README is an export seed, not a replacement target. Project seeds are supplied on fresh export only; the manifest is an export allowlist, not permission to overwrite project files.
- **Generic seeds until the installer exists:** Keep root `AGENTS.md`, `README.md`, and `scripts/check.sh` usable in any project without edits. Put rpi-kit-specific contributor notes and clean-export instructions in `docs/DEVELOPMENT.md`, which the manifest must not export. In the future installer task, introduce dedicated seed files under `.agents/rpi/seeds/`; do not create them here.

## Format and state decisions

- `task.yaml` is the only structured task state; `research.md`, `plan.md`, `log.md`, and `verify.md` have no frontmatter after cutover. Skill frontmatter retains its delimiters and uses the same parser. The flat subset is exactly one top-level `key: "value"` per line, one space after the colon, lower-case keys with digits/underscores after the first letter, no escapes or control characters in values, and no inline comments. Blank lines and standalone comments are allowed; tolerate a leading UTF-8 BOM and CRLF. Reject duplicate keys, anchors, aliases, lists, blocks, nesting, multiline values and all other syntax with path and line diagnostics.
- Schema `"1"` requires these 21 keys: `schema`, `id`, `type`, `status`, `phase`; `research_tool`, `research_model`, `plan_tool`, `plan_model`, `implement_tool`, `implement_model`, `verify_tool`, `verify_model`; `research_skipped_reason`, `verify_skipped_reason`; `approved_by`, `approved_at`; `base_branch`, `task_branch`, `pull_request`; `updated`. Reject unknown schema versions and keys. Require the exact ID of the containing folder, using `YYYYMMDD-slug` (lowercase alphanumeric slug segments separated by single hyphens). Use today's date and a descriptive slug; on collision choose a new short random suffix, never a sequence derived from other tasks. No registry. `task_branch` must be recorded but is **not** validated against `id`; `base_branch` is recorded separately.
- `type` is the closed set `change | trivial | spike | epic`. Use `change` for this task. Only the `trivial` profile has special rules now: either research or Verify may be skipped only with its own non-empty reason; for research also state `Research: skipped` and why in the plan. No behavior specific to `spike` or `epic`.
- Require `updated` and nonblank `approved_at` values in ISO `YYYY-MM-DD` form with valid calendar dates. Require both approval fields after approval and clear both on return to draft. Phase attribution is blank before a phase runs or when it is skipped; `unknown` and `unspecified` are valid attribution when needed. Quoted placeholders are allowed in `_template/` only, not in real task state. `pull_request` may be blank while drafting the first plan, but is required once approved.
- Canonical AC definitions are lines `- AC-N: ...` under `## Acceptance criteria` in the plan, with unique positive IDs never reused for new criteria after approval. Verify uses a four-column Markdown table, `AC ID | Method | Evidence | Result`, followed by an overall verdict. Require exactly one row per defined ID, no unknown IDs, and nonblank method/evidence. Use plain cells (encode literal pipes as `&#124;`). Only the trimmed **Result** cell is compared to the exact literals `PASS` and `FAIL`; ignore those words in other cells or prose. The checker validates the table, not the truth of its evidence.

### Lifecycle and backward transitions

| Phase / status | Entry and exit |
|---|---|
| `research / draft` | Explore, record findings and overlapping open tasks/PRs, commit and push. |
| `plan / draft` | Write or revise the plan. Commit and push, open or reuse the draft PR, record its reference in a checked commit and push it, report, then wait. When drafts are unavailable, mark the PR not ready in its title. |
| `implement / approved` | Record explicit approval and quote the message in the log. Sync against the current base, implement and check, commit and push to the same draft PR. Keep this phase until Verify can publish a report or valid skip. |
| `verify / approved` | Sync again; independently produce and push verification evidence. A FAIL cannot make the PR ready. |
| `verify / verified` | All Verify results passed, or the task has a valid trivial skip. Publish the evidence table (or explicit skip reason) in the PR and mark it ready only after the checked verification state is pushed. This is the final task-branch status. |

A `verified` task on the base branch is done by definition after review/QA and merge. There is no `done` status and no post-merge bookkeeping PR.

- If code misses a correct plan, return to `implement / approved` on the same branch and PR, log the defect, keep approval, and rerun Verify. If the plan is wrong, incomplete, or edited after approval, return to `plan / draft`, clear approval, describe only the delta under `## Amendments`, and wait for fresh named approval. If any planned file changed upstream before Implement or Verify, apply this scope-change procedure instead of silently continuing.
- Before either backward transition, restore draft PR status if previously ready. Invalidate the current verification state, attribution and skip reason; preserve the preceding evidence in git history, not as the active `verify.md`. The verifier never fixes code. A defect discovered after merge or outside scope starts a new task and PR.
- Before any phase or revision, inspect staged, unstaged, and untracked changes. If dirty, report the paths and wait without altering them. At each phase and plan-round closeout, check, commit the owned changes, push only the task branch (allowed in non-interactive mode), and report the hash and push outcome. **Stop** means commit, push, report, then wait. On push failure retain the commit, report the exact error, and stop; never push the base branch.

## Work items (dependency order)

1. **Set workflow policy and freeze the schema.** Files: `AGENTS.md`, `.agents/rpi/WORKFLOW.md`. Put the four phases, artifact locations, schema/lifecycle, approval, defect loop, closeout, non-derived IDs, no registry, dedicated-task-only framework changes, and remote base resolution in `WORKFLOW.md`. Define plan mode once there, point to `rpi-plan` for scope changes, and use one short line pointing to `rpi-verify`. Keep project-owned `AGENTS.md` a short generic seed (at most 80 lines); start its instructions with the exact line: “Before doing anything else, read .agents/rpi/WORKFLOW.md. Do not edit files or run git commands until you have read it.” Leave project-specific notes for the adopting project. **AC-1, AC-13, AC-14.**
2. **Remove historical examples; do not migrate them.** Files: `docs/tasks/0001-bootstrap/{plan,log}.md`, `docs/tasks/0002-review-frontmatter/{research,plan,log}.md`, and active `log.md`. Confirm PR #2 includes both old task folders, delete all five files, and log the removal. Do not retain local copies, create task YAML for them, or add compatibility exceptions. **AC-3.**
3. **Cut over artifacts and the checker together.** Files: five template files (`task.yaml`, `research.md`, `plan.md`, `log.md`, `verify.md`); active `task.yaml`, `research.md`, `plan.md`, `log.md`; all four skill frontmatters; `scripts/rpi-check.sh` and `scripts/check.sh`. Apply the settled schema to the active task, recording approval and its PR without rewriting existing body prose merely to migrate it. Convert templates to the new format, include overlap and amendment headings and AC references, and quote skill frontmatter. In the same checkable work item, replace the frontmatter decoder with `rpi-check.sh`, retaining required-file, malformed-document and skill-name checks. Keep `check.sh` as a generic project-owned seed: run the workflow check and provide a project-check extension point, with an aggregate failure exit and no rpi-kit-specific tests. Implement the structural rules below without any compatibility path. **AC-4, AC-5, AC-6, AC-9, AC-15.**
4. **Automate the checker matrix.** File: `scripts/test-rpi-check.sh`. Generate a valid scaffold and each positive/negative fixture in isolated temporary directories outside the repository. Run `rpi-check.sh` under both `sh` and `dash` per case. Compare exact expected exit codes and case-specific diagnostic text, reporting case, shell, and mismatch; run the remaining cases, then exit non-zero if any fail. Clean up on success, failure, and handled signals. Do not retain fixtures or depend on project tasks or customized project checks. **AC-10.**
5. **Complete the skills.** Files: `.agents/skills/rpi-research/SKILL.md`, `.agents/skills/rpi-plan/SKILL.md`, `.agents/skills/rpi-implement/SKILL.md`, `.agents/skills/rpi-verify/SKILL.md`. All use preflight/closeout from `.agents/rpi/WORKFLOW.md` without repeating it. Research records overlapping paths/open tasks and PRs (distinguish none from unavailable). Plan records overlap and ACs; removes “when applicable” and duplicate plan-mode wording; opens/reuses the draft PR. For scope changes, append a dated research addendum when findings change, otherwise log no research impact; rewrite affected draft items in place, or record only an amendment after approval; log every round and publish it before waiting. Add a literal `## Self-review` step before publication: confirm dependencies, non-circular ACs and coverage, and count work items, distinct files, and ACs. If oversized, propose a split or one item per session. Implement syncs and updates the existing draft PR. Verify syncs and uses the approved plan, `task.yaml`, and branch diff, not `log.md` claims. Prefer another session and ideally another tool/provider; record verifier attribution and disclose a shared session or model. Verify independently executes checkable commands (including the checker harness for this task), produces the evidence table and verdict, follows rollback rules without fixing code, and alone promotes the PR after passing. **AC-2, AC-7, AC-12.**
6. **Publish the manifest and document clean export.** Files: `.agents/rpi/export-paths.txt`, `README.md`, `docs/DEVELOPMENT.md`. Create the sole manifest once its paths exist. In non-exported `docs/DEVELOPMENT.md`, document framework development, the installer follow-up, and a clean export from a committed revision using the manifest from that same revision with `git archive`. Do not duplicate the path list in the command; a full checkout or host template copy is not a clean export. Keep the root `README.md` generic: explain framework and project ownership (including that exported seeds are not upgrade targets), non-derived IDs, phase delivery, and `sh scripts/check.sh` enforcement on every PR. Do not add CI configuration or an exported link to the non-exported development guide. **AC-8, AC-16.**
7. **Run the checks and hand off Implement.** Files: active `log.md` and `task.yaml`, plus temporary files outside the repo. Run the framework harness under both shells and separately test project-wrapper failure aggregation with a temporary project check. For every implementation work item, add a log entry referencing its ACs, run both checker entry-point invocations, and commit its changes on the task branch. Finish by pushing to the existing draft PR and reporting the hash and push result; no ready transition yet. **AC-6, AC-9, AC-10, AC-11.**
8. **Run Verify and publish evidence.** Files: active `verify.md` and `task.yaml`; update the existing PR description and readiness. Independently evaluate each AC against the synced implementation, run `sh scripts/test-rpi-check.sh` and `dash scripts/test-rpi-check.sh` for AC-10, and record actual output or a concise reference. Record the method/evidence/result and overall verdict, and follow the lifecycle. The execution of Verify and the ensuing readiness change are phase outputs, not ACs that must be satisfied before their own verification.

### Checker coherence outside `_template/`

- Every task directory requires `task.yaml`. Require `research.md` in Research and in later phases unless validly skipped; `plan.md` in Plan, Implement and Verify; `log.md` in Implement and Verify. Require `verify.md` in Verify unless validly skipped; an existing report always requires a matching plan. A verification skip cannot coexist with an active report. `verified` is valid only in Verify and with all rows passing or a valid skip. `verify / approved` may hold a complete failing report. Reject task Markdown frontmatter, including in the templates, and enforce required template and skill files. Use status/phase pairs from the lifecycle table only.
- Validate the task and skill formats offline with POSIX `sh` and standard utilities. The scripts must not query or validate the actual branch naming convention, PR readiness, or merge; those are workflow checks.

## Acceptance criteria

- AC-1: Project-owned `AGENTS.md` is a generic seed of at most 80 lines. Its first instruction is exactly `Before doing anything else, read .agents/rpi/WORKFLOW.md. Do not edit files or run git commands until you have read it.` The vendor-neutral workflow file states the four phases and artifact locations and contains one short pointer to the full Verify procedure.
- AC-2: Planning skill contains `## Self-review` and the full before/after-approval scope-change procedure, without duplicate plan-mode rules. Logs and addenda are required in the specified cases.
- AC-3: The five old MD files are deleted; the source commit or merged PR preserves their contents, and no legacy IDs, approval markers, or compatibility exceptions are accepted by the checker.
- AC-4: The active task and new templates use schema `"1"` and prose-only Markdown. Templates include overlap, amendments, AC IDs and the Verify table.
- AC-5: The workflow checker uses one flat parser for task state and quoted skill frontmatter, with clear syntax diagnostics. All four skills retain matching metadata and their procedure sections.
- AC-6: `scripts/rpi-check.sh` owns workflow validation. The generic `scripts/check.sh` seed preserves the original entry point, has no repository-specific checks, and reports failures from both workflow and project checks when project checks are configured.
- AC-7: By file review, the Verify skill requires independent evidence from the approved plan and branch diff, excludes implementation-log claims, discloses shared session/model, cannot fix code, and documents both defect routes and trivial-only skips.
- AC-8: The clean export documented in `docs/DEVELOPMENT.md` reads the one manifest from the revision being exported, includes the named framework files and generic root seeds, and excludes `docs/DEVELOPMENT.md`, real task folders, and unrelated paths. The exported scaffold passes `sh scripts/check.sh` unchanged. The generic README documents CI enforcement without adding CI configuration.
- AC-9: Workflow and project entry points work under `sh` and `dash` with only POSIX utilities and aggregate errors.
- AC-10: `test-rpi-check.sh` passes under `sh` and `dash`. The verifier runs both commands; the harness exercises each matrix case with both shells and reports a non-zero result if an exit code or diagnostic differs.
- AC-11: The original PR receives the checked implementation commit against `main`; the implementation closeout hash is reachable there and the PR is still draft at handoff.
- AC-12: The phase skills say when to check ownership, record overlaps, sync upstream, publish the phase artifacts and report outcomes; Plan opens the draft, Implement reuses it, and Verify is the only path to ready.
- AC-13: Policy review confirms explicit named approval, invalidation of approved plan content edits, and separate backward paths for incorrect code vs. incorrect plans. It defines `verified` as the final branch status, with completion inferred on base and no follow-up PR.
- AC-14: Policy review confirms dirty-start handling, task-only pushes even non-interactively, stop/report semantics, dedicated workflow tasks, and no task registry.
- AC-15: Fixtures confirm the closed profile set, non-derived IDs, and acceptance of `task_branch: "task/0003-workflow-rules"` for `id: "20261220-workflow-rules"`; only `trivial` changes skip behavior.
- AC-16: The generic README distinguishes every framework-owned replacement path from project-owned files never touched during upgrade and distinguishes exported seeds from upgrade targets. None of the three root seeds contains rpi-kit-specific development notes; those notes and the `.agents/rpi/seeds/` installer follow-up are in `docs/DEVELOPMENT.md`. No installer or dedicated seed files are added.

## Negative-test matrix

Encode every case in `scripts/test-rpi-check.sh`. Run each mutation against `rpi-check.sh` in an isolated temporary fixture under `sh` and `dash`. Combine failures only for the accumulation test; otherwise change one condition at a time and verify the diagnostic and exit code (0 for valid fixtures, 1 for invalid ones). The passing baseline has two distinct ACs with valid evidence. Separately test wrapper aggregation for AC-6 with a temporary failing project check, not as a framework fixture.

| Rule | Failing fixture | Passing fixture |
|---|---|---|
| Quoted values | Unquoted text, numeric date/schema, single-quoted value, or unclosed quote | Double-quoted strings, dates and schema |
| Strict line syntax | No space after colon; inline comment; trailing tokens; escaped value; quoted value broken across lines | One mapping per line; standalone comment; blank line; literal hash inside quotes |
| Flat maps only | Indented mapping, block scalar (`>` or `\|`), block or flow list, inline map, anchor, alias | Top-level scalar mapping |
| Duplicates and malformed input | Duplicate key; control character; unclosed skill frontmatter | Unique keys, valid skill frontmatter, optional leading BOM and CRLF |
| Supported schema | Missing `task.yaml`; omitted schema; schema `"2"`; missing required key; unknown key | Schema `"1"` with all 21 keys |
| ID and legacy | Mismatched folder/id; new sequential ID; resurrected `0001-bootstrap` or `0002-review-frontmatter`; `unrecorded (pre-0003)` approval | Date-slug ID matching folder; deliberately different task branch |
| Profile | `feat`, empty type, research skip or Verify skip on each non-trivial profile | Each closed profile without a skip; separately documented skips on `trivial` |
| Date and placeholders | Wrong date order; impossible dates, including Feb 29 in a non-leap year; `<tool>` outside `_template/` | Valid ISO dates (including leap day), `unknown`/`unspecified`, placeholders only inside template |
| Status and phase | `done`, `in_review`, unknown phase, `verified / implement`, or `approved / plan` | All allowed pairs, including draft Plan and verified Verify |
| Required documents | Omit each phase-required Markdown file; orphan `verify.md`; prepend frontmatter to any task Markdown | Required prose-only documents; valid trivial skip without report |
| Approval and PR state | Blank approver or date after approval; stale approval in draft; approved task with blank PR reference | Draft Plan before first push without PR; approved task with both approval fields and PR |
| Verification skip | Non-trivial task with a skip reason; trivial task with both a skip reason and active report | Trivial task with non-empty skip reason and no report |
| AC coverage | Missing row, duplicate row, extra ID, or ID appearing only in evidence | Exactly one row per declared ID |
| Result column | `verified` with a Result `FAIL` despite Method/Evidence containing `PASS`; unknown Result despite `PASS` in prose | Every Result is `PASS`, even with `FAIL` in Method/Evidence; a complete failing report can be `verify / approved` |
| Required scaffold and skills | Missing required template or skill; skill name mismatches folder; unquoted skill metadata | Complete scaffold and matching quoted skill metadata |
| Failure accumulation | Simultaneous malformed task and skill | Both diagnostics reported from each shell; complete fixture exits 0 |

## Risks and out of scope

- Do not commit the format cutover piecemeal with a broken checker; schema and migration decisions come first, and format consumers change together in work item 3.
- Verification results bind to the synced implementation, not just to a previous report. Re-verify after code fixes. Report unavailable remote data or failed publication rather than inferring success.
- No installer, updater, or dedicated `.agents/rpi/seeds/` files; no CI configuration, profile-specific behavior beyond trivial skips, stored test fixtures, hosted automation, or unrelated project work. No implementation or approval in this planning round.

## Self-review

- **Dependencies:** Pass. Workflow/schema and legacy removal precede the atomic template/checker cutover; the harness follows the checker, the manifest follows its exported files, and implementation handoff precedes Verify.
- **Evidence and coverage:** Pass on plan review. Verify runs the harness itself, tests the manifest export in a temporary directory, and checks the ownership documents. No AC depends on its own result or later PR promotion. This is a draft review, not evidence that the planned checks passed.
- **Size:** **FAIL for a single implementation session.** This plan has **8 work items, 27 distinct repository files, and 16 ACs**: `AGENTS.md`, `README.md`, and `docs/DEVELOPMENT.md`, two files under `.agents/rpi/`, four skills, five templates, three scripts, five deleted historical files, and five active task artifacts. This excludes temporary fixtures and PR metadata. Recommend **one work item per session** after approval and keep the atomic cutover together; split into independently checkable plans if that work item is still too large.

## Amendments
