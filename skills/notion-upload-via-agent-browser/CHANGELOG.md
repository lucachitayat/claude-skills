# Changelog

## 2026-05-19

### Changed
- Description compressed from 378 to 238 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research).

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-04-26

### Added
- **`techniques/` subfolder pattern adopted as the first validated case**: split body procedures into `techniques/body-image.md` and `techniques/files-property.md`, with SKILL.md acting as a router (frontmatter, when-to-use, when-NOT, prerequisite, technique-index table, cross-cutting pitfalls/verification/vault-references/known-gaps). SKILL.md body shrank from 7,712 B to ~4,200 B; combined skill content (~6,800 B across 3 files). Per-activation load drops from 7,712 B to ~5,400–5,600 B (router + one technique read), ~28% reduction. Larger structural benefit: adding a new procedure (e.g., the pending `empty-page.md` once it lands via `/self-improve`) is now a new file, not a SKILL.md growth. Pattern documented in `vault/raw/2026-04-26-skill-techniques-subfolder-pattern.md` with applicability analysis across the skill library (strong candidates: `1337-review`, `synesthesia`, `1337-ticket-pipeline`, `vault-add-raw`, `create-artbeat`).

### Changed
- **Description trimmed from 1,440 B to ~370 B** (~270 tok unconditional savings on every session). Kept all routing keywords: "upload images/screenshots into Notion", "headless agent-browser", "Notion MCP", exact error string `data.startsWith is not a function`, FILES property, the `github.com/user-attachments/...` URL pattern with its "This image couldn't be loaded." render failure, and PureCars PR Screenshots / Artbeat domain markers. Moved the verbose USE-WHEN list, procedure walkthrough, DOM-gotcha explanation, and DO-NOT-USE clauses into body sections that already covered the same ground (so no information lost — just no longer injected into every session preamble). First experiment in the skill-description trim initiative; smoke-test on next Notion-upload task before trimming `vault-add-raw` and `synesthesia`.

## 2026-04-23

### Added
- Initial version. Draft from session distillation. Captures the headless agent-browser workflow for uploading files natively into Notion, bypassing the Notion MCP's missing file-upload endpoint.
- Documents the lazy `<input type="file">` requirement (click "Upload image" before `upload`).
- Documents ephemeral snapshot refs (re-snapshot or reverse-order operations).
- Both body-image and FILES-property procedures included.
- Not yet validated in-loop — iterate on first real use. Known gaps listed in SKILL.md.
