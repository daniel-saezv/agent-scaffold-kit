# Research: Prepare the first published release (0.3.0)

## Question

What has to change so the kit can be released as `0.3.0` (the human creates tag `v0.3.0` after merge): the version bump, the install skill pin, the `GIT_CONFIG_GLOBAL` failure of `scripts/test-install.sh`, and the release documentation? This is a dedicated workflow task: `.agents/rpi/VERSION` is framework-owned.

## Findings

- `.agents/rpi/VERSION` holds `0.2.0`. `skills/install-rpi-kit/SKILL.md:8` has `Pinned version: 0.2.0`; `scripts/test-install.sh` (`skill_problems`, around lines 402-480) fails when the pin differs from `VERSION`, so both must change together.
- Other `0.2.0` occurrences: `README.md:53` (`upgrade.sh /path/to/your-repo 0.2.0`; the version argument must equal the checkout's `VERSION`, so this example must follow the bump) and `scripts/test-upgrade.sh:92` (asserts the installed `VERSION` file equals the literal `0.2.0`; the script already reads `version=$(sed -n 1p "$repo/.agents/rpi/VERSION")` on line 8, so the literal would fail after the bump). Prose that describes what version 0.2.0 introduced (`README.md:58`, `.agents/rpi/seeds/README.md:22`, `docs/DEVELOPMENT.md:81`) is historical and stays.
- Reproduced the environment dependence: with `GIT_CONFIG_GLOBAL` pointing at a file that sets `core.hooksPath`, `sh scripts/test-install.sh` reports `FAIL: git-repo (sh)` and `(dash)` (expected `.agents/rpi/hooks`, got empty) and ends `FAIL (2 failure(s) in 70 cases)`. Cause: `scripts/install.sh` treats a global `core.hooksPath` as another hook manager and leaves git config alone, which is correct installer behavior; the test inherits the caller's global git config. `scripts/test-install.sh` only isolates `HOME`/`XDG_CONFIG_HOME`/`GIT_CONFIG_NOSYSTEM` inside the single global-hooksPath case (about lines 330-340); every other case inherits. `GIT_CONFIG_GLOBAL` takes precedence over `HOME`, so even that case relies on it being unset. `scripts/test-upgrade.sh` passes under the same setting (22 cases OK) but also inherits the environment.
- `docs/DEVELOPMENT.md:71` has one sentence of release notes ("bump `.agents/rpi/VERSION`, set `Pinned version:` ..., push the tag `v<version>`"). There is no step list, no mention of `scripts/test-upgrade.sh`'s version coupling, the README example, the full check run, or that the human (not the agent) creates the tag after merge.
- No git tags exist and `main` is the only remote branch (`git tag` empty, `git ls-remote --heads origin`). The install skill fetches tag `v<version>`, so it works only once the human pushes `v0.3.0`.
- `.agents/rpi/task-schemas.txt` lists schemas `1` and `2`; no schema change is needed for this release.

## Overlapping work

none. `gh api repos/daniel-saezv/agent-scaffold-kit/pulls?state=open` returned no entries, and `main` is the only remote branch. All other task folders on `main` are `verified`.

## Open questions

- Delivery branch: the session instructions designate `claude/sleepy-turing-4bxqze` as the branch to develop and push on, so it is used as `task_branch` instead of `task/<id>`. `WORKFLOW.md` does not validate `task_branch` against `id`.
- Pull request: the session instructions forbid opening a pull request unless the human asks, while the Plan phase opens a draft one. `pull_request` stays blank until the human asks for it; approval can still be given in chat.
