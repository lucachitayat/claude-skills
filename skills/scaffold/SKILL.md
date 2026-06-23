---
name: scaffold
description: Bootstrap new project or skill from ~/.claude templates — CLAUDE.md, AGENTS.md, memory dir, or SKILL skeleton w/ frontmatter+CHANGELOG. Use when /scaffold, new project, new skill. Skip /init built-in (codebase docs only).
version: 2026-05-19
---

# Scaffold

Bootstrap new projects or skills from `~/.claude/templates/`.

## Invocation

```
/scaffold <type> [args]

━━━ Types ━━━
  project [path]     Bootstrap a project with CLAUDE.md, AGENTS.md, and memory dir
  skill <name>       Create a new global skill with SKILL.md + CHANGELOG.md
```

## Project Mode

`/scaffold project [path]`

If `path` is omitted, uses the current working directory.

1. **Check for existing config** — If `CLAUDE.md` or `AGENTS.md` already exists, warn and ask before overwriting
2. **Copy templates:**
   - `~/.claude/templates/new-project/CLAUDE.md.template` -> `<path>/CLAUDE.md`
   - `~/.claude/templates/new-project/AGENTS.md.template` -> `<path>/AGENTS.md`
3. **Customize:**
   - Replace `{{PROJECT_NAME}}` with the directory name (or ask user)
   - Replace `{{DATE}}` with today's date
   - Replace `{{PROJECT_PATH_HASH}}` with the Claude Code project path hash (the `-Users-lucachitayat-...` format used in `~/.claude/projects/`)
4. **Create memory directory** in `~/.claude/projects/<hash>/memory/` with an initial `MEMORY.md`:
   ```markdown
   # Memory — <project-name>
   ```
5. **Report** what was created and suggest next steps (add project-specific sections)

## Skill Mode

`/scaffold skill <name>`

1. **Check for existing skill** — If `~/.claude/skills/<name>/` exists, warn and abort
2. **Create directory:** `~/.claude/skills/<name>/`
3. **Copy templates:**
   - `~/.claude/templates/new-skill/SKILL.md.template` -> `skills/<name>/SKILL.md`
   - `~/.claude/templates/new-skill/CHANGELOG.md.template` -> `skills/<name>/CHANGELOG.md`
4. **Customize:**
   - Replace `{{SKILL_NAME}}` with `<name>`
   - Replace `{{DATE}}` with today's date
5. **Report** what was created and open the SKILL.md for the user to fill in

## Templates Location

All templates live in `~/.claude/templates/`. To customize the scaffolding output, edit the templates directly.
