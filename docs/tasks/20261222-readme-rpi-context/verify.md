# Verify: 20261222-readme-rpi-context

Started with: Verify task 20261222-readme-rpi-context: run "sh .agents/wf.sh next 20261222-readme-rpi-context" and follow it as the verifier.

| AC | What was run | What was seen | Result |
|---|---|---|---|
| AC-1 | `sed -n '45,65p' README.md` | Subsection `### From RPI to this workflow` appears after `### Two modes` (line 49) and before `## Install` (line 60), containing the link `https://github.com/humanlayer/advanced-context-engineering-for-coding-agents/blob/main/ace-fca.md`. | PASS |
| AC-2 | `sed -n '45,65p' README.md` and `sed -n '/^### From RPI to this workflow/,/^## Install/p' README.md \| sed '$d' \| wc -w` | Text mentions `Research → Plan → Implement (RPI)` popularized by HumanLayer, explicit `observational verification` phase (`Verify`), and explicit `autonomous mode`. Word count is `97` (including heading), under 120 words. | PASS |
| AC-3 | `git diff --name-only origin/main...HEAD` | Printed `README.md` plus files under `docs/tasks/20261222-readme-rpi-context/` (`plan.md`, `research.md`, `status`, `verify.md`). Excluding the task directory, only `README.md` is listed. | PASS |
| AC-4 | `sh scripts/check.sh` | Exited 0; printed `wf check: OK (2 tasks)` and `OK`. | PASS |

Verdict: PASS
