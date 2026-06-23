---
description: Fan out recon subagents over a question, refine on coverage gaps, merge into one synthesized envelope
argument-hint: <research question>
---

# /recon-sweep

Deterministic, scripted coordinator for the `recon` subagent: decompose → parallel recon fan-out
(schema-validated envelopes) → coverage-gap refinement loop → merged synthesis. Use this when you
want the orchestration done reproducibly instead of dispatching recons by hand.

Input: `$ARGUMENTS` is the research question (optionally `mode=<code|files|web|research|vault|git>`
or scope hints inline). Pass **`depth: deep`** for detailed/open-ended research (more rounds + wider
refinement + higher cap), `quick` for a fast single pass; default `normal`.

## Run it

Invoking this command IS the explicit opt-in to multi-agent orchestration. Call the **Workflow** tool
with the recon-sweep script, passing the question as `args`:

```
Workflow({
  scriptPath: "/Users/lucachitayat/.claude/skills/recon/recon-sweep.mjs",
  args: { question: "$ARGUMENTS" }    // or { question, mode, context, depth: "quick"|"normal"|"deep" }
})
```

The Workflow runs in the background and returns one synthesized recon **envelope**
(`claims` + `sources` + `confidence` + `coverage`), plus the merged claim count and rounds run.
Watch live progress with `/workflows`.

## What it does (and why each step)

1. **Plan** — one agent decomposes the question into 2–5 non-overlapping sub-scopes (avoids the
   narrow-decomposition trap that silently drops whole sub-domains).
2. **Gather** — parallel `recon` dispatch per sub-scope; each returns a schema-validated envelope.
3. **Refine** — reads every `coverage.gaps`, re-dispatches `recon` on the fresh gaps, repeats until
   gaps are empty, `maxRounds` (default 3) is hit, or the token budget runs low. The coverage ledger
   is the stop signal.
4. **Synthesize** — merges all claims (keeping claim-source mappings), annotates conflicts rather
   than dropping either side, orders by confidence, and returns one final envelope.

## When NOT to use

- A single, well-scoped lookup — just dispatch one `recon` via `Agent({subagent_type:"recon", …})`
  (see the `recon` skill). The sweep's planning + fan-out overhead isn't worth it for one question.
- Anything that writes or mutates — `recon` is read-only by construction.

## After it returns

For load-bearing claims, main-thread `Read` the cited `locator` before putting them in authoritative
output — schema validation guarantees shape, not truth, and subagent compression can skew
characterizations.
