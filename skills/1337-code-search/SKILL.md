---
name: 1337-code-search
description: Bounded code-text search via Explore (≤10 iters). Triggers: find callers/usages/references to X, locate imports/config-keys, list call sites across many files. Skip for single known file (Read) or semantic search (Rider/serena).
version: 2026-05-19
---

# 1337-code-search

Thin wrapper around the built-in **Explore** agent for the specific shape of
"find <thing> in <scope> and tell me where it lives." Constrains output and
iteration count so the dispatcher gets a finite, decidable answer instead of an
open-ended exploration with a "want me to keep looking?" sign-off.

## When to use
- Locate a symbol / function / import across many files
- Find references to a config key, env var, or string literal
- Inventory which modules import a given dependency
- Map call sites of a specific API

## When NOT to use
- You already know the file → use `Read` directly
- Open-ended architecture exploration → use `Explore` with `very thorough` and no cap
- Anything mutating → this skill is read-only
- Symbol-level navigation in a language with semantic tooling available (e.g.,
  Rider's `search_symbol` for C#, `mcp__serena__find_symbol` for supported langs)
  — prefer those for accuracy

## Invocation contract

Dispatch the Explore agent with this exact-shape prompt:

> "Locate all occurrences of `<target>` in `<scope>`. Return a structured report:
> - Bulleted list of `<path>:<line>` hits, each with a ≤12-word annotation of what's there
> - One short paragraph (3-4 sentences) synthesizing the cross-cutting pattern
> - Do not propose changes; this is read-only.
> Hard cap: ≤10 tool calls (Grep / Read / Glob only). If you hit the cap before completing, stop and report what you found — do not ask whether to continue."

Substitute `<target>` and `<scope>` with concrete values. Examples:
- target: `useFeatureFlag` / scope: `src/`
- target: `DATABASE_URL` env var / scope: whole repo
- target: imports of `axios` / scope: `apps/web/`

## Why bounded

Audit `~/.claude/audits/ledger.jsonl` row where `workflow_class =
__sidechain__ Grep + Read` shows 17 sessions across `.claude` with mean 12.5
tool calls per dispatch. The motivating dispatcher friction is the sign-off
round-trip — the unbounded Explore agent regularly ends with "I found some
things, want me to keep looking?" rather than a decidable answer. The audit's
v2 abandonment heuristic correctly excludes sign-off questions from real
abandonment (so the cluster scores 0% on that metric), but the sign-off
*pattern* is exactly what this skill's structured-output contract eliminates:
a finite list + a forced synthesis, no follow-up question allowed.
