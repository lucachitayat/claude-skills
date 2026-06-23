---
description: Audit what's currently loaded into this session's context window — instruction files, hooks, skills — and flag bloat candidates.
allowed-tools: Bash, Read, Grep, Glob
---

Run a context audit for this session. Produce a concise report covering:

## 1. Instruction files loaded this session

Read `~/.claude/hooks/.instructions-loaded.log` and filter by the current `session_id` (the one in your environment). If you can't identify the current session, show the most recent batch of `session_start` loads.

Group by `load_reason` and show:
- file_path (short form, e.g. `~/.claude/CLAUDE.md`)
- bytes (approx token estimate: bytes ÷ 4)
- load_reason

Flag any file that loaded more than once in this session (potential duplicate-injection bug).

## 2. Active hooks

Read `~/.claude/settings.json` and list every registered hook event, matcher, and command path. Note any hook with `async: true` vs blocking.

## 3. Skills available

Enumerate `~/.claude/skills/*/SKILL.md` (auto-discovered). For each, read the frontmatter `name:` + `description:`. Cross-check against `~/.claude/skills/archive/` for anything that should be pruned further.

## 4. Unconditional load budget

Sum the bytes for files with `load_reason: session_start` or `load_reason: include`. Report as KB and approximate tokens (bytes ÷ 4). Compare against a 2,000-token target for healthy unconditional load. Flag if over.

## 5. Bloat candidates

Surface the top 3:
- Instruction files with high byte count but narrow applicability
- Includes that fire every session but may be domain-specific
- Skills whose frontmatter `description:` hasn't been checked recently

Keep the whole report under 200 lines. End with one actionable recommendation (e.g., "consider moving X from @includes to .claude/rules/ with paths: glob").
