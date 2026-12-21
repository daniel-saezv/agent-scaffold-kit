# Research: Template copy fails the checker because of verify.md

## Question

Issue #37: copying `docs/tasks/_template/` for a new task includes `verify.md`, so `sh scripts/check.sh` fails during Research with `RPI-VERIFY-PHASE-ONLY`. How should the workflow avoid this?

## Findings

- `.agents/rpi/WORKFLOW.md` section 2 step 2 says to copy the whole `docs/tasks/_template/` folder; `.agents/skills/rpi-research/SKILL.md` step 2 repeats it.
- `scripts/rpi-check.sh:628-631` rejects any `verify.md` outside `phase: "verify"` (`RPI-VERIFY-PHASE-ONLY`), so the copied file always fails in Research.
- The same copy also brings `plan.md` and `log.md`; the checker accepts these early, so `verify.md` is the only blocker.
- `scripts/rpi-check.sh:476-478` and `.agents/rpi/CHECKER.md` (`RPI-SCAFFOLD-FILES`) require `verify.md` in the template, and `scripts/test-rpi-check.sh:927-929` tests that. Removing it from the template would need checker, test and upgrade changes.
- `.agents/skills/rpi-verify/SKILL.md:37` writes `verify.md` "from the template", so the template must keep it.
- Smallest fix: keep the template unchanged and change the copy instruction (WORKFLOW section 2 and the Research skill) to copy everything except `verify.md`, which is created from the template at Verify.
- All of these are framework-owned paths (WORKFLOW section 10); this is a dedicated workflow task, so editing them is allowed.

## Overlapping work

none. No open pull requests and no pushed `task/*` branches were found (`gh pr list`, `git branch -r`). No open task folders touch these files.

## Open questions

- Should the copy step name `verify.md` explicitly (recommended, no checker change), or should the template move `verify.md` elsewhere? The latter widens scope to the checker, tests and upgrader.
