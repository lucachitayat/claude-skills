# Lens: code — structured facts about any codebase

Self-contained. Output the shared envelope (`output-envelope.md`); `mode: "code"`.
**Codebase-agnostic** — no language/framework is baked in. Treat any named tech (Semantic Kernel,
React, whatever) as just the subject of *this* query, not a special case.

## Scope this lens answers

"What is X / where is it / how is it wired / who calls it" — symbols, their roles, signatures,
dependencies, call sites. NOT "why does it exist" (that's the `git` lens).

## First: scope to the repo's own conventions

1. Read the repo's `AGENTS.md` (and `README`) if present — it usually defines the **domain/module
   boundary** that should scope your search (e.g. "domains live under `Kubical/<Name>/`"). Scope by
   that unit, not the whole tree.
2. Note build/test conventions so you can link symbols to their tests.

## Gather (search via read-only Bash `rg` + `Read`; `Grep`/`Glob` only if your harness actually grants them)

For each relevant symbol collect a claim whose `excerpt` is the defining line:

- `symbol` + `locator` (`path:line`) + `kind` (class / interface / method / function / config / decorated-tool)
- `role` — its architectural job (entry point / factory / plugin-or-tool / handler / DTO / test / glue).
  A bare symbol+location is not actionable; the role is what the caller needs.
- `signature` / contract — params + return; for decorated tools, the description string IS the
  contract, capture it.
- `deps` — what it injects/imports; `callers` — where it's invoked (grep the symbol name).
- `module` — the domain/dir it lives in.

## Exclusion hygiene (MANDATORY — or you report duplicates)

- **Exclude** `worktrees/`, `.git/`, `node_modules/`, `bin/`, `obj/`, `dist/`, `build/`, `vendor/`,
  and any vendored/generated dir. A repo with N worktrees will otherwise report every symbol N times.
- Beware **false positives across modules**: the same identifier (`Kernel`, `InvokeAsync`,
  `Workflow`) often appears in unrelated subsystems. Confirm the module before claiming a match.
- **Resolve type aliases.** If a file aliases/imports a type under a different name (e.g.
  `using X = Some.Other.Namespace.X`), record both the written name and the resolved type in
  `notes`, or you'll mis-attribute the symbol.

## Coverage ledger

`searched`: the globs/dirs/symbols you actually queried. `gaps`: modules or call sites you did NOT
check, and why. If the symbol is spread across many files and you bounded the search, SAY SO — don't
let a narrow pass read as complete (Q7).

## Self-check

For each claim, confirm the `excerpt` (the actual line) supports the `text`. Decorated-tool
descriptions and signatures are easy to mis-paraphrase — quote, don't summarize.
