# Lens: files — locate, inventory, map a tree

Self-contained. Output the shared envelope (`output-envelope.md`); `mode: "files"`.
Lighter than the `code` lens: this is about *where things are*, not what symbols mean.

## Scope this lens answers

"Where is the config for X / what's in this directory / how is this project laid out / find every
file matching Y / what are the entry points." Structure and location, not semantics.

## Gather (read-only Bash `ls`/`find`/`rg` for content-locating; `Glob`/`Grep` only if your harness actually grants them)

- Map the relevant subtree: top-level shape, notable subdirs, file types per area, rough sizes.
- For "find X" queries: each match is a claim with `locator` = `path` (add `:line` if you grepped
  content) and an `excerpt` = the matching line or a one-line note on what the file is.
- Prefer a small, ranked set of the *most relevant* paths over an exhaustive dump.

## Exclusion hygiene

Exclude `.git/`, `node_modules/`, `bin/`, `obj/`, `dist/`, `build/`, `vendor/`, `worktrees/`,
caches, and lockfiles unless the query is specifically about them. Broad globs (`**/*.md`) match
vendored copies too — scope tighter (`src/**`) when the tree has vendored content.

## Coverage ledger

`searched`: the globs/dirs walked. `gaps`: subtrees you skipped (and why — size, exclusion, budget).
If you stopped at a depth or capped results, record it — a truncated listing must not read as the
whole tree.

## Self-check

Confirm each path exists as reported (you Read/listed it, not inferred it) and that the `excerpt`
matches what's actually there.
