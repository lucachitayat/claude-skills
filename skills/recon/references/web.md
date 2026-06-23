# Lens: web — facts from the open web

Self-contained. Output the shared envelope (`output-envelope.md`); `mode: "web"`.

## Scope this lens answers

Current facts, docs, API references, "what's the state of X in 2026", version/release facts —
anything you must fetch from the public web.

## Gather (tools: WebSearch, WebFetch; + host fetch fallbacks when blocked)

- Search, then **fetch the primary source** for any load-bearing claim (don't claim from a search
  snippet alone). Each claim's `locator` is the **full URL**; `excerpt` is the ≤200-char passage that
  backs it; `date` is the page/article date when present (critical for "current state" questions).
- **If `WebFetch` is blocked or redirected** (some hosts gate outbound fetch behind a proxy — e.g.
  context-mode), that is NOT a dead end and NOT a reason to drop to search snippets: Read
  `~/.claude/skills/recon/references/web-fetch-fallbacks.md`, use the host-specific fetch path it
  lists, and continue.
- **Cross-check load-bearing facts against ≥2 independent sources.** If they disagree, record both
  claims + a `conflicts` entry; do not silently pick one.
- Prefer official/primary sources (vendor docs, standards, the paper itself) over aggregators.

## Recency & drift

Note publication dates and flag staleness — a 2023 page about a fast-moving topic is a low-confidence
source for 2026 state. Put the recency caveat in `notes` and reflect it in `confidence`.

## Errors

A blocked or redirected `WebFetch` is NOT automatically a fetch failure — on gated hosts it means
"fetch through the host's proxy" (see Gather → `~/.claude/skills/recon/references/web-fetch-fallbacks.md`).
Only after you have tried the applicable fallback (or confirmed none exists) should you record a
structured `errors` entry (`category: transient`, `isRetryable: true`) and fall back to WebSearch
snippets — and note that degradation in `coverage.gaps`. NEVER fabricate content or cite a URL you
could not actually read.

## Coverage ledger

`searched`: the queries run + sources fetched. `gaps`: angles/sources you didn't reach (paywalled,
blocked, out of budget). A few good fetches honestly bounded beat a wide shallow sweep.

## Self-check

For each claim, confirm the `excerpt` is quoted from a page you actually fetched and that it states
the claim (not merely adjacent to it). Mark `partial` if it required an inferential hop.
