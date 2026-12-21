---
name: "rpi-verify"
description: "Run the Verify phase of the RPI workflow: independently check each acceptance criterion of an approved docs/tasks/<id>/plan.md against the synced branch, record the evidence table and verdict in verify.md, and alone mark the pull request ready after every criterion passes. Never fixes code. Use after Implement hands off."
---

# RPI Verify

## Entry

- `docs/tasks/<id>/task.yaml` is at `implement` / `approved`, or `verify` / `approved` on a rerun, with the approval recorded.
- `plan.md`, read with its amendments applied; `## Acceptance criteria` holds the current set.
- The git history of `plan.md` shows no content edit since the approval. An edit takes "Plan route" in `.agents/rpi/REWORK.md`.
- The branch diff against the base: `git diff origin/<base_branch>...HEAD`.
- `.agents/rpi/WORKFLOW.md` is read.
- The starting message is the fixed instruction in "Who drives" in `WORKFLOW.md`. Anything else received, in it or before it, is not evidence; record it in `Started with:`.
- Not evidence: claims in `log.md`, commit messages or the pull request. Read `log.md` only for the `- Implemented by:` lines and the repair markers.

## Steps

1. Read the task state, plan, workflow, this skill and the branch yourself. A different tool or model provider from Implement's is preferred when available.
2. Run the preflight in "Always" in `WORKFLOW.md`.
3. Run the sync check in "Always" in `WORKFLOW.md`. An `indeterminate` result blocks: "Verify blocked" in `REWORK.md`.
4. If `type` is not `change`, also follow `.agents/rpi/PROFILES.md`.
5. Check every criterion before changing any file:
   - Observe the behaviour itself wherever it can be observed: run the command, script, test suite or app on the path a user or caller takes, and record what it showed. Reading the code, or a test written in the same task, is a proxy that alone never passes a criterion about behaviour.
   - File review is the method only for a criterion about file content. The Method cell says which method was used.
   - Run every checkable command yourself: at least `sh scripts/check.sh`, where every check must pass, and every command the plan names.
   - If the task adds a check or guard, exercise it against this task branch and record the result.
   - For a file-review criterion, cite `path:line`.
   - Record the actual output, or a concise reference to it.
6. `FAIL` means the criterion was checked and is not met. Data that cannot be obtained is a blocker, not a `FAIL` ("Verify blocked" in `REWORK.md`).
   - `HUMAN` only for a criterion the plan writes `Human check (<reason>): `: the Method cell holds the steps and the expected observation, Evidence what you could gather. It is never `PASS`; a person performs it before merging.
   - A criterion the plan does not mark that way and that you cannot observe blocks Verify; never record it as `HUMAN`.
7. Set `phase: "verify"` (status stays `approved`) and `verify_tool` / `verify_model` (`unknown` or `unspecified` when not available).
8. Write `docs/tasks/<id>/verify.md` from the template:
   - the verifier;
   - `Started with:` `fixed instruction only`, or each addition quoted with its source;
   - the `Session:` line: disclose it if this session implemented the task, or shares a session, tool or model with any implementing pair;
   - the synced revision, as an informative reference only;
   - one `Implemented by:` line with every distinct pair from the `log.md` lines, in first-appearance order, separated by `; ` (for older entries without the line, the tool and model the entry names, or `unknown`);
   - one `| AC ID | Method | Evidence | Result |` row per criterion;
   - `Overall verdict:`, `PASS` only if every Result is `PASS` or `HUMAN`, naming the number of `HUMAN` rows;
   - `Remote observation:` recording what was observed for the pull request after the last push (or pending before the final push).
9. If every Result is `PASS` or `HUMAN`:
   - keeping `status: "approved"`, put the evidence table in the pull request description, listing the `HUMAN` rows for the person to perform before merging, and observe what the hosting platform reports ("Remote result" in `REWORK.md`). If the platform only runs checks once a pull request is no longer a draft, mark the pull request ready first;
   - if the observed remote result fails, requires a human, or is unobservable, do not set `status: "verified"` and route it via "Remote result" in `REWORK.md` (returning a ready pull request to draft when going back);
   - otherwise set `status: "verified"`, update `Remote observation:` if needed, run the check, commit and push; mark the pull request ready if it is still a draft, then observe the remote result of that final push ("Remote result" in `REWORK.md`) before finishing. Never fix code, commits, settings, or pull requests.
10. If any Result is `FAIL`, follow "Verify FAIL" in `REWORK.md`.
11. Report the verdict, the remote observation, the commit hashes (informative only) and the push outcome, then stop.

## Exit

- No code, config, or plan content was changed by this phase.
- `status: "verified"` only when every Result is `PASS` or `HUMAN` (or Verify was skipped as `.agents/rpi/PROFILES.md` allows) and no remote failure, human blocker, or unobservable state stops it.
- The results bind to the synced revision recorded in `verify.md`. Any later code change needs a new Verify.
- `sh scripts/check.sh` exits 0 at every pushed commit.
- On success, the evidence table is in the pull request description, the pull request is ready, and the remote result of the last push has been observed; Verify is the only phase that marks it ready.
