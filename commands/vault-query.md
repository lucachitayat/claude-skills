---
description: Retrieve from the wiki with hierarchical index routing and grep escalation — the query op of the Agentic Wiki pattern.
---

# /vault-query

Phrases this command handles: "query the wiki", "search my vault", "what do I know about", "ask my knowledge base", "retrieve notes on", "find in wiki", "vault search", "lookup in my notes".

The query op of the three-op Agentic Wiki pattern. Retrieves via a **Retrieval Primitives escalation ladder**: start at `_master-index.md`, descend through topic `_index.md` files, then grep progressively deeper. Stop at the first step with enough signal to answer.

Reference: `PRD.md` §4.3 and §6, `vault/wiki/AGENTS.md` for invariants.

Input: `$ARGUMENTS` is the user's question. If empty, print usage and exit.

## Preconditions

1. **Change working directory to `/Users/lucachitayat/code/obsidian-rag`.** All paths below are relative to that directory. This command works from any cwd as long as you cd first.
2. Confirm `vault/wiki/_master-index.md` exists.
3. `vault/output/` is **never** a retrieval source.
4. `vault/raw/prior-art/` is **not** authoritative content — reference reading only.

## Flow — 6-step escalation ladder

Stop at the first step that yields enough signal to answer confidently. Do not default to full reads.

### 1. Understand the question
Extract the core concept(s) and any constraints (topic hint, recency, specific entity). If the question is ambiguous, ask one clarifying question before retrieving.

### 2. Read `vault/wiki/_master-index.md`
Narrow to 1–3 candidate topics. If the question is clearly single-topic, pick one.

### 3. Read each candidate `vault/wiki/<topic>/_index.md`
Each `_index.md` is an MOC with one-paragraph scope + wikilink list. Shortlist 1–5 notes. When shortlisting, **prefer `kind: concept | hub` notes** — they are the LIVING current-belief pages that accumulate cross-source reinforcement; `source-summary` notes are frozen provenance anchors, useful for tracing a claim but rarely the best primary answer.

### 4. Frontmatter-only grep
Grep the shortlisted notes for the concept(s) in `^(title|tags|summary|status|kind):` only. The `summary:` field is the hot path — it's a ≤200-char one-liner populated at ingest specifically for this pass. `kind:` lets you rank `concept | hub` above `source-summary` (the ranking hint from PRD §6).

```
rg '^(title|tags|summary|status|kind):.*<term>' vault/wiki/<topic>/<note>.md
```

**Skip `status: archived` notes** (post-grep filter — they are superseded tombstones). If an archived note is the best match, follow its `superseded_by:` pointer and answer from the **successor**. Surface the tombstone itself only when the query explicitly asks for history or a superseded belief.

If one or two notes clearly dominate, advance to step 7 (synthesize) with just those.

### 5. Context grep with `-B 2 -A 4`
For surviving notes (still excluding `status: archived` per step 4), grep the concept in bodies with context:

```
rg -n -B 2 -A 4 '<term>' vault/wiki/<topic>/
```

Read only the returned snippets. Do not Read whole files yet.

### 6. Full Read (last resort)
If a note is clearly the answer but needs whole-file context, Read it. This is the most expensive step — justify to yourself why the snippet wasn't enough.

## 7. Synthesize the answer with citations

- Every claim cites the source note via `[[note-name]]` wikilink.
- When tracing a claim back to raw origin helps, cite `raw/_processed/YYYY-MM/<file>` via wikilink.
- Use `[[name]]` form, not absolute paths.
- If the wiki gave a partial answer, say what's covered and what isn't.

## 8. Log the query

Append to `vault/wiki/log.md` under today's `## YYYY-MM-DD /vault-query` header (create the header if no entry for today exists):

```
## 2026-04-17 /vault-query
- 14:23:15Z query="how does chunking work in RAG?"
- 14:23:45Z consulted: 1 index file, 3 notes
- 14:24:02Z escalation stopped at step 4
```

## Invariants to respect

- Never read `vault/output/` during retrieval.
- Never treat `vault/raw/prior-art/` as authoritative.
- Answer in the user's language level — don't quote internal implementation terms unless asked.
- Wikilinks in answers always use `[[name]]`.

## Failure modes

- **Empty wiki** (Phase 1 bootstrap state — `ai-agents/`, `rag-systems/`, `content-creation/` have `_index.md` but no notes): "Wiki is bootstrapped but empty — no notes yet. Run `/vault-digest` to process items from `vault/raw/`, or consult `vault/raw/prior-art/` directly for reference reading."
- **No matching topic**: say so and suggest `/vault-digest` of relevant raw content, or that this concept needs a new topic folder.
- **No arguments**: print `Usage: /vault-query <question>` and exit.
- **Contradicting notes**: surface both, cite both, flag that `/vault-lint` should review.
