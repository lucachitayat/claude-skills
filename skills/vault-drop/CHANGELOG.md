# Changelog

## 2026-06-11

### Changed
- **Renamed `vault-add-raw` → `vault-drop`** (skill dir, frontmatter `name:`, H1 title, body self-references). User request. Old trigger preserved in the description as "(formerly /vault-add-raw)" so existing muscle memory and references still select the skill. Cross-reference in `skills/self-improve/SKILL.md` updated to `/vault-drop`. Reason: user-ordered rename.

## 2026-05-19 (later)

### Changed
- Skill-creation handoff template no longer references `REGISTRY.md` row. Skills are auto-discovered; integration step writes SKILL.md + CHANGELOG.md only (REGISTRY.md retired in CLAUDE.CHANGELOG.md [3.6.0]).

**Source:** CLAUDE.CHANGELOG.md [3.7.1]

## 2026-05-19

### Changed
- Description compressed from 632 to 240 bytes. Pattern: verb-led WHAT, front-loaded keywords, Use/Skip clauses (skill-listing-budget research).

**Source:** CLAUDE.CHANGELOG.md [3.6.0]

## 2026-05-01

### Changed
- **Step 3 rewritten** — replaced "Write Artifact 2 — draft skill(s)" (which created `~/.claude/skills/<kebab-name>/` directly with three files) with a `## Skill suggestion (handoff to /self-improve)` section appended to the vault drop. vault-add-raw NEVER writes new skill files; the user's review at `/self-improve` is the quality gate.
- **Step 4 generalized** — extends "If a finding affects an existing skill or instruction file" to also cover NEW skill suggestions. Eliminates the bypass route where vault-add-raw could create skills without proposal review.
- **Core principle rewrite** — "Do not defer codification of a reflex" → "Capture reflexes immediately; codify them via `/self-improve` review." Resolves the tension between the prior principle and the user's correction (new skills route through `/self-improve`). Capture ≠ codification: the vault drop's handoff section captures the reflex *immediately*; codification happens at `/self-improve` review time. The first-draft skill body that emerges from approval is still SUPPOSED to be wrong and gets corrected on first real use.
- **Description updated** — "draft skills under `~/.claude/skills/<kebab-name>/`" → "skill-suggestion handoff sections that route through `/self-improve` for review." Adds explicit tail clause: *"vault-add-raw never writes to `~/.claude/skills/` directly — all skill changes route through `/self-improve`."*
- **"When NOT to use" extended** — adds "creating a new skill file under `~/.claude/skills/`" to the existing "modifying an existing skill" exclusion.

### Added
- **Fidelity rule #6: "Capture largely unfiltered."** Raw drops are source-of-truth, close to the session's original text. Filtering and synthesis happen at digest time (`/vault-digest`), not capture. When inferring a generalization, frame as assumption inline ("Based on N samples…"). Sourced from auto-capture inbox 2026-04-28.

### Source

- `improvement/inbox/2026-04-27-vault-add-raw-step-4-generalization.md` (READY) — manual proposal with phrasing draft for steps 3-4 and the principle resolution.
- `improvement/inbox/2026-04-28-auto-fdb4ef40-preference-lets-create-a-raw-vault-drop-e.md` (READY) — auto-capture for the fidelity rule.
- Sibling `improvement/inbox/2026-04-27-auto-9f9bdb65-correction-actually-new-skills-should-fol.md` (OBSOLETE) — superseded by the manual proposal.

### Rationale

User correction during 2026-04-27 session: *"actually... new skills should follow the self improve process as well"* + *"lets suggest it, leave it in the inbox, and ill consider later. not sure this is really a universal skill."* The prior skill-body permission to create new draft skills directly bypassed the user's review gate. The rewrite closes that bypass while preserving the "first-draft is supposed to be wrong" learning loop — the first draft now lives in the `/self-improve` proposal.

## 2026-04-26

### Added
- **Step 4: "If a finding affects an existing skill or instruction file — hand off, do NOT edit"** added to the Procedure section, plus a corresponding bullet under "When NOT to use this skill". Closes a guardrail gap exposed during the same-day smoke test: the skill activated correctly on the cold prompt ("wrapping up — save what we learned…") but then proceeded to directly Edit `skills/notion-upload-via-agent-browser/SKILL.md` to add a new procedure section, which violated the global rule "Never modify CLAUDE.md, includes/, or skills/ directly without going through the proposal flow." The new section codifies two acceptable handoff paths: (a) offering `/self-improve` inline, or (b) emitting a self-contained handoff prompt in the vault drop's `## Handoff` section that a downstream agent can paste into a fresh `/self-improve capture`. Both preserve the audit trail.

### Changed
- **Description trimmed from 978 B to ~485 B** (~125 tok unconditional savings on every session). Compressed the 9-item user-phrase synonym list ("save this to the vault," "add to obsidian," "ingest to raw," "wrap up," "end of session capture," etc.) down to 6 representative trigger phrases plus the slash-command form. DO-NOT-USE clauses (vs `/vault-digest`, `/vault-query`, `/vault-lint`) moved to the body. All routing keywords retained: `/vault-add-raw`, "distill this session", "add to obsidian", "wrap up", "capture our learnings", "end of session capture", `vault/raw/`, draft skills. Second skill in the description-trim initiative — `notion-upload-via-agent-browser` (2026-04-26) smoke-tested clean, so applying same pattern here.

## 2026-04-23

### Added
- Initial version. Draft from the skills-vs-vault design session (see `vault/raw/2026-04-23-skills-vs-vault-framework-gauntlet.md` for the adversarial research that produced the shape-sort framework). Not yet validated in-loop — expect first real use to reveal missing cases or over-broad triggers; correct the SKILL.md and bump this changelog on first miss.
