---
description: Audit recurring workflow patterns across all Claude Code profiles and produce routing decisions (agent / skill / memory / hook / none) for the top-K workflow classes. Wraps `~/.claude/audits/audit.mjs`. Use when refreshing which workflow patterns warrant new artifacts.
allowed-tools: Bash, Read, Write, Edit, Glob, Grep, Agent
---

# /1337-workflow-triage-audit

Phrases this command handles: "re-audit my sessions", "rerun the workflow audit", "run the workflow triage audit", "refresh the routing decisions", "find new workflow patterns worth automating".

End-to-end audit-and-route pipeline. The **routing decision is the load-bearing artifact**; the ledger is its evidence base. Workflow classes that already work get `none` — saving the user from busywork artifacts is itself signal.

## Quick reference

| | |
|---|---|
| **Script** | `~/.claude/audits/audit.mjs` (single-file Node, zero deps, Node ≥18) |
| **Output dir** | `~/.claude/audits/` |
| **Outputs** | `ledger.jsonl`, `ledger.summary.md`, `routing-decisions.md` |
| **Plan (source of truth)** | `~/.claude/plans/mining-is-ideal-dial-agile-babbage.md` |
| **First run** | 2026-05-13 (heuristic v2) |
| **Profiles audited** | `.claude`, `.claude-art`, `.claude-pc`, `.claude-lc` |
| **Corpus scale (as of 2026-05-13)** | 2,418 JSONL files, 541MB on disk, ~3s parse |

## Wave decomposition

| Wave | What | Where | Parallelism |
|---|---|---|---|
| W0 | Verify dirs + `~/.claude/improvement/` schema (inbox is the memory artifact target, NOT `queue.jsonl`) | Main | — |
| W1 | Update `audit.mjs` if heuristics need to evolve (see "Heuristic versions" below) | Main | — |
| W2 | `node ~/.claude/audits/audit.mjs` — ~3s, deterministic | Main | — |
| W3 | Spot-check / idempotency / PII / universality | 3 bg subagents + 1 main | parallel |
| W3-Gate | Synthesize go/no-go. If any fail, fix audit.mjs and re-run W2 | Main | — |
| W5 | Author `routing-decisions.md` for top-K (default K=5); **NEVER DELEGATE** | Main | — |
| W6 | Materialize artifacts per decision (agents/skills/memories/hooks) | Main | — |
| W7 | Symlink loop across profiles for new agents/skills | Main | — |
| W8 | Verify counts / readlinks / final PII | 3 bg subagents | parallel |
| W9 | Final report | Main | — |

W5 and W6 stay in main because system-prompt authoring risks tonal drift across parallel agents and could contradict `~/.claude/CLAUDE.md` directives.

## Hard guardrails (do not relitigate — survived adversarial review)

1. **Tail-filter** to `type ∈ {user, assistant}` BEFORE reading session tails. The majority of files end on `last-prompt` / `permission-mode`, not `assistant`.
2. **Token accounting**: use `message.usage.output_tokens` (top-level only). Do not also sum `iterations[]` — that's a double-count.
3. **Stream** with `readline`; the largest single file is 7.4MB and corpus is 541MB.
4. The metric is `tool_absorption`, NOT `leak`. High absorption ≠ leak unless the value is provably unused.
5. Use the **manual recursive walker** in `walkJsonl`. Do not switch to `fs.promises.glob` — its API differs across Node versions.
6. `mkdir -p` before any symlink creation.
7. **Two independent rankings** (`rank_by_volume`, `rank_by_absorption`), never combined. Top 20 of either is a routing candidate.
8. Sidechain sessions get `__sidechain__` prefix on the workflow class so they cluster separately from main-thread workflows of the same shape.
9. PII allowlist: emit only metadata (tool names, sizes, counts, timestamps). For `Bash`, emit only first-word IF in the allowlist `{git, gh, dotnet, yarn, npm, find, grep, ls, cat}`; else `Bash:other`.

## W3-Gate criteria

W5 MUST NOT proceed if any of:

- **W3a** cluster mismatch >1/5 per class on spot-check (target ≥4/5)
- **W3b** idempotency diff non-empty (excluding `audit_timestamp`)
- **W3c** PII grep hits — currently has known substring false-positives on harness-envelope identifiers; inspect rather than auto-fail
- **W3d** universality math wrong on any top row with `universality == 1.0`

If any genuinely fail: fix `audit.mjs`, re-run W2, re-validate. The ledger is the evidence base for routing — bad evidence breeds bad routings.

## Routing decision shape

Each top-K row in `routing-decisions.md` produces ONE of:

| Routing | Artifact | Location |
|---|---|---|
| `agent` | `<name>.md` with `name`/`description`/`model`/`color`/`tools` frontmatter | `~/.claude/agents/` |
| `skill` | `<name>/SKILL.md` with `name`/`description` frontmatter | `~/.claude/skills/` |
| `command` | `<name>.md` with `description`/`allowed-tools` frontmatter | `~/.claude/commands/` |
| `memory` | `YYYY-MM-DD-<slug>.md` with `date`/`source`/`target`/`confidence`/`project` frontmatter and Observation/Evidence/Suggested-Action sections | `~/.claude/improvement/inbox/` |
| `hook` | Edit `~/.claude/settings.json` under `hooks.<event>` | `~/.claude/settings.json` |
| `none` | No artifact; document the rationale ("validates existing machinery" / "evidence dissolved on heuristic refinement" / etc.) | (in routing-decisions.md only) |

Distinguish **skill** vs **command** by trigger semantics:
- **skill** when the artifact should be *autonomously* invoked by the agent when it recognizes a matching context (description-driven triggering)
- **command** when the artifact is *manually* invoked by the user (slash-typed; operational / periodic / audit-like)
- **agent** when the artifact is a dispatchable subagent with its own system prompt and tool surface

User-created artifacts in any of the three should be prefixed `1337-` per the user's convention.

After W6, run the symlink loop (W7) so any new agents/skills are reachable from every profile:

```bash
mkdir -p ~/.claude/agents ~/.claude/skills
for p in ~/.claude-art ~/.claude-pc ~/.claude-lc; do
  [ -d "$p" ] || continue
  for sub in agents skills; do
    target="$HOME/.claude/$sub"; link="$p/$sub"
    if [ ! -e "$link" ] && [ ! -L "$link" ]; then ln -s "$target" "$link"
    elif [ -L "$link" ]; then :  # ok, already linked
    else echo "WARN: $link is a non-symlink — investigate"; fi
  done
done
```

Commands (`~/.claude/commands/`) follow the same shared-via-symlink pattern but the user's existing AGENTS.md already manages those symlinks at profile bootstrap — no per-invocation loop needed.

## Subagent model selection

| Wave | Task | Model | Agent type |
|---|---|---|---|
| W3a | Spot-check top-3 clusters × 5 samples each | opus | Explore |
| W3b | Idempotency re-run + diff | sonnet | general-purpose |
| W3c | PII grep | sonnet | general-purpose |
| W3d | Universality cross-check | — | Main (light) |
| W8a-c | Final verification triple | sonnet | general-purpose |

W5 (routing authoring) and W6 (artifact authoring) **never delegate**.

## Heuristic versions

**v1 (initial — superseded):**
- Cluster signature: ordered coalesced sequence (`Bash:git×2 → Read×2 → Edit`) — produced ~87% singletons on 1,200 sessions.
- Abandonment: any `?` / "would you like" / "should i" / "do you want" in assistant's last tail message. Captured sign-off floor (~20-35% across siblings).

**v2 (current — 2026-05-13):**
- Cluster signature: **bag-of-tools** (sorted unique normalized names; MCP collapsed to family level e.g. `mcp:context-mode`). With family normalization, produces 664 clusters on 1,179 sessions (80% singletons; 31 clusters with n≥5 covering 411 sessions).
- Sample paths per cluster: 5, deterministic (even quantiles by lex sort).
- Abandonment: **(question marker) AND (NOT sign-off phrase) AND (uncertainty marker OR `tool_result.is_error` in tail)**. Drops abandonment to 0% across all top-5 by volume except cluster #2 at 1.5%. The v1 rates were sign-off floor.
- Output sort: `rank_by_absorption ASC, rank_by_volume ASC, workflow_class ASC, is_sidechain false-first` — deterministic.
- `NOW` snapped to UTC midnight so same-day re-runs are byte-identical (excluding `audit_timestamp`).

**v3 backlog (when patterns demand):**
- n-gram fingerprints with LSH for cluster assignment (still ~80% singletons under bag-of-tools)
- Bash allowlist extension: `mkdir`, `cp`, `mv`, `node`, `python`, `kubectl`, `which`
- PII regex word boundaries (substring matches inside harness envelopes false-trigger)
- Semantic abandonment classifier (embedding final assistant message → stuck/completed)
- Decision: timestamp output dirs (e.g., `audits/2026-05-13/`) vs overwrite. Current behavior is overwrite.

## Resolved Open Questions (from the plan)

1. **Composite formula** (Q1): two independent rankings, never combined.
2. **Cluster granularity** (Q2): bag-of-tools with MCP family normalization (departure from the plan's ordered approach after empirical singleton inflation).
3. **Agent/skill namespace collision** (Q3): prefix with `<name>-agent` if a skill already exists.
4. **CLAUDE.md directive diff** (Q4): no automated diff in v2; manual review during W6 — agent system prompts must explicitly state "return clean markdown; do not echo user / use emoji response-format" since the global directive applies otherwise.
5. **Profile enumeration** (Q6): hardcoded `['.claude', '.claude-art', '.claude-pc', '.claude-lc']`; absent profiles excluded from the universality denominator.
6. **Top-K** (Q7): K=5 default; expand only after measuring impact.
7. **tools: minimization per agent** (Q8): derive each agent's allowed-tools list from the actual tool-name set in its workflow signature.
8. **`improvement/queue.jsonl` schema** (Q9): is a raw Stop-hook event log (`{timestamp, session_id, cwd, project, stop_reason}`), NOT a directive store. The curated memory artifact is `improvement/inbox/YYYY-MM-DD-<slug>.md`.

## When NOT to invoke

- The user wants quick session stats → use `ctx_stats` (context-mode plugin)
- The user wants to find a specific past session → use `/1337-search-conversations`
- Audit ran within the last 7 days AND no significant new sessions have accumulated → re-running won't surface new patterns
- The user wants to review the curated improvement-pipeline inbox → use `/self-improve` directly
- This is the first time and `audit.mjs` does not yet exist → check `~/.claude/audits/audit.mjs`; if missing, rebuild from the plan file `~/.claude/plans/mining-is-ideal-dial-agile-babbage.md` §"audit.mjs Architecture"

## Recovery — if `audit.mjs` is lost

The plan file `~/.claude/plans/mining-is-ideal-dial-agile-babbage.md` contains the full architectural spec (Phases A-E). Use it to rebuild the script. Add the v2 refinements documented above (bag-of-tools cluster signature, abandonment heuristic with sign-off exclusion + uncertainty/error gating, UTC-midnight `NOW` snap) — those are documented here, not in the plan.

## Reporting

Final report (W9) must include:
- Ledger row count + idempotency status
- Top-K table with routing decisions
- Files created / modified / withdrawn
- Open Questions escalated to user (mark explicitly — don't bury)
- Heuristic refinements applied (if any) and their effect on routings
- v-next backlog deltas

The methodology — **refine the heuristic before promoting routings to durable artifacts** — is the meta-finding worth more than any specific routing decision.
