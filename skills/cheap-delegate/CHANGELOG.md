# Changelog

## 2026-05-19

### Changed
- Description compressed from 553 to 271 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research).

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-05-05

### Added
- Initial version. Ad-hoc cheap-model delegation skill: dispatches `Agent` tool with `model: "haiku"` for tight-spec mechanical tasks (bounded summarize, grep-and-report, structured extract, format/lint).
- Conservative auto-trigger description; agent stays on opus when ambiguous.
- Boundary section delineating ad-hoc-execution scope vs `/1337-subagent-strategy`'s plan-time wave-table delegation.
- Prompt rules: main gathers data, haiku transforms — do not ask haiku to fresh-fetch from filesystem.
- Trigger scope: user-initiated only; does not nest into other skills' subagent dispatch chains.

### Rationale
`/1337-subagent-strategy` already handles wave-time per-agent model assignment, but no skill operationalizes ad-hoc in-session "delegate this single mechanical task to haiku" — main-window reads/summaries/lists were running on opus by default. This skill fills the gap. Haiku is roughly an order of magnitude cheaper per token than Opus; routing mechanical work to it stretches the Max-plan weekly budget without changing how the user issues requests.

Plan: `~/.claude-art/plans/is-this-possible-in-shimmering-stream.md` (reviewed by `/1337-review --standard` 2026-05-05; rounds 1, 2, 5, 7, 10).
