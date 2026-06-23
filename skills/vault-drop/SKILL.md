---
name: vault-drop
description: End-of-session distillation into `vault/raw/` drops + skill-suggestion handoffs. Triggers: /vault-drop, distill session, save to vault, capture learnings, wrap up (formerly /vault-add-raw). Skill changes always route through /self-improve, never written directly.
version: 2026-05-19
---

# vault-drop — end-of-session distillation

Purpose: turn a session's worth of learnings into durable artifacts in the right homes, at the right fidelity, without losing anything.

## Core principle — sort by SHAPE at capture time, not by MATURITY

For each distinct thing learned:

- **Reflex** — trigger-shaped ("when X, do Y"), recurring, footgun-adjacent (one wrong call corrupts state, orphans a session, mutates something expensive). → Draft skill in `~/.claude/skills/<kebab-name>/`.
- **Reference** — what-is, why, comparison, source quote, rationale, observation. → Vault raw drop in `vault/raw/YYYY-MM-DD-<slug>.md`.
- **Both** — rule + reasoning. → Rationale goes to the vault drop, trigger goes to a skill. The skill cites the vault drop in its `## Vault reference` section.

**If uncertain, default to reference.** Reflexes can be extracted later from a vault drop; lost observations cannot be recovered.

**Capture reflexes immediately; codify them via `/self-improve` review.** The vault drop's `## Skill suggestion` handoff section is the immediate capture; the user approves at `/self-improve`; the resulting first-draft skill is still SUPPOSED to be wrong and gets corrected on first real use. Failure mode is *capture deferred* and reflex lost. Routing through `/self-improve` is the proposal-flow safeguard, not pre-validation. Reference: the skills-vs-vault framework gauntlet in `vault/raw/2026-04-23-skills-vs-vault-framework-gauntlet.md`.

## Procedure

### 1. Decide scope

- One coherent investigation → **one** vault drop.
- Multiple distinct threads → **N** drops (one per thread) + emit `vault/raw/YYYY-MM-DD-session-index.md` listing them.

Base the decision on whether a future reader would thank you for splitting or for keeping combined.

### 2. Write Artifact 1 — vault raw drop(s)

Filename: `vault/raw/YYYY-MM-DD-<slug>.md`. Slug kebab-case and descriptive.

Template (match the gold standard — see `vault/raw/2026-04-22-wang-stop-shipping-on-vibes.md`):

```markdown
# <Descriptive title>

- **Session date**: YYYY-MM-DD
- **Tools explored**: <MCP tool prefixes, CLIs, services>
- **Driver / problem**: <what we were trying to do>
- **Captured**: YYYY-MM-DD
- **Source quality**: live session — command outputs, error messages, direct observation

## Summary

<2–4 paragraphs. What the session was about; what we learned; what's worth keeping vs scaffolding. Flag preliminary conclusions as preliminary.>

## Key takeaways

<Bulleted. Each bullet standalone, readable cold in 3 months. Concrete tool names, parameter names, error messages. No vague rules.>

## Tool-by-tool observations   <!-- or Framework sections if research-heavy -->

### <Tool A>
- **What works well**: …
- **Gotchas**: … (verbatim error messages or command traces where hit)
- **Parameter quirks**: …
- **Session / auth model**: …

### <Tool B>
…

## Comparisons / tradeoffs

<Where approaches were compared, capture both sides. Preserve dissenting evidence — do NOT merge into a winner.>

## Open questions

<Unresolved things; edge cases hit but not chased; what to investigate next.>

## Raw examples

<Verbatim command calls, responses, error messages. Source-fidelity anchor — do NOT paraphrase. Note elisions.>
```

After writing each drop, append under `## Awaiting digest` in `vault/raw/_inbox.md`:

```
### YYYY-MM-DD — <session descriptor>

- `YYYY-MM-DD-<slug>.md` — <one-line description>
```

If multiple drops this session, add a bullet per drop under one shared dated heading.

### 3. Write Artifact 2 — skill-suggestion handoff section (NOT a direct skill write)

For every reflex-shaped learning, append a `## Skill suggestion (handoff to /self-improve)` section to the vault drop. **Do not create `~/.claude/skills/<kebab-name>/` directly** — the user's review at `/self-improve` is the quality gate.

The handoff section contains a self-contained `/self-improve capture` prompt with the proposed skill's content. A future session (or `/self-improve` review) uses this as the input for proposing the new skill.

Template for the handoff section:

```markdown
## Skill suggestion (handoff to /self-improve)

/self-improve capture

Propose new skill `<kebab-name>`, sourced from `vault/raw/<this-drop-slug>.md`.

**Description (selection-optimized):** <LONG. Front-load trigger keywords. Include "Use when user …" and "Do not use for …" clauses. Model on ~/.claude/skills/synesthesia/SKILL.md or 1337-review for length and tone. Short descriptions lose to long ones during selection.>

**When to use:**
- <concrete trigger 1>
- <concrete trigger 2>

**When NOT to use:**
- <anti-pattern>

**Procedure:**
1. …
2. …

**Pitfall this prevents:** <specific footgun from the session — verbatim error/command if possible>

**Example:** <verbatim session reproduction>

**Vault reference:** `vault/raw/<this-drop-slug>.md`
```

When `/self-improve` approves the proposal, the integration step writes the actual `~/.claude/skills/<kebab-name>/SKILL.md` and `CHANGELOG.md` using the handoff content as input. vault-drop itself NEVER touches those paths.

### 4. If a finding suggests a new skill or affects an existing skill / instruction file — hand off, do NOT codify directly

vault-drop writes vault drops only. It does **not**:
- create new draft skills under `~/.claude/skills/`,
- modify existing skills in `~/.claude/skills/`,
- modify `~/.claude/CLAUDE.md` or `~/.claude/includes/`.

All `~/.claude/` changes route through `/self-improve` per the global rule. The user's review at `/self-improve` is the quality gate.

For new-skill suggestions, use the handoff section from step 3. For changes to existing skills or instruction files, append a similar `## Handoff` section with a self-contained `/self-improve capture` prompt:

      /self-improve capture

      Update `skills/<name>` (or `includes/<file>.md`, etc.) to reflect
      <finding>, sourced from `vault/raw/<slug>.md`. Specifically:
      <what to add/change, with file paths and line context>.
      Reason: <why>.

Either path (new or existing) preserves the audit trail and the proposal-flow safeguard. **Direct writes to `~/.claude/skills/`, `~/.claude/CLAUDE.md`, or `~/.claude/includes/` from inside vault-drop are out of scope for this skill.**

## Fidelity rules (both artifacts)

1. **Quote verbatim** — tool names, parameter names, error strings, response excerpts. No silent polish.
2. **Timestamp / attribute** observations: "around turn 40 we tried X and got Y."
3. **Preserve contradictions** — if docs said one thing but behavior differed, log both. Do NOT merge into a winner.
4. **Flag preliminary** — "based on one test" ≠ "always true." Self-skepticism is part of the method.
5. **No premature generalization** — one footgun once is a data point, not a rule. If unsure it's a reflex, demote it to an open question in the vault drop.
6. **Capture largely unfiltered.** Raw drops are source-of-truth, close to the session's original text. Filtering and synthesis happen at digest time (`/vault-digest`), not capture. When inferring a generalization, frame as assumption inline ("Based on N samples…", "Limited tests suggest…", "Assuming X holds…").

## Length and tone

- **Vault drop**: long is fine. Completeness > brevity. Digested later.
- **Skill body**: terse. Hit the reflex, nothing more. First draft is expected to be wrong.
- **Skill `description:` field**: generous — 2–4 sentences with trigger keywords. This is the one place verbosity pays off because it drives selection.

## When NOT to use this skill

- Curating already-captured drops into wiki notes — that is `/vault-digest`.
- Querying existing vault content — that is `/vault-query`.
- Linting vault health — that is `/vault-lint`.
- Dropping a single URL or file for later without shape-sorting — just place it in `vault/raw/` manually.
- Modifying an existing skill's SKILL.md, creating a new skill file under `~/.claude/skills/`, or editing any instruction file in `~/.claude/` (CLAUDE.md, includes, existing skill bodies). Findings that suggest such a change must hand off via `/self-improve` — see step 4.

## Known gaps (reference the gauntlet note for why)

- Anthropic's **memory tool** as a third tier is not yet modeled.
- **Typed links** (`supersedes`, `contradicts`, `example-of`) in vault digest output — future refactor.
- **Skill-bloat lint** symmetric to `vault-lint` — when the skill library crosses the selection-budget phase transition, the lint should flag candidates to prune or merge.
