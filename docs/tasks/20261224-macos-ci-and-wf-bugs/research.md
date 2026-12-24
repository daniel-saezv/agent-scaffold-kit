# Research: 20261224-macos-ci-and-wf-bugs

## Request

The person asked "shell is going to be supported on macos aswell?", was offered "Should I start a task that adds the macOS CI job and fixes the `wf.sh` bugs?" and answered:

> yes, start a task for the macOS CI job and bug fixes

then: "do all autonomous", "merge aswell".

The bugs are those found while porting `.agents/wf.sh` to four languages in a throwaway experiment (nothing of it is in this repository). They were listed to the person before they answered.

## Findings

Every bug was reproduced on 0.9.0 in throwaway repositories, with `sh` = dash.

| # | What happens | Cause in `.agents/wf.sh` |
|---|---|---|
| 1 | `check` prints a broken record's problem and then `wf check: OK`, exit 0, unless the broken one is the last. It also counts wrong: 1 task here, where there are 3. This is the CI gate. | `cmd_check` keeps its result in `bad` and `n`; `check_task` and `check_report` set the same globals |
| 2 | A quote in any branch name (`fix/don't-crash`) makes `status` say `no open tasks`, exit 0; `next` and the overlap warnings use the same list | `records` passes ref names through `xargs`, which interprets quotes |
| 3 | The output of a failing project check is cut or garbled when it has backslashes, such as `C:\new\code` | `echo "$out"` in `cmd_done` and `check_again`; dash's `echo` interprets `\n`, `\t`, `\c` |
| 4 | `new` prints the research guide and exits 0 when git refuses the commit (a hook, no identity) | the failure is lost in `case $(commit_push ...)` |
| 5 | A step whose commit git refuses leaves the task stuck: `cannot find in the history of .../status where this step started` | the phase is written before the commit and not taken back |
| 6 | `Verdict: PASS or FAIL` verifies a task | the verdict is the first capital word of the line |
| 7 | A file in the task folder with a space or a non-ASCII name counts as code changed outside it; a non-ASCII file of the task gives a false "made the same change" note | git quotes such paths, and the quoted text is compared or used as a path |
| 8 | On branch `fix`, `next` and `new` take over a task recorded on `fix/one` | `case .../$p in "$cur"/*` in `branch_task` |
| 9 | The slash of `yes / no` counts as citing an existing file | `cited_paths` accepts `/`, which exists |
| 10 | A slug of two lines passes the slug check; git refuses it later | `grep` checks line by line |
| 11 | A file moved with `git mv` into the task folder and not committed passes "commit your changes first" | `no_pending` matches the target of the rename |

Also reproduced: with `core.autocrlf=true` the task records are unreadable. But then `.agents/wf.sh` itself does not start (`set: Illegal option -`), so that is Windows support, which needs line-ending rules written by the installer, not a fix in the script.

macOS:

- `.github/workflows/ci.yml` runs `scripts/check.sh` on `ubuntu-latest` only. Issue 43 (P3) asks for exactly this: install, upgrade and a task proven on macOS too.
- `.agents/wf.sh` uses none of the usual GNU-only options (`sed -i`, `readlink -f`, `date -d`, `grep -P`). The 0.9.0 suite passes with bash 5.2 as `sh` and the BSD awk (onetrueawk) on Linux. BSD `sed`, `grep`, `xargs` and bash 3.2 were not available here; only a macOS runner can tell.
- `scripts/check.sh` runs every suite under `sh` and `dash`. The same script covers install and upgrade (`scripts/test-install.sh`).

Who depends on this: every installed repository runs `check` in its own `scripts/check.sh`. Fixing 1 can turn a repository's check red when it has a broken older record; that is the point of the check. Stricter reading of finished records would break "an upgrade must never require rewriting finished tasks" (`CONTRIBUTING.md`), so 6 must apply only when a verification is recorded, not in `check`.

Baseline: `sh scripts/test-wf.sh` passes 241 checks with the release tags present, in about 35 s; `check` takes about 90 ms per finished task.

Constraints: a change to `.agents/wf.sh` needs a new version in `WF_VERSION`, `skills/install-rpi-kit/SKILL.md` and `README.md`; merging publishes it. The ruleset of `main` requires no status check today, so a green CI must be looked at before merging.

Open tasks nearby: `task/20261221-check-stale-verify` (draft pull request 61) and `task/20261221-deviations-leading-blank` also change `.agents/wf.sh`, elsewhere, and both took version 0.8.2. Neither fixes any of the above. Whichever lands later merges the other.

## Options

- **macOS as a matrix of the `Checks` job**: less text, but it renames the job, and `CONTRIBUTING.md` tells maintainers to require `Checks` by name. **A second job, `Checks (macOS)`**: keeps the name. Chosen.
- **Refused commits (4, 5)**: write the phase only after the commit (the phase is part of the commit, so impossible); restore `status` from HEAD (leaves renamed reports behind); or keep a copy of the task folder inside `.git` while a step runs and put it back. The last one is right for every step. Chosen.
- **Quoted paths (7)**: parse with `-z` (awkward in POSIX sh), or turn `core.quotePath` off for the script and strip the quotes left around names with spaces. Chosen: the second.
- **Rewrite in another language**: tried and not recommended to the person; not part of this task.

## Open questions

None that block. Left out, to report at the end: line endings on Windows, the speed of `check`, and criteria under a `###` subheading being ignored (reading them would invalidate finished tasks).
