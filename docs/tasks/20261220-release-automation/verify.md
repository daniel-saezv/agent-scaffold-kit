# Verify: Automate immutable rpi-kit releases

Verifier: copilot-cli / gpt-6.2-sol. Session: shared with the defect-loop implementation (same tool and model); the earlier implementation also used copilot-cli, with its model recorded as auto.
Synced revision: `24f13783bac0feedc34c16ba7d079ff76668a85d` (informative reference only).

Implemented by: copilot-cli / auto; copilot-cli / gpt-6.2-sol

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Source review and both-shell fixtures | `scripts/release-check.sh:14-32` requires one numeric version line and a matching pin. The suite passed under `sh` and `dash`, rejecting a malformed first line, valid/malformed/blank extra lines, a pin mismatch, and missing `VERSION`. | PASS |
| AC-2 | Source review, isolated Git fixtures, and actual branch guard | `scripts/release-check.sh:35-59` checks all five protected path patterns. For each pattern, an edit failed without a bump and passed with one under both shells; the actual branch guard passed against `origin/main` under both shells. | PASS |
| AC-5 | Workflow review and hosted push | `.github/workflows/ci.yml:8-10,38-44` defines PR and push triggers and makes the suite depend on the guard. On [the real push rerun](https://github.com/daniel-saezv/agent-scaffold-kit/actions/runs/50674877065/attempts/2), the guard finished before the suite started. | PASS |
| AC-6 | Workflow review and execution | `.github/workflows/ci.yml:48-59` lists all ten commands. Each exited 0 locally, and the hosted `Run checks under sh and dash` step passed. | PASS |
| AC-7 | YAML, GitHub default branch, and hosted runs | `.github/workflows/release.yml:3-14` restricts the trigger to `main`, confirmed as the GitHub default, and requires its full branch ref. Only CI ran for the task-branch push. Checks at `.github/workflows/release.yml:20-41` and the guard at `scripts/release-check.sh:120-128` precede publication. | PASS |
| AC-9 | Workflow and publisher gate review | `.github/workflows/release.yml:3-14,20-41` has no manual dispatch or tag trigger; `refs/tags/main` cannot satisfy the full-ref guard. The checked publish step runs after the suite, and `scripts/release-check.sh:118-128` requires the intended revision, a successful guard, and a version change before API operations. | PASS |
| AC-10 | Documentation review | `docs/DEVELOPMENT.md:77-86` identifies the merge as the sole human release decision and prohibits agents from creating or moving tags. | PASS |
| AC-12 | Protected-path diff, version comparison, and export manifest review | The protected-path and skill-pin diff against `origin/main` was empty; both revisions have version `0.3.1`. `.agents/rpi/export-paths.txt:1-8` excludes the release tooling and kit-only policy at `docs/DEVELOPMENT.md:75-86`. | PASS |
| AC-13 | Gate review and mock API runs under both shells | `.github/workflows/release.yml:20-41` runs checks first. `scripts/test-release-check.sh:154-230` passed unchanged-version no-op, new publication, matching reruns, conflicts, missing-Release recovery, lookup/publication errors, and creation races. | PASS |
| AC-14 | Publication review and mock API assertions | `scripts/release-check.sh:128-157` only creates resources. `scripts/test-release-check.sh:168-209` checked that the annotated tag resolves to the simulated `GITHUB_SHA` and that reruns, recovery, and conflicts leave existing refs unchanged. | PASS |
| AC-15 | Both-shell fixtures, task-branch guard, and hosted push | Both release suites passed, including execution of the extracted default-branch publication step with no API calls for an unchanged version (`scripts/test-release-check.sh:159-174`). Both branch guards passed against `origin/main`. The guard and suite succeeded on [attempt 2 of the real non-release push](https://github.com/daniel-saezv/agent-scaffold-kit/actions/runs/50674877065/attempts/2); no release run was created. | PASS |
| AC-16 | Documentation and behavior comparison | `docs/DEVELOPMENT.md:81-86` agrees with the version-bump guard, unchanged-version skips, immutable annotated tags, matching-tag reruns, and missing-Release recovery. | PASS |

Overall verdict: PASS
