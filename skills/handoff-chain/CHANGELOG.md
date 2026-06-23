# Changelog

## 2026-06-15

### Added
- Initial `handoff-chain` skill. Elevates the multi-session baton pattern (validated 2026-05-08 on the CCA-F final sweep, "worked like a charm") from `feedback_handoff_chain_pattern.md` to a first-class auto-invoked + explicitly-invokable global skill.
- Encodes the 7-step mechanics: read source-of-truth artifacts → user-disposition checkpoint → inventory pre-existing artifacts → mirror inbound prompt structure → session-number → self-propagate → surface as paste-ready code fence (never auto-dispatch).
- Bakes in a baton template (gates → AGENTS.md ack → constraints → contract → pre-existing artifacts → approach → process → closing action).
- Trigger description tuned for auto-fire on baton/handoff/draft-next-prompt/get-next-PRs-started/end-of-phase-in-3+-chain, with explicit SKIP clauses (single-session, unknown scope, open decision blocks baton) to guard against false positives.

**Source:** CLAUDE.CHANGELOG.md [3.28.0]; pattern memory `feedback_handoff_chain_pattern.md`; live example `~/.claude-art/plans/next-prs-handoff-2026-06-15.md`. Built via /1337-cc-creator.
