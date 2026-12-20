# Verify: POSIX sh install command and dedicated seeds

Verifier: copilot-cli / unknown. Session: separate verification session; implementation used copilot-cli / gemini-helium.
Synced revision: dabd925909779c501d5ddfd5012f2ff874554e04 (informative reference only).

Implemented by: copilot-cli / gemini-helium

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File and executable review | `.agents/rpi/seeds/AGENTS.md`, `.agents/rpi/seeds/README.md`, and `.agents/rpi/seeds/check.sh` exist; seed check is executable; static review shows the seeds are covered by the `.agents/rpi` manifest entry. | PASS |
| AC-2 | Manifest review | `.agents/rpi/export-paths.txt` contains 8 framework entries including `.agents/rpi`; a static assertion confirmed none of the 7 omitted project/test paths are listed. | PASS |
| AC-3 | POSIX syntax and isolated usage tests | `dash -n scripts/install.sh` passed; `scripts/install.sh` is executable and the 14-case installer suite covers missing, extra, and regular-file target arguments. | PASS |
| AC-4 | Isolated fresh-directory install test | `sh scripts/test-install.sh`: `test-install: OK (14 cases)`; the suite covers fresh non-git installation, seed and manifest copies, executable modes, hook warning, and installed check script. | PASS |
| AC-5 | Isolated existing-git-repository install test | `sh scripts/test-install.sh`: `test-install: OK (14 cases)`; the suite covers installing into an existing git repository, setting `core.hooksPath`, and passing the installed check script. | PASS |
| AC-6 | Isolated no-overwrite test | `sh scripts/test-install.sh`: `test-install: OK (14 cases)`; the suite covers pre-existing project and framework files, byte preservation, and skip reports. | PASS |
| AC-7 | Isolated custom hook test | `sh scripts/test-install.sh`: `test-install: OK (14 cases)`; the suite covers preserving a custom local `core.hooksPath` and warning. | PASS |
| AC-8 | Root README review | `README.md:12-42` documents the install command, seeds layout, ownership, hook setup, host enforcement, and upgrades out of scope. | PASS |
| AC-9 | Workflow and development documentation review | `.agents/rpi/WORKFLOW.md:191-197` and `docs/DEVELOPMENT.md:7-53` describe dedicated seeds, installer usage, narrow manifest entries, and test tooling. | PASS |
| AC-10 | Shell test runners and CI review | `sh scripts/test-install.sh` and `dash scripts/test-install.sh` each returned `test-install: OK (14 cases)`; `.github/workflows/ci.yml:27-28` runs both commands. | PASS |

Overall verdict: PASS
