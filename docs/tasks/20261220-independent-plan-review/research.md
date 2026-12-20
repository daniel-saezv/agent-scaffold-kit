# Research: Independent plan review

## Question

How should RPI record an optional review of the current draft plan by a separate session or tool before human approval, and how should installed projects migrate to the new task state?

## Findings

- `.agents/rpi/WORKFLOW.md` sections 4–7 and `.agents/skills/rpi-plan/SKILL.md` define the draft plan, the author's self-review, named human approval, and amendments. The optional review fits inside Plan after self-review. Plan revisions need to clear attribution for the prior review.
- `docs/tasks/_template/task.yaml`, `scripts/rpi-check.sh`, and `.agents/rpi/CHECKER.md` define the exact schema-1 key set. Plan's attribution describes the author. A new review field pair can follow the existing tool/model convention, with a reviewer session reference and findings in the prose plan-round log. The offline checker can enforce field completeness and lifecycle, while workflow instructions require the reviewer to be independent.
- `scripts/upgrade.sh` preflights the declared schemas of real tasks, stages framework files, then replaces paths listed in `.agents/rpi/export-paths.txt`. It currently leaves real task state unchanged and exits early for the same installed version. An upgrade needs to stage migrated states with the framework, handle mixed inputs during a retry, and publish the version after those writes.
- `scripts/rpi-check.sh` provides the flat parser and supports an initial BOM and CRLF. Migration needs to handle both, along with schema key placement and files without a final newline.
- `scripts/test-rpi-check.sh`, `scripts/test-upgrade.sh`, `scripts/test-install.sh`, and `.github/workflows/ci.yml` provide fixture and shell coverage. The kit's existing real task states also use schema 1 under `docs/tasks/`.

## Overlapping work

None. The GitHub open PR list was empty, the remote advertised only `main`, and every real task on `main` was verified.

## Open questions

The proposed review fields follow the existing tool/model convention. Blank fields mean the current plan has no recorded independent review. The log can identify the reviewer session and preserve findings across revisions, including when a new review is skipped.
