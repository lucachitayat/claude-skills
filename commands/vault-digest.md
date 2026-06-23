---
description: Ingest items from vault/raw/ into curated wiki notes — the ingest op of the Agentic Wiki pattern.
---

# /vault-digest

Phrases this command handles: "digest my inbox", "process raw", "ingest notes", "run ingest", "promote raw to wiki", "curate my inbox", "turn this into wiki notes", "file this into the wiki".

The ingest op of the three-op Agentic Wiki pattern (ingest / query / lint). Reads items from `vault/raw/`, decides where they belong in `vault/wiki/`, writes synthesis notes (never copies), updates indexes, and preserves an audit trail in `raw/_processed/YYYY-MM/` + `vault/wiki/log.md`.

Reference: `PRD.md` §4.2 for the normative flow, `vault/wiki/AGENTS.md` for invariants.

## Preconditions

Before starting:
1. **Change working directory to `/Users/lucachitayat/code/obsidian-rag`.** All paths below are relative to that directory. This command works from any cwd as long as you cd first.
2. Confirm `vault/wiki/_master-index.md` exists.
3. Confirm `vault/wiki/log.md` exists (create if missing).
4. Confirm `vault/raw/_processed/` exists (create month folder on demand).
5. **Derive the work queue from the filesystem** (glob `vault/raw/` per "Scope of what to digest"), **never from `vault/raw/_inbox.md`**.
6. **One chunk per run** — if scope yields >~6 sources or >~15 projected writes, stop and report for human chunking before processing.

## Scope of what to digest

**The work queue is the filesystem, never `vault/raw/_inbox.md`.** `_inbox.md` is an append-only provenance log (most of its entries are already digested); discover pending work by globbing `vault/raw/`, not by reading the inbox.

Process files in `vault/raw/` that are **not** in:
- `vault/raw/_processed/` — already digested, immutable audit trail.
- `vault/raw/prior-art/` — Phase 0 reference reading list, not regular content.
- `vault/raw/_inbox.md` — provenance log, not content and not the work queue.
- `vault/raw/.gitkeep` or dotfiles.

Supported source types for Phase 1: `.md`, `.txt`. (`.pdf` lands in Phase 1.5 via `pdftotext`.) **Non-markdown provenance sidecars** (`.envelope.json` etc.) are provenance-only — never concept-pass targets and never get a source-summary note.

If `$ARGUMENTS` is provided, treat it as a glob or explicit path under `vault/raw/` and scope the run to that. Bare invocation digests everything eligible.

**One chunk per run.** If the scope yields **>~6 sources** or **>~15 projected writes**, stop and report for human chunking rather than running a mega-digest.

## Flow (per source file)

### 1. Read source
Read the full source. For multi-part sources (a folder of related notes), digest each file separately unless they form one document.

### 2. Extract the content model
Pull out: core claims, named concepts, entities, open questions, source URLs, author (if known). Keep it structured in your head — this is the raw material for step 5.

### 3. Read `vault/wiki/_master-index.md`
Identify which topic(s) this source belongs to. Shortlist 1–3 candidate `<topic>/_index.md` files.

### 4. Read candidate `_index.md` files
For each shortlisted topic, read its `_index.md` to see which notes already exist. **Do not guess at the destination.** The index files are the routing prior — read them first. The create-vs-update decision is made in step 4.6, after the page-plan.

### 4.5 Page-plan (concept-pass)
**Before writing anything**, decide the page SET for this source. A source is concept-centric: it may produce/update **up to 5 synthesis-bearing notes** (per-source provenance note + the concept pages it reinforces), not one note. For each concept extracted in step 2:
- **Exists?** Check candidate `_index.md` lists + a glob of the topic folder(s) **+ a negative frontmatter grep** — `rg '^(title|tags|summary):.*<term>'` over candidate topics for the concept's key terms AND plausible synonyms. **Index absence alone is NOT sufficient evidence of "no home"** — the legacy corpus often covers concepts under different vocabulary.
- **What NEW info does this source add?** Nothing new → don't touch (no empty updates).
- **No home and new?** → does it clear the create gate (4.6)?
- **Which existing pages does it connect to?** (drives cross-links — step 5.)

Output a written plan with this exact structure — the same `{created / updated / skipped}` triplet echoed **identically** into the `log.md` fan-out bullet (step 9) and the digest report's `## Fan-out` subsection. Each `skipped` entry carries its reason inline (`<note> (<reason>)`):

```
{created: [...], updated: [...], skipped: [<note> (<reason>), ...]}
```

**Fan-out rule (PRD §3 d2 / §10 D-1):** the cap is a **ceiling, not a floor** — touch at most **5 synthesis-bearing notes** per source (per-source note + concept pages; `_index.md`/hub-link touches do NOT count). Touching 1 page is valid and needs no justification. If the plan exceeds 5: keep the per-source note + the highest-value concept pages (priority **reinforces-existing > fills-named-gap > net-new**) and list the deferred concepts in the report — **never silently drop**.

### 4.6 Create-vs-update gate
- **Update existing** when the source reinforces/corrects/extends a concept already represented — **prefer this** (the compounding path). Works on legacy notes: classify on touch (set `kind:`), merge, add the source, bump `updated:`.
- **Create a new concept page** only when: a **named** concept has no home (negative grep required, per 4.5) AND (referenced by ≥1 other planned page this run OR the user references it repeatedly OR it plausibly accrues ≥3 sources). Note: this prospective ≥3 is a plausibility judgment and carries **NO** promotion weight (only realized deduped `sources[]` count promotes — PRD §3 d3).
- **Create a new topic folder:** only if no existing topic fits and the concept warrants its own MOC (≥3 related notes likely, or a concept the user references repeatedly — PRD §9 #2).
- **Protected notes (sub-note frozen-region rule):** within `vault/wiki/learning/cca-f/glossary.md` and the CCA-F D1–D5 domain notes, verbatim/task-statement prose is **FROZEN** regardless of `kind:`. A source requesting changes to frozen prose (e.g. a drop's "propagate upstream" directives) → **flag for human review in the digest report, never auto-apply**. Synthesis/framing prose in the same notes remains living and may be updated.
- **Non-markdown sources** (`.envelope.json` sidecars etc.) are provenance-only — never concept-pass targets, no source-summary note.

**Per-source note + concept pages are ADDITIVE.** The per-source note (`kind: source-summary`) is the provenance anchor; concept pages (`kind: concept`/`hub`) are the compounding layer citing it via wikilink. Small-source carve-out (below) is unchanged: fold into the relevant concept page's `sources[]`, no stub.

### 5. Write or merge the wiki note

**If creating new:** write to `vault/wiki/<topic>/<kebab-case-concept>.md` with this frontmatter:

```yaml
---
title: <human title>
tags: [<topic>, <optional sub-tag>]
summary: <≤200 char one-liner — this powers /vault-query's frontmatter grep>
sources:
  - raw: raw/_processed/YYYY-MM/<filename>
  - url: <source URL if applicable>
created: YYYY-MM-DD
updated: YYYY-MM-DD
status: seed
kind: concept | source-summary | entity | hub | implementation-example   # required-on-write — set it on EVERY note created or touched (PRD §3 d1)
---
```

`kind:` is **required-on-write**. New concept pages follow the existing concept-hub house style (e.g. `ai-agents/per-request-kernel-state-seeding.md`: Problem / Shape of the pattern / Design rules / When-it-fits / When-it-doesn't / Related — 7 sections, ~68 lines). Body is **synthesis + citations back to raw**. Paraphrase, extract patterns, cross-link with `[[wikilinks]]`. **Never paste source text verbatim.** If a direct quote is essential, mark it as a blockquote with attribution.

**Per-source note (`kind: source-summary`) is FROZEN:** it records what one source said; it **never gains new sources** (a new source gets its own note); `updated:` bumps only on supersession/archival; `status:` is pinned and promotion-ineligible. **Concept pages (`kind: concept`/`hub`) are LIVING:** current belief, revised on every reinforcing source.

**If updating existing:** Read the note first. Merge — do not blindly append. **Set `kind:` if absent** (classify legacy notes on touch). Update `updated:` to today. Append the new source to `sources[]` (concept pages only — never a `source-summary`). Promotion is handled in step 5.5, not here.

**Cross-link gating.** Add **EXTRACTED** links (the source explicitly names/connects the target) and confident **INFERRED** links (you deduced the relation but the target is named in source or vault); **SKIP AMBIGUOUS** (neither relation nor target explicit). Placement: first natural mention inline; else one entry under a parseable typed `## Related`:

```
- <type> [[target]] — <reason>
```

Type vocabulary: `extends | implements | contradicts | derived_from | uses | replaces | related_to`. (Fallback: if Phase B shows edge mis-typing, `related_to` becomes the default and explicit types are used only when obvious.)

**Index placement.** List per-source notes under a `## Source notes` subsection of the topic's `_index.md`; the main MOC list stays concept/hub-first. Cross-topic concepts live in ONE primary folder, cross-linked from the secondary topic's `_index.md` under a "Cross-topic" line via `[[../<topic>/<note>|Label]]` — never duplicate synthesis pages. (Naming: cca-f's existing `## Sources` is a *bibliography* — when the CCA-F chunk first touches that index, rename it `## Bibliography`; PRD §10 D-11.)

### 5.5 Lifecycle transitions
After all writes for the run, evaluate the promotion gates **once at end-of-run over the final state** (not incrementally — write order must not change outcomes). Cite the gate ids from PRD §3. **Eligibility:** only `kind: concept | hub` notes are promotion-eligible (PRD §3, amended 2026-06-11); `source-summary`/`entity`/`implementation-example` and kind-less notes never promote (an unclassified note becomes eligible when classified on touch).
- **seed → draft** (apply automatically when any gate passes): ≥2 distinct independent sources (d3) OR ≥2 incoming wikilinks (d4) OR human-asserted used-to-build (d5).
- **draft → evergreen** (apply ONLY on recorded human approval): ≥3 distinct independent sources AND ≥3 incoming wikilinks AND no `## Contradictions (unresolved)` block AND still-true review. A bare digest run never promotes to evergreen; `/vault-lint` check 11 surfaces candidates, the user approves, and the *next* run applies it.
- **Log every transition** with its triggering gate (step 9).

**Supersession authoring.** When a source replaces a prior note's claims: the old note gets `superseded_by: <note-name>` + `status: archived`. The superseding note must **carry forward — or explicitly list as dropped in the log line — every load-bearing claim** (recall-over-precision: no silent loss). Any status may be superseded. **Contradictions are preserved** (`## Open Questions` or `## Contradictions (unresolved)` sections), never auto-resolved (flag + preserve, per PRD §9 #1). Source-vs-concept divergence is expected evolution, not a contradiction; only concept-vs-concept conflicts are flagged.

### 6. Update `<topic>/_index.md`
Ensure the note is listed. Format each entry as:
```
- [[<note-filename>|<Title>]] — <one-line description>
```
If the note is new, add an entry. If updating, refresh the one-line description if the note's scope changed. **Per-source notes go under the `## Source notes` subsection** (create it if absent); concept/hub notes stay in the main MOC list.

### 7. Update `_master-index.md` (only if topics changed)
If a new topic folder was created, add a link under `## Topics`. If a topic was split or merged, update accordingly.

### 8. Move the source to `_processed/`
`git mv vault/raw/<file> vault/raw/_processed/<YYYY-MM>/<file>` (or plain `mv` if pre-commit). Create the month folder if it doesn't exist. **Never delete.**

### 9. Append to `vault/wiki/log.md`
**One block per run** ("run" = one `/vault-digest` invocation). Append under today's `## YYYY-MM-DD /vault-digest` header (create it if no entry exists yet for today); same-day runs append, each opening a time-stamped sub-bullet `- <ISO-time> run (chunk <id>)`. Each digested source gets a **fan-out bullet** that echoes the step-4.5 page-plan `{created/updated/skipped}` structure **identically** to the report's `## Fan-out` subsection:

```
## 2026-04-17 /vault-digest
- 14:23:10Z run (chunk c1)
- page-plan raw/foo.md → created: [wiki/rag-systems/chunking-strategies.md]; updated: [wiki/ai-agents/tool-use-patterns.md]; skipped: [vector-stores (nothing new)]; promotions: [tool-use-patterns seed→draft (d4: 2 inlinks)]; content_hash a1b2c3
- 14:23:30Z updated index wiki/rag-systems/_index.md
- 14:23:31Z updated index wiki/ai-agents/_index.md
- 14:23:45Z moved raw/foo.md → raw/_processed/2026-04/
```

Supersession and any dropped load-bearing claims (per step 5.5) are recorded explicitly in the fan-out bullet or an adjacent sub-bullet.

## Digest report

After all sources in the run are processed, write a summary to `vault/output/digests/YYYY-MM-DD-digest.md`:

```
---
title: Digest report — YYYY-MM-DD
generated: <ISO-8601>Z
---

# Digest — YYYY-MM-DD

## Processed (N sources)
- `raw/foo.md` → [[wiki/rag-systems/chunking-strategies]] (new)
- `raw/bar.md` → [[wiki/ai-agents/tool-use-patterns]] (updated; added URL source)

## Fan-out
Per source, the page-plan `{created/updated/skipped}` (echoed identically from step 4.5 and the log fan-out bullet), counts vs the ceiling of 5, and any deferred concepts:
- `raw/foo.md`: created [chunking-strategies]; updated [tool-use-patterns]; skipped [vector-stores (nothing new)] — 2/5 synthesis notes, 0 deferred.

## Lifecycle transitions
- `wiki/ai-agents/tool-use-patterns.md` — seed→draft (gate d4: 2 incoming wikilinks)
- _(draft→evergreen never applied here without recorded human approval)_

## New topics
_(none — or list if any created)_

## Open questions raised
- <any roadmap/open questions the sources raised that aren't resolved by the digest>

## Things flagged for human review
- <ambiguous destinations; potential concept-vs-concept contradictions; protected-prose change requests (frozen CCA-F D1–D5 / glossary); near-duplicate suspicions (D-6 trigger candidates)>
```

If nothing was digested (empty inbox or no eligible sources), say so in the report and skip writing if truly empty.

## Invariants to enforce

- Wiki notes are synthesis, not copies.
- Every new note has complete frontmatter (`title`, `tags`, `summary`, `sources`, `created`, `updated`, `status`) **plus `kind:`** (required-on-write, PRD §3 d1).
- Every touched note is referenced by its `<topic>/_index.md` before the digest completes (per-source notes via the `## Source notes` subsection count as referenced).
- Fan-out ceiling: ≤5 synthesis-bearing notes per source (indexes/hub-links excluded); over-plan defers in the report, never silently drops.
- `source-summary` notes are FROZEN (never gain new sources, promotion-ineligible); `concept`/`hub` are LIVING.
- A note with `superseded_by:` is `status: archived` and vice versa; the successor carries forward every load-bearing claim.
- Promotion gates evaluated once end-of-run; draft→evergreen never without recorded human approval.
- Protected prose (CCA-F glossary + D1–D5 task-statements) is flag-only, never auto-edited.
- Raw sources are **moved** to `_processed/YYYY-MM/`, never deleted (once, after all their pages are written + indexed).
- `log.md` gets exactly one block per run (date header + per-source fan-out bullets).
- `vault/output/` is write-only — do not read from it during ingest.

## Failure modes

- **Empty `raw/`** (after filtering out `_processed/`, `prior-art/`, etc.): report "nothing to digest" and exit cleanly.
- **Ambiguous destination** (source fits two topics equally, or fits none): write to the best guess but flag the source in the digest report's "Things flagged for human review" section. Do not block the run.
- **Potential contradiction with an existing note**: merge anyway but flag in the digest report for follow-up by `/vault-lint` or human review.
- **Source smaller than a note's worth** (e.g., a one-line tweet): add it to the most relevant existing note's `sources[]` with a brief inline reference rather than creating a stub note.
