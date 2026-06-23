# Changelog

## 2026-05-19

### Changed
- Description compressed from 251 to 221 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research). Added explicit Skip pointer to /review-artbeat to disambiguate sibling skills.

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-05-08

### Changed
- Refined PR-link rule: every item naming a specific PR leads with `[PR #NNNN](url)` regardless of merge state, including Andrew Krock's. Step 2 (manual cleanup / `/review-artbeat`) handles selective de-linking. Fold-back from observed pattern in Artbeats #18-20 (verified via direct Notion fetch + GitHub merge-state cross-check).
- Loosened opening from "2-3 sentences" to "1-3 short paragraphs."
- Softened closing-line and sign-off rules to permit observed variants.

### Deferred
- Multi-block `<synced_block_reference>` documentation (one per active risk) — interesting but more complex, deferred for future iteration.

## 2026-04-26

### Added
- Interactive clarifying questions via `AskUserQuestion` (default, batches up to 4). `--1by1` now means strict one-per-call.
- Required `# Demoable (since Artbeat #N)` internal subsection: tiered ranking (A/B/C) + 3-item recommended arc. Scope spans from the last live-demo Artbeat, not just the reporting week.
- Gotchas section capturing `synced_block_reference` / `<br>` / em-dash / `replace_all_matches` edge cases hit during publication.

### Changed
- `--1by1` semantics: was "one-at-a-time (prose)"; now "one `AskUserQuestion` call per question".

## 2026-04-11

### Added
- Initial versioned snapshot. Artbeat Creation Guide v6. Gathers GitHub PRs, de-duplicates against previous Artbeats, drafts in Notion.
