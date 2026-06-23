# Changelog

## 2026-05-19

### Changed
- Description compressed from 453 to 239 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research).

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-04-23

### Added
- Initial version. `scripts/fetch.sh` fetches inline / reviews / issues / all with source-side `--jq` truncation (1500-char cap, `<details>` stripped, walkthrough + paused-review issue comments filtered). Output: `/tmp/pr<N>_<kind>.txt`, one entry per comment separated by `===END===`.
- **Source:** PR #8400 (TAM-243) /1337-review session `b7f79ed9`. Root-cause fix for the 6-hop context-mode shuffle when enumerating 40+ review comments — see `CLAUDE.CHANGELOG.md [2.5.0]` and `includes/tool-preferences.md` "Don't reach for context-mode when".
