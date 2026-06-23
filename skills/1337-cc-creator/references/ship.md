# SHIP — build per convention, reusing what exists

> Self-contained. Phase 5 of the creator loop. Goal: land the verified artifact the way the repo
> expects — composing mature tools, never hand-rolling what already exists, never bypassing the gate.

## Route through the gate — don't bypass it

Changes to `skills/`, `agents/`, `includes/`, `CLAUDE.md` route through **`/self-improve`** (the
proposal/audit gate). It owns the canonical ship: the `VERSION` bump, the `CLAUDE.CHANGELOG.md` entry,
and the audit that every skill dir is well-formed. Draft authoring of a *new* skill is `scaffold`-style
and fine; the **versioning + registration + commit** is the gate's job. If unsure whether something
needs the gate, it does.

## Reuse the mature tools

- **`/scaffold`** — generate the skill/project skeleton (`SKILL.md` + `CHANGELOG.md`, frontmatter
  stubbed). Don't hand-roll the skeleton.
- **`/self-improve`** — the ship gate (above); also where captured feedback and instruction edits go.
- The artifact you're building should likewise **compose** existing skills/agents rather than duplicate.

## dotclaude conventions (the global setup)

- **Create in master `~/.claude/` only.** `skills/`, `agents/`, `commands/`, `hooks/`, etc. are
  symlinked into every profile (`~/.claude-{pc,art,lc}`). One creation propagates to all. Never write
  per-profile copies. (Source: `~/.claude/AGENTS.md` "Layout".)
- **Frontmatter:** a skill needs `name` + `description` + `version: <date>` and a `CHANGELOG.md`
  (`/self-improve --audit` enforces all three). An agent needs `name` + `description` +
  `model: inherit` + `color` + scoped `tools:`.
- **Versioning:** bump `~/.claude/VERSION` on a coordinated change set; add a `CLAUDE.CHANGELOG.md`
  entry with subsections (Theme / Added|Changed / Rationale / Validation / Source / Followup).
  Conventional commit, `[X.Y.Z]` scope prefix, **direct-to-main, NO `Co-Authored-By`** (footgun #5 +
  `includes/core.md`).

## Progressive-disclosure precondition (if shipping a router skill)

The `SKILL.md` **MUST** contain an explicit `## … (load on demand)` index table mapping
`situation → references/<x>.md → "Use when …"`. The agent does **not** auto-list `references/`; without
the index the reference file silently never loads. Each reference must be **self-contained** (no
"see SKILL.md above"). Known risk: routing fragility — smoke-test that the matched reference is
actually Read on activation.

## Discovery check

Symlink discovery works on **CLI** but **not Desktop** (undocumented internals). After creating, run
`bash ~/.claude/scripts/claude-multi-probe.sh {can|lc|art|pc}` to confirm the artifact resolves across
profiles before relying on it.

## Close the loop — verify against the live fixture

Run the artifact against the **live example** from GROUND (not a toy). Confirm it produces the expected
structured output / behavior. A skill/agent that wasn't exercised against a real fixture isn't shipped —
it's a draft.

## Ship checklist

```
[ ] skeleton via /scaffold (or hand-authored from a live template)
[ ] frontmatter complete (skill: name/description/version + CHANGELOG; agent: name/desc/model/color/tools)
[ ] router has explicit (load on demand) index table; references self-contained
[ ] created in master ~/.claude; symlink-propagated
[ ] exercised against the live fixture — works
[ ] VERSION bump + CLAUDE.CHANGELOG entry  ← via /self-improve gate
[ ] conventional commit [X.Y.Z], no co-author  ← via /self-improve gate / explicit go
[ ] claude-multi-probe.sh confirms cross-profile discovery
```
