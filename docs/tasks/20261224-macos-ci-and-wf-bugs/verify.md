# Verify: 20261224-macos-ci-and-wf-bugs

Started with: Verify task 20261224-macos-ci-and-wf-bugs: run "sh .agents/wf.sh next 20261224-macos-ci-and-wf-bugs" and follow it as the verifier.

| AC | What was run | What was seen | Result |
|---|---|---|---|
| AC-1 | `sh .agents/wf.sh check` in a throwaway repository with a verified task and `docs/tasks/20200101-bad/status` saying `phase=nonsense`; then the same command here, and `ls docs/tasks/*/status` | Broken: "unknown phase 'nonsense'", "wf check: FAIL", exit 1 (0.9.0: "OK (1 tasks)", exit 0). Here: "wf check: OK (4 tasks)", and there are 4 status files | PASS |
| AC-2 | `git branch "fix/don't-crash"`, `git branch 'fix/a"b'`, each alone and both together, then `sh .agents/wf.sh status` | The open task is listed all three times (0.9.0: an xargs error and "no open tasks") | PASS |
| AC-3 | `sh .agents/wf.sh done` in implement, with a committed `scripts/check.sh` that prints the two lines and exits 1 | Exit 1; `C:\new\code` and `real reason` shown unchanged (0.9.0 printed "C:", "ew", ...) | PASS |
| AC-4 | `sh .agents/wf.sh new greet` with a pre-commit hook that exits 1, on main and on an assigned branch; then `rm .git/hooks/pre-commit` and the same `new` | Exit 1, "git refused the commit"; same refs, still on the starting branch, no `docs/tasks`, empty `git status`. Without the hook: phase research, on `task/20261224-greet` | PASS |
| AC-5 | `sh .agents/wf.sh done` with that hook, in research, plan, implement and verify, comparing `sha256sum` of the task files before and after; then without the hook. Also research in a linked worktree | Each time exit 1, same files, same `git status`, same phase; without the hook exit 0 and the next phase (0.9.0 changed the files and stayed stuck) | PASS |
| AC-6 | `sh .agents/wf.sh done` in verify with last line `Verdict: PASS or FAIL`, then `Verdict: PASS`; then changed the finished report to `Verdict: PASS (all rows)`, committed, and ran `sh .agents/wf.sh check` | Refused, exit 1, "write nothing after PASS or FAIL in the Verdict line", phase still verify; accepted, phase verified; check "OK (1 tasks)", exit 0 | PASS |
| AC-7 | `sh .agents/wf.sh done` in research with `my notes.txt` and `notas-ñ.txt` in the task folder; and in implement with `señal.txt` committed after another clone pushed a file `other` to main | First: exit 0, phase plan. Second: main merged in, phase verify, no "made the same change" note (0.9.0 named señal.txt in that note) | PASS |
| AC-8 | Task made on `fix/one`, merged into main, `fix/one` deleted, `git checkout -b fix`, `sh .agents/wf.sh next` | "no task on branch fix"; the other task is only listed as open, on `fix/one` (0.9.0 took it over) | PASS |
| AC-9 | `sh .agents/wf.sh done` with a research.md whose only path-like word is the slash of `yes / no` | Exit 1, "cites no existing file of this repository", phase still research (0.9.0 went on to plan) | PASS |
| AC-10 | `sh .agents/wf.sh new "$(printf 'good\nbad')"` | Exit 1, "give a short slug of lowercase words joined by hyphens"; same refs, no `docs/tasks`, clean tree | PASS |
| AC-11 | In implement, `git mv notes.md docs/tasks/20261224-greet/notes.md` without committing, then `sh .agents/wf.sh done` | Exit 1, "commit your changes first: D  notes.md", phase still implement | PASS |
| AC-12 | `git fetch origin --tags` and `sh scripts/check.sh`; then `sh scripts/test-install.sh` and `sh scripts/test-wf.sh` alone to see their output | check.sh: "OK", exit 0. Suites: exit 0, 263 PASS lines, no FAIL and no "skip:" line | PASS |
| AC-13 | `gh api` for pull request 66, the check runs of its head 03837d3, and the log of job 159651148941 | Head of the pull request is 03837d3. Checks, Checks (macOS), Release guard: completed, success. macOS log: image macos-26-arm64, "Run sh scripts/check.sh", "wf check: OK (4 tasks)", "OK"; release tags fetched | PASS |

The throwaway repositories came from my own script, not the task's tests. I ran it with dash as `sh` and with bash as `sh` (same results), and with 0.9.0 to see the old behaviour. AC-13 is about commit 03837d3; recording this report adds a commit, whose CI runs must be looked at again before merging.

Note on the start message: the agent that started me sent only the sentence above. The tool I run in put `system-reminder` blocks around it: before it, copies of the person's words to the coordinating session (the language spike, macOS support, "yes, start a task for the macOS CI job and bug fixes", "do all autonomous", "merge aswell", whether macOS CI is billed), AGENTS.md and commit attribution; after it, how to hand back the report. None of it said anything about the result of this task.

Verdict: PASS
