# Lens: research — synthesize multiple sources into an answer

Self-contained. Output the shared envelope (`output-envelope.md`); `mode: "research"`.
Use when the question needs *combining* evidence from several places (web + vault + code), not a
single lookup. You are still a single leaf — you do the synthesis yourself by reading sources; you
cannot spawn sub-researchers (surface fan-out needs in `coverage.gaps` for the coordinator).

## Approach

1. **Decompose** the question into the sub-claims that would answer it. (Decompose carefully — too
   narrow and you'll miss whole sub-domains; that gap is the thing to report, Q7.)
2. **Gather per sub-claim** using whichever source fits: web (fetch), vault (the vault lens's ladder),
   code/git (this repo). Keep each fact's locator with it — never let attribution melt into prose
   during synthesis (provenance is lost exactly at summarization steps).
3. **Synthesize**: each output `claim` carries its own `sources[]` (claim-source mapping). Where
   sources disagree, record both + a `conflicts` entry with attribution; carry `date`s so temporal
   differences aren't mistaken for contradictions.

## Confidence & stakes

Calibrate `confidence` per claim. Mark high-stakes + low-confidence claims clearly (the caller may
verify those). Distinguish well-established from contested findings in `notes`.

## Coverage ledger

`searched`: sources/sub-claims actually covered. `gaps`: sub-claims you couldn't resource, sources
you didn't reach, or sub-domains the decomposition may have missed. This is where you tell the
coordinator what a follow-up `recon` should target.

## Self-check

Re-read each claim against its cited excerpts; set `support` honestly. Synthesis is where unsupported
inferences sneak in — downgrade anything the sources don't actually say.
