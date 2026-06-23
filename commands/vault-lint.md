---
description: Audit wiki health — orphans, stale notes, broken links, contradictions. Read-only; reports issues, never fixes.
---

# /vault-lint

Phrases this command handles: "audit my wiki", "check wiki health", "find orphans", "detect contradictions", "wiki lint", "find stale notes", "drift check", "wiki sanity check", "lint the vault".

The lint op of the three-op Agentic Wiki pattern — the drift-prevention mechanism. **Read-only.** Lint reports issues; the user or a follow-up `/vault-digest` resolves them.

Reference: `PRD.md` §4.4, `vault/wiki/AGENTS.md` for invariants.

## Verbosity stance — recall over precision

**Prefer false positives over false negatives.** Lint reports are an investigation surface, not a final verdict. Flag candidates and let the user dismiss; missing an issue lets the vault rot silently. When uncertain whether an observation rises to a finding, include it with a low-confidence tag rather than dropping it. The user's review is the final filter; the lint's job is to surface everything plausibly worth a look. Source: 2026-05-01 user feedback during a vault-lint run — *"its fine if theres more investigation. thats what the report is for. im more worried about MISSING issues than oversating."*

## Preconditions

1. **Change working directory to `/Users/lucachitayat/code/obsidian-rag`.** All paths below are relative to that directory. This command works from any cwd as long as you cd first.
2. Confirm `vault/wiki/` exists.
3. Confirm `vault/output/reports/` exists (create if missing).

## The 13 checks

All checks are **flag-only** (recall over precision); lint never fixes or auto-acts. Checks 10–13 read the lifecycle fields defined in PRD §3 (`kind:`, `superseded_by:`, `status: archived`) and treat absence of those fields as unknown-and-skip (PRD §3 d1 optional-on-read) — so they are inert on the current corpus (0 notes carry `kind: concept`, `superseded_by:`, or `status: archived` as of 2026-06-11).

### 1. Orphans
Files under `vault/wiki/` (excluding `_index.md`, `_master-index.md`, `log.md`, `AGENTS.md`) that are not referenced by any `_index.md` via wikilink. Violates the PRD §2 invariant "every file under `wiki/` is referenced by at least one `_index.md`".

**Amendment (lifecycle):** a note with `status: archived` **and** a valid `superseded_by:` target is an **intentional tombstone, not an orphan** — exclude it. Notes listed under a `## Source notes` subsection of an `_index.md` count as index-referenced. Implement both as **set-subtraction only** — do not widen the orphan window.

### 2. Broken wikilinks
Any `[[name]]` (or `[[name|alias]]`) pointing to a note that doesn't exist under `vault/wiki/`. Report source note + dead target.

### 3. Missing required frontmatter
Notes under `vault/wiki/` (excluding index files and `AGENTS.md` house-rules docs) missing any of: `title`, `tags`, `sources`, `created`, `updated`, `status`. Hard failure.

### 4. Missing `summary` field (soft warning)
Notes missing the `summary:` one-liner. `summary` powers `/vault-query`'s step-4 frontmatter grep; without it, notes are harder to retrieve.

### 5. Stale content
For every note with `sources[].raw`, compare the `mtime` of `raw/_processed/YYYY-MM/<source>` against the note's `updated:` frontmatter. If `source_mtime > updated`, the wiki page is stale.

### 6. Contradictions (heuristic)
Notes on overlapping topics whose claims appear to conflict. **Heuristic only** — flag candidates for human review; do not declare contradictions with certainty. Cite both notes and the conflicting passages.

### 7. Index consistency
For every `<topic>/_index.md`: does it wikilink every `.md` file in the folder (excluding itself)? Conversely, does it link to files that don't exist? Same two-way check for `_master-index.md` vs. the list of topic folders under `vault/wiki/`.

### 8. Stale seeds
Notes with `status: seed` and `created:` more than 60 days ago. Candidates for promotion to `draft`/`evergreen` or archival.

**Amendment (lifecycle):** exclude `status: archived` notes (a tombstone is not a stale seed). Implement as **set-subtraction only** — do not widen the 60-day window.

### 9. Unresolved sources
For every note, verify every `sources[].raw` path still resolves on disk. A missing source means the audit trail is broken.

### 10. Supersession integrity
For notes carrying `superseded_by:` (PRD §3): the target note **exists**; there are **no cycles** (A→B→A); **no chains** (A→B→C → flag for flattening); and `superseded_by:` ⟺ `status: archived` **consistency in both directions** (a `superseded_by:` without `archived`, or an `archived` without `superseded_by:`, is a flag). Inert when no note carries `superseded_by:`.

### 11. Promotion candidates (informational)
Notes that **meet a promotion gate but have not been promoted** (PRD §3 gates). Includes:
- seed→draft candidates: ≥2 distinct independent sources (d3) OR ≥2 incoming wikilinks (d4) OR human-asserted used-to-build (d5).
- the **evergreen human-approval queue**: draft notes meeting ≥3 sources AND ≥3 inlinks AND no `## Contradictions (unresolved)` block. Surfacing here is the gate by which the user approves a draft→evergreen transition that the next `/vault-digest` run applies.

**Eligibility (PRD §3, amended 2026-06-11):** only `kind: concept | hub` notes are candidates. `source-summary`/`entity`/`implementation-example` notes and notes with no `kind:` are not surfaced here — kind-less notes go to the companion informational row below instead (they become eligible when a digest classifies them on touch).

### 12. Concept health — starvation
`kind: concept` notes with exactly **1 source** and age **>60d** → flag as "possibly-failed concept" (created but never reinforced). Inert when no note carries `kind: concept`.

### 13. Concept obesity — split candidate
`kind: concept` notes exceeding **~10 sections** or **~200 lines** → flag for **human split** (guards Matuschak atomicity against the rich-get-richer promotion gates; the healthiest live hub is 7 sections / ~68 lines). Inert when no note carries `kind: concept`. Flag-only — lint never auto-demotes or auto-splits (PRD §10 D-9).

### Informational flag — status-less notes
Notes with **no `status:` field** (read as `seed` per PRD §3 d-status). Informational only; no backfill sweep. Note that the lint-exempt build assets under `projects/pc2026-proj-1*/skill-templates/` (skipped per the invariants below) are NOT counted here.

### Informational flag — unclassified notes (no `kind:`)
Notes with **no `kind:` field** (promotion-ineligible until classified — PRD §3 eligibility, amended 2026-06-11). Informational only; no automatic backfill (classify-on-touch is the default path; a deliberate user-ratified classification pass may clear the list wholesale). Same build-asset exemptions as the status-less flag.

## Output — lint report

Write to `vault/output/reports/lint-YYYY-MM-DD.md`:

```
---
title: Wiki lint report — YYYY-MM-DD
generated: <ISO-8601>Z
---

# Wiki lint report — YYYY-MM-DD

## Summary
- Orphans: <count>
- Broken wikilinks: <count>
- Missing frontmatter: <count>
- Missing summary (soft): <count>
- Stale content: <count>
- Contradictions (heuristic): <count>
- Index inconsistencies: <count>
- Stale seeds: <count>
- Unresolved sources: <count>
- Supersession issues: <count>
- Promotion candidates: <count>
- Concept health (starvation): <count>
- Concept obesity (split candidates): <count>
- Status-less notes (informational): <count>
- Unclassified notes (no `kind:`, informational): <count>

## Details

### Orphans (N)
- `wiki/<topic>/<note>.md` — not linked from any `_index.md`

### Broken wikilinks (N)
- `wiki/<topic>/<src>.md` → `[[dead-target]]` (target not found)

### Missing frontmatter (N)
- `wiki/<topic>/<note>.md` — missing: `summary`, `status`

### Stale content (N)
- `wiki/<topic>/<note>.md` (updated: 2026-03-01) ← `raw/_processed/2026-04/<src>.md` (mtime: 2026-04-12)

### Contradictions — heuristic (N)
- `wiki/<topic-a>/<note-x>.md` vs `wiki/<topic-b>/<note-y>.md` — claims X says A; claims Y says not-A.

### Index inconsistencies (N)
- `wiki/<topic>/_index.md` missing link to `<note>.md`
- `wiki/_master-index.md` links to `<missing-topic>/_index.md` (folder not found)

### Stale seeds (N)
- `wiki/<topic>/<note>.md` (created: 2025-12-14, still seed) — promote or archive?

### Unresolved sources (N)
- `wiki/<topic>/<note>.md` sources[0] raw: `raw/_processed/2026-01/<gone>.md` (missing)

### Supersession issues (N)
- `wiki/<topic>/<note>.md` — `superseded_by: <target>` but target not found / cycle / chain / `status` mismatch

### Promotion candidates (N)
- `wiki/<topic>/<note>.md` (status: seed) — meets seed→draft gate (d3: 2 sources) but not promoted
- `wiki/<topic>/<note>.md` (status: draft) — evergreen-eligible (3 sources, 3 inlinks, no contradictions) — **awaiting human approval**

### Concept health — starvation (N)
- `wiki/<topic>/<concept>.md` (kind: concept, 1 source, created 2026-01-02) — possibly-failed concept

### Concept obesity — split candidates (N)
- `wiki/<topic>/<concept>.md` (kind: concept, 14 sections / 240 lines) — flag for human split

### Status-less notes — informational (N)
- `wiki/<topic>/<note>.md` — no `status:` field (read as seed)

### Unclassified notes — informational (N)
- `wiki/<topic>/<note>.md` — no `kind:` field (promotion-ineligible until classified on touch)

## Suggested remediation
- <high-level next steps: "run /vault-digest on raw X, Y to refresh stale notes"; "add _index.md entries for orphans A, B"; "human review of potential contradiction between P and Q">
```

If all checks pass, still emit the report with zero counts. It's the audit trail.

## Log entry

Append to `vault/wiki/log.md` under today's `## YYYY-MM-DD /vault-lint` header:

```
## 2026-04-17 /vault-lint
- 09:15:32Z lint run complete
- 09:15:32Z issues: orphans=0 broken_links=2 missing_frontmatter=0 missing_summary=3 stale=1 contradictions=0 index_inconsistencies=0 stale_seeds=1 unresolved_sources=0 supersession_issues=0 promotion_candidates=0 concept_starvation=0 concept_obesity=0 status_less=0 kindless=0
- 09:15:33Z report: output/reports/lint-2026-04-17.md
```

## Invariants to respect

- **Read-only.** Do not modify any wiki note, `_index.md`, or raw file. Only writes allowed: the lint report and the log entry.
- Skip `vault/raw/prior-art/` — not authoritative content.
- Skip `vault/raw/_processed/.gitkeep` and other infrastructure files.
- Skip `vault/wiki/projects/pc2026-proj-1-jira/skill-templates/` — executable build assets (portable starter skill copies + ticket templates + porting/audit docs), intentionally NOT synthesis notes. They have no note-frontmatter and are referenced from that project's `_index.md`; exempt them from orphan, frontmatter, summary, and index-consistency checks. (Same rationale as the `raw/prior-art/` skip.)
- Skip `vault/wiki/projects/pc2026-proj-1/skill-templates/` — executable build assets (portable starter skill copies + porting/audit docs), intentionally NOT synthesis notes. They have no note-frontmatter and are referenced from that project's `_index.md`; exempt them from orphan, frontmatter, summary, and index-consistency checks. (Same rationale as the `raw/prior-art/` skip.)

## Failure modes

- **Empty wiki** (bootstrap state — only `_index.md` stubs exist, no notes): emit a zero-count report. "Wiki has no notes yet — no drift possible. Run `/vault-digest` to populate." Still writes the log entry so the run is tracked.
- **Missing `updated:` frontmatter** on a note: treated as a missing-frontmatter failure (check 3), not stale.
- **Date arithmetic**: use ISO-8601 string comparison for dates; for `mtime` use the filesystem's reported time in UTC.
- **Large wiki performance**: Phase 1 assumes ~dozens to low hundreds of notes. If a run starts taking minutes, the FTS5 sidecar (Phase 3) is the escalation path.
