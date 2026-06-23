---
name: handoff-chain
description: Draft the NEXT session's paste-ready prompt when closing a session inside a multi-session / multi-PR chain. Auto-trigger on "baton", "phase baton", "handoff", "hand off to the next session", "draft the next prompt", "get the next PR(s) started", "continue the PR chain", or reaching end-of-phase in a 3+ session/PR chain. Mirrors the inbound prompt's structure, anchors on durable artifacts, session-numbers, surfaces as a chat code fence (never auto-dispatched), and self-propagates (instructs the next session to draft the next baton at its own close). Also explicit /handoff-chain. SKIP for single-session work; when the next scope is genuinely unknown (surface "scope open, decide X first" instead of fake-drafting); or when an open decision blocks the baton.
version: 2026-06-15
---

# handoff-chain

When a session closes inside a **multi-session / multi-PR chain**, the closing action is:
**draft the next session's paste-ready prompt.** The agent that just finished has the freshest
context to scope the next agent's role accurately — the human shouldn't have to reconstruct it,
and the chain stays coherent across 5+ sessions because every baton is anchored on **durable
artifacts** (plan docs, findings files, committed work), not transient context.

Validated 2026-05-08 ("worked like a charm", CCA-F final sweep, sessions 7→10). This skill is the
canonical home of that pattern; it supersedes `feedback_handoff_chain_pattern.md`.

## When to use (auto-trigger)

Fire when the session is closing **and** there's a chain to carry forward:

- The user says **"baton"**, **"phase baton"**, **"handoff"**, **"hand off to the next session"**,
  **"draft the next prompt"**, **"get the next PR(s) started"**, **"continue the PR chain"**.
- You're at **end-of-phase in a 3+ session or 3+ PR chain** (e.g. a plan doc lists N follow-up PRs
  and you just finished one).
- Explicit **`/handoff-chain`**.

## When NOT to use (skip)

- **Single-session work** — nothing to propagate. Just finish.
- **Next scope genuinely unknown** — do NOT fake-draft a baton. Surface
  `"scope open — decide X / gather Y first"` and stop. (e.g. an auth-method pick is unmade.)
- **An open decision blocks the baton** — same: name the decision, don't paper over it with a guess.
- A single hand-off action that isn't a session chain ("hand this PR to QA") — not this.

## Mechanics (the validated pattern)

Execute in order. Each step is load-bearing — skipping one is how chains drift.

1. **Read the source-of-truth artifacts BEFORE drafting.** The chain's plan/handoff doc + any
   findings file + relevant planning docs + the inbound prompt that brought *you* in. Draft from
   durable artifacts, never from memory of the conversation.
2. **User-disposition checkpoint.** If the user dispositioned findings this session ("skip cosmetic,
   materials are legit"), update the findings/disposition section of the durable artifact FIRST — the
   next agent must read *dispositioned* guidance, not raw findings. Update the plan's status/ramp too.
3. **Inventory pre-existing artifacts.** Flag anything the next agent should check before duplicating
   work — untracked raw drops, recently committed files, an existing scaffold. "X already exists;
   inventory it before creating."
4. **Mirror the inbound prompt's structure.** Reuse the section order that brought you in:
   **gates → AGENTS.md ack → constraints → contract → approach → process → closing action.** Consistency
   across the chain is what makes each baton paste-and-go.
5. **Session-number it.** Tag the baton with its position (`Session N of the <chain> chain`, or the
   PR id) for traceability.
6. **Self-propagate.** The baton's own closing action instructs the *next* session to draft the
   *next-next* baton at its close (invoking this skill). The chain keeps itself alive without the human
   re-priming it each time.
7. **Surface as a paste-ready code fence in chat. NEVER auto-dispatch.** The human owns when the next
   session starts and in which profile. Output the fenced block; stop.

## Baton template

Fill this skeleton. Drop sections that genuinely don't apply (say so), keep the order.

````
```
Session <N> of the <chain-name> chain — <one-line scope>.

GATES — read BEFORE acting:
- <durable artifact path> — <what it is / why read it>
- <findings or plan doc> — <section> (<the disposition the user set, if any>)
- <AGENTS.md path> — acknowledge inline before first code-touching call.

CONSTRAINTS:
- <hard rules carried from this session — convention, do-not-touch, blocked decisions resolved>

CONTRACT — "working means":
- <the concrete done-state for this next session>

PRE-EXISTING ARTIFACTS (inventory before duplicating):
- <untracked drops / recent commits / scaffolds the next agent must check first>

APPROACH:
- <recommended order of operations, anchored on the artifacts above>

PROCESS:
- <version/changelog/commit/test conventions this chain follows>

CLOSING ACTION (self-propagate):
- At close, invoke /handoff-chain to draft Session <N+1>'s baton (resume at <next scope>,
  anchored on <durable artifact>). Surface as a code fence; do NOT auto-dispatch.
```
````

## Soul

- **Anchor on durable artifacts, not conversation memory** — re-read them before drafting.
- **Human owns dispatch.** Code fence in chat; never fire the next session yourself.
- **Don't fake-draft.** Open scope or unmade decision → surface it, don't guess a baton.
- **Self-propagation is the point** — without step 6 the chain dies after one hop.
