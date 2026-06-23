---
description: Extract a reusable CODE pattern from a codebase into an anonymized, portable Capsule (ghost library + clean example + pattern note) in an Obsidian vault, via a fail-closed subagent pipeline. Explicit-invoke only.
argument-hint: <pattern-or-concern> [--repo <path>] [--vault <path>] [--multi] [--dry-run]
---

# /extract-pattern-capsule

Run the pattern-capsule extraction pipeline on: **$ARGUMENTS**

This is a deliberate, multi-agent fan-out (≈3–30 subagents). It runs ONLY when you invoke it — there
is no auto-trigger. The engine lives at `~/.claude/scripts/extract-pattern-capsule/` (this command
drives it; it is not a skill).

## Read before acting (the canonical procedure + rules — do not re-derive)
- `~/.claude/scripts/extract-pattern-capsule/references/runbook.md` — the full P0–P5 procedure.
- `~/.claude/scripts/extract-pattern-capsule/references/extract-contract.md` — the hard extract rules
  (you pass this file's content as `args.contract`).
- `~/.claude/scripts/extract-pattern-capsule/references/schemas.md` — the JSON envelopes.
- Target vault `templates/INDEX.md` + `REFERENCES.md` — the shipped library; its capsule slugs are the
  seams you must reference via `[[slug]]`, never re-stub.

## The deterministic spine (halt-on-failure)
1. **Parse `$ARGUMENTS`** → target pattern(s) + flags. Default `--repo` = cwd git root; resolve
   `--vault` (a dir with `templates/`, else ask). `--multi` = batch several concerns + reconcile.
2. **Pre-flight** — write a run-denylist with REAL TABS (portable rules + THIS source's proprietary
   identifiers — project names, internal namespaces, hosts, logger facades, source-path prefixes):
   ```
   node -e 'const fs=require("fs");const L=[
   ["secret",String.raw`(?i)(api[_-]?key|secret|password|token)\s*[=:]\s*["\x27][^"\x27]+["\x27]`],
   ["guid",String.raw`[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}`],
   ["home",String.raw`/Users/[a-z0-9._-]+/`], /* + add this source: */ ["org","<OrgName>"],
   ["ns","<InternalNamespace>"],["logger",String.raw`\bLogg\.er\b|\bLogg\b(?!er|ing|ed)`]];
   fs.writeFileSync("/tmp/run-denylist.txt",L.map(r=>r.join("\t")).join("\n")+"\n")'
   ```
3. **Verify each source exists in-tree** (`ls`/`grep`) — REFERENCES paths can be wrong/out-of-tree.
   Set `extractable:false` over fabricating.
4. **Run the Workflow** on the engine with an `args` OBJECT:
   `Workflow({ scriptPath: "~/.claude/scripts/extract-pattern-capsule/references/workflow.mjs",
     args: { repo, multi, contract:<extract-contract.md content>, vocab:<owned-seam table>,
             concerns:[ {slug, ns:<SlugPascalCase>, refs:[existing slugs used], map:<recon prompt>,
             hints:<what the ghost contains>} ] } })`.
   The workflow returns DATA only; it does NOT write the vault.
5. **Leak-gate (MAIN THREAD — authoritative):**
   `node ~/.claude/scripts/extract-pattern-capsule/references/leak-gate.mjs <task-output.json> /tmp/run-denylist.txt`
   ANY `block` → **HALT**: report the blocked capsule + offending tokens; scrub (re-extract with a
   sharpened prompt, or surgically fix) and re-gate. Do NOT trust the in-workflow `verify` alone — it
   has accepted real leaks.
6. **Read `verify` + `reconcile`** (parse with `ctx_execute_file`/`node`, never `cat` — output is huge).
   Require `verify.verdict==accept` per capsule and no dangling `[[links]]`/cycles. Apply reconcile
   fixes. **HALT** and report on any `revise`/`reject` you can't resolve cleanly.
7. **Build:** `node ~/.claude/scripts/extract-pattern-capsule/references/build-capsules.mjs <task-output.json> <vault>/templates`
   (writes capsules + private `PROVENANCE.md` + `INDEX.generated.md`; it will NOT clobber `INDEX.md`).
8. **Verify written files with the NATIVE Read tool** (compressor-wrapped shell `cat`/`head` mangles
   display). Then merge new rows + dep-graph edges into `templates/INDEX.md`, mark items promoted in
   `REFERENCES.md`, `rm INDEX.generated.md`.
9. **Commit + push:** stage ONLY the new capsule dirs + `INDEX.md` + `REFERENCES.md` (NEVER `git add -A`;
   the vault tree may be dirty). Conventional message, NO AI co-author. Push the vault's default branch
   (linear/fast-forward convention). Then summarize: capsules shipped, gate results, anything halted.

## Load-bearing invariants
- The **main-thread leak-gate is the authoritative gate**; the per-capsule `verify` subagent is not.
- **`PROVENANCE.md` is PRIVATE** (the only file allowed real names/paths); all other surfaces neutral.
- Neutral namespace = slug PascalCase, never echoing the source project name. Never invent members.
  Static logger facades route through `[[logging-sink]]`. Examples use synthetic NON-GUID ids.
  Substantive `concern`. Reference only seams you use — no dependency cycles. Public OSS deps
  (Newtonsoft, Autofac…) are NOT leaks.
- A capsule reaches `INDEX.md` only if **leak=clean AND verify=accept**.

## When NOT to use
Extracting a *skill* → `/extract-skill-template`. Authoring a new skill → `/scaffold`, `/1337-cc-creator`.
A single known-file read → just Read it.
