# ARTIFACT TYPES — pick the right one by the load-tier taxonomy

> Self-contained. Read this FIRST (before GROUND) to decide *what* you're building. Picking the wrong
> tier is the most expensive early mistake — a behavior put in `includes/` that should have been a
> path-scoped `rule`, or a workflow crammed into `CLAUDE.md` that should have been a skill.

## The load-tier taxonomy (from `~/.claude/AGENTS.md`)

Pick by **trigger shape** — *when should this instruction/capability load?* — not by feel.

| Type | Lives in | Loads when | Pick when |
|---|---|---|---|
| **Unconditional** | `CLAUDE.md`, `includes/*.md` | Every session start | Global behavior that applies regardless of file, tool, or phrase. Costly — keep lean. |
| **Path-scoped rule** | `rules/*.md` (`paths:` frontmatter) | Reading/editing files matching the glob | The instruction only matters when a specific file/type is touched. |
| **Tool-event hook** | `hooks/*.sh` (Pre/PostToolUse) | A specific tool call fires | *How to use* a tool, inject context at tool-time, or enforce a rule **deterministically** (vs. prompt's "non-zero failure rate"). |
| **Phrase/task skill** | `skills/*/SKILL.md` | The `description` matches the request (or `/name`) | A multi-step workflow or specialized capability invoked by phrasing. Use progressive disclosure for depth. |
| **Domain-discovered** | `AGENTS.md` | First code-touching call in a tree | Instructions tied to a subsystem/repo/dir the agent enters. |
| **Agent (dispatch target)** | `agents/*.md` | Dispatched as a `subagent_type` (NOT auto-loaded) | A bounded **worker** that returns structured output to a caller. Leaf: no nesting, no fork. |

## Decision guide

- "Always true, everywhere" → **Unconditional** (but first ask: can it be narrowed to a rule/hook?
  Unconditional load is the scarcest budget).
- "Only when editing `*.tsx` / a specific path" → **Path-scoped rule**. (Footguns: `paths:` must be a
  **CSV string**, not a YAML list; only `Read`/`Edit` trigger it, **`Write` does not**; `**` does not
  auto-exclude `node_modules`/`vendor`.)
- "Whenever the `Bash`/`Edit`/… tool is called, do/inject/block X" → **Tool-event hook**. This is the
  only place you get *deterministic* enforcement (the faithful "hooks > prompt" move).
- "When the user says X / runs /X — do this multi-step thing" → **Skill** (router + `references/` if it
  has multiple independent procedures or large reference material).
- "A reusable worker that researches/transforms and hands back structured data to whoever called it" →
  **Agent** (often paired with a thin **skill** that documents how to dispatch it).
- "Rules specific to this repo/subsystem" → **AGENTS.md** in that tree.

## Routing rule (the one question to ask first)

**"What triggers this?"** The answer picks the tier. If the answer is "a specific file path or type,"
it's a `rule` — *never* `includes/`. If it's "a tool call," it's a hook. If it's "a phrase / explicit
invocation," it's a skill. Mis-filing path-scoped or tool-scoped content as unconditional is the
classic bloat source.

## Common pairings

- **Skill + Agent** — a skill that documents/dispatches a worker agent (e.g. a research skill that
  fans out a structured-research agent). The skill carries progressive-disclosure knowledge; the agent
  is the dispatchable leaf.
- **Skill + Workflow script + Command** — a deterministic multi-agent fan-out: a `commands/<x>.md`
  slash command invokes the Workflow tool on a script in the skill dir. (There is **no**
  `~/.claude/workflows/` discovery location — ship the script inside the skill and trigger via a
  command.)
- **Hook + rule/skill** — a hook enforces what a rule/skill describes, when prompt-compliance isn't
  enough.
