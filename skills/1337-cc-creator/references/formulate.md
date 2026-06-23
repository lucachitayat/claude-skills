# FORMULATE — fan out, synthesize, connect the invisible dots

> Self-contained. Phase 2 of the creator loop. Goal: turn the grounding brief into a candidate
> design — and find the emergent wins that only appear when principles combine.

## Fan out (the main session is the orchestrator)

The main session holds the `Task` tool and is the coordinator. Fan out parallel **read-only**
subagents over the source rungs / design dimensions, then merge their structured returns.

- **Surgical delegation.** Every subagent prompt carries: an objective, an explicit **output schema**,
  which sources/tools to use, and boundaries. Vague tasks cause duplicated work and coverage gaps.
- **Scale effort to complexity.** 1 reader for a narrow artifact; 3–4 for "uncertain scope / multiple
  subsystems." Don't over-spawn (multi-agent fan-out costs ~15× a single pass).
- **Subagents are leaves.** They get no `Task` tool, can't nest, can't `fork_session`. All
  orchestration (fan-out, merge, iterate) is the main session's job.
- **Disclose** every dispatch: `Dispatching <N> subagent(s): agent=<…>, model=<…>, thinking=<…>,
  purpose=<…>`.
- **Structured returns, not prose.** Ask each subagent for a claims + coverage-ledger envelope
  (`{claims:[{text, source, confidence}], coverage:{searched, covered, gaps}}`) so results merge
  and chain without reshaping.

## Synthesize a candidate design

Merge the envelopes into one design:
- Map each requirement to a concrete mechanism, citing the convention/experience/SOTA that grounds it.
- Prefer **reuse**: if an existing skill/agent/util already does part of it, compose it.
- Name the layer for each piece (worker vs orchestrator; skill vs agent vs hook — see
  `artifact-types.md`).

## Connect the invisible dots

The highest-value step. Look for **emergent** wins where two grounded principles combine into
something neither states alone. Examples from the lineage that produced this skill:
- A *coverage ledger* (provenance applied to absence) + a *coordinator that reads gaps* = an
  iterative-refinement loop that fixes the "every worker succeeded but coverage was narrow" failure.
- *Progressive disclosure* lets a leaf worker dynamically select **lenses** the way a coordinator
  selects subagents — same principle, a layer that's actually feasible.
- One *citation-carrying envelope* shared across modes makes outputs structurally identical, so they
  **chain** without reshaping.

Discipline: a dot is only real if both halves are grounded. An exciting combination that rests on an
unverified capability is an over-reach — kick it back to GROUND's feasibility check or drop it.

## Output of FORMULATE

```
design:        [{requirement, mechanism, grounding-source, layer}]
dots:          [{emergent-win, the two grounded halves it combines}]
reuse:         [existing tools/skills/agents to compose]
open_questions:[decisions the human should make → CONVERGE]
```

→ Next: `converge.md`. (If synthesis revealed a missing source or an unverified capability, loop back
to `ground.md` first.)
