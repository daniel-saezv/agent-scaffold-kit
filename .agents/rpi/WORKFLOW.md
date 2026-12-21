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
2. Copy `task.yaml`, `research.md`, `plan.md`, and `log.md` from `docs/tasks/_template/` to `docs/tasks/<YYYYMMDD-slug>/` using today's date and a lowercase alphanumeric slug separated by single hyphens. Leave `verify.md` out until Verify, when it is created from `docs/tasks/_template/verify.md`.
3. On a collision, pick a new short random suffix. Never derive IDs sequentially from other tasks. There is no task registry.
4. Create the task branch `task/<id>` from the up-to-date base branch at task start. On adoption, start the adoption task on the install branch (install is its first commit) and reuse its draft PR.
5. Record `base_branch` and `task_branch` in `task.yaml`. `task_branch` is not validated against `id`.

## 3. State file (`task.yaml`) and Markdown format

`task.yaml` is the only structured task state. `research.md`, `plan.md`, `log.md`, and `verify.md` are prose-only Markdown with no YAML frontmatter.

### Flat subset syntax

- One top-level `key: "value"` per line, starting in column 1, with exactly one space after the colon.
- Keys start with a lowercase letter followed by lowercase letters, digits, or underscores.
- Values are double-quoted on one line with no backslashes, no control characters (tabs included), nothing after the closing quote, and no inline comments. `""` is the blank value.
- Empty or space-only lines and comment lines starting with `#` in column 1 are allowed; a leading UTF-8 BOM and CRLF line endings are tolerated.
- Duplicate keys, indented lines, `---`/`...` document markers, anchors, aliases, block or flow lists, inline maps, block scalars, multiline values, and all other syntax are rejected with path and line diagnostics.
- Skill frontmatter (`.agents/skills/rpi-*/SKILL.md`) starts on line 1 with `---`, ends at the next `---` line, and uses the same parser. It requires `name`, equal to the skill's folder name, and a nonblank `description`; other keys are allowed. Project-owned skills are not checked and keep any valid Agent Skills frontmatter.

### Schema `"2"` keys (23 required)

Unknown schema versions and unknown keys are rejected. A task with an unsupported `schema`, a syntax error, or a missing or unknown key gets no further state checks until that is fixed.

- Identity and lifecycle: `schema`, `id`, `type`, `status`, `phase`
- Phase attribution: `research_tool`, `research_model`, `plan_tool`, `plan_model`, `implement_tool`, `implement_model`, `verify_tool`, `verify_model`
- Optional independent Plan review: `plan_review_tool`, `plan_review_model`
- Skip reasons: `research_skipped_reason`, `verify_skipped_reason`
- Approval: `approved_by`, `approved_at`
- Git and PR: `base_branch`, `task_branch`, `pull_request`
- Date: `updated`

Schema 2 adds an optional independent Plan review. Both review fields are blank or both nonblank. A populated pair is allowed from Plan onward and describes the current draft. Any plan content change clears the active pair; retain the prior reviewed revision and findings in `log.md` first.

Read `.agents/rpi/CHECKER.md` only when interpreting checker diagnostics or changing checker rules.

Maintainers should keep `WORKFLOW.md` to at most 160 physical lines and each `.agents/skills/rpi-*/SKILL.md` to at most 80 physical lines, including frontmatter and blank lines. These budgets are guidance only.

## 4. Lifecycle

| `phase` / `status` | Entry and exit |
|---|---|
| `research` / `draft` | Explore, record findings and overlapping open tasks/PRs, commit, and push. |
| `plan` / `draft` | Write or revise the plan and self-review it. Optionally request independent review before named approval; record the reviewed revision, reviewer provenance, and findings or no-findings result in `log.md`, address findings, and clear review attribution after a plan edit. Commit and push, open or reuse the draft PR, record its reference in a checked commit and push it, report, then wait. |
| `implement` / `approved` | Record explicit approval and quote it in `log.md`. Sync, implement, check, commit, and push to the draft PR. After implementation, automatically start Verify in a fresh subagent context when supported; otherwise stop with the exact new-session prompt in the Implement skill. Never change or reinterpret a Verify result. For a confirmed code defect, allow at most two automatic repair cycles (three Verify attempts total), each followed by a fresh Verify; count cycles in `log.md` since the latest approval. Plan changes, blockers, or reaching the cap require a human decision. |
| `verify` / `approved` | Check sync, independently produce and push evidence, and exercise any new check or guard against the current task branch. A `FAIL` cannot make the PR ready; route a confirmed code defect to Implement under the bounded loop, and never fix code. |
| `verify` / `verified` | All Verify results are `PASS`, or the task has a valid `trivial` skip. Publish the evidence table (or explicit skip reason) in the PR and mark it ready only after the checked verification state is pushed. |

`verified` is the final task-branch status. A `verified` task merged to the base branch is complete by definition after review/QA and merge; there is no `done` status and no post-merge bookkeeping PR.

Starting a new task or checking overlap does not load Markdown files from `verified` task folders; check only `task.yaml` `status` to identify open tasks, unless the human explicitly references a finished task or an `epic` inspects its listed children.

The RPI workflow works with merge commits, squash merges, and rebase merges. Anything needed after merge must live in files under `docs/tasks/<id>/` rather than only in git history. Commit hashes are informative references only.

Task profiles (`type`): `change` is the standard lifecycle. `trivial` is the only profile that may skip Research or Verify (with nonblank `*_skipped_reason`). `spike` keeps the standard lifecycle, declares `Prototype: none` or `Prototype: disposable - <disposition>` in `plan.md`, delivers `docs/tasks/<id>/report.md`, and makes no production edits outside `docs/tasks/<id>/` (only `docs/tasks/<id>/prototype/` if disposable). `epic` keeps the standard lifecycle, decomposes work under `## Child tasks` (`- Child: <YYYYMMDD-slug>: <summary>`, no nested epics), runs each child on its own branch/PR/Verify, and reaches `verified` only when every listed child is `verified` (non-`epic`, non-skipped `verify.md`, distinct `task_branch` and `pull_request`).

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
- **Plan is wrong, incomplete, edited after approval, or an upstream change affects the plan:** Return to `plan` / `draft`, clear `approved_by`, `approved_at`, and the implement and verify attribution, amend `plan.md`, and wait for fresh named approval. See `.agents/skills/rpi-plan/SKILL.md` for the full scope-change procedure. A moved base that does not affect the plan does not reopen it and is never a failed verification.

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

**Adoption task:** the first RPI task after install reconciles existing agent instructions with this workflow and makes all checks pass. It is the only task that may close Research, Plan, or Implement while project checks fail; `sh scripts/rpi-check.sh` must always pass, and its Verify requires every check in `sh scripts/check.sh` to pass. All later tasks follow the normal rules.

### Git hooks and host enforcement

The framework ships an executable `pre-push` hook at `.agents/rpi/hooks/pre-push`. Enable it locally with:

```sh
git config core.hooksPath .agents/rpi/hooks
```

The hook blocks direct pushes (including deletions) to the resolved remote base branch and runs `sh scripts/rpi-check.sh` on all other pushes. Git does not activate tracked hooks automatically, and client-side hooks can be bypassed (for example with `--no-verify`). Host enforcement such as branch protection or required CI is optional and never assumed.

### Closeout

At the end of each phase and plan round:

1. Run `sh scripts/check.sh` (or `sh scripts/rpi-check.sh` during Research, Plan, or Implement of the adoption task only, noting failing project checks).
2. Commit only the changes owned by the current phase or work item on the task branch. Never commit or push directly to the base branch.
3. Push only the task branch (allowed even in non-interactive mode). Never push directly to the base branch.
4. Report the commit hash and push outcome. Commit hashes are informative references only.

**Stop** means commit, push, report, then wait. On push failure, retain the local commit, report the exact error, and stop. If pull request operations are unavailable, report the exact blocker and stop.

## 9. Non-interactive mode

When running non-interactively without an approved plan, write `docs/tasks/<id>/plan.md` with `status: "draft"` in `task.yaml`, commit and push only the task branch, report, and stop.

## 10. Framework changes and ownership

Modify framework-owned files only in a dedicated workflow task, never incidentally inside feature work.

- **Framework-owned (replaced on upgrade):** `.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, `scripts/rpi-sync-check.sh`, and `scripts/test-rpi-check.sh`.
- **Project-owned (never overwritten or removed on upgrade):** `AGENTS.md`, `README.md`, `scripts/check.sh`, and real `docs/tasks/<id>/` folders.
- **Marked blocks:** installer and upgrader edits to project-owned files are limited to blocks between `rpi-kit:begin <name>` and `rpi-kit:end <name>` markers (`read-first` in agent instruction files, `run-check` in `scripts/check.sh`). They require the same human consent rules: `--dry-run` previews, `--yes` approves, and otherwise a terminal asks once. The upgrader adds missing blocks and updates outdated canonical block bodies, preserving surrounding content, while malformed markers refuse before any change. Delete the lines from a begin marker through its end marker to remove a block.
- **Upgrade:** `scripts/upgrade.sh [--dry-run] [--yes] <target-dir> <version>`, run from a kit checkout at that version, replaces framework-owned paths and migrates supported real task schemas, records the version in `.agents/rpi/VERSION`, and refuses (changing nothing) on a downgrade, a version mismatch, symlinks, malformed blocks, or an unsupported real task schema. Same-version reruns apply consented marked-block edits and remain a no-op otherwise. Git config is not changed.
- **Fresh-install seeds:** generic templates for `AGENTS.md`, `README.md`, and `scripts/check.sh` live under `.agents/rpi/seeds/` (framework-owned). They are copied into adopting repositories only when absent, never overwritten on install or upgrade.
