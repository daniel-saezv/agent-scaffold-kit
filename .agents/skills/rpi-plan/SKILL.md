---
name: "rpi-plan"
description: "Run the Plan phase of the RPI workflow: write or revise docs/tasks/<id>/plan.md with overlapping work, work items, and acceptance criteria, self-review it, publish it in a draft pull request, and wait for named human approval. Also owns the scope-change procedure before and after approval."
---

# RPI Plan

## Inputs

- `docs/tasks/<id>/task.yaml` and `docs/tasks/<id>/research.md`. Without `research.md`, the task must be `trivial` with a nonblank `research_skipped_reason`.
- `.agents/rpi/WORKFLOW.md` and `AGENTS.md`.
- The repository, its base branch, and its open pull requests.

## Steps

1. Run the preflight in the "Preflight and closeout" section of `.agents/rpi/WORKFLOW.md`, check out the task branch, and run `sh scripts/rpi-sync-check.sh --base <base_branch> --task <task_branch>`. If `TASK_REMOTE` or `BASE_SYNC` is `indeterminate`, report the reason and never claim it is out of sync.
2. Check the research gate. Use `research.md` as the basis of the plan. If research was skipped (`trivial` only), put the line `Research: skipped - <reason>` in `plan.md`.
3. Set `task.yaml` to `phase: "plan"` and `status: "draft"`, and record `plan_tool` / `plan_model`. Target a branch other than the resolved base only if the human named it in the chat, and record it in `plan.md`.
4. Write `plan.md` from the template:
   - `## Goal`: the outcome, scope, and delivery branch and pull request. For a `spike`, declare `Prototype: none` or `Prototype: disposable - <disposition>` and target `docs/tasks/<id>/report.md`. For an `epic`, add `## Child tasks` listing non-epic children as `- Child: <YYYYMMDD-slug>: <summary>`.
   - `## Overlapping work`: repeat the overlap check from Research for the paths the plan will change. List each overlap, or write `none` when the check found nothing, or `unavailable` with the reason.
   - `## Work items`: in dependency order, each with its files and the AC IDs it satisfies.
   - `## Acceptance criteria`: one `- AC-N: <criterion>` line per objectively checkable criterion.
   - `## Risks and out of scope`.
5. Check ownership: if a planned path is framework-owned (the "Framework changes and ownership" section of the workflow), confirm this is a dedicated workflow task. If it is not, take the path out of the plan and propose a separate task.
6. Self-review the plan (see `## Self-review` below) and record the result under `## Self-review` in `plan.md`.
7. Optionally request an independent review of the current draft from a separate session or tool after self-review and before named human approval. The reviewer checks scope, dependencies, and testable acceptance criteria. Record the reviewed revision, reviewer tool and model in `task.yaml` (`plan_review_tool` / `plan_review_model`), and findings or an explicit no-findings result in that round's `log.md`. The author addresses findings before requesting approval. A plan edit makes the review stale: first preserve its revision and findings in the log, then clear both attribution fields and review the new draft if desired. A matching author and reviewer tool/model pair is valid when the review used a separate session.
8. Log the round in `log.md`, including what changed and the self-review counts. Include independent review evidence when used.
9. Publish and wait:
   1. Run `sh scripts/check.sh` (or `sh scripts/rpi-check.sh` for the adoption task only while project checks fail), commit the task folder, and push the task branch.
   2. Open a draft pull request from the task branch to the base branch, or reuse the one already open for it; never open a second one. If the host has no draft pull requests, mark the pull request not ready in its title.
   3. Record its reference in `pull_request` in `task.yaml`, run the check again, commit, and push.
   4. Report the commit hash as an informative reference only, the push outcome, the pull request, and the self-review counts, then stop. Publishing is not approval: only a human message naming `docs/tasks/<id>/plan.md` approves it, and the Implement phase records that approval.

## Self-review

Before every publication, including after an amendment, check and record:

- **Dependencies:** every work item comes after the work items it depends on, and none depends on a later one.
- **Non-circular ACs:** no AC depends on its own verification result, on the Verify phase running, or on the pull request becoming ready.
- **Coverage:** every distinct requirement a work item states - each behavior, file change, or rule it promises - must be covered by at least one AC that work item names. Record the requirement-to-AC mapping per work item (for example `WI-1: new step -> AC-1`). If a requirement has no AC, add one or remove the requirement from the work item. Every AC must still be covered by a work item.
- **Consistency:** compare every pair of current ACs, and compare each AC against the work items and `## Goal` decisions. Record every conflict found, or state that all pairs were checked and none were found together with the number of ACs checked. Any conflict fails this check and must be resolved before publication.
- **Amendment:** this check applies only after approval. Require (a) the approved body outside `## Acceptance criteria` and `## Amendments` to be unchanged since the approval commit, checked with `git diff`; (b) `## Acceptance criteria` to equal the approved set minus retired IDs plus added IDs, with no ID reused; (c) every part of the approved body that the amendment overrides to be named in the amendment, and no unchanged work item to name a retired AC; and (d) the Coverage and Consistency checks to run on the plan with the amendments applied. Record an amendment's self-review in a `#### Self-review` subsection inside its dated amendment; the approved `## Self-review` stays unchanged.
- **Size:** count the work items, the distinct repository files they touch, and the ACs, and write the three numbers down. If the plan is too large to implement and review in one session, mark the size check as failing and propose either a split into separate, independently checkable plans or one work item per session.

## Scope changes

Use this procedure when findings change, the plan turns out wrong or incomplete, the human changes the scope (including a human request during Implement that contradicts or extends the approved plan or its acceptance criteria), Implement or Verify finds that an upstream change on the base branch actually affects the plan, or an approved plan was edited.

1. Run the preflight, recheck overlapping work, and check ownership for any new paths.
2. Research impact: if the findings change, append a dated `## Addendum (YYYY-MM-DD): <topic>` section to `research.md` without rewriting earlier findings. Otherwise, write `no research impact` in this round's log entry.
3. Edit the plan:
   - **Before approval** (`plan` / `draft`, never approved): rewrite the affected work items, criteria, and sections in place.
   - **After approval:** first do the steps that come before any backward transition in the "Backward transitions and defect loop" section of the workflow (pull request back to draft, verification state invalidated). Then set `task.yaml` to `plan` / `draft` and clear `approved_by`, `approved_at`, and the implement and verify attribution. Update `## Acceptance criteria` to the current set: remove retired IDs and add new ones. New criteria take new AC IDs; never reuse an ID. Leave the rest of the approved body unchanged and record the delta in a dated subsection under `## Amendments`: what changes, which work items and files are affected, which criteria are added, and each retired ID with the reason.
   - **Precedence:** where `## Amendments` changes any other part of the approved body (for example a test matrix or a work item), the amendment takes precedence. Implement and Verify must read the plan with its amendments applied.
4. Redo the self-review, covering the amendment with the **Amendment** check and recording the amendment's self-review in a `#### Self-review` subsection inside its dated amendment; leave the approved `## Self-review` unchanged.
5. Log the round in `log.md`: the trigger (the quoted human request, when there is one), the research impact (or `no research impact`), and what changed.
6. Publish as in step 8: check, commit, push to the same draft pull request, report, then wait for fresh named approval.

## Output

- `docs/tasks/<id>/plan.md` (prose only) with goal, overlapping work, work items, `- AC-N:` criteria, risks, `## Self-review`, and `## Amendments` (delta only, after approval).
- `docs/tasks/<id>/task.yaml` at `plan` / `draft` with plan attribution and the draft pull request in `pull_request`.
- A `log.md` entry for every plan round, pushed before waiting.

## Exit criteria

- Every criterion is objectively checkable and has a unique `AC-N` ID.
- `## Overlapping work` and `## Self-review` are filled, with the coverage mapping for every work item, the consistency pair/result record, and the three size counts.
- `sh scripts/check.sh` exits 0 (or `sh scripts/rpi-check.sh` for the adoption task only while project checks fail), the commits are pushed, and the draft pull request exists and is recorded.
- The plan is at `plan` / `draft`, waiting for named human approval.
