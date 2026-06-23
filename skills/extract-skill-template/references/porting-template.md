# PORTING — wiring the starter skill `{{SKILL_NAME}}` to a new instance

The `starter/{{SKILL_NAME}}/` tree is the genericized, portable form of this skill. Everything
instance-specific has been reduced to a placeholder or called out as a behavioral assumption to
re-derive. This guide lists exactly what to swap, how to discover the equivalents on your own
instance, and which behaviors are *not* string substitutions and must be re-verified by hand.

Reference values below come from the source instance under the codename **`{{SOURCE_CODENAME}}`** —
*yours will differ.*

> If a `verbatim/` copy ships alongside `starter/`, it is a **private, frozen reference** of the
> original wiring as it actually ran on the source instance. It retains real identifiers because it
> is a private second-brain artifact. **It is NOT for redistribution and NOT the thing you port —
> port `starter/`.** Secrets (`.env`) are never copied into either tree.

## 0. Prerequisites
- CLIs: `<FILL: e.g. acli, gh, az>` installed and authenticated to your instance.
- Runtimes: `<FILL: e.g. python3 (stdlib only), node >=18, jq, bash>`.
- A `.env` in the skill root (see `starter/{{SKILL_NAME}}/.env.example`) populated with **var names
  only** — copy `.env.example` and fill values locally; never commit real values:
  `{{ENV_VAR_1}}`, `{{ENV_VAR_2}}`, `{{ENV_VAR_3}}`.

---

## Placeholder swaps

Each block names a human-readable thing, its placeholder token, the file(s) that contain the token,
how to discover the equivalent on a fresh instance, and a reference value (yours will differ).

> Copy this block per placeholder. Delete the unused blocks.

## 1. <human name of the thing> → {{TOKEN}} (in `<files>`)
What it is and why the skill needs it: `<FILL: one line>`
- Discover: `<FILL: command that lists/queries the equivalent on a new instance>`
- Reference (yours will differ): `<FILL: example value or shape from the source instance>`
- Target files: `<FILL: relative paths under starter/{{SKILL_NAME}}/ where {{TOKEN}} appears>`

## 2. <human name> → {{TOKEN}} (in `<files>`)
What it is: `<FILL>`
- Discover: `<FILL>`
- Reference (yours will differ): `<FILL — for a map, use a small table>`

  | <key>   | <value>  | <type/notes> |
  |---------|----------|--------------|
  | <ex A>  | <…>      | <…>          |
  | <ex B>  | <…>      | <…>          |

- Target files: `<FILL>`

## N. <human name> → {{TOKEN}} (in `<files>`)
What it is: `<FILL>`
- Discover: `<FILL>`
- Reference (yours will differ): `<FILL>`
- Target files: `<FILL>`

---

## Behavioral assumptions to re-derive

These are **not** string substitutions. They are decisions the original author baked into the
`logic` / prose of the skill that happened to be true on the source instance and may be false on
yours. A placeholder grep will NOT catch them. Walk each one and verify against *your*
environment's convention before trusting the skill.

> Example shape (replace with this skill's real assumptions):
> - **Deploy-gate naming.** A tool assumes CI checks whose names end in `-yaml` are deploy gates and
>   filters on that suffix — verify your pipeline's naming convention; the suffix is org-history, not
>   a standard.
> - **Default branch.** Logic assumes the trunk is `master` — confirm yours (`main`? something else?).
> - **Status/state semantics.** Code treats `<STATE_X>` as terminal — confirm that maps to your
>   workflow's terminal state, not an intermediate one.
> - **Field/entity cardinality.** A loop assumes one `<ENTITY>` per `<PARENT>` — verify yours isn't
>   many-to-one.

- **`<FILL: assumption 1>`** — Why it might be wrong here: `<FILL>`. Verify by: `<FILL: command or check>`.
- **`<FILL: assumption 2>`** — Why it might be wrong here: `<FILL>`. Verify by: `<FILL>`.
- **`<FILL: assumption 3>`** — Why it might be wrong here: `<FILL>`. Verify by: `<FILL>`.

---

## Caveats

Carry-forward drift/staleness warnings observed on the source instance. These are real things that
bit the original author — keep them visible so the next porter doesn't trust a stale artifact.

> Example shape:
> - The source instance's documented `<MAP>` had **drifted** — at least one listed id no longer
>   existed. Re-derive from the live `Discover:` command; don't trust a copied table.

- `<FILL: caveat 1 — what drifted, how it manifested, how to re-derive>`
- `<FILL: caveat 2>`

---

## Provenance / honesty note

This is **one real-world implementation with tradeoffs, not a best-practice reference.** It was
extracted from a single instance that worked for one author at one point in time. Some choices are
principled; some are org-history accident. Where this skill ships alongside case-study notes, those
notes describe what works, what it costs, and where the design is incidental rather than ideal —
read them before treating any choice here as canonical.

- Source instance / codename: `{{SOURCE_CODENAME}}`
- Known tradeoffs the author made: `<FILL: e.g. "uses REST for custom fields because the CLI can't
  set them — extra auth surface"; "hardcodes a panel→section mapping that's team convention, not a
  spec">`
- What is genuinely generic vs. instance-shaped: `<FILL>`

---

## Verify the port

Run all of these before declaring the port done. The first two MUST come back empty.

1. **No private identifiers leaked.** The denylist (the real strings scrubbed during extraction)
   must not appear anywhere in `starter/`:
   ```sh
   grep -rniE -f <(grep -vE '^\s*#|^\s*$' denylist.txt) starter/
   ```
   → must produce **no output**. Any hit is a leaked real identifier — re-scrub before shipping.

2. **No unfilled placeholders remain.**
   ```sh
   grep -rn '{{' starter/
   ```
   → must produce **no output** once you've filled every token for your instance.

3. **Tools still parse after edits.** Syntax-check each executable you touched:
   ```sh
   bash -n starter/{{SKILL_NAME}}/tools/<each-bash-tool>
   python -m py_compile starter/{{SKILL_NAME}}/tools/<each-python-tool>
   ```
   → must exit 0.

4. **First-run smoke.** Run the cheapest read-only command end-to-end against your real instance to
   prove auth + at least one swapped placeholder resolved:
   ```sh
   <FILL: e.g. starter/{{SKILL_NAME}}/tools/<readonly-list-cmd> --<arg> <value>>
   ```
   → returns your real data (proves the swap + auth), with no errors.
