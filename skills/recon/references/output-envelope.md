# recon — output envelope (the contract every lens returns)

Every `recon` invocation returns **one envelope**, identical in shape across all lenses
(code / files / web / research / vault / git). Identical shape is the whole point: a code result
and a vault result **chain** into each other and into a synthesis pass with no reshaping.

This file is self-contained. A lens file points here for the schema; you do not need to re-read the
lens to format output.

## Schema

```json
{
  "mode": "code | files | web | research | vault | git",
  "query": "<the question recon was dispatched with, verbatim>",
  "claims": [
    {
      "id": "c1",
      "text": "<one factual statement>",
      "confidence": 0.0,
      "support": "supported | partial | unsupported",
      "sources": [
        { "locator": "<jump target — see per-lens locator forms>",
          "kind": "file | url | note | commit",
          "excerpt": "<≤200 chars of the exact text/line that backs the claim>",
          "date": "<ISO date if the source carries one, else null>" }
      ],
      "notes": "<optional: caveat, alias resolution, why confidence is low>"
    }
  ],
  "coverage": {
    "searched": ["<what you actually looked at — globs, queries, dirs, notes>"],
    "covered":  ["<sub-areas you can speak to with evidence>"],
    "gaps":     ["<sub-areas you did NOT cover, and why — the blind-spot ledger>"]
  },
  "conflicts": [
    { "claim_ids": ["c2","c5"], "note": "<two credible sources disagree — both kept, attributed>" }
  ],
  "errors": [
    { "category": "transient | validation | permission | notfound | ambiguous",
      "message": "<what failed>", "isRetryable": true, "locator": "<optional>" }
  ],
  "meta": { "lens": "<lens file read>", "tool_calls": 0, "truncated": false }
}
```

## Field rules

- **`claims[].support`** — set by the claim-support self-check (second pass): does `excerpt`
  actually back `text`? `supported` (excerpt directly states it), `partial` (implied / needs a hop),
  `unsupported` (no backing found → keep only if flagged, lower `confidence`).
- **`confidence`** — your own calibrated 0–1. High-stakes + low-confidence is the caller's cue to
  verify; recon does **not** silently drop low-confidence claims, it flags them.
- **`sources[].locator`** is a *jump target*, never prose. Per lens:
  - code / files → `path:line` (repo-relative), e.g. `Kubical/AutoMiner/.../X.cs:164`
  - web → full URL
  - vault → `[[note-name]]` (Obsidian wikilink) or `wiki/<topic>/<note>.md`
  - git → `<short-sha>` (+ `path:line` if a specific hunk)
- **`coverage.gaps`** is mandatory and first-class. A narrow search that "succeeded" but missed
  sub-domains is the Q7 failure mode — name the absence so the **caller/coordinator** can re-dispatch.
  recon does NOT self-fix coverage (that's the coordinator's job, not a leaf's).
- **`conflicts`** — when sources disagree, keep both claims and record the conflict; never silently
  pick one. Carry `date` so a stale-vs-fresh difference isn't mistaken for a contradiction.
- **`errors`** — structured, machine-branchable (category + `isRetryable`), never swallowed and
  never collapsed into prose. A timeout is `transient`/retryable; a bad query is `validation`.

## Assembly discipline (position-aware)

The envelope lands in the caller's context — curate it:

1. **Order `claims` by `confidence` desc**, and put the single most decision-bearing claim FIRST and
   a one-line recap LAST (start/end beat the middle — lost-in-the-middle).
2. **Trim `excerpt` to ≤200 chars.** Never paste whole files/pages; the `locator` is how the caller
   gets the rest.
3. **Emit the JSON envelope as the final message**, optionally preceded by a ≤3-line plain-English
   headline. The envelope is the contract; prose is a courtesy, not the payload.
