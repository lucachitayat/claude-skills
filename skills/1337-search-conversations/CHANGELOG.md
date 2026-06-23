# Changelog

## 2026-05-19

### Changed
- Description compressed from 373 to 249 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research).

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-05-08 (afternoon)

### Changed
- Logic moved to `scripts/search.sh`. SKILL.md becomes a thin spec doc that invokes the script and parses TSV. Reverses the original "no helper scripts" stance after live-test showed the inline form (~50 lines of bash) was too much to ask the orchestrator to reproduce reliably.
- TSV output schema: `idx · profile · is_active · is_live · dest_status · title · mtime · size · id8 · src · dest`.

### Added
- `is_active` flag — rows whose source profile equals the active profile carry `*`; orchestrator excludes them from the copy picker (cannot copy onto itself).
- `is_live` flag — rows with source mtime within 60s of now carry `L`; rendered as `⚠` in display. Brings impl in sync with the live-session-hazard rule already in DO-NOT-USE.
- `dest_status` — replaces brittle size-equality idempotency. Values: `same` / `none` / `equal` / `older` / `newer`. `older` is the new safety case: copying would downgrade the active profile to an older transcript and now requires explicit confirm before overwriting.

### Source
Live test on 2026-05-08 surfaced 4 issues (active-profile noise, brittle idempotency, missing live-flag impl, inline-vs-script tension). All four addressed.

## 2026-05-08

### Added
- Initial version. Cross-profile transcript search across all `CLAUDE_CONFIG_DIR` dirs (master / pc / art / lc). Title resolution via `custom-title` → `ai-title` → first user message. Substring + recency ranking with full-text grep fallback on zero hits. Copy-to-active step uses `cp -p` into the active profile's `projects/<cwd-dir>/` so `/resume` can pick it up. Origin: 2026-05-08 session where I had to hand-grep `~/.claude-lc` for "ntk|exposure" and `cp` the 1.7MB hit over to `~/.claude-art`.
