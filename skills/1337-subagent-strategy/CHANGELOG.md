# Changelog

## 2026-05-19

### Changed
- Description compressed from 283 to 244 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research).

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-04-10

### Added
- **Step 3.5: Model Assignment** — New required step between delegation classification and wave construction. Every delegated agent must have an explicit model assigned.
- Model column added to Decision Matrix (`Explore agent (sonnet)`, `Background (haiku)` annotations).
- Default model policy: **opus for all agents** on Max plan. Downgrade to sonnet/haiku only for rate limit pressure or trivially mechanical tasks.

### Rationale
On Max plan, there's no cost difference between models. Stronger models produce fewer re-runs and better first-attempt success, which is a net throughput win even if individual agent latency is slightly higher.
