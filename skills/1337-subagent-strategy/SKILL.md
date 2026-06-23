---
name: 1337-subagent-strategy
description: 'Decompose plan into subagent wave table with foreground/background allocation for max parallelism. Triggers: /1337-subagent-strategy, delegation analysis on a plan, parallelize tasks across waves. Skip when work is judgment-critical end-to-end.'
version: 2026-05-19
---

# 1337 Subagent Strategy

Takes any implementation plan and decomposes it into a parallelized subagent execution strategy using wave-based delegation. The goal: maximize throughput by delegating mechanical work to subagents while keeping design-critical decisions in the main window.

# Invocation

```
/1337-subagent-strategy [context]

Options:
  --plan       Applies to the current active plan (default if a plan exists)
  --dry-run    Output the wave table without executing
  --execute    Build the wave table AND begin execution immediately
  --solo       Analyze but conclude that main-window-only is optimal (useful as a check)
```

If invoked bare, look for an active plan in context. If none exists, ask the user what work they want to decompose.

# Allocation Principles

These five principles govern every delegation decision:

1. **Quality ceiling** — Never delegate where design judgment affects correctness. If the task requires weighing tradeoffs, understanding architectural intent, or making decisions that shape the final result, it stays in main.

2. **Context conservation** — Delegate anything that bloats the main context window without adding decision-making value. Long test runs, formatting passes, doc generation, and search-heavy exploration are prime candidates.

3. **Dependency ordering** — Blocking work runs foreground; independent work runs background. If Wave 2 cannot start until Wave 1's output exists, Wave 1 agents must be foreground.

4. **Isolation for safety** — Use worktree isolation for exploratory or risky agents. Never use worktree isolation for core implementation that must land on the working branch.

5. **Minimal-addition exception** — Two agents CAN touch the same file in parallel if one agent's changes are minimal and non-overlapping with the other's. Always add a reconciliation step afterward to merge diffs and verify compilation.

# Process

## Step 1: Task Inventory

Read the plan and enumerate every discrete unit of work. For each task, capture:

- **What**: One-line description
- **Inputs**: What must exist before this task can start (files, compiled code, test fixtures)
- **Outputs**: What this task produces (modified files, test results, build artifacts)
- **Judgment level**: `high` (design decisions, architecture, finding records, commit narratives) / `medium` (well-specified but needs some interpretation) / `low` (mechanical, fully specified)
- **File touch set**: Which files this task modifies

## Step 2: Dependency Graph

Build the dependency DAG from the task inventory:
- Draw edges from each task's inputs to the tasks that produce those outputs
- Identify the critical path (longest chain of dependent tasks)
- Identify independent clusters that can run in parallel

## Step 3: Delegation Classification

Apply the Decision Matrix to each task:

| Condition | Delegate? | Type |
|---|---|---|
| High judgment — design, architecture, narratives | **No** — main window | — |
| Medium judgment — well-specified with clear contract | **Yes** if spec is tight | Foreground |
| Low judgment — mechanical with clear spec | **Yes** | Fg if blocking, Bg if not |
| Wait-for-output (test runs, builds, CI) | **Yes** | Background |
| Same file, large overlap with another task | **Never parallel** | Sequential in same wave |
| Same file, minimal & non-overlapping changes | **Yes** — parallel + reconcile | Foreground; merge after |
| Research / exploration / search | **Yes** | Explore agent (sonnet) |
| Docs-only, no code dependency | **Yes** | Background (haiku) |

### Never Delegate
- Core architecture and design decisions
- Tradeoff resolution and judgment calls
- Commit message authoring and PR descriptions
- Final review and quality gates
- Finding records / architectural decision records
- Reconciliation after parallel same-file edits

### Always Delegate (when available)
- Documentation and scaffolding
- Test execution (not test design for novel cases)
- Code formatting and linting
- CI monitoring and log retrieval
- Architecture diagrams and visualizations
- Broad codebase searches and exploration
- Long-running verification loops

## Step 3.5: Model Assignment

Every delegated agent MUST have a model explicitly assigned. On Max plan, default to the strongest model — quality and first-attempt success matter more than token cost.

| Model | When to Use | Examples |
|---|---|---|
| **opus** | Default for all agents. Fewer re-runs, better reasoning, higher first-attempt success. | Explore agents, implementation, test writing, code review, migration scripts |
| **sonnet** | Rate limit pressure or trivially mechanical tasks where quality isn't at risk. | Format/lint pass, single grep-and-report, CI log retrieval |
| **haiku** | Throughput bottleneck and the task is dead simple. | "List files matching X", simple file reads |

Rules:
- **Default to opus** — don't downgrade unless you have a specific reason (rate limits, concurrency pressure, dead-simple task).
- A failed agent that needs re-running costs more than using opus the first time.
- Always include `model: "<model>"` in the wave table.

> **Ad-hoc cheap delegation**: for one-off mechanical tasks outside a wave plan (summarize, grep-and-report, extract, format/lint), see `/cheap-delegate`. Same model-assignment philosophy; different trigger surface (execution-time, single subagent).

## Step 4: Wave Construction

Group tasks into waves. Rules:

- **Wave 0** is always setup (branch, worktree, environment). Main window only.
- Within a wave, all tasks are independent of each other (no intra-wave edges in the DAG).
- A wave cannot start until all foreground tasks in the previous wave complete.
- Background tasks from prior waves may still be running — that's fine as long as no current-wave task depends on their output.
- Prefer fewer, wider waves over many narrow ones. Parallelism is the goal.

## Step 5: Build the Wave Table

Output format:

```
## Wave Table

| Wave | Task | Who | Fg/Bg | Rationale |
|---|---|---|---|---|
| 0 | Setup (branch, env) | Main | — | Must complete before edits |
| 1a | <core work> | Main | — | <why main> |
| 1b | <parallel work> | Agent | Bg | <why delegated, why background> |
| 1c | <parallel work> | Agent | Bg | <why delegated, why background> |
| 2a | <next work> | Agent | Fg | <depends on 1a; why delegated> |
| 2b | <parallel work> | Agent | Bg | <independent of 2a> |
| 3  | <verification> | Main | — | Quality gate |
| ...| ... | ... | ... | ... |

### Reconciliation Points
- After Wave N: merge diffs from agents X and Y on file Z, verify build
- After Wave M: ...

### Critical Path
Wave 0 → 1a → 2a → 3 → ... (estimated: N waves, M parallel agents max)
```

## Step 6: Execution (if `--execute` or default)

Execute the wave table:

1. **Announce** the wave table to the user before starting
2. **Wave 0**: Run setup in main
3. **Each subsequent wave**:
   - Launch all background agents for the wave simultaneously (single message, multiple Agent tool calls)
   - Run foreground main-window work
   - Wait for foreground agents to complete
   - Run any reconciliation steps before advancing
4. **Final wave**: Quality gates, commits, PR — always main window

Between waves, briefly report status: what completed, what's still running in background, what's next.

# Examples

## Small task (2-3 files, simple change)

Most small tasks should NOT use subagents. Output:

```
This task is small enough for main-window-only execution.
No subagent delegation recommended — the overhead of agent setup
exceeds the time saved by parallelism.
```

## Medium task (feature implementation + tests + docs)

```
| Wave | Task | Who | Fg/Bg | Rationale |
|---|---|---|---|---|
| 0 | Create branch | Main | — | Setup |
| 1a | Implement feature | Main | — | Design judgment required |
| 1b | Update docs | Agent | Bg | Independent; no code dependency |
| 2a | Write tests | Agent | Fg | Depends on 1a compiling; well-specified |
| 2b | Format + lint | Main | — | Fast; runs while 2a works |
| 3  | Run full test suite | Agent | Bg | Wait-for-output |
| 4  | Commit + PR | Main | — | Narrative is judgment |
```

## Large task (multi-file refactor + migration + tests)

```
| Wave | Task | Who | Fg/Bg | Rationale |
|---|---|---|---|---|
| 0 | Branch + worktree for spike | Main | — | Setup |
| 1a | Core refactor (main files) | Main | — | Architecture decisions |
| 1b | Explore downstream consumers | Agent (Explore) | Fg | Need results before Wave 2 |
| 1c | Update documentation | Agent | Bg | Independent |
| 2a | Update call sites (batch 1) | Main | — | Informed by 1b findings |
| 2b | Update call sites (batch 2) | Agent | Fg | Non-overlapping files; parallel OK |
| 2c | Migration script | Agent | Bg | Independent; well-specified |
| 3  | Reconcile + build | Main | — | Merge point; verify everything compiles |
| 4a | Write new tests | Agent | Fg | Well-specified from 3's stable state |
| 4b | Run existing test suite | Agent | Bg | Regression check |
| 5  | Format + final review | Main | — | Quality gate |
| 6  | Commit splitting + PR | Main | — | Judgment call |
```

# Integration with Other Skills

This skill is a **strategy layer** — it wraps around other skills' execution:

- Works with any plan (from `/1337-review`, manual plans, or ad-hoc task lists)
- Does not replace skill-specific logic — it organizes when and how tasks run
- Can be invoked mid-conversation when a plan already exists
- Respects `--solo` from other skills (skip delegation, document why)
