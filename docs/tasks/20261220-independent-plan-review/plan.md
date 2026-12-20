# Plan: Independent plan review

## Goal

Add an optional independent review within Plan after the author's self-review and before named human approval. Record the reviewer's tool and model in schema 2 and the review evidence in the task log. Ship an upgrade from schema 1 with kit version 0.2.0. Deliver on `task/20261220-independent-plan-review` through its draft pull request targeting `main`.

## Overlapping work

None. The GitHub open PR list was empty, the remote advertised only `main` and this task's branch, and every real task on `main` was verified.

## Work items

1. Define schema 2 and the checker rules. Add `plan_review_tool` and `plan_review_model`, document their shape and lifecycle checks with stable rule IDs, and cover current and invalid states in the checker suite. Set the kit version and declare the schemas accepted by upgrade. Files: `.agents/rpi/VERSION`, `.agents/rpi/task-schemas.txt`, `.agents/rpi/CHECKER.md`, `docs/tasks/_template/task.yaml`, `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`. **AC-1, AC-2.**
2. Document how a separate session or tool reviews the current draft, how the plan author records and responds to findings before requesting approval, and how revisions invalidate the active review. Files: `.agents/rpi/WORKFLOW.md`, `.agents/skills/rpi-plan/SKILL.md`. **AC-3.**
3. Stage schema-1 migrations in the pinned upgrade command, preserve project data, and publish the installed version after migration and framework replacement. Document the command and cover its success, refusal, and retry paths. Files: `scripts/upgrade.sh`, `scripts/test-upgrade.sh`, `README.md`, `docs/DEVELOPMENT.md`, `.agents/rpi/seeds/README.md`. **AC-4, AC-5.**
4. Apply the same migration to the kit's ten existing real task states and this task's state. Files: the eleven real `docs/tasks/*/task.yaml` files on this branch. **AC-6.**

## Acceptance criteria

- AC-1: A fresh install reports kit version 0.2.0 and ships a schema-2 template with the original 21 keys plus `plan_review_tool` and `plan_review_model`, both blank. The checker requires exactly the schema-2 key set for the template and real tasks, and diagnoses legacy and unknown schemas. The upgrade allowlist includes schema 1 and schema 2.
- AC-2: Both review fields may be blank throughout the lifecycle. A populated pair is allowed from Plan onwards and a partial pair or review attribution during Research fails with a documented stable rule ID. Matching tool/model values for author and reviewer are valid because a separate session can use the same tool and model. The checker regression suite covers both passing and failing cases for each new rule.
- AC-3: The workflow and Plan skill put the optional review after self-review and before requesting approval. A separate session or tool reviews the current draft for scope, dependencies, and testable acceptance criteria. The plan-round log records the reviewed revision, reviewer provenance, and findings or an explicit no-findings result. The Plan instructions explain how to address findings, clear active attribution when the plan changes, and retain prior evidence in the log. The named human approval gate applies equally with or without a review.
- AC-4: Upgrading an older installation converts real schema-1 states to schema 2 with blank review fields and keeps all existing field values except the schema number, including approvals, lifecycle, attribution, and dates. It accepts both supported BOM/CRLF input and the schema key away from line one, handles a missing final newline, and preserves comments and state file permissions. It leaves existing schema-2 states, task Markdown, other project files, and git config intact. Fixtures cover a mixed project and an upgraded project that passes the new checker.
- AC-5: Upgrade retains no-change refusals for pin/version mismatch, downgrade, missing install, unsafe framework paths, and unreadable or unsupported task schemas. Migration also refuses symlinked task paths before writing through them. Schema migration is staged before writes, the new installed version is recorded after framework replacement and task migrations complete, and a rerun can process mixed schema-1/schema-2 states left by prior migration writes. Repeating a successful upgrade is a no-op. Root and seed documentation describe the migration and ownership boundaries.
- AC-6: Every real task state shipped in the kit uses schema 2 and retains its previous state and attribution through migration, with new review fields blank unless an independent review was recorded. The kit checker, checker tests, fresh-install tests, and upgrader tests pass under both `sh` and `dash`.

## Risks and out of scope

The checker can validate field presence and lifecycle. Review independence and whether findings apply to the current plan are process requirements documented in the workflow. The review uses the existing Plan phase and repository artifacts, with no tool-specific integration. Replacing several paths is not a single filesystem transaction, so the upgrade needs to detect known problems before writes and permit retries over already migrated states.

## Self-review

- Dependencies: WI-1 defines the schema used by WI-2 and WI-3. WI-4 applies the migration from WI-3. All dependencies point backward.
- Non-circular ACs: Checked all six criteria. Their evidence comes from files and command results and does not depend on phase advancement or PR readiness.
- Coverage: WI-1 schema, version and supported inputs → AC-1, review validation and stable rule coverage → AC-2. WI-2 timing, reviewer, evidence, revision and approval rules → AC-3. WI-3 conversion and preservation → AC-4, refusal, staging, retry and documentation → AC-5. WI-4 kit task migration and suite compatibility → AC-6.
- Consistency: Compared all 15 pairs of six criteria and each criterion against the work items and goal. No conflicts.
- Size: Four work items, 24 distinct implementation files, six acceptance criteria. Eleven of the files receive the same mechanical state migration. The work fits one implementation session.
