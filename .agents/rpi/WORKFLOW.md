# WORKFLOW.md

Vendor-neutral workflow rules for **Research → Plan → Implement → Verify**. Everything works by reading and writing files in this repository; do not add tool-specific files, folders, or syntax.

## 1. Phases and artifacts

All task state lives under `docs/tasks/<id>/`. Never store task state in a tool's memory or internal task list.

| Phase | Artifacts | Phase skill |
|---|---|---|
| Research | `docs/tasks/<id>/task.yaml`, `docs/tasks/<id>/research.md` | `.agents/skills/rpi-research/SKILL.md` |
| Plan | `docs/tasks/<id>/plan.md` | `.agents/skills/rpi-plan/SKILL.md` |
| Implement | code changes + `docs/tasks/<id>/log.md` | `.agents/skills/rpi-implement/SKILL.md` |
| Verify | `docs/tasks/<id>/verify.md` | `.agents/skills/rpi-verify/SKILL.md` |

For the full verification procedure, read `.agents/skills/rpi-verify/SKILL.md`.

## 2. Starting a new task and IDs

1. Resolve the remote base branch with `git ls-remote --symref origin HEAD`; do not assume `main`. A different target branch is allowed only if the human names it explicitly in the chat, and it must be recorded in `plan.md`.
2. Copy `docs/tasks/_template/` to `docs/tasks/<YYYYMMDD-slug>/` using today's date and a lowercase alphanumeric slug separated by single hyphens.
3. On a collision, pick a new short random suffix. Never derive IDs sequentially from other tasks. There is no task registry.
4. Create the task branch `task/<id>` from the up-to-date base branch at task start.
5. Record `base_branch` and `task_branch` in `task.yaml`. `task_branch` is not validated against `id`.

## 3. State file (`task.yaml`) and Markdown format

`task.yaml` is the only structured task state. `research.md`, `plan.md`, `log.md`, and `verify.md` are prose-only Markdown with no YAML frontmatter.

### Flat subset syntax

- One top-level `key: "value"` per line, with exactly one space after the colon.
- Keys start with a lowercase letter followed by lowercase letters, digits, or underscores.
- Values are double-quoted with no escapes or control characters and no inline comments.
- Blank lines and standalone `#` comments are allowed; a leading UTF-8 BOM and CRLF are tolerated.
- Duplicate keys, anchors, aliases, lists, blocks, nesting, multiline values, and all other syntax are rejected with path and line diagnostics.
- Skill frontmatter retains `---` delimiters and uses the same flat quoted parser.

### Schema `"1"` keys (21 required)

Unknown schema versions and unknown keys are rejected.

- Identity and lifecycle: `schema`, `id`, `type`, `status`, `phase`
- Phase attribution: `research_tool`, `research_model`, `plan_tool`, `plan_model`, `implement_tool`, `implement_model`, `verify_tool`, `verify_model`
- Skip reasons: `research_skipped_reason`, `verify_skipped_reason`
- Approval: `approved_by`, `approved_at`
- Git and PR: `base_branch`, `task_branch`, `pull_request`
- Date: `updated`

Rules:

- `id` must match the containing folder name (`YYYYMMDD-slug`).
- `type` is the closed set `change | trivial | spike | epic`. Only `trivial` has special skip behavior: research or Verify may be skipped only with its own non-empty reason (for skipped research, also state `Research: skipped` and why in `plan.md`). No behavior is specific to `spike` or `epic`.
- `updated` and nonblank `approved_at` must be valid ISO `YYYY-MM-DD` calendar dates.
- Phase attribution is blank before a phase runs or when skipped; `unknown` and `unspecified` are valid when needed.
- Quoted placeholders are allowed only inside `docs/tasks/_template/`, never in real task state.
- `pull_request` may be blank while drafting the first plan, and is required once approved.
- Canonical acceptance criteria in `plan.md` are lines `- AC-N: ...` under `## Acceptance criteria` with unique positive IDs never reused for new criteria after approval.
- `verify.md` uses a four-column table (`AC ID | Method | Evidence | Result`) followed by an overall verdict, with one row per defined AC ID, no unknown IDs, and nonblank Method/Evidence cells (encode literal pipes as `&#124;`). Only the trimmed `Result` cell is matched against exact `PASS` or `FAIL`.

## 4. Lifecycle

| `phase` / `status` | Entry and exit |
|---|---|
| `research` / `draft` | Explore, record findings and overlapping open tasks/PRs, commit, and push. |
| `plan` / `draft` | Write or revise the plan. Commit and push, open or reuse the draft PR, record its reference in a checked commit and push it, report, then wait. If drafts are unavailable, mark the PR not ready in its title. |
| `implement` / `approved` | Record explicit approval and quote the message in `log.md`. Sync against the current base, implement and check, commit, and push to the same draft PR. Stay in this phase until Verify can publish a report or valid skip. |
| `verify` / `approved` | Sync again; independently produce and push verification evidence. A `FAIL` cannot make the PR ready. |
| `verify` / `verified` | All Verify results are `PASS`, or the task has a valid `trivial` skip. Publish the evidence table (or explicit skip reason) in the PR and mark it ready only after the checked verification state is pushed. |

`verified` is the final task-branch status. A `verified` task merged to the base branch is complete by definition after review/QA and merge; there is no `done` status and no post-merge bookkeeping PR.

## 5. Plan mode

If your tool provides a plan mode, save its output to `docs/tasks/<id>/plan.md`.

## 6. Approval gate

Nothing is implemented unless `docs/tasks/<id>/plan.md` is explicitly approved by a human naming `docs/tasks/<id>/plan.md` in the current session and `task.yaml` records `status: "approved"`, `approved_by`, and `approved_at`. Publishing a draft does not approve it.

Any content edit to an approved plan invalidates approval and requires returning to `plan` / `draft` for fresh named approval.

## 7. Backward transitions and defect loop

Before either backward transition below:

1. Restore the PR to draft status if it was previously marked ready.
2. Invalidate the current verification state, verifier attribution, and skip reason.
3. Preserve the preceding evidence in git history rather than as an active `verify.md`.

Choose the route based on what is wrong:

- **Code misses a correct plan:** Return to `implement` / `approved` on the same branch and PR, log the defect in `log.md`, keep approval, fix the code, and rerun Verify.
- **Plan is wrong, incomplete, edited after approval, or a planned file changed upstream:** Return to `plan` / `draft`, clear `approved_by` and `approved_at`, describe only the delta under `## Amendments` in `plan.md`, and wait for fresh named approval. See `.agents/skills/rpi-plan/SKILL.md` for the full scope-change procedure.

The verifier never fixes code. A defect discovered after merge or outside the task's scope starts a new task and PR.

## 8. Preflight and closeout

### Preflight (dirty-start handling)

Before starting any phase or revision, inspect staged, unstaged, and untracked changes (`git status`). If the working tree is dirty, report the paths and wait without altering them.

### Verification

Run `sh scripts/check.sh` before finishing any phase or plan round. If a check fails, fix the files rather than loosening the script.

### Closeout

At the end of each phase and plan round:

1. Run `sh scripts/check.sh`.
2. Commit only the changes owned by the current phase or work item on the task branch. Never commit or push directly to the base branch.
3. Push only the task branch (allowed even in non-interactive mode). Never push directly to the base branch.
4. Report the commit hash and push outcome.

**Stop** means commit, push, report, then wait. On push failure, retain the local commit, report the exact error, and stop. If pull request operations are unavailable, report the exact blocker and stop.

## 9. Non-interactive mode

When running non-interactively without an approved plan, write `docs/tasks/<id>/plan.md` with `status: "draft"` in `task.yaml`, commit and push only the task branch, report, and stop.

## 10. Framework changes and ownership

Modify framework-owned files only in a dedicated workflow task, never incidentally inside feature work.

- **Framework-owned (replaced on upgrade):** `.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, and `scripts/test-rpi-check.sh`.
- **Project-owned (never overwritten or removed on upgrade):** `AGENTS.md`, `scripts/check.sh`, and real `docs/tasks/<id>/` folders.
- `README.md` is an export seed for fresh installs, not an upgrade replacement target.
