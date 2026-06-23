# Changelog

## 2026-06-20 — [3.34.0]

### Added
- **Byte-heavy input doctrine — extract or bounce, never flood** (`agents/recon.md` Hard rules +
  `SKILL.md` "When NOT to use"). recon must inspect a large file before `Read`-ing it as bytes/images:
  text-layer PDFs → extract via `pdftotext` and work from the text; raster / no-text-layer / oversized
  PDFs → return a structured `validation` error + `coverage.gaps` ("needs main-thread vision Read, not
  an isolated leaf"), never page through as images. SKILL.md gains a matching coordinator-side
  "don't dispatch image/raster PDFs to recon" entry. Closes the gap that surgical-dispatch guidance
  (already present at SKILL.md:54 / recon.md:14) doesn't cover: byte-heavy *input*, not vague prompts.
- **Decision recorded:** recon stays a strict leaf — giving it `Agent`/`Task` to spawn an extraction
  sub-worker was explicitly rejected (the sub-worker's bytes flow back into recon's window, relocating
  the flooding rather than solving it).

**Source:** validated 2026-06-19 on "The Architect's Playbook.pdf" (recon read it as 2×13.6MB image
passes; 0 text layer — see project memory `feedback_image_pdf_no_isolated_worker.md`). Via `/self-improve`.

## 2026-06-11 — [3.26.0]

### Changed
- **Vault lens migrated from hand-copied ladder to pointer** (`references/vault.md`). The
  retrieval ladder is no longer re-encoded in the lens — the lens now reads and executes
  `~/code/obsidian-rag/.claude/commands/vault-query.md` (single source of truth) with
  role-bound overrides: skip the clarifying-question step (gaps instead), skip synthesis
  (envelope instead), skip the query-log append (recon stays strictly read-only — the new
  `vault-librarian` agent logs; recon deliberately doesn't). Unreadable command file →
  structured `errors` entry, never a from-memory reconstruction. STAY-INSIDE-THE-VAULT gains
  exactly one carve-out (the command file is procedure, not content). Kills the drift class
  confirmed 2026-06-11 (the copy lacked the `kind:` ranking + archived-tombstone rules, then
  got hand-patched again mid-migration).
- **Citations-first shortcut re-anchored by name** ("during the topic `_index.md` read") in
  `references/vault.md` and `SKILL.md` — the old "at ladder step 2" anchor would have
  mis-mapped to the command's step 2 (`_master-index.md`) under command-file numbering.

**Source:** CLAUDE.CHANGELOG.md [3.26.0]; plan `~/.claude-art/plans/design-a-new-deep-globe.md`.

## 2026-06-10 — [3.24.0]

### Added
- **Citations-first reuse protocol.** Vault sweeps whose findings will recur can now be persisted
  and consumed instead of re-derived:
  - `references/vault.md` (leaf lens) — citations-first shortcut at retrieval-ladder step 2:
    a `citations-*` companion note listed in the topic `_index.md` is a pre-synthesized claim set;
    spot-verify 1–2 excerpts, reuse, record `consumed [[citations-<need>]]` in `coverage.searched`,
    derive only the delta. Persistence explicitly excluded (leaf is read-only).
  - `SKILL.md` (coordinator guide) — new "Persist reusable citations" section: the MAIN session
    writes `wiki/<topic>/citations-<need>.md` (vault frontmatter + `source-op` + `consumed-by`),
    links it from `_index.md`, appends the vault `log.md` digest block; reuse appends to
    `consumed-by` and refreshes in place. First instance:
    `obsidian-rag/vault/wiki/learning/cca-f/citations-subagent-dispatch.md`.

**Source:** CLAUDE.CHANGELOG.md [3.24.0]; plan `~/.claude-art/plans/i-want-to-make-jiggly-manatee.md`.

## 2026-06-04 — [3.10.9]

### Changed
- **Hardened the `web` lens context-mode fetch path against shared-store cross-bleed + rate limits**
  (`references/web-fetch-fallbacks.md`). Live [3.10.8] validation (a 6-dispatch re-verification fan-out)
  surfaced two edges: (1) the context-mode store is SHARED across concurrent recons, so an unscoped
  `ctx_search` returned sibling dispatches' indexed pages (wrong-tool facts); (2) `ctx_search` is
  rate-limited (~8 calls/60s, counted session-wide). The fallback reference now mandates a UNIQUE
  self-identifying `source` label per `ctx_fetch_and_index` request, ALWAYS passing `source:` to
  `ctx_search`, batching all questions into one `queries:[]` call, and a read-only `gh api`/`curl`
  fallback (with a record-the-gap-don't-fabricate caveat) when rate-guarded. Stays in the on-demand
  fallback reference, preserving the [3.10.8] universality / progressive-disclosure split.

**Source:** CLAUDE.CHANGELOG.md [3.10.9].

## 2026-06-04 — [3.10.8]

### Changed
- **Made the `web` lens fetch guidance host-agnostic + progressively disclosed.** [3.10.7] baked
  context-mode specifics into the always-loaded `web` lens ("On the user's hosts…"), which is noise on
  non-context-mode hosts and against the skill's progressive-disclosure design. The lens
  (`references/web.md`) now states a generic conditional — fetch with `WebFetch`; if it's
  blocked/redirected (some hosts gate fetch behind a proxy, e.g. context-mode), read the fallbacks
  reference — and the host-specific `ctx_fetch_and_index` → `ctx_search` recipe moved out.

### Added
- `references/web-fetch-fallbacks.md` — host-specific fetch fallbacks (context-mode recipe today,
  structured to add more), Read on demand ONLY when a fetch is actually blocked. The frontmatter tool
  grant from [3.10.7] is retained (an unavailable MCP tool is simply not offered to the leaf).

**Source:** CLAUDE.CHANGELOG.md [3.10.8].

## 2026-06-04 — [3.10.7]

### Changed
- **recon now fetches through context-mode instead of degrading to snippets.** Granted recon the
  context-mode MCP fetch tools in frontmatter (`agents/recon.md`: `tools:` += `mcp__plugin_context-mode_context-mode__ctx_fetch_and_index`,
  `mcp__plugin_context-mode_context-mode__ctx_search`) — a dispatched leaf can't `ToolSearch` them in, so
  without the grant the `web` lens couldn't reach primary sources on context-mode hosts. Updated the `web`
  lens (`references/web.md`): the Gather heading + a new first bullet route a context-mode `WebFetch`
  redirect to `ctx_fetch_and_index` → `ctx_search` (not a real block), and the `## Errors` section now treats
  the redirect as a "use ctx_fetch_and_index" signal — WebSearch-snippet fallback only after BOTH WebFetch
  and the context-mode tools fail/are absent, with the degradation recorded in `coverage.gaps`.

**Source:** CLAUDE.CHANGELOG.md [3.10.7].

## 2026-06-04 — [3.10.6]

### Added
- **Deterministic read-only enforcement** (`hooks/recon-readonly-guard.sh`, faithful CCA-F D1.4). A
  PreToolUse `Bash` hook gates **recon only** (via the `agent_type=="recon"` stdin field — verified:
  main-thread `agent_type:null` vs recon dispatch `"recon"`) and denies mutating commands (file
  mutation, mutating git, `sed -i`, installs, `kill`, exec wrappers, file-writing redirects) while
  allowing read-only inspection. Coexists with the `rtk` Bash hook (parallel run; `deny` beats `allow`).
  58/58 adversarial offline cases + live deny-honored + `/recon-sweep` allow-path regression all green.
  Read-only previously rested on a prose rule only.

### Changed
- **Search guidance settled against verified facts** (`agents/recon.md` hard rule + `code`/`files`/`vault`
  lenses): this CLI build surfaces no native `Grep`/`Glob` tool (transcript-confirmed: a dispatched recon
  emitted zero Grep/Glob calls), and bare `rg '<pat>' <dir>/` is RTK-rewritten to `grep` (`exit 2: Is a
  directory`). New rule: Bash-primary; `Grep`/`Glob` only-if-granted; `rtk proxy rg` recovery on RTK
  hosts (not clean hosts); confirm a zero result with `Read`. (Supersedes the `[3.10.2]` flip, now verified.)

**Source:** CLAUDE.CHANGELOG.md [3.10.6]; plan `~/.claude-pc/plans/enumerated-petting-piglet.md` (OPEN items A+B).

## 2026-06-04

### Changed
- Hardening from a complex self-audit stress test (recon auditing its own files). Search guidance
  flipped to Bash `rg` + explicit path as the reliable primary (Grep tool may not be granted to a
  dispatched subagent); `recon-sweep.mjs` got a robust dedup key, accurate `rounds_run`, gap-as-question
  wrapping, and a documented un-lensed synthesis step; reworded the envelope-path "symlink" claim;
  clarified the two distinct dispatch APIs.

- Fixed `recon-sweep.mjs` args parsing: a host-stringified `{question,mode,maxRounds}` blob was being
  swallowed into the question (mode/maxRounds ignored); now defensively JSON-parsed. Validated by a
  live `/recon-sweep` run.

- Bounded `recon-sweep` refinement cost (default `maxRounds` 3→2, refine width 5→2, hard cap of 8 recon
  dispatches). Validated: the same query that took 15 agents/497k tok now runs in 7/193k. Gather unchanged.

- Added a `depth` dial (`quick`/`normal`/`deep`) to `recon-sweep.mjs` — scales rounds/width/cap to the
  research need (default `normal`; `deep` restores deep-research reach). Quality-checked via a
  normalized claim-diff: lean-default loses no substance on bounded-answer queries; `deep` preserves reach.

- Hardened the vault lens with a **STAY-INSIDE-THE-VAULT** invariant (no out-of-vault reads, no
  `vault/output/`, even on a coverage-gap follow-up) — a deep refine round had drifted into `~/.claude/`
  + `vault/output/`.

**Source:** CLAUDE.CHANGELOG.md [3.10.1]–[3.10.5].

## 2026-06-03

### Added
- Initial version. `recon` — a read-only structured-research subagent + router skill.
  - **Worker:** `agents/recon.md` — single-shot read-only leaf; routes to one of 6 lenses on demand,
    gathers, runs a claim-support self-check, and returns one citation-carrying envelope.
  - **Lenses** (`references/{code,files,web,research,vault,git}.md`) — self-contained, loaded on
    demand via the agent's lens-index table.
  - **Envelope** (`references/output-envelope.md`) — the shared output contract: claims + sources +
    confidence + a first-class coverage ledger + structured errors. Identical across lenses so
    results chain without reshaping.
  - **This SKILL.md** — coordinator's guide: dispatch shape + the fan-out / coverage-gap refinement
    pattern (the main session is the orchestrator; recon is a leaf).
  - Companion scripted coordinator: `commands/recon-sweep.md` + `recon-sweep.mjs`.
- Design grounded in CCA-F D1/D5 (coordinator-subagent, structured handoffs, provenance,
  least-privilege) × Anthropic multi-agent-research-system × Agent-Skills progressive disclosure.
  Survived a 3-verifier structured alignment pass (2 over-reaches + a packaging-location error caught
  and corrected pre-build). Not yet validated in-loop — smoke-test per the plan's verification list.

**Source:** plan `~/.claude-pc/plans/enumerated-petting-piglet.md`.
