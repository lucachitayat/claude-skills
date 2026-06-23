---
name: vexp-explore-capture
description: After Explore agent sessions, distill findings into brief vexp observations for future agent reuse. Triggered proactively after code exploration, not by user command.
version: 2026-04-11
trigger: proactive — after any Explore subagent returns results about AutoMiner code
---

# vexp Explore Capture

Distill Explore agent findings into reusable vexp observations so future agents skip re-research.

## When to Trigger

Run this skill **immediately after an Explore subagent completes** when:
- The exploration answered a structural or architectural question (how X works, where Y is defined, what calls Z)
- The findings required reading 3+ files or following a call chain
- The answer is reusable — another agent asking a similar question would benefit

Do NOT trigger when:
- The exploration was trivial (single file lookup, known location)
- The findings are ephemeral (current bug state, uncommitted changes)
- Daily vexp call limit is exhausted (check `index_status` if unsure)

## Workflow

1. **Extract facts** from the Explore agent's result. Focus on:
   - Entry points and key files for a feature/flow
   - Call chains and data flow (A calls B which writes to C)
   - Non-obvious relationships (this config drives that behavior)
   - Boundaries (this module does X but NOT Y)

2. **Compress to 1-2 sentences per observation.** Each observation should be:
   - **Factual** — no opinions, no "seems like"
   - **Specific** — name files, classes, methods
   - **Standalone** — understandable without the original question
   - **Reusable** — another agent with a related question benefits

3. **Link to symbols** when possible. Use fully qualified names (e.g., `ConversationOrchestrator.RunAsync`) so vexp can track staleness when code changes.

4. **Save via `mcp__vexp__save_observation`** with type `insight`.

## Observation Format

Good:
- "Conversation routing starts in ConversationOrchestrator.RunAsync, which dispatches to IConversationStrategy implementations based on ConversationType enum. Strategies live in Strategies/ folder."
- "Tool execution flows: TurnProcessor calls ToolExecutor.ExecuteAsync for each ToolCall in the LLM response. Results are appended to the transcript as ToolResultMessage entries."

Bad:
- "The conversation system is complex and has many parts" (vague, no actionable info)
- "I found the routing code in several files" (no specifics)
- "ConversationOrchestrator.cs was last modified 3 days ago" (ephemeral)

## Budget Awareness

vexp free tier: **8 calls/day**. Each `save_observation` costs 1 call. Rules:
- Save at most **2-3 observations per Explore session** (combine related facts)
- Prefer one dense observation over three thin ones
- Skip saving if the exploration only confirmed what vexp memory already knows (check `search_memory` first if unsure)

## Example

After an Explore agent reports on how the AI agent selects tools:

```
save_observation(
  content: "Tool selection: PrimaryAgentResolver builds the tool list from IToolProvider implementations registered in Autofac. Each provider's GetTools() is filtered by ConversationContext.EnabledFeatures before prompt assembly in PromptBuilder.BuildSystemPrompt.",
  type: "insight",
  linked_symbols: ["PrimaryAgentResolver/ResolveAsync", "IToolProvider/GetTools", "PromptBuilder/BuildSystemPrompt"]
)
```
