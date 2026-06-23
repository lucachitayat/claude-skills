# Changelog

## 2026-05-19

### Changed
- Description compressed from 334 to 239 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research).

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-05-04

### Added
- `--plan` flag. On completion, stamps the `planning-checkpoints` sentinel (`reviewed-by: 1337-review @ <date>`) into the active plan file as an HTML comment block. Consumed by the `pre-exit-plan-mode-offer-1337-review.sh` hook to prevent re-prompts.
- `Plan Mode Integration` section in SKILL.md documenting the sentinel format and stamping rules.

### Source
- Inbox: `2026-05-04-1337-review-after-plan-generation.md`.

## 2026-04-11

### Added
- Initial versioned snapshot. Multi-depth adversarial review (quick/standard/deep/gauntlet) with $fix, prove-it, trace, validate integration. Supports --no-jira, --no-impl, --with-arch, --with-repl, --solo flags.
