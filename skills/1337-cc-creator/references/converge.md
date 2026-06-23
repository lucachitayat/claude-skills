# CONVERGE — decide with the human; clarify, never assume

> Self-contained. Phase 3 of the creator loop. Goal: turn open questions + innovations into
> locked decisions, with the human as the owner of intent. **The agent grounds; the human chooses.**

## The core rule: clarify where needed

When scope, naming, positioning, artifact-type, or a feasibility tradeoff is **ambiguous**, ask a
crisp question — do not silently assume. Assuming scope is the most common way a well-built artifact
ends up being the *wrong* artifact. (Any artifact this skill builds should inherit this behavior:
it should clarify at its own decision points, not guess.)

The inverse is equally important: **don't over-ask.** For choices with an obvious default or facts you
can verify yourself, pick it, *state it*, and proceed. Reserve questions for genuine forks where the
answer changes what you build.

## How to ask well (AskUserQuestion)

- One decision per question; 2–4 mutually-exclusive options; put your **recommendation first** and
  label it `(Recommended)` with the *why* in its description.
- Use `multiSelect` when choices aren't exclusive (e.g. "which lenses ship in v1").
- Use option **previews** when the human needs to visually compare artifacts (mockups, schema shapes,
  competing snippets).
- Surface **innovations**, not just either/or decisions — the human asked for forward-thinking ideas;
  give them the menu (grounded, each option traceable to a source).

## When the human is torn

If they say "I lean A but B sounds okay" — **re-ask with your assessment attached.** State which you'd
pick and *why* (the grounded tradeoff), keep both as options, and let them decide. Don't just take the
lean; don't override it silently either.

## Iterate

CONVERGE is a loop, not a gate:
- A correction may invalidate a grounding assumption → loop back to `ground.md`.
- A new requirement may reopen the design → loop back to `formulate.md`.
- Capture every locked decision in the running plan/spec so nothing regresses.

A direction change mid-build is normal and welcome — re-scope cleanly rather than forcing the old design.

## Output of CONVERGE

```
decisions:   [{question, choice, rationale}]
innovations: [{idea, in-scope? (v1 / deferred), grounding}]
reopened:    [anything sent back to GROUND/FORMULATE]
```

→ Next: `verify.md` (before any ship).
