# claude-skills

My public Claude Code skills and agent definitions.

## What's here

- `skills/` — slash-command skills for Claude Code (`/skill-name`)
- `agents/` — custom agent type definitions

## Usage

Copy any skill directory into your `~/.claude/skills/` folder, or an agent file into `~/.claude/agents/`. Claude Code will pick them up automatically.

## Skills

| Skill | Description |
|-------|-------------|
| 1337-cc-creator | Research-driven methodology for creating CC artifacts |
| 1337-code-search | Bounded code-text search via Explore |
| 1337-copy2cb | Copy output/file/text to system clipboard |
| 1337-easy-wins | Scan Jira backlog for easy-win tickets |
| 1337-planning | Plan-mode orchestrator with adversarial review |
| 1337-review | Deep adversarial architecture review |
| 1337-search-conversations | Search CC transcripts across profiles |
| 1337-subagent-strategy | Decompose plan into subagent wave table |
| 1337-ticket-pipeline | End-to-end Jira ticket pipeline |
| 1337-write-pr-review | Convert PR assessment into GitHub review |
| cheap-delegate | Dispatch Haiku subagent for mechanical tasks |
| create-artbeat | Create weekly Artbeat reports |
| extract-skill-template | Extract project skill into portable template |
| gh-pr-comments | Fetch GitHub PR review comments compactly |
| handoff-chain | Draft next session's paste-ready prompt |
| mcp-manage | Turn MCP servers on/off per profile |
| md-to-doc | Convert markdown to PDF/HTML via pandoc |
| notion-upload-via-agent-browser | Upload images to Notion via headless browser |
| recon | Offload research to structured recon subagent |
| review-artbeat | Adversarial review of Artbeat reports |
| scaffold | Bootstrap new project or skill from templates |
| self-improve | Self-improvement loop for ~/.claude |
| synesthesia | Cross-modal diagnostic/review |
| use-generic-git-workflow | Generic git workflow skill |
| use-purecars-cosmos | Query Azure CosmosDB across domains |
| vault-drop | End-of-session distillation into vault |

## Agents

| Agent | Description |
|-------|-------------|
| 1337-fs-explore-bounded | Bounded filesystem + code-text exploration |
| recon | Structured-research worker returning citation-carrying envelopes |
| vault-librarian | Context-isolated query surface for Obsidian wiki |
