# Skills

Skills are auto-discovered from this directory at session start. Each subdirectory's `SKILL.md` frontmatter (`name:` + `description:`) is loaded into the skill router; the body loads on invocation.

This README replaces the prior `REGISTRY.md` manifest (retired in `CLAUDE.CHANGELOG.md [3.6.0]`) — the manifest had no functional role since Claude Code discovers skills directly from `SKILL.md` files.

## Per-skill convention

Each `<skill-name>/` directory contains:
- `SKILL.md` — required. YAML frontmatter (`name`, `description`, optional `version`) + body.
- `CHANGELOG.md` — required for any skill the user maintains. One entry per behavioral change, format `## YYYY-MM-DD` + `### Added/Changed/Removed` + `**Source:**` footer pointing to the `CLAUDE.CHANGELOG.md` release.
- `scripts/`, `templates/`, etc. — optional skill-local assets.
