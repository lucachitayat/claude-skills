---
name: cheap-delegate
description: Dispatch a Haiku 4.5 subagent for mechanical tasks to stretch Max-plan weekly limits. Triggers: summarize bounded file/log, grep-and-report, extract structured data, format/lint pass, or user says cheap/lite/haiku/quick. Skip for code review, debugging, or judgment work.
version: 2026-05-19
---

# Cheap Delegate

Wrap the `Agent` tool with `model: "haiku"` for ad-hoc, in-session delegation of mechanical, low-judgment tasks. Stretches the Max-plan weekly limit by routing cheap work to Haiku without changing how the user issues requests.

This is the **ad-hoc execution-time** counterpart to `/1337-subagent-strategy`'s plan-time wave-table model assignment. Same philosophy (default opus, downgrade with reason); different trigger surface.

## Invocation

```
/cheap-delegate <task description>

Implicit triggers (auto):
  - "summarize this <bounded file/log>"
  - "list/count <pattern>" / "grep-and-report"
  - "extract <structured data> from <text>"
  - "format/lint <files>"
  - "cheap/lite/haiku/quick version of X"
```

## When to invoke

**Auto-trigger on these patterns (all four require tight spec):**

1. **Bounded summarize** — "summarize this 50-line log", "tldr these 3 commit messages", "give me the gist of <bounded chunk>".
2. **Grep-and-report / list-count** — "list files matching X", "count Y in Z", "show which functions call X". Only when the answer is a flat enumeration, not analysis.
3. **Structured extract from unstructured text** — "pull the dates out of this paragraph", "give me a JSON table from this prose", "extract error codes from this log section".
4. **Format / lint pass** — "format these files", "run prettier on X", "lint and report".

**Explicit invocation (always honored):**
- `/cheap-delegate <task>`
- "use cheap-delegate for this"
- "run that on haiku" / "cheap version" / "lite version" / "quick version"

## Do NOT invoke

Skip and stay on opus when:
- Code review, design critique, architecture decisions.
- Debugging hard problems, root-cause analysis.
- Multi-file refactors or migrations.
- Destructive actions (delete, force-push, drop, etc.).
- Tasks whose answer depends on **prior conversation context** the subagent won't see — main loaded a 200-line file? Asked clarifying questions? Plan in flight? Don't delegate.
- When unsure whether haiku will get it right. Failed haiku + opus retry > opus first try.

## Pattern

Single `Agent` tool call:

```
Agent({
  subagent_type: "general-purpose"   // or "Explore" for read-heavy
  model: "haiku",
  description: "<3-5 word>",
  prompt: <self-contained prompt with all data>
})
```

**Pre-dispatch announce** (per global rule in `~/.claude/CLAUDE.md`):
```
Dispatching 1 subagent: model=haiku, thinking=none, purpose=<short>
```

### Prompt rules

1. **Self-contained** — the subagent inherits global instructions (CLAUDE.md, AGENTS.md, includes/) but does NOT see this conversation's prior turns. Pass every piece of context the task needs in the prompt body.
2. **Main gathers, haiku transforms** — do not ask haiku to fresh-fetch from the filesystem (`git log`, `find`, `ls`, `cat`). Main runs those; haiku summarizes/extracts/formats the result. Haiku's tool-use judgment is weaker; fresh-fetch failures negate the savings.
3. **Explicit output format** — "return as a 5-line summary, no preamble", "JSON only, no commentary", "one line per match: `<file>:<line>:<text>`". Haiku is more compliant when the shape is dictated.
4. **Single-shot** — one prompt, one return. No multi-step reasoning chains; if you need a chain, you need opus.

## Quality rails

- **Verify load-bearing output.** If the result drives a downstream decision (commit, edit, message, plan), glance at it before acting. Haiku misses subtleties.
- **Re-dispatch, don't relay.** If the subagent returns clarifying questions, re-dispatch with answers baked in. Don't burn a user turn on something the orchestrator can resolve.
- **Fall back to opus on low confidence.** If the haiku output looks shaky, redo in main with opus rather than trust it.
- **Disclosure required.** The pre-dispatch line is mandatory per `~/.claude/CLAUDE.md` "Parallelism and Subagent Model Selection".

## Boundary with /1337-subagent-strategy

| | `/1337-subagent-strategy` | `/cheap-delegate` |
|---|---|---|
| **When** | Plan time — wave table for an implementation task | Execution time — single ad-hoc mechanical task |
| **Scope** | Multi-task, multi-wave, dependency graph | One subagent, one shot |
| **Model assignment** | Per-task in the wave table | Always haiku (skill premise) |
| **Trigger** | User invokes for a multi-step plan | User-initiated request matching the four patterns |

`cheap-delegate` triggers on **user-initiated** requests only. It does NOT nest into other skills' internal subagent dispatch chains (e.g., `/create-artbeat` deciding to dispatch its own helper). When `/1337-*` flows assign models in their wave table, those assignments win.

## Failure modes

- **Haiku quality cliff** — for tasks needing inference beyond the prompt, haiku misses subtleties. Verify load-bearing output.
- **Subagent context isolation** — no parent conversation history. If the task depends on session state, the prompt must include it.
- **Re-run cost** — failed haiku + opus retry > opus first try. Err toward "is this dead-simple?" not "could haiku maybe do this?"
- **Auto-trigger drift** — initial criteria are conservative. If you observe over-triggering (haiku results that need redo), tighten the description. If under-triggering (you're explicitly invoking often), loosen it.

## Why this skill exists

Haiku 4.5 is roughly an order of magnitude cheaper per token than Opus 4.7. Routing mechanical tasks to Haiku materially reduces per-task spend against the Max-plan weekly limit while preserving clean context flow back to the parent session.

Exact savings depend on Anthropic's Max-plan accounting model (per-token-cost vs per-token-count vs per-model-bucket), which is not publicly documented. Treat the savings as significant-but-unverified until measured against the user's actual weekly-limit dashboard. The architecture is correct regardless of the exact ratio.

## Future enhancements (not v1)

- **MCP cheap-router server** wrapping Anthropic API with a separate `ANTHROPIC_API_KEY` for true out-of-plan billing. Clean MCP context flow.
- **Hook-based silent routing** detecting mechanical patterns pre-tool-use. Considered too magical for v1; revisit after the explicit-skill version proves stable.
- **Local LLM fallback** (ollama). Zero-cost; quality drop; setup overhead.
