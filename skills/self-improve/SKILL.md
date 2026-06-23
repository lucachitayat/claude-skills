---
name: self-improve
description: Self-improvement loop for ~/.claude: Capture, evaluate, integrate, prune CLAUDE.md/skills/includes via proposal gate. Use when /self-improve, captured feedback, weekly review, post-correction. Skip /vault-drop (routes here).
version: 2026-05-19
---

# Self-Improve

Manages the closed-loop improvement cycle for `~/.claude/` configuration: **Capture -> Stage -> Evaluate -> Integrate -> Prune**.

## Invocation

```
/self-improve [mode] [options]

━━━ Modes ━━━
  (default)        Review inbox items, apply quality gates, integrate approved learnings
  capture <text>   Capture a learning/observation to improvement/inbox/
  --promote        Review project memories for global promotion (cross-project patterns)
  --audit          Full consistency check across CLAUDE.md, skills, and memory
  --prune          Identify stale/contradictory instructions, archive removed items
  --history        Show improvement changelog (CLAUDE.CHANGELOG.md)
```

## Default Mode: Review Inbox

1. Read all files in `~/.claude/improvement/inbox/`
2. For each pending item:
   - Present the observation, evidence, and suggested action
   - Apply quality gates (specificity, scope, contradiction, staleness)
   - Recommend: `integrate` / `skip` / `merge with existing`
3. User approves, modifies, or rejects each item
4. Approved items become:
   - Memory files (in appropriate `memory/` location) for learnings
   - Proposals in `improvement/proposals/` for CLAUDE.md or skill changes
5. Move processed items to `improvement/applied/` or `improvement/rejected/`
6. Update CLAUDE.CHANGELOG.md if any instruction files were modified
7. Commit changes to the dot-claude repo

## Capture Mode

When invoked as `/self-improve capture <observation>`:

1. Create a new file in `~/.claude/improvement/inbox/` with format `YYYY-MM-DD-<slug>.md`
2. Use this frontmatter template:

```markdown
---
date: YYYY-MM-DD
source: session | user-feedback | observation | error-pattern | auto-capture
target: CLAUDE.md | skills/<name> | memory/global | memory/project:<name>
confidence: high | medium | low
project: <current-project-name>
# auto-capture items additionally carry: type (feedback|preference|correction|reference), dedup_hash
---

## Observation
[What was observed or learned]

## Evidence
[Session context, error message, or user correction]

## Suggested Action
[What should change and why]
```

3. If the user explicitly corrects agent behavior, ALWAYS capture it (don't wait to be asked)

## Auto-Capture (Stop hook)

On every session end, `hooks/capture-learnings.sh` runs `scripts/extract-learnings.py`, which:

1. Slices the last ~10 user turns from the transcript (tags stripped, short messages skipped).
2. Sends them to `claude -p --output-format json --max-turns 1` with an extraction prompt.
3. Parses the JSON `{"hits":[...]}` response and writes each hit as an inbox item named `YYYY-MM-DD-auto-<session8>-<type>-<slug>.md` with `source: auto-capture`, `type`, and `dedup_hash`.

Runtime: ~5–10s per session (async, non-blocking). Uses the Max subscription via `claude -p` — no API key, no extra $ cost beyond rate-limit quota.

Kill switches:
- `CC_CAPTURE_LEARNINGS_DISABLE=1` env var — hook skips extraction (heartbeat still fires).
- `chmod -x scripts/extract-learnings.py` — persistent disable.
- Trivial-session guard — extractor skips if `last_assistant_message` < 40 chars or fewer than 3 scanned user turns.

Auto-capture items always land with `confidence: low|medium|high` as judged by the LLM, but the reviewer (you) is still the final quality gate. Default-mode review treats them like any other inbox item — `integrate` / `skip` / `merge`.

## Promote Mode (--promote)

1. Read all project memory directories (`~/.claude/projects/*/memory/`)
2. Identify patterns appearing in 2+ projects (cross-project learnings)
3. Identify project memories older than 30 days that are consistently referenced
4. Present promotion candidates to the user:
   - Show the memory content and which projects share the pattern
   - Recommend target: global memory file or CLAUDE.md include
5. For approved promotions:
   - Create global memory file in `~/.claude/memory/` or add to appropriate `includes/*.md`
   - Add `promotedTo` and `promotedDate` to source memory frontmatter
   - Update `~/.claude/memory/MEMORY.md` index
   - Log change in CLAUDE.CHANGELOG.md

## Audit Mode (--audit)

1. Parse CLAUDE.md and all `@includes/` files:
   - Check each section references active tools/projects (verify paths exist, tools on PATH)
   - Flag contradictions between sections
   - Check for version-specific workarounds (phrases: "as of", "currently", "workaround", "until", "temporary")
2. Parse all memory files across all projects:
   - Find orphaned memories (reference removed tools/projects)
   - Find contradictions between project and global instructions
   - Find memories that should have been promoted (high-value, cross-project)
3. Check all skills:
   - Verify each skill dir (`~/.claude/skills/<name>/`) has `SKILL.md` with valid frontmatter (`name:`, `description:`), a `CHANGELOG.md`, and a `version:` field
   - Flag any skill dir missing one of the above (structural check; no manifest dependency)
4. Check CLAUDE.md line count against budgets (soft: 200, hard: 250 per include)
5. Output audit report with recommended actions

## Prune Mode (--prune)

1. Identify instructions with `reviewBy` dates that have passed
2. Identify memory files with stale project references (project dirs that no longer exist)
3. Identify instructions referencing specific tool versions — check if version has changed
4. For each pruning candidate:
   - Show the instruction/memory and why it's flagged
   - Present context on when/why it was added (from CLAUDE.CHANGELOG.md)
   - Recommend: `keep` / `archive` / `update`
5. Archived items move to `~/.claude/improvement/archive/` (not deleted — audit trail)
6. Log removals in CLAUDE.CHANGELOG.md

## Quality Gates

Before recommending integration of any learning:

1. **Specificity** — Must be actionable. "Be careful with X" fails. "When doing X, use Y because Z" passes.
2. **Load tier** — Determine the trigger shape and route to the matching tier per `~/.claude/AGENTS.md` § Load Tier Taxonomy. Path-scoped → `rules/<name>.md` with `paths:` frontmatter (CSV string, not YAML list — see footguns). Tool-event-scoped → a hook. Phrase-scoped → a skill. Domain-discovered → an `AGENTS.md` somewhere in the tree. Only unconditional global behavior goes to `includes/`. If the item is path-scoped and you're about to file it under `includes/`, stop and re-route.
3. **Scope** — Project-specific stays in project memory. Cross-project (2+ projects) can go global.
4. **Contradiction** — Check against all existing instructions. Flag conflicts for user resolution.
5. **Staleness** — If it references a version/tool/workaround, add `reviewBy` date (default: +90 days).
6. **Size budget** — If target file would exceed line cap, must demote an existing section first.

## Promotion Hierarchy

```
Tier 0: Session transcript (ephemeral)
   |  [/self-improve capture or Stop hook]
   v
Tier 1: improvement/inbox/ (raw candidates)
   |  [/self-improve — review + user approval + Quality Gate #2 (load-tier routing)]
   v
Tier 2: memory/ (project or global recall)         |
        rules/<name>.md (path-scoped)              |  parallel
        skills/<name>/SKILL.md (phrase-scoped)     |  by trigger
        hooks/*.sh (tool-event-scoped)             |  shape
   |  [/self-improve --promote — cross-project patterns]
   v
Tier 3: CLAUDE.md / includes/ (unconditional global behavior — last resort)
```

## Critical Safeguards

- **Never write directly to CLAUDE.md or includes/ without user approval.** All changes go through the proposal flow.
- **Never auto-promote.** The user is always the quality gate.
- **Always log changes** in CLAUDE.CHANGELOG.md with source, rationale, and date.
- **Never delete — archive.** Pruned items go to `improvement/archive/`, not the trash.

## Cadence

| Mode | Suggested Frequency | Trigger |
|------|-------------------|---------|
| capture | Every session (when learnings occur) | Explicit or automatic (Stop hook) |
| (default) | Weekly or 5+ inbox items | Manual |
| --promote | Monthly | Manual |
| --audit | Quarterly | Manual |
| --prune | Quarterly (after audit) | Manual |
