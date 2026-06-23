# Changelog

## 2026-05-19

### Changed
- Description compressed from 307 to 239 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research).

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-05-01

### Added
- **Body H2 title rule** — explicit bullet under "Body layout": every `/1337-write-pr-review` body uses `## /1337-review Verdict` as its single canonical H2 title (no per-PR variation). The literal slash-command form anchors the body in the skill's identity and gives GitHub's TOC sidebar a consistent entry point. Title was already shown in the worked example (line 74), so the addition codifies what the example demonstrates.

### Source

- `improvement/inbox/2026-04-30-auto-443086d4-feedback-title-as-1337-review-verdict.md` (READY) — auto-capture from 2026-04-30 TAM 5-4-reassess session.

## 2026-04-29

(Two prior amendments — `[2.5.4]` rendering guidance / 2×2 severity×type table / edit-submitted-reviews + `[2.5.5]` body-layout collapse pattern — were logged in CLAUDE.CHANGELOG.md but not back-filled here. Frontmatter version was bumped from 2026-04-13 → 2026-04-29 in `[2.5.4]`. See ~/.claude/CLAUDE.CHANGELOG.md `[2.5.4]` and `[2.5.5]` for full details.)

## 2026-04-13

### Added
- Initial version. Converts severity-tagged assessment markdown into a PENDING GitHub PR review with inline comments and summary body via `gh api`. Extracted from the PR #8243 review session.
