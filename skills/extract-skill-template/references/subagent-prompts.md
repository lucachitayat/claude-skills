# extract-skill-template — subagent prompts

Copy-ready prompts for the three delegated phases. Fill `<…>` before dispatching. GROUND and VERIFY are
read-only (dispatch as `recon` or general-purpose, read-only). FORMULATE writes to a scratch dir only.

---

## GROUND (recon subagent; Explore fallback) — read-only

```
Read-only research. Map the Claude Code skill at <SOURCE_SKILL_PATH> and enumerate every
INSTANCE-SPECIFIC surface element that must be anonymized before the skill can be ported to another
org/project. Return a structured envelope (claims + sources + coverage ledger).

Read the SKILL.md, every script under tools/, README, recipes, .gitignore, and any example data.

For EACH instance-specific element, classify it:
- token  — a literal string substitutable by a {{PLACEHOLDER}} (IDs, URLs, domains, emails, keys,
  account names, project keys, partition keys, env-var VALUES). **This MUST include every brand/org/
  product name** (e.g. purecars, obelisk, kubical, autominer, tam, and any org/codename) AND every
  **instance-specific path or namespace** (repo-relative dirs, `Company.Product.*` .NET namespaces,
  hardcoded log/config paths like `.test_logs/` or `PureCars.AutoMiner.Tests/Evaluators/...`).
- logic  — an assumption encoded in CODE that has no string to swap (e.g. a regex branch like
  name =~ -yaml$ that assumes a CI naming convention; a `parents[N]` path-depth assumption; a hardcoded
  bucketing rule; an ordering assumption). Report the file:line and describe the assumption.
- prose-assumption — org lore stated in SKILL.md/README as if universal (workflow quirks, "always do
  X", team conventions) that is actually instance-specific.

ALSO emit:
- A cross-skill handoff manifest: every /use-<skill> or /TAM-<skill> reference and where it occurs.
- A coverage ledger: files scanned, count per class, and explicit "no instance-specifics found in <file>".

Cite file:line for every item. Do not propose fixes — just inventory and classify. ~700 words.
```

> **Orchestrator note:** recon is read-only, so after it returns, the orchestrator **persists the envelope
> (classification + counts + handoff manifest + coverage ledger) to `<SCRATCH_KIT>/GROUND-LEDGER.md`**.
> `verify-kit.sh` requires that file (ship mode) — it is the proof GROUND ran this extraction and cannot
> be satisfied by pasting prior-session findings.

---

## FORMULATE (transform subagent) — writes scratch dir only

```
Using the GROUND surface inventory below, produce a PORTABLE, ANONYMIZED kit for the skill at
<SOURCE_SKILL_PATH>. Write ONLY under the scratch dir <SCRATCH_KIT>/ — do not touch the source or the vault.

GROUND inventory:
<PASTE_GROUND_INVENTORY>

Produce:
1. <SCRATCH_KIT>/starter/<skill>/ — a copy of the source skill where:
   - every `token`-class element → a named {{PLACEHOLDER}} (UPPER_SNAKE). Maps (e.g. team→board id)
     become a single {{TEAM_BOARD_MAP}}-style token at the map definition site.
   - every brand/org/product name → {{PROJECT_CODENAME}} or a neutral term (purecars/obelisk/kubical/
     autominer/tam must NOT survive); every instance path/namespace → a GENERIC path (e.g.
     `Kubical/AutoMiner/PureCars.AutoMiner.Tests/` → `{{REPO_ROOT}}/<module>/<project>.Tests/`).
   - every `logic`/`prose-assumption` element → leave the code/prose but insert a
     `{{PORTING_NOTE: <what to re-derive>}}` marker adjacent, AND add a matching entry to PORTING.md's
     "Behavioral assumptions to re-derive" section. NEVER blind-substitute logic.
   - add .env.example with VAR NAMES ONLY (no values); add .gitignore. Never copy a real .env.
2. <SCRATCH_KIT>/PORTING.md — fill the template at
   ~/.claude/skills/extract-skill-template/references/porting-template.md:
   one block per placeholder (human name → {{TOKEN}} → Discover: command → Reference value "yours will
   differ" → target files); the Behavioral-assumptions section; and MANDATORY Caveats + Provenance/honesty
   sections (carry forward any drift/staleness warnings and the "one real implementation, not best practice"
   note, using codename <CODENAME>).
3. <SCRATCH_KIT>/templates/ — sanitized copies of any example data the source ships.

If the kit would have ZERO placeholders AND ZERO scripts, STOP and report "no extractable generic core".
Report the placeholder list and the file tree you wrote.
```

---

## VERIFY (general-purpose subagent, read-only) — or run the harness directly

Prefer the harness (`verify-kit.sh`); use this prompt only when you want an independent second pass.

```
Read-only adversarial verification of the kit at <SCRATCH_KIT>. Assume it LEAKS until proven otherwise.

1. Run: bash ~/.claude/skills/extract-skill-template/references/verify-kit.sh --kit <SCRATCH_KIT>
   Report every FAIL and WARN verbatim.
2. Independently, for each denylist FAIL, judge: is it a real org-identifier leak (must placeholder) or a
   false positive of a broad pattern (domain word / base64) that should be waived with a reason?
3. Reconcile the GROUND inventory against starter/: for every `token`-class identifier GROUND found, confirm
   it is either a {{PLACEHOLDER}} or explicitly waived. Report any that survive as literals (a missed leak).
4. Confirm PORTING.md has Caveats + Provenance, and that no `/use-*` handoff in starter/ is unresolved.

Return a verdict: SHIP-READY or BLOCKED, with the exact residual items. Do not modify anything.
```
