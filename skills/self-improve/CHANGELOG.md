# Changelog

## 2026-05-19

### Changed
- Description compressed from 235 to 227 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research).

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-04-17

### Added
- **Auto-capture via Stop hook** (Phase 2). `hooks/capture-learnings.sh` now invokes `scripts/extract-learnings.py`, which slices the last 10 user turns from the transcript and asks `claude -p` to identify durable preferences/corrections/references. Hits are written as inbox items named `YYYY-MM-DD-auto-<session8>-<type>-<slug>.md` with `source: auto-capture`. Runs on-subscription (no API key). Kill switch: `CC_CAPTURE_LEARNINGS_DISABLE=1`. Soft-fails everywhere.
- `source` enum extended with `auto-capture`. Schema additions for auto-capture items: `type` (feedback/preference/correction/reference), `dedup_hash`.

### Notes
- Phase 2 regex-based design (proposed 2026-04-11) was rejected on 2026-04-16 via kill-gate: 75% FP on 4 matches across 7 transcripts, zero matches after tuning. Pivoted to LLM extraction via `claude -p`. Kill-gate on the LLM design passed (2 high-quality hits on the large transcript; zero noise on smaller ones).

## 2026-04-11

### Added
- Initial version. Four modes: default (review inbox), capture, --promote, --audit, --prune.
- Quality gates: specificity, scope, contradiction, staleness, size budget.
- Promotion hierarchy: inbox -> memory -> CLAUDE.md include.
- Critical safeguards: user approval required, archive-not-delete, changelog logging.
