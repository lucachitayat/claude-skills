# Changelog

## 2026-05-19

### Changed
- Description compressed from 406 to 242 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research).

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-05-04 (rev 2)

### Changed
- `pre-exit-plan-mode-offer-1337-review.sh` upgraded from advisory (`additionalContext`) to **blocking** (`permissionDecision: "deny"`). The advisory pattern was reliably ignored by agents under user pressure ("just make the plan"); deny is the only way to actually gate `ExitPlanMode`.
- Safety Rule 8 in SKILL.md updated to reflect blocking semantics.
- Source: live-test in session bd2ca2e9 — hook fired, advisory text appeared in transcript verbatim, agent called `ExitPlanMode` anyway.

## 2026-05-04

### Added
- Companion PreToolUse hook on `ExitPlanMode` (`~/.claude/hooks/pre-exit-plan-mode-offer-1337-review.sh`) that offers `/1337-review` interactively when the active plan lacks the `planning-checkpoints` sentinel.
- `planning-checkpoints` sentinel convention — trailing HTML comment block in plan files with `reviewed-by:` / `decomposed-by:` stamps. Designed to generalize across pre-exit gates; state lives in the plan file rather than agent memory or settings.
- Safety Rule 8 in SKILL.md documenting the hook-enforced gate.

### Changed
- Phase 4 now passes `--plan` to `/1337-review` so the sentinel is stamped automatically on review completion.
- Phase 6 emits the `planning-checkpoints` HTML comment block in addition to the prose Findings Table (humans read prose, hooks read the comment block).

### Source
- Inbox: `2026-05-04-1337-review-after-plan-generation.md`.
- Rationale: plan mode can be exited independently of plan-file write; without an explicit gate the skill collapses into `/plan`.

## 2026-04-16

### Added
- Initial versioned snapshot. Plan-mode orchestrator that runs standard Explore → Design → Review phases, then always applies `/1337-review --no-impl` (adversarial gauntlet) and `/1337-subagent-strategy --dry-run` (wave decomposition) as mandatory finalization steps before writing the plan file and calling `ExitPlanMode`. Depth flags (`--quick|--standard|--deep|--gauntlet`) forward to `/1337-review`; `--solo` and `--no-jira` pass through.
