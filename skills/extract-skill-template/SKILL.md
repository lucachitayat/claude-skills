---
name: extract-skill-template
description: Extract a project-specific Claude Code skill into an anonymized, portable template kit in the vault. Use when genericizing a skill, building a portable starter+PORTING kit, capturing a reusable pattern/script for a future project, or porting a skill to a new org/instance. Runs a subagent flow (ground→formulate→converge→verify→ship) with a fail-closed denylist leak-scan. Skip for authoring a brand-new skill (use /scaffold or /1337-cc-creator) or editing instructions (use /self-improve).
version: 2026-06-05
allowed-tools: Read, Write, Edit, Glob, Grep, Task, Bash(bash ~/.claude/skills/extract-skill-template/references/*), Bash(git *), Bash(gh *), Bash(grep *), Bash(find *), Bash(sha256sum *), Bash(shasum *)
---

# extract-skill-template

Turn a project-specific skill (full of org identifiers — board IDs, custom-field IDs,
`{prefix}-pck8s` names, `*.atlassian.net`, domain maps) into a **portable, anonymized kit** stored in
the vault, so its reusable pattern + scripts can be ported to a future project. Built on the proven
`pc2026-proj-1-jira/skill-template/` precedent, hardened so under-anonymization can't silently ship.

## Invocation

```
/extract-skill-template <skill-name|path> [--codename <NAME>] [--keep-verbatim] [--dry-run]
```

- `--codename` — project anonymization codename (e.g. `PC2026-Proj-1`). Defaults from the codename
  registry once it exists; for now, required for a new project.
- `--keep-verbatim` — also store a frozen private copy (OFF by default; see Safety).
- `--dry-run` — run GROUND→VERIFY and emit the reports, **halt before SHIP** (no vault writes/commits).

## When to use / skip

- **Use** to genericize an existing, mature skill into a reusable template; to re-port a kit to a new
  instance; to capture a script-bearing skill for cross-project reuse.
- **Skip** for authoring a *new* skill from scratch (`/scaffold`, `/1337-cc-creator`), editing
  instruction files (`/self-improve`), or a skill with no separable generic core (the flow aborts on these).

## The flow (subagent-driven)

> **GROUND is mandatory and runs EVERY extraction, against LIVE code.** Prior-session findings
> (including any pasted into a handoff) are a *starting hypothesis to refresh* — never a substitute,
> and a handoff CANNOT license skipping recon. This is non-negotiable because the `logic`/`prose-assumption`
> surface is caught by **nothing but GROUND** — the denylist scan in VERIFY covers *token* leaks only.
> GROUND writes `GROUND-LEDGER.md`; **VERIFY fails (→ SHIP blocked) if that ledger is absent**, so the
> step is structurally un-skippable, not merely recommended.

Five phases. Detailed procedure + the exact subagent prompts live in `references/runbook.md` and
`references/subagent-prompts.md`. Summary:

1. **GROUND** (`recon` subagent; Explore fallback) — inventory the source skill's files and enumerate
   its instance-specific surface, **classified `token | logic | prose-assumption`**. `token` = string-
   substitutable. `logic` = an assumption encoded in code (e.g. a `name =~ -yaml$` deploy-gate test) —
   *not* substitutable. `prose-assumption` = org lore in SKILL.md/README. The `token` class **must
   include all brand/org/product names** (e.g. `purecars`, `obelisk`, `kubical`, `autominer`, `tam`) AND
   all **instance-specific paths/namespaces** (repo-relative dirs, `Company.Product.*` namespaces,
   hardcoded log/config paths) — every one becomes a `{{PLACEHOLDER}}` or a generic path in FORMULATE.
   Write the findings to **`GROUND-LEDGER.md`** at the kit root (classification + per-category counts +
   files scanned + cross-skill `/use-*` handoff manifest) — VERIFY requires this artifact.
2. **FORMULATE** (transform subagent) — into a scratch dir: `starter/<skill>/` with `token` surface →
   `{{PLACEHOLDER}}` and `logic`/`prose-assumption` surface → a `{{PORTING_NOTE}}` + a PORTING
   "behavioral assumptions to re-derive" entry (never a blind substitution); `.env.example` (var names
   only); `PORTING.md` from `references/porting-template.md` (must include **Caveats** + **Provenance**).
   **Anonymize all brand/org/product names and instance-specific paths**: replace `purecars` / `obelisk`
   / `kubical` / `autominer` / `tam` (and any org names) with `{{PROJECT_CODENAME}}` or a neutral term;
   replace repo-relative paths and `Company.Product.*` namespaces with **generic paths** (e.g.
   `Kubical/AutoMiner/PureCars.AutoMiner.Tests/` → `{{REPO_ROOT}}/<module>/<project>.Tests/`). No real
   brand token or instance path may survive in `starter/`. **Abort** if placeholder-count == 0 AND
   script-count == 0 (no extractable core → reclassify/skip).
3. **CONVERGE** (human gate) — present the **denylist-residual report**, the **coverage ledger**, and
   **handoff decisions** (inline / stub `{{HANDOFF:...}}` / declare a bundle). Sign off on *completeness*,
   not just correctness — the gate must surface what GROUND may have *missed*, not only what it found.
4. **VERIFY** (fail-closed) — run the harness:
   ```
   bash ~/.claude/skills/extract-skill-template/references/verify-kit.sh --kit <scratch-kit>
   ```
   It enforces (ship mode): **`GROUND-LEDGER.md` present** (recon ran this extraction — SHIP-blocking if
   absent); placeholder *presence* is expected (a starter is a template — the "no unfilled `{{`" check is
   port-time only, via `--port`); **positive denylist scan** (`references/denylist.txt`) empty;
   placeholder↔PORTING reconciliation (no orphans); inline-secret scan over `starter/`+`verbatim/` +
   `.env` hard-fail; `bash -n`/`py_compile` syntax gate; PORTING has Caveats+Provenance; dangling-handoff
   warnings. **The denylist scan catches *token* leaks only** — `logic`/`prose-assumption` mis-genericization
   is invisible to it and caught solely by GROUND, which is why the ledger gate exists. Genuine KEEPs and
   broad false-positives (a global SDK GUID identical for every org; brand-substring matches like "devops"
   in "Azure DevOps") go in a kit-local **`.verify-waivers`** file (one ERE per line) — the harness renders
   matches as `WAIVED` (warning) not `FAILED`, so a correctly-anonymized kit reaches `0 failed` and the gate
   stays meaningful. Every waiver MUST have a matching reason in `AUDIT-MANIFEST.md`. A *real* leak on any
   other line still FAILs.
5. **SHIP** (skipped under `--dry-run`) — preconditions then write:
   - **Privacy precondition** before any `verbatim/`: `gh repo view --json isPrivate` is `true` (and no
     Obsidian Sync config); abort otherwise.
   - **Path-scoped commit**: stage only the kit paths + `wiki/log.md` with explicit `git add <paths>` —
     never `git add -A` (the vault tree may be dirty). Refuse if paths can't be isolated.
   - Write the kit, an `AUDIT-MANIFEST.md` (`references/audit-manifest-template.md`), the kit `_index.md`,
     append a block to `wiki/log.md`, commit in the vault repo. Then route the changelog entry through
     `/self-improve` (governance gate).

## Layout produced

```
<vault>/wiki/projects/<codename-slug>/skill-templates/
  _index.md                       # routes all kits; declares the tree /vault-lint-skipped
  <skill>/
    starter/                      # portable, placeholdered — the shareable artifact
    templates/                    # sanitized examples (if any)
    PORTING.md                    # per-placeholder discovery + Caveats + Provenance + Verify
    AUDIT-MANIFEST.md             # proof of anonymization (scan results, reconciliation, sign-off)
    verbatim/                     # OPTIONAL (--keep-verbatim), PRIVATE, never redistributed
```
Private copies always live at the uniform glob `*/verbatim/` so one rule audits/excludes them.

## Safety (why this exists)

The precedent's verify (`grep '{{'`) only catches *unfilled* placeholders — it cannot catch a real
identifier that was never made a placeholder. This skill adds a **positive denylist scan** + a
**GROUND↔starter reconciliation** so under-anonymization fails the gate. `verbatim/` is **off by default**
(it carries the full leak blast radius); when kept, it is gated on vault privacy. Every kit ships an
`AUDIT-MANIFEST.md` recording what was scanned, what leaked-and-was-waived, and a human sign-off.

## References

- `references/runbook.md` — the detailed step-by-step procedure.
- `references/subagent-prompts.md` — the GROUND / FORMULATE / VERIFY subagent prompts.
- `references/denylist.txt` — versioned org-token denylist (the leak scanner's patterns).
- `references/porting-template.md` — skill-agnostic PORTING.md template.
- `references/audit-manifest-template.md` — per-kit audit manifest template.
- `references/verify-kit.sh` — the fail-closed VERIFY/dry-run harness.

See the project backlog (in the originating plan) for post-v1 improvements: codename registry,
auto-derived denylist, kit staleness/`--resync`, multi-skill bundles, `skill-creator` eval reuse, a
git pre-commit hook, and a `vault-lint` kit-health check.
