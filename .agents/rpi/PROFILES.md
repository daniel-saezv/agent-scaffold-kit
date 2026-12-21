# PROFILES.md

Read this when `type` in `task.yaml` is not `change`, or when an independent review of a plan is wanted. `change` is the standard lifecycle in `WORKFLOW.md`; each profile below changes only what it states.

## Trivial

`trivial` is the only type that may skip Research or Verify. A nonblank `research_skipped_reason` or `verify_skipped_reason` marks the skip.

- Skipped Research:
  - Plan starts without `research.md`.
  - `plan.md` has a line `Research: skipped - <reason>`.
- Skipped Verify:
  - Write no `verify.md`.
  - Set `phase: "verify"` and `status: "verified"`, and leave the verify attribution blank.
  - Close out, then publish the skip reason in the pull request and mark it ready.

## Spike

`spike` keeps the standard lifecycle and delivers `docs/tasks/<id>/report.md` instead of production changes.

- Research frames the question and the prototype boundary: none, or isolated under `docs/tasks/<id>/prototype/`.
- `## Goal` in `plan.md` has a column-1 line `Prototype: none` or `Prototype: disposable - <disposition>`, and targets `report.md`.
- Implement writes `report.md` and makes no production edits outside `docs/tasks/<id>/`.
- A disposable prototype stays under `docs/tasks/<id>/prototype/`, or is discarded outside the repository.
- Verify checks the criteria against `report.md`, and checks in the branch diff that no production file changed outside `docs/tasks/<id>/` (only `prototype/` when declared disposable).

## Epic

`epic` keeps the standard lifecycle and splits the work into child tasks.

- Research finds the decomposition boundaries and candidate child tasks. None of them is an `epic`.
- `plan.md` lists them under `## Child tasks` as `- Child: <YYYYMMDD-slug>: <summary>`.
- Each child runs on its own branch, pull request and Verify.
- Implement creates and coordinates the child tasks and logs them in the epic's `log.md`. No child change is made on the epic branch.
- The epic may read the Markdown of its listed children, even when they are `verified`.
- Verify confirms that every listed child is not an `epic`, is `verified` with a `verify.md` (not skipped), and has a `task_branch` and `pull_request` distinct from the epic and every other child. It then checks the epic's own criteria against the finished children.

## Independent plan review

An optional review of the current plan draft by a separate session or tool, after the self-review and before approval.

1. The reviewer checks scope, dependencies, and whether each acceptance criterion can be tested.
2. Record the reviewer's tool and model in `plan_review_tool` and `plan_review_model`.
3. Record the reviewed revision and the findings, or an explicit no-findings result, in that round's `log.md` entry.
4. Address every finding before approval is requested.
5. A plan edit makes the review stale: first keep its revision and findings in `log.md`, then clear both review fields. Review the new draft if wanted.

The pair describes the current draft and may be filled from Plan onward. The same tool and model as the author is valid when the review used a separate session.
