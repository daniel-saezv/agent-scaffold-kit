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

- One top-level `key: "value"` per line, starting in column 1, with exactly one space after the colon.
- Keys start with a lowercase letter followed by lowercase letters, digits, or underscores.
- Values are double-quoted on one line with no backslashes, no control characters (tabs included), nothing after the closing quote, and no inline comments. `""` is the blank value.
- Empty or space-only lines and comment lines starting with `#` in column 1 are allowed; a leading UTF-8 BOM and CRLF line endings are tolerated.
- Duplicate keys, indented lines, `---`/`...` document markers, anchors, aliases, block or flow lists, inline maps, block scalars, multiline values, and all other syntax are rejected with path and line diagnostics.
- Skill frontmatter (`.agents/skills/<name>/SKILL.md`) starts on line 1 with `---`, ends at the next `---` line, and uses the same parser. It requires `name`, equal to the skill's folder name, and a nonblank `description`; other keys are allowed.

### Schema `"1"` keys (21 required)

Unknown schema versions and unknown keys are rejected. A task with an unsupported `schema`, a syntax error, or a missing or unknown key gets no further state checks until that is fixed.

- Identity and lifecycle: `schema`, `id`, `type`, `status`, `phase`
- Phase attribution: `research_tool`, `research_model`, `plan_tool`, `plan_model`, `implement_tool`, `implement_model`, `verify_tool`, `verify_model`
- Skip reasons: `research_skipped_reason`, `verify_skipped_reason`
- Approval: `approved_by`, `approved_at`
- Git and PR: `base_branch`, `task_branch`, `pull_request`
- Date: `updated`

### Rules enforced by `scripts/rpi-check.sh`

The checker enforces exactly the rules in this section, offline. It does not check branch names, PR readiness, merges, or the truth of evidence.

**Scaffold**

- Required files: `AGENTS.md`, `README.md`, `scripts/check.sh`, `scripts/rpi-check.sh`, `.agents/rpi/WORKFLOW.md`, `.agents/rpi/hooks/pre-push` (executable), `SKILL.md` in each of `.agents/skills/rpi-research`, `rpi-plan`, `rpi-implement`, and `rpi-verify`, and `docs/tasks/_template/` with `task.yaml`, `research.md`, `plan.md`, `log.md`, and `verify.md`.
- Every `SKILL.md` under `.agents/skills/` follows the skill frontmatter rules above.
- The template `task.yaml` uses the flat subset, has exactly the 21 keys, and has `schema: "1"`. Its other values are not checked, so placeholders are allowed there.

**Task folders and identity**

- Every non-hidden folder in `docs/tasks/` other than `_template` is a task and requires `task.yaml`.
- The folder name is `YYYYMMDD-slug`: a valid calendar date, a hyphen, and lowercase alphanumeric segments separated by single hyphens. `id` must equal the folder name.
- No `.md` file in a task folder or in `_template/` may start with a `---` line (after an optional BOM).
- Placeholders are allowed only inside `docs/tasks/_template/`. In real task state, a value that contains a `<...>` segment anywhere (such as `<tool>` or `task/<YYYYMMDD-slug>`) is rejected.

**Type, status, and phase**

- `type` is the closed set `change | trivial | spike | epic`. Only `trivial` may skip a phase; no behavior is specific to `spike` or `epic`.
- `status` is `draft`, `approved`, or `verified`; `phase` is `research`, `plan`, `implement`, or `verify`. The only valid pairs are those in the lifecycle table (section 4).
- `updated` and nonblank `approved_at` must be valid ISO `YYYY-MM-DD` calendar dates.
- `base_branch` and `task_branch` are always nonblank. `task_branch` is not compared with `id`.

**Approval and PR**

- With `status` `approved` or `verified`, `approved_by`, `approved_at`, and `pull_request` are nonblank. `pull_request` may be blank only while `draft` (for example, while drafting the first plan).
- With `status` `draft`, `approved_by` and `approved_at` must be blank.
- `approved_by` has the form `"<user> (<where approved>)"`: `<user>` is the approver's handle on the code host (whichever host the repository uses), then one space, then where the approval was given in parentheses, for example `"jane.doe_2 (chat)"`. `<user>` contains only letters, digits, dots, underscores, and hyphens and starts with a letter or digit; the parenthesized part is nonblank and contains no parentheses.

**Phase attribution**

- Phases are ordered research, plan, implement, verify. `<phase>_tool` and `<phase>_model` are both nonblank for every phase before the current one that was not skipped, and for `verify` once `status` is `verified`. Use `unknown` or `unspecified` when the real value is not available.
- For Implement, `implement_tool` / `implement_model` name the last session that changed files in Implement, including a defect-loop fix; each implementing session overwrites them. The `- Implemented by: <tool> / <model>` lines in `log.md` are the complete record of every implementing tool and model.
- Both are blank for every phase after the current one and for a skipped phase. Moving back therefore clears attribution: returning to `plan` / `draft` clears implement and verify attribution, and returning to `implement` / `approved` clears verify attribution.
- The current phase's attribution may be blank or filled.

**Skips**

- `research_skipped_reason` and `verify_skipped_reason` may be nonblank only when `type` is `trivial`. A nonblank reason means the phase is skipped.
- Research cannot be skipped while `phase` is `research`.
- When research is skipped and `plan.md` exists, `plan.md` must contain a line of exactly the form `Research: skipped - <reason>`: starting in column 1, then a hyphen surrounded by single spaces, then a nonblank reason.

**Required documents**

- `research.md` is required in every phase unless research is skipped.
- `plan.md` is required in the `plan`, `implement`, and `verify` phases; `log.md` in `implement` and `verify`.
- `verify.md` exists only in the `verify` phase. There it is required unless Verify is skipped, it cannot coexist with `verify_skipped_reason`, and it requires `plan.md`.

**Acceptance criteria (`plan.md`)**

- Canonical criteria are lines under the `## Acceptance criteria` heading, up to the next `#` or `##` heading. Each line there that starts with `- AC-` must have the form `- AC-N: <text>`, with N a positive integer without leading zeros and nonblank text. Other lines in the section are ignored.
- IDs are unique and never reused for new criteria after approval. An `approved` or `verified` plan needs at least one criterion.

**Verify report (`verify.md`)**

- The report has exactly one line starting with `Implemented by:` before the evidence table, with a nonblank value.
- The report's first table with the header `| AC ID | Method | Evidence | Result |` (cells trimmed) is the evidence table. The next line is a separator row of `|`, `-`, `:`, spaces, and tabs, containing at least one `-`. Rows continue until the first line that does not start with `|` (leading spaces or tabs are ignored, here and in the header).
- Each row has exactly 4 cells (encode literal pipes as `&#124;`), an ID of the form `AC-N`, and nonblank Method and Evidence cells. The trimmed Result cell must be exactly `PASS` or `FAIL`; these words elsewhere are ignored.
- There is exactly one row per criterion defined in `plan.md`, and no row for an undefined ID.
- A line starting with `Overall verdict:` follows the table. Its value is not checked.
- `status: "verified"` requires a report that passes all of these rules with every Result `PASS`, or a valid `trivial` Verify skip.

## 4. Lifecycle

| `phase` / `status` | Entry and exit |
|---|---|
| `research` / `draft` | Explore, record findings and overlapping open tasks/PRs, commit, and push. |
| `plan` / `draft` | Write or revise the plan. Commit and push, open or reuse the draft PR, record its reference in a checked commit and push it, report, then wait. If drafts are unavailable, mark the PR not ready in its title. |
| `implement` / `approved` | Record explicit approval and quote the message in `log.md`. Sync against the current base, implement and check, commit, and push to the same draft PR. Stay in this phase until Verify can publish a report or valid skip. |
| `verify` / `approved` | Sync again; independently produce and push verification evidence. A `FAIL` cannot make the PR ready. |
| `verify` / `verified` | All Verify results are `PASS`, or the task has a valid `trivial` skip. Publish the evidence table (or explicit skip reason) in the PR and mark it ready only after the checked verification state is pushed. |

`verified` is the final task-branch status. A `verified` task merged to the base branch is complete by definition after review/QA and merge; there is no `done` status and no post-merge bookkeeping PR.

The RPI workflow works with merge commits, squash merges, and rebase merges. Anything needed after merge must live in files under `docs/tasks/<id>/` rather than only in git history. Commit hashes are informative references only.

## 5. Plan mode

If your tool provides a plan mode, save its output to `docs/tasks/<id>/plan.md`.

## 6. Approval gate

Nothing is implemented unless `docs/tasks/<id>/plan.md` is explicitly approved by a human naming `docs/tasks/<id>/plan.md` in the current session and `task.yaml` records `status: "approved"`, `approved_by`, and `approved_at`. Publishing a draft does not approve it.

Any content edit to an approved plan invalidates approval and requires returning to `plan` / `draft` for fresh named approval.

## 7. Backward transitions and defect loop

Before either backward transition below:

1. Restore the PR to draft status if it was previously marked ready.
2. Invalidate the current verification state, verifier attribution (`verify_tool`, `verify_model`), and skip reason.
3. Before removing `verify.md`, preserve the preceding failing verification evidence in `docs/tasks/<id>/log.md`: verifier, session, informative revision, evidence table, overall verdict, and the route/reason.

Choose the route based on what is wrong:

- **Code misses a correct plan:** Return to `implement` / `approved` on the same branch and PR, log the defect in `log.md`, keep approval, fix the code, and rerun Verify. A defect-loop fix logs its own `- Implemented by: <tool> / <model>` line.
- **Plan is wrong, incomplete, edited after approval, or a planned file changed upstream:** Return to `plan` / `draft`, clear `approved_by`, `approved_at`, and the implement and verify attribution, amend `plan.md`, and wait for fresh named approval. See `.agents/skills/rpi-plan/SKILL.md` for the full scope-change procedure.

A human request during Implement that contradicts or extends the approved plan or its acceptance criteria is not a defect: it takes the plan route (see `.agents/skills/rpi-implement/SKILL.md`).

The verifier never fixes code. A defect discovered after merge or outside the task's scope starts a new task and PR.

### Amending an approved plan

- `## Acceptance criteria` always holds the current set: an amendment removes retired IDs and adds new ones there. An ID is never reused.
- `## Amendments` holds the delta in a dated subsection, including each retired ID and the reason. The rest of the approved body stays unchanged.
- Where `## Amendments` changes any other part of the approved body (for example a test matrix or a work item), the amendment takes precedence. Implement and Verify must read the plan with its amendments applied.
- Each amendment's self-review checks it against the approved body and is recorded in a `#### Self-review` subsection inside the dated amendment. The checks are defined in `.agents/skills/rpi-plan/SKILL.md`.

## 8. Preflight and closeout

### Preflight (dirty-start handling)

Before starting any phase or revision, inspect staged, unstaged, and untracked changes (`git status`). If the working tree is dirty, report the paths and wait without altering them.

### Verification

Run `sh scripts/check.sh` before finishing any phase or plan round. If a check fails, fix the files rather than loosening the script.

### Git hooks and host enforcement

The framework ships an executable `pre-push` hook at `.agents/rpi/hooks/pre-push`. Enable it locally with:

```sh
git config core.hooksPath .agents/rpi/hooks
```

The hook blocks direct pushes (including deletions) to the resolved remote base branch and runs `sh scripts/check.sh` on all other pushes. Git does not activate tracked hooks automatically, and client-side hooks can be bypassed (for example with `--no-verify`). Host enforcement such as branch protection or required CI is optional and never assumed.

### Closeout

At the end of each phase and plan round:

1. Run `sh scripts/check.sh`.
2. Commit only the changes owned by the current phase or work item on the task branch. Never commit or push directly to the base branch.
3. Push only the task branch (allowed even in non-interactive mode). Never push directly to the base branch.
4. Report the commit hash and push outcome. Commit hashes are informative references only.

**Stop** means commit, push, report, then wait. On push failure, retain the local commit, report the exact error, and stop. If pull request operations are unavailable, report the exact blocker and stop.

## 9. Non-interactive mode

When running non-interactively without an approved plan, write `docs/tasks/<id>/plan.md` with `status: "draft"` in `task.yaml`, commit and push only the task branch, report, and stop.

## 10. Framework changes and ownership

Modify framework-owned files only in a dedicated workflow task, never incidentally inside feature work.

- **Framework-owned (replaced on upgrade):** `.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, and `scripts/test-rpi-check.sh`.
- **Project-owned (never overwritten or removed on upgrade):** `AGENTS.md`, `README.md`, `scripts/check.sh`, and real `docs/tasks/<id>/` folders.
- **Upgrade:** `scripts/upgrade.sh <target-dir> <version>`, run from a kit checkout at that version, replaces only the framework-owned paths, records the version in `.agents/rpi/VERSION`, and refuses (changing nothing) on a downgrade, a version mismatch, or a real task whose `schema` is not listed in `.agents/rpi/task-schemas.txt`.
- **Fresh-install seeds:** generic templates for `AGENTS.md`, `README.md`, and `scripts/check.sh` live under `.agents/rpi/seeds/` (framework-owned). They are copied into adopting repositories only when absent, never overwritten on install or upgrade.
