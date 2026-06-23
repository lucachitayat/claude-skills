---
name: 1337-cc-creator
description: >-
  Research-driven design+verify methodology for creating Claude Code artifacts —
  skills, agents, hooks, commands, rules, CLAUDE.md/includes improvements. Runs the
  "creator loop": Ground → Formulate → Converge → Verify → Ship. Use when building a
  new skill/agent/hook/command or a Claude Code improvement that deserves to be done
  RIGOROUSLY — grounded in convention + past experience + live examples + today's SOTA,
  then adversarially verified before it ships. Trigger on "make a skill that…",
  "build an agent for…", "capture this as a skill/agent", "design a CC improvement",
  "1337-cc-creator". SKIP for: just-give-me-a-skeleton (use /scaffold), editing an
  existing instruction file (use /self-improve), or a one-off question.
version: 2026-06-03
---

# 1337-cc-creator — the artifact creator loop

Bottle the way a *good* Claude Code artifact gets made: not "write a SKILL.md and hope,"
but **ground in everything at your disposal → formulate a design → converge with the
human → adversarially verify → ship per convention.** This skill is the methodology; it
**owns** the research/verify fan-out and **orchestrates** the mature tools that already
exist (it does not reinvent them).

## When to use

- Creating a new **skill**, **agent**, **hook**, **command**, **rule**, or a
  **CLAUDE.md / includes** improvement — and you want it grounded and verified, not guessed.
- "Capture this session's approach as a skill," "build me an agent that…," "we keep doing X —
  make it a skill/hook."
- Any artifact where getting the *conventions* and *feasibility* right matters before code.

## When NOT to use

- You just want an empty skeleton → use **`/scaffold`** (this skill *calls* it in SHIP).
- You're editing an existing instruction file / capturing feedback → use **`/self-improve`**
  (this skill *routes through* it in SHIP).
- Trivial one-liners, or a question with a known answer → answer directly.

## The creator loop (5 phases)

| Phase | One-line intent | Lens |
|---|---|---|
| **1. Ground** | Inventory everything at your disposal on an escalation ladder; **verify feasibility before designing on it**. | `references/ground.md` |
| **2. Formulate** | Fan out parallel readers over the sources; synthesize a candidate design; **connect the invisible dots**. | `references/formulate.md` |
| **3. Converge** | Surface decisions **and innovations** to the human as crisp choices; iterate; **clarify ambiguity, never assume**. | `references/converge.md` |
| **4. Verify** | Adversarial **structured-envelope** fan-out + **read the load-bearing primaries yourself**; catch over-reaches; correct. | `references/verify.md` |
| **5. Ship** | Build per repo convention, **reusing** scaffold + self-improve; version, changelog, probe discovery. | `references/ship.md` |

Phases are a default order, not a straitjacket — a correction in CONVERGE often sends you
back to GROUND. The loop is iterative; the phases name *what kind of move* you're making.

## The soul (cross-cutting — applies in every phase)

These are the part that's easy to lose. They are not optional flavor; they are why the
output is trustworthy.

1. 🔍 **Source over summary.** Read load-bearing primaries yourself. A subagent's paraphrase
   (or your own memory) can silently skew a decision — verify quotes *and characterizations*
   against the actual file/doc before they land in authoritative output.
2. 🧪 **Feasibility before design.** Verify a capability is *real* before building on it. Two
   plausible-but-false patterns will waste a design if unchecked. Confirm against ground truth.
3. 🧭 **Human owns intent; agent owns grounding.** Surface decisions and innovations; **clarify
   where ambiguous** — never silently assume scope, naming, or positioning. (This skill itself
   asks crisp questions when blocked; so should anything it builds.)
4. 📦 **Structured handoffs + coverage ledgers.** Pass structured data, not prose, between
   steps — including a `coverage.{searched, covered, gaps}` ledger so blind spots are *visible*.
5. 🪟 **Progressive disclosure.** Lean router, depth on demand. This skill practices it
   (you're reading the router; phase detail is in `references/`).
6. ♻️ **Reuse, don't reinvent.** Compose what *exists* (`scaffold`, `self-improve`, `recon`);
   don't depend on what doesn't.

## Orchestration map (Hybrid positioning)

`1337-cc-creator` **owns** the research/verify methodology (GROUND, FORMULATE, VERIFY — its
core IP, always works inline) and **orchestrates** the mature tools rather than duplicating:

- **`/scaffold`** — generates the skill/project skeleton in SHIP (don't hand-roll the skeleton).
- **`/self-improve`** — the proposal/audit gate for the canonical ship (VERSION, CHANGELOG,
  commit). Skill/instruction changes route through it; this skill never silently bypasses it.
- **`recon` agent** *(present in this setup; optional in general)* — a dispatchable structured-research
  worker the GROUND/FORMULATE/VERIFY fan-out *may* use. Not a hard dependency: if absent, fan out plain
  `Explore`/verifier subagents directly (the methodology is inline here, not outsourced).

The orchestrator is **the main session** — it holds the `Task` tool, fans out subagents, and
merges their structured envelopes. Subagents are leaves (no nesting, no `fork_session`).

## Phase references (load on demand)

Each reference is **self-contained** — read the one for the phase you're in; you don't need to
return here for its procedure. Match your current move to the "Use when" column.

| Phase / need | Reference file | Use when |
|---|---|---|
| Ground in sources + check feasibility | [`references/ground.md`](references/ground.md) | Starting an artifact — before any design. Inventory convention, past experience, live examples, SOTA; verify capabilities. |
| Fan out + synthesize a design | [`references/formulate.md`](references/formulate.md) | You have the sources mapped and need a candidate design + the emergent "invisible dots." |
| Decide with the human | [`references/converge.md`](references/converge.md) | A design choice, name, scope, positioning, or feasibility is ambiguous and the human should call it. |
| Adversarially verify | [`references/verify.md`](references/verify.md) | Before shipping — to catch over-reaches, mis-citations, convention mismatches, compression skew. |
| Ship per convention | [`references/ship.md`](references/ship.md) | Design is verified; create the files, version, changelog, and confirm discovery. |
| Pick the right artifact type | [`references/artifact-types.md`](references/artifact-types.md) | Deciding skill vs agent vs hook vs command vs rule vs CLAUDE.md — by the load-tier taxonomy. |

## Quickstart

1. Read `references/artifact-types.md` → decide *what* you're building.
2. GROUND (`ground.md`) → FORMULATE (`formulate.md`) → CONVERGE (`converge.md`) →
   VERIFY (`verify.md`) → SHIP (`ship.md`), looping back on corrections.
3. Hold the **soul** in every phase. When in doubt, **clarify** (CONVERGE) and **read the
   source** (VERIFY).

## Provenance

Distilled from a live session (2026-06-03) that designed the `recon` research agent end-to-end:
the process that produced it *is* this loop. Grounding lineage: CCA-F Domain-1 principles
(coordinator↔subagent, structured handoffs, provenance, least-privilege), Anthropic's
multi-agent-research-system + Agent Skills progressive disclosure, and the dotclaude repo
conventions in `~/.claude/AGENTS.md`.
