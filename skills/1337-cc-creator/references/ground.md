# GROUND — inventory everything at your disposal, then verify feasibility

> Self-contained. Phase 1 of the creator loop. Goal: before *any* design, build a grounding
> brief from everything available — and confirm the capabilities you plan to use are **real**.

## Why this phase exists

The two most expensive failures in artifact-building are (a) reinventing something that already
exists in a convention you didn't read, and (b) designing on a capability that turns out to be
fictional. GROUND prevents both. Designs built on un-grounded assumptions get torn up in VERIFY —
do the cheap reading now.

## The escalation ladder of sources (climb all four rungs)

Inventory in this order; each rung is cheap and high-leverage.

1. **Convention — the house rules + live format templates.**
   - The target repo's `AGENTS.md` (and `AGENTS.local.md`) up the tree to git root, and along the
     path to the subsystem you're touching. Acknowledge each inline before editing.
   - `~/.claude/AGENTS.md` for the dotclaude/global setup (multi-profile symlink model, load-tier
     taxonomy, ship convention).
   - **An existing artifact of the same type, read in full, as a format template** (e.g. an existing
     `agents/*.md` or `skills/*/SKILL.md`). Convention is shown, not guessed.

2. **Past experience — what you've already learned.**
   - The vault/wiki (`/vault-query`): portable `ai-agents` seeds, prior patterns, principle notes.
   - `~/.claude/memory/` + `projects/*/memory/`; prior `CHANGELOG.md` / `CLAUDE.CHANGELOG.md` entries.
   - Prior sessions (`1337-search-conversations`) if a similar artifact was built before.

3. **Live examples — a real fixture to test outputs against.**
   - A real codebase / repo / dataset the artifact will actually run on. Don't validate against a toy;
     validate against the thing. (Note its quirks: vendored dirs, worktrees, false-positive name clashes.)

4. **Today's knowledge — current SOTA.**
   - Web + docs (`WebSearch` / `ctx_fetch_and_index`) and recent papers for the *current* state, not
     your training prior. Frameworks deprecate; APIs move; verify the present.

## Feasibility verification — BEFORE you design on it

For every capability the design will lean on, get a verdict against ground truth:
**FEASIBLE / NOT-FEASIBLE / FEASIBLE-WITH-CAVEAT** + evidence (file:line or doc URL).

- Prefer **primary sources** (the actual agent file, the actual doc, the actual API). A secondary
  summary is a hypothesis, not a verdict.
- Watch the **over-reach class**: a plausible capability that actually lives at a *different layer*
  (e.g. an SDK/application-level option mistaken for something a leaf subagent can self-invoke; a
  harness concern mistaken for an in-agent one). If "X can do Y" rests on inference, label it inference.
- If a capability is NOT feasible, find the layer where it *is* (often: the orchestrator / main
  session / a Workflow), and design accordingly — don't force it into the wrong layer.

## Output of GROUND — a grounding brief

A short structured brief, not prose:

```
convention:   [{rule, source: file:line, implication}]
experience:   [{pattern/seed, source, takeaway}]
live_example: {repo, fixtures: [path], quirks: [exclusion-rules, false-positives]}
sota:         [{fact, source-url, design-implication}]
feasibility:  [{capability, verdict, evidence, layer-if-not-here}]
open:         [what's still unknown → carry to CONVERGE]
```

This brief is the input to FORMULATE. If a rung is thin (e.g. no live fixture), say so — a known gap
beats a silent one.

## How to gather (delegate the reading)

Fan out **read-only** subagents (Explore, or the `recon` agent if present) — one per rung or
dimension — and have each return a **structured** result (see `formulate.md` for the fan-out shape).
Disclose subagent config when you dispatch. Then **read the load-bearing primaries yourself** before
trusting any characterization (see `verify.md` — the same discipline applies here).

→ Next: `formulate.md`.
