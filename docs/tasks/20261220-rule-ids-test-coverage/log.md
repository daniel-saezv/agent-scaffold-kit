# Log: Stable rule IDs and enforced test coverage for rpi-check.sh

## Entries

### 2026-12-20

- Round: plan round 1 (initial plan).
- Planned by: claude-code / claude-opus-5-5
- Preflight: working tree clean on `claude/awesome-fermat-r7t6go`; `origin/main` at `9c7dceb`; no open pull requests.
- Actions: wrote `plan.md` with 40 rule IDs, 4 work items, and 7 acceptance criteria. The open questions in `research.md` are resolved with the recommended answers, recorded as design decisions in `## Goal`; the human can change them before approval.
- Self-review: Dependencies PASS; Non-circular PASS; Coverage PASS (4 work items mapped); Consistency PASS (21 pairs of 7 ACs, no conflicts); Amendment not applicable; Size 4 work items / 4 files / 7 ACs, PASS.
- Check results: `sh scripts/check.sh` exits 0.
