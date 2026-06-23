# Changelog

## 2026-05-19

### Changed
- Description compressed from 434 to 241 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research).

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-04-26

### Changed
- **Description trimmed from 896 B to ~440 B** (~115 tok unconditional savings on every session). Tightened the verb list and "best fits" enumeration into a single sentence; preserved all sensory-vocabulary keywords (feel, friction, weight, rhythm, sharpness, smoothness, coupling, complexity) and the two highest-value trigger phrases ("what does this feel/sound/look like", "make it lighter/smoother/cleaner/tighter/quieter"). DO-NOT-USE clause moved to the body. Third skill in the description-trim initiative — same pattern as `notion-upload-via-agent-browser` and `vault-add-raw` (both 2026-04-26).

## 2026-04-13

### Added
- Initial version. Cross-modal diagnostic and review workflow that maps technical signals into sensory models and translates back into precise engineering language.
- Ported verbatim from `tkersey/dotfiles@main:codex/skills/synesthesia/SKILL.md`.

### Notes
- Codex-only `instructions.md` (memory-consolidation guidance) intentionally not ported — Claude Code uses a different memory system under `~/.claude/projects/.../memory/`.
