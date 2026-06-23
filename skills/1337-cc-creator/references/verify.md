# VERIFY — adversarial structured fan-out + read the primaries yourself

> Self-contained. Phase 4 of the creator loop. Goal: catch the errors a confident-but-wrong design
> carries, BEFORE it ships. This is where over-reaches die.

## Why this phase is non-negotiable

Designs synthesized from research carry two silent failure modes: **compression skew** (a subagent's
or your own paraphrase drifted from the source) and **over-reach** (a capability assumed at the wrong
layer). Neither shows up by re-reading your own plan — they show up only against ground truth.

## Move 1 — adversarial structured fan-out (orchestrator merges)

Fan out **verifier** subagents, one per dimension, each returning a **structured envelope** (not prose):

```
## Verdicts
| # | claim (short) | verdict (CONFIRMED / PARTIAL / WRONG) | evidence (file:line / url) | correction |
## Coverage ledger
- searched: …   - covered: …   - gaps: …
## Misalignments
- <only real discrepancies; empty if none>
```

Standard dimensions (scale to the artifact):
- **Convention alignment** — does the design match the repo's *actual* conventions? (frontmatter,
  required fields, folder names, ship steps, where things live).
- **Feasibility** — re-verify each leaned-on capability against ground truth (the leaf/nesting/fork
  layer questions; tool-scope guarantees).
- **Principle/citation fidelity** — is every cited principle a *faithful* application, or a stretch?
  (This is where the over-reach class is caught — a principle borrowed to justify something it
  doesn't cover, or a citation to the wrong source.)

Each verifier prompt: objective + the exact envelope schema + "you are a leaf; return only the
envelope." Disclose the dispatch.

## Move 2 — read the load-bearing primaries YOURSELF

Subagents are leaves and their prose can skew. For every **load-bearing** claim (one a decision rests
on), main-thread `Read` the actual source paragraph/line before it lands in authoritative output.
Verbatim quotes are usually fine; **characterizations** (silence-vs-contradiction, scope, attribution,
"X implies Y") need the surrounding context. False negatives compound.

## Move 3 — merge + act on the coverage ledger

As orchestrator: merge the envelopes, then **read each `coverage.gaps`**. A gap that's material →
re-dispatch a targeted verifier. A gap that's minor/acknowledged → record it, don't re-fan. (This is
the coordinator-reads-gaps refinement loop — the same structure the artifacts you build should expose.)

## Move 4 — apply corrections, label inferences

Patch the design for every WRONG/PARTIAL. Where a claim is sound but rests on inference (not a direct
quote), **label it as inference** rather than presenting it as sourced. Drop or re-ground any
over-reach.

## Optional deeper gauntlet

For high-stakes artifacts, escalate to `/1337-review` or the `adversarial-reviewer` for a full
gauntlet (safety scans, finding records) on top of the structured fan-out.

## Output of VERIFY

```
verdicts:    [merged envelopes]
corrections: [{was, now, source}]
residual:    [accepted gaps / labeled inferences]
```

Do not proceed to SHIP with an unresolved WRONG. → Next: `ship.md`.
