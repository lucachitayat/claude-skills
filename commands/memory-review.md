---
description: Inventory ~/.claude/projects/.../memory/, flag stale or unreferenced entries, verify MEMORY.md index is accurate.
allowed-tools: Bash, Read, Glob
---

Review the auto-memory system health. Produce a concise report covering:

## 1. Memory file inventory

List every `.md` file under `~/.claude/projects/-Users-lucachitayat--claude/memory/` (excluding `MEMORY.md` itself). For each file, show:
- filename
- size (bytes)
- last modified date (days ago)
- `type:` frontmatter value (user / feedback / project / reference)
- `name:` frontmatter value
- first line of body (50 chars)

## 2. Index integrity check

Read `~/.claude/projects/-Users-lucachitayat--claude/memory/MEMORY.md` and verify:
- Every file referenced in the index exists on disk
- Every file on disk is referenced in the index
- Flag any mismatch

## 3. Staleness flags

Flag files where any of these apply:
- **>60 days old** and type is `project` (project memories decay fast)
- **>180 days old** regardless of type (candidate for audit)
- **Duplicate topic** — two files covering the same subject area (suggest merge)
- **Superseded** — body references a file, function, or flag that no longer exists in the codebase (do a quick grep to verify)

## 4. Type distribution

Count entries by type and show as a table:
- user: N
- feedback: N
- project: N
- reference: N

If any type is zero, note it (e.g., "no `user` memories yet — agent knows nothing about user role").

## 5. Recommendations

End with 1-3 actionable items:
- "Prune X — superseded by Y"
- "Merge A + B — both cover the same topic"
- "Add a `user` memory — you have 0; future sessions will have to re-learn role context"

Keep the whole report under 150 lines.
