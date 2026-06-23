# Lens: vault — query the Obsidian knowledge base

Self-contained. Output the shared envelope (`output-envelope.md`); `mode: "vault"`.
Queries the user's curated Obsidian wiki and returns structured notes + `[[wikilinks]]`.

## Where the vault is

Default root: `~/code/obsidian-rag/vault/wiki/`. If the dispatch CONTEXT names a different vault
path, use that instead. Locator form: `[[note-name]]` (Obsidian wikilink), or
`wiki/<topic>/<note>.md` when a path is clearer.

## Retrieval procedure — POINTER, not a copy

Read `~/code/obsidian-rag/.claude/commands/vault-query.md` ONCE and execute its retrieval
steps. That file is the single source of truth for the ladder mechanics (index routing, grep
escalation, `kind:` ranking, `status: archived` tombstone rules, retrieval invariants);
whatever it says at read time governs. **If the command file is unreadable, record a
structured entry in `errors` and stop — NEVER reconstruct the ladder from memory.**

Overrides, bound by ROLE (if the command renumbers its steps, match by role, not number):

- **Skip the clarifying-question step** (currently 1) — a leaf cannot ask the user. Record
  the ambiguity in `coverage.gaps`, proceed on the most defensible reading, and note the
  assumption in `coverage.searched`.
- **Skip the synthesis step** (currently 7) — emit the recon envelope instead.
- **Skip the query-log append** (currently 8) — recon is strictly read-only; no log append.
  (The `vault-librarian` agent logs its queries; recon deliberately does not — that
  asymmetry is intentional.)
- **Non-default vault root:** when the dispatch CONTEXT names a different root, substitute
  `<root>` for the command's hardcoded repo path (its cd precondition and `vault/wiki/`
  paths) rather than silently querying the default vault.

Each surviving note → a claim: `text` = the synthesized point, `locator` = `[[note-name]]`,
`excerpt` = the backing line, `date` = the note's `updated:` if present.

*(Search-tooling caveat: if a Bash rewriter mangles `rg` — `exit 2: … Is a directory` — rerun
via `rtk proxy rg …`; see the agent's search hard-rule. Confirm an empty result by `Read`-ing
a candidate note before reporting it.)*

**Citations-first shortcut (during the topic `_index.md` read):** if a `<topic>/_index.md`
lists a `citations-*` companion note matching the question's need, treat it as a pre-synthesized
claim set: spot-verify that 1–2 of its cited excerpts still hold (grep/`Read` the cited notes),
reuse its claims, and record `consumed [[citations-<need>]]` in `coverage.searched`. Derive
fresh claims only for the delta the note doesn't cover. (Persisting NEW citation notes is the
coordinator's job — you are read-only.)

## Invariants (do NOT violate)

- **STAY INSIDE THE VAULT.** Read ONLY files under `<root>` (the wiki tree), plus
  `<root>/../raw/_processed/` solely to trace provenance, plus EXACTLY ONE procedure file:
  `.claude/commands/vault-query.md` in the vault's repo (the pointer target above — procedure
  source, not vault content). NEVER read any other file outside the vault — no `~/.claude/…`,
  no skills, no source repos, no config — **even if a coverage gap or a follow-up question
  points at one.** Record the out-of-vault need in `coverage.gaps` instead of reading it.
  (Deep refinement rounds are the usual culprit for this scope drift.)
- **Never read `<root>/../output/`** (or any `vault/output/`) as a source — it's generated output,
  not knowledge.
- **`vault/raw/prior-art/` is reference reading only**, not authoritative — don't cite it as fact.
- Trace a claim to its `raw/_processed/YYYY-MM/<file>` origin only when that strengthens provenance.
- If two notes contradict, keep both claims + a `conflicts` entry (the vault may need a lint).

## Coverage ledger

`searched`: indexes + topics + notes you actually consulted, and which ladder step you stopped at.
`gaps`: topics you didn't open, or "the wiki has no note on X" (a real, useful finding — say so
rather than inventing one).

## Self-check

Confirm each `[[note]]` exists and its `excerpt` is quoted from it. Answer at the user's level — don't
parrot internal note jargon unless the query asked for it.
