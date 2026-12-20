# Research: Agent skill that installs rpi-kit into the current repository

## Question

What should a single, self-contained install skill (Agent Skills format: a folder with a `SKILL.md` that has `name` and `description` frontmatter) contain so that a human can ask any coding agent to install rpi-kit into the repository the agent is working in, and where in the kit should it live?

Requirements from the human:

- It lives in the kit repository, outside `.agents/rpi/export-paths.txt`. It can be copied into a tool's user-level skills folder or read directly from the kit.
- It fetches a pinned kit version.
- It runs the installer dry-run, shows the summary, and waits for explicit human approval before any edit to existing files.
- It then installs, runs the checks, and delivers the result on a new branch with a pull request, never on the base branch.
- Reconciling existing agent instructions is out of scope; the skill recommends it as the first RPI task.

This is a dedicated workflow task. Kit-only paths change; whether any framework-owned path changes is decided in Plan (see Open questions).

## Findings

What the skill can rely on in the installer (`scripts/install.sh`):

- Usage is `sh scripts/install.sh [--dry-run] [--yes] <target-dir>` (`scripts/install.sh:5`, `:23-43`). It must run from a kit checkout: the kit root is derived from the script path (`:45`), so the skill must fetch the kit into its own directory and call the installer from there, with the adopting repository as the target.
- Every refusal runs before the first write. A differing same-named skill under `.agents/skills/` or `.claude/skills/` refuses with a non-zero exit and changes nothing (`:77-100`). Dry-run creates nothing, not even the target directory (`:280-283`).
- The dry-run prints one summary: `Install plan for <target> (dry run)`, notes (`present:`, `points:`, `linked:`, `malformed:`, `manual:`), `Planned edits to existing files (<n>):` or `... none`, the `Git hook:` action, the would-install/skip counts, and the instruction files found plus the reconcile recommendation (`:236-262`, `:420-437`). The skill can show this output verbatim instead of re-deriving it.
- Consent: edits to existing files happen only with `--yes` or a `y` answer at a terminal prompt (`:264-278`). Without a terminal and without `--yes` the installer still installs new files but leaves existing ones alone and prints a `Pending:` line (`:384-387`). Agent shells usually have no terminal, so the skill must get the human's approval in chat and then pass `--yes`; running without `--yes` would install a partial setup (no `read-first` blocks, no `run-check` block), so after a decline the skill should not run the installer at all.
- The installer may set `core.hooksPath=.agents/rpi/hooks` in the target's local git config when no other hook manager is detected (`:196-233`, `:392-408`). This is not a file edit and is not part of the consent prompt, but it is in the summary. It lives in `.git/config`, so it is not in the commit and other clones must enable it themselves (`.agents/rpi/WORKFLOW.md` "Git hooks and host enforcement").
- With the hook enabled, `.agents/rpi/hooks/pre-push` runs `sh scripts/check.sh` and blocks pushes to the resolved base branch, so a failing check also blocks the skill's push.
- After install, the adopting repository's `scripts/check.sh` runs `scripts/rpi-check.sh` (seed `.agents/rpi/seeds/check.sh`, or the `run-check` block). The seed check passes on a fresh install (`scripts/test-install.sh` cases 2 and 3). A pre-existing project `scripts/check.sh` may fail for project reasons the skill must not hide or "fix".
- The installer prints the reconcile recommendation with the suggested slug `reconcile-agent-instructions` (`scripts/install.sh:431-437`). The skill can carry that into the pull request description.

Versioning and fetching:

- The kit version is `.agents/rpi/VERSION` = `0.2.0`. No tags or releases exist on the remote (`git ls-remote --tags origin` is empty; `gh api repos/daniel-saezv/agent-scaffold-kit/releases` is empty). A pin by tag (`v0.2.0`) therefore needs a maintainer to create the tag at release; a pin by full commit hash works today but cannot be written into the skill file of the same commit.
- `scripts/upgrade.sh` already ties a version to a checkout: the version argument must equal the checkout's `.agents/rpi/VERSION` (README "Upgrade"). The skill can apply the same check after fetching: refuse if the fetched `VERSION` differs from the pin.
- `git clone --depth 1 --branch <tag> <url> <dir>` fetches one tag without history; `git` is the only dependency the skill adds, and agents working in a git repository already have it. The kit repository URL is not written anywhere in the kit today (`README.md`, `docs/DEVELOPMENT.md`), so the skill must name it.
- Installing into an already-installed repository is out of scope for the installer (`scripts/install.sh` "never upgrades"). The skill should detect an existing `.agents/rpi/VERSION` in the target and point to `scripts/upgrade.sh` instead.

Where the skill can live:

- Framework-owned paths include `.agents/skills/rpi-*` (`.agents/rpi/WORKFLOW.md` section 10). A skill under `.agents/skills/` named `rpi-...` would look framework-owned, and any `.agents/skills/` entry is picked up by agents working on the kit itself, which would advertise "install rpi-kit into this repository" inside the kit. The checker also validates every `SKILL.md` under `.agents/skills/` (`scripts/rpi-check.sh:767`, rules `RPI-SKILL-*`), which is fine but does not by itself justify the location.
- A top-level kit-only folder such as `skills/install-rpi-kit/SKILL.md` stays outside the manifest (`.agents/rpi/export-paths.txt` lists only `.agents/rpi`, the four `rpi-*` skills, `docs/tasks/_template`, `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`), is not read as a project skill by tools that scan `.agents/skills/` or `.claude/skills/`, and can be copied as a folder into a user-level skills directory (for example `~/.claude/skills/`, `~/.agents/skills/`) or read in place.
- Agent Skills frontmatter: `name` (lowercase letters, digits, hyphens, at most 64 characters, equal to the folder name) and `description` (nonblank, at most 1024 characters, says what the skill does and when to use it). The kit's own skills use double-quoted values (`.agents/skills/rpi-verify/SKILL.md:1-4`), which are valid YAML and pass the kit's flat parser.
- Nothing checks a folder outside `.agents/skills/` today. Kit-only tests (`scripts/test-install.sh`, run under `sh` and `dash` by `.github/workflows/ci.yml`) can check the skill's frontmatter, that its pinned version equals `.agents/rpi/VERSION`, and that the installer does not ship it. That keeps the pin from drifting at release.

Delivery in the adopting repository:

- The kit's own rule for base branches is `git ls-remote --symref origin HEAD` (`.agents/rpi/WORKFLOW.md` section 2); the skill can use the same rule to find the base and refuse to commit on it.
- Pull request creation is host-specific. The workflow already says "If pull request operations are unavailable, report the exact blocker and stop" (`.agents/rpi/WORKFLOW.md` section 8); the skill can follow the same rule and name the pushed branch so the human can open the pull request.
- A dirty working tree must be reported and left alone (`.agents/rpi/WORKFLOW.md` "Preflight (dirty-start handling)"); for the install skill this also keeps the install commit limited to installer output.
- The install itself is not an RPI task: there is no `docs/tasks/` workflow yet in the target before install. The skill's commit holds only the installer's output.

## Overlapping work

Open pull requests: none (`gh api repos/daniel-saezv/agent-scaffold-kit/pulls?state=open` returned no entries). Remote branches: only `main`. All task folders on `main` are `verified`. `docs/tasks/20261220-install-command/` and `docs/tasks/20261220-install-existing-setups/` built `scripts/install.sh`, which this task calls but does not need to change. Paths likely changed here: a new `skills/install-rpi-kit/SKILL.md`, `scripts/test-install.sh`, `README.md`, `docs/DEVELOPMENT.md`. No concurrent work touches them.

## Open questions

Each has a recommended default; the human can answer "use the recommended approach for each question".

1. Location and name. Recommended: `skills/install-rpi-kit/SKILL.md` at the kit root, kit-only, not under `.agents/skills/` and not named `rpi-*`.
2. Pin form. Recommended: the skill pins a version (`0.2.0`) and fetches the tag `v<version>`, then refuses unless the fetched `.agents/rpi/VERSION` equals the pin. The human may name another version or a full commit hash in chat; the same `VERSION` check applies. Creating the `v0.2.0` tag is a maintainer release step outside this task; until it exists, the skill reports the missing tag and asks for a commit hash.
3. Kit source. Recommended: the skill names `https://github.com/daniel-saezv/agent-scaffold-kit.git` as the default source; the human may name a fork or a local kit checkout.
4. Decline path. Recommended: if the human does not approve, the skill runs no install at all (no partial install without the blocks), deletes the branch it created, and reports. If the dry-run lists no edits to existing files, the human still approves the summary once before install, since new files and git config also change.
5. Branch and pull request. Recommended: branch `rpi-kit/install-<version>` from the up-to-date remote base branch; one commit; push only that branch; open a pull request to the base branch (draft not required). On failure to open it, report the blocker and the pushed branch.
6. Check failure. Recommended: if `sh scripts/check.sh` fails after install, the skill does not commit or push, reports the output, and waits for the human; it never edits project files or skips the hook to get green.
7. Already installed. Recommended: if the target has `.agents/rpi/VERSION`, stop and point to `scripts/upgrade.sh`.
8. Tests and docs. Recommended: kit-only checks in `scripts/test-install.sh` (frontmatter, pin equals `VERSION`, not shipped by the installer) plus `README.md` and `docs/DEVELOPMENT.md` sections. No framework-owned file changes and no `VERSION` bump.
