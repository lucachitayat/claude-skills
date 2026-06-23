---
name: recon
description: Offload research to the `recon` subagent and get back STRUCTURED data (not prose) — about any codebase, file tree, the web, a research question, the Obsidian vault, or git history. Each result is a citation-carrying envelope (claims + sources + confidence + a coverage ledger) you can jump to, dedupe, and chain. Use to dispatch one recon, or to fan out + iterate many as the orchestrator. Prefer recon over Explore when findings will be chained into a downstream artifact (a plan, report, or further recon) and you need citations plus confidence to verify them, not just a prose conclusion; use Explore for quick locate-and-read where a prose conclusion suffices. Skip for writing/mutating (recon is read-only) or a single known-file read (use Read).
version: 2026-06-20
---

# recon — structured research, on demand

`recon` is a read-only research **worker** (`agents/recon.md`) that returns one structured
**envelope** instead of prose. This skill is the **coordinator's guide**: how to dispatch one, how
to fan out many, and how to use the coverage ledger to know when you're done. **You (the main
session) are the orchestrator** — recon is a leaf and never spawns anything itself.

## When to use

- You want facts about a codebase / files / web / a research question / the vault / git history, and
  you want them back as **data you can act on** (jump to `path:line`, dedupe, sort, chain), not a
  context-flooding wall of prose.
- You want the research done in an **isolated context** so your window stays clean.

## When NOT to use

- Writing or mutating anything — recon is strictly read-only.
- A single known-file read — just `Read` it.
- Analyzing an **image / raster / diagram-heavy PDF** (no text layer) — recon is an isolated leaf;
  vision over page images floods the very context isolation it exists to protect. Main-thread
  vision-`Read` the load-bearing pages instead. recon handles **text-layer** PDFs (it extracts via
  `pdftotext`); it bounces raster ones back via `errors` + `coverage.gaps`.
- You need true parallel *branching* of one session (`fork_session`) — that's an Agent-SDK
  application feature, not available to a dispatched subagent.

## The lenses (recon loads one on demand)

recon routes each dispatch to exactly one lens; you don't load these — recon does. Listed so you
know what it can do:

| Lens | Answers | Locator form |
|---|---|---|
| [`references/code.md`](references/code.md) | symbols, roles, signatures, deps, callers in any repo | `path:line` |
| [`references/files.md`](references/files.md) | locate / inventory / map a tree | `path:line` |
| [`references/web.md`](references/web.md) | facts from the open web | URL |
| [`references/research.md`](references/research.md) | multi-source synthesis | mixed |
| [`references/vault.md`](references/vault.md) | what the Obsidian vault knows | `[[note]]` |
| [`references/git.md`](references/git.md) | *why* code exists — history/blame/PR/ticket | `<sha>` |

Output contract (shared across lenses): [`references/output-envelope.md`](references/output-envelope.md).

## Dispatch ONE recon

```
Agent({
  subagent_type: "recon",
  description: "<3-5 words>",
  prompt: "MODE: code\nQUESTION: <the precise question>\nCONTEXT: <repo path / scope / any facts recon needs — it sees none of this conversation>\nBOUNDARIES: <what's in/out of scope>"
})
```

Be **surgical** (the #1 multi-agent failure mode is vague delegation): give recon an objective, the
mode, the scope, and explicit boundaries. recon returns the envelope; you read `claims` +
`coverage.gaps`.

## Coordinate MANY recons (you are the D1.2 coordinator)

For broad questions, fan out and refine — this is the orchestration recon can't do itself:

1. **Decompose** the question into non-overlapping sub-scopes (avoid the Q7 trap: too-narrow
   decomposition silently misses whole sub-domains).
2. **Fan out in parallel** — emit multiple `Agent({subagent_type:"recon", …})` calls *in one turn*.
3. **Merge** the envelopes. Because every envelope is the same shape, you can concatenate `claims`
   and dedupe by `locator` with no reshaping.
4. **Read every `coverage.gaps`** — re-dispatch follow-up recons targeting the gaps until they're
   empty or you hit your budget. The coverage ledger is your **stop signal** (D1.2 iterative
   refinement); don't stop just because each recon "succeeded."
5. **Verify before authoritative output**: for load-bearing claims, main-thread `Read` the cited
   `locator` rather than trusting a single envelope — subagent compression can skew characterizations.

For a deterministic, scripted version of this loop, use **`/recon-sweep`** (a slash command that runs
a Workflow: parallel dispatch with shape-validated envelopes → coverage-gap refinement → merge).
Scale it with **`depth: quick | normal | deep`** (default `normal`; `deep` = more rounds + wider
refinement, for genuinely open-ended research).

> Note: the main session dispatches recon via the **`Agent` tool's `subagent_type`**; the `recon-sweep`
> Workflow script uses its own **`agent({agentType})`** helper. Same agent, two distinct host APIs —
> not a typo to reconcile. (The Workflow schema is a loose *shape* guard, not a full contract check.)

## Persist reusable citations (vault companion note)

When a **vault** sweep's findings will plausibly recur (doctrine you'll cite again, not one-off
facts), persist the merged envelope as a citations companion note so the next op consumes it
instead of re-walking the index. **You (the coordinator) do this — recon is read-only** (enforced
by `hooks/recon-readonly-guard.sh`):

1. Write `wiki/<topic>/citations-<need>.md` — standard vault frontmatter (`title`/`tags`/`sources`/
   `created`/`updated`/`status`) plus `source-op:` and a `consumed-by:` list. Body: claims grouped
   by sub-question as `claim — [[note]]:line (conf .NN)`, the coverage ledger (record absences —
   they're findings), and any parked conflicts.
2. Link it from `wiki/<topic>/_index.md` (orphans fail `/vault-lint`) and append the digest block
   to the vault's `log.md` per the vault's `AGENTS.md`.
3. On reuse, append the consuming op to `consumed-by:` and refresh stale claims in place rather
   than re-sweeping.

The vault lens consumes these notes automatically (citations-first shortcut during the topic `_index.md` read), so
a sweep over an already-persisted need costs a spot-verify, not a cold index walk. First instance:
`wiki/learning/cca-f/citations-subagent-dispatch.md`.

## Cross-refs

- Worker: `~/.claude/agents/recon.md` (the operating contract recon runs by).
- Scripted coordinator: `~/.claude/commands/recon-sweep.md`.
- Lineage: CCA-F D1 (coordinator/subagent, structured handoffs) + D5 (provenance, confidence) +
  Anthropic multi-agent-research-system + Agent-Skills progressive disclosure.
