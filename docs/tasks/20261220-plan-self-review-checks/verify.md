# Verify: strengthen the plan self-review

Verifier: github-copilot / auto. Session: separate session named Task review; the implementation and verification share github-copilot / auto.
Synced revision: c762be08df620de81908e164ebadbc53b98ce050 (informative reference only).

Implemented by: github-copilot / auto

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review | `.agents/skills/rpi-plan/SKILL.md:40` requires per-requirement coverage, requirement-to-AC mappings, a mapped or removed uncovered requirement, and coverage of every AC. | PASS |
| AC-2 | File review | `.agents/skills/rpi-plan/SKILL.md:41` requires pairwise AC checks, checks against work items and Goal, a conflict or no-conflict count record, and failure for conflicts. | PASS |
| AC-3 | File review | `.agents/skills/rpi-plan/SKILL.md:42` covers unchanged approved body via git diff, AC set arithmetic and no reused IDs, overridden parts and retired AC usage, and rerunning Coverage and Consistency. | PASS |
| AC-4 | File review | `.agents/skills/rpi-plan/SKILL.md:55` records amendment review location and unchanged approved self-review; line 68 requires coverage mapping and consistency result; line 42 records the amendment body rules. | PASS |
| AC-5 | File review | `.agents/rpi/WORKFLOW.md:159` requires amendment review against the approved body in a dated amendment subsection and references the Plan skill. | PASS |
| AC-6 | Diff and command review | The diff against `origin/main` changes only `.agents/rpi/WORKFLOW.md`, `.agents/skills/rpi-plan/SKILL.md`, and the task folder; `.agents/rpi/VERSION:1` is `0.1.0`; all four named commands exit 0. | PASS |

Overall verdict: PASS
