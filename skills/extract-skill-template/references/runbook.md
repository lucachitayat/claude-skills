# extract-skill-template — runbook

The detailed procedure behind `SKILL.md`. Phases: GROUND → FORMULATE → CONVERGE → VERIFY → SHIP.
All scratch work happens under a temp dir (e.g. `/tmp/eskt-<skill>/`); nothing touches the vault until SHIP.

## 0. Resolve inputs

- Resolve the source skill path. `TAM-*` skills are symlinks → resolve to the canonical
  `Kubical/AutoMiner/.codex/skills/<name>/`. Extract from the real source, not the symlink.
- Resolve `--codename` (e.g. `PC2026-Proj-1`) → slug for the library path (`pc2026-proj-1`).
- Capture provenance now: `git -C <source-repo> rev-parse HEAD` and the skill's repo-relative path.

## 1. GROUND (subagent)

Dispatch the GROUND prompt (`subagent-prompts.md`) as a `recon` subagent (Explore fallback). It returns:
- **Surface inventory**, each entry classified `token | logic | prose-assumption`, with `file:line`.
- **Cross-skill handoff manifest** — every `/use-*` / `/TAM-*` reference and where.
- **Coverage ledger** — files scanned, per-category counts, explicit "no instance-specifics in X".

Main-thread spot-check the inventory against the source (don't trust the summary blind): open the 2-3
highest-risk files and confirm the classification, per the verify-the-artifact discipline.

**GROUND runs every extraction, against live code** — even when a handoff pastes prior findings, those are
a hypothesis to refresh, never a substitute. Persist the envelope to **`<scratch-kit>/GROUND-LEDGER.md`**
(classification + counts + handoff manifest + coverage ledger); `verify-kit.sh` fails ship mode without it.
The `token` class **must** capture all brand/org/product names (purecars, obelisk, kubical, autominer, tam,
…) and all instance paths/namespaces — these are caught by the denylist; the `logic`/`prose` surface is
caught by **nothing but this step**.

## 2. FORMULATE (subagent)

Dispatch the FORMULATE prompt with the GROUND inventory. It writes to the scratch kit:
- `starter/<skill>/` — a copy of the source with: `token` surface → named `{{PLACEHOLDER}}`;
  `logic`/`prose-assumption` surface → a `{{PORTING_NOTE: ...}}` marker **plus** a PORTING entry. Never
  blind-substitute logic (a `=~ -yaml$` deploy-gate test has no token to swap — flag it).
- `.env.example` (var **names** only) + `.gitignore`. Never copy a real `.env`.
- `PORTING.md` from `porting-template.md`, filled: one block per placeholder (discovery command +
  reference value + target files), a **Behavioral assumptions to re-derive** section for logic/prose
  items, and mandatory **Caveats** + **Provenance/honesty** sections.
- `templates/` — sanitized examples if the source has them.

**Abort condition**: if the kit would have 0 placeholders AND 0 scripts, stop — "no extractable generic
core; reclassify or skip this skill" (don't ship a vacuous kit).

## 3. CONVERGE (human gate)

Present to the user, for sign-off on *completeness*:
1. **Denylist-residual report** — run the denylist scan now and show every hit still in `starter/`
   (these are either to-be-placeholdered or to-be-waived-with-reason).
2. **Coverage ledger** from GROUND — what was scanned, per-category counts.
3. **Handoff decisions** — for each cross-skill reference: inline it, stub it as `{{HANDOFF:<skill>}}`
   with a PORTING note, or declare a multi-skill bundle (deferred to the bundle feature).
4. Proposed placeholder names + codename.

The point of this gate is to surface what GROUND *missed* (false negatives), not just confirm what it
found. Iterate FORMULATE until the residual report is clean-or-waived.

## 4. VERIFY (fail-closed)

```
bash ~/.claude/skills/extract-skill-template/references/verify-kit.sh --kit /tmp/eskt-<skill> [--smoke]
```
Non-zero exit blocks SHIP. Checks: unfilled `{{`; positive denylist scan; placeholder↔PORTING
reconciliation; inline-secret scan + `.env` hard-fail; `bash -n`/`py_compile` syntax gate; PORTING has
Caveats+Provenance; dangling-handoff warnings. Broad denylist patterns (domain words, base64) can
false-positive, and some hits are genuine KEEPs (e.g. a global SDK GUID identical for every org). For each
such hit, add an ERE line to a kit-local **`.verify-waivers`** (`<kit>/.verify-waivers`, auto-detected by
the harness; or pass `--waivers <path>`) AND record the matching reason in `AUDIT-MANIFEST.md`. Waived hits
render as `WAIVED` warnings, not failures, so the kit can reach `0 failed` — but a real leak on any other
line still FAILs. Never silence the gate globally (don't gut the shared denylist for one kit's false-positive).

## 5. SHIP (skipped under `--dry-run`)

Preconditions (abort on failure):
- If `--keep-verbatim`: `gh repo view --json isPrivate` → must be `true`; and no Obsidian Sync config
  present in the vault. Otherwise refuse to write `verbatim/`.
- Vault tree may be dirty — never `git add -A`. Build the exact path list (kit dir + `wiki/log.md` +
  the kit `_index.md` + any `_index.md` you touched) and `git add` only those.

Then:
1. Move the scratch kit into `<vault>/wiki/projects/<codename-slug>/skill-templates/<skill>/`.
2. Write `AUDIT-MANIFEST.md` from `audit-manifest-template.md`: files scanned, denylist version +
   `sha256` (compute it now), per-pattern hit counts (0 or waived+reason), placeholder inventory, the
   GROUND↔starter reconciliation table, provenance block (from step 0), per-file `sha256`, sign-off.
3. Create/update the kit `_index.md` (declare the tree `/vault-lint`-skipped — code, not notes).
4. Append a block to `wiki/log.md` (append-only audit).
5. Path-scoped `git add` + commit in the vault repo. Then route the changelog note through
   `/self-improve` so the skill/kit creation is logged in `CLAUDE.CHANGELOG.md`.

## Notes

- The skill lives global in `~/.claude/skills/`; kit outputs live in the vault repo
  (`~/code/obsidian-rag`). These are separate repos → separate commits, never bundled into an Obelisk PR.
- Always produce a discovery summary before committing and pause for user OK.
