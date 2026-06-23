---
name: 1337-review
description: 'Deep adversarial architecture review — gauntlet rounds, safety scans, finding records. Triggers: /1337-review, rigorous pre-implementation review of ticket/design, $fix/prove-it/trace critique. Skip mechanical PR review (use coderabbit).'
version: 2026-05-19
---

# 1337 Review

A structured review process for implementation tasks that demands architectural rigor. Synthesizes techniques from `$fix` (finding records, safety scans, PROVEN_USED analysis), `prove-it` (10-round adversarial gauntlet), `trace` (TRACE code quality lens), `validate` (ascending-cost verification), and project git/Jira workflows.

# Invocation

```
/1337-review <ticket-id> [options]

━━━ Review Depth ━━━
  --quick        3 phases, 1 adversarial round, no safety scan
  --standard     All phases, 3 adversarial rounds (default)
  --deep         All phases, 5 rounds + production data via /use-azure
  --gauntlet     All phases, 10-round prove-it gauntlet + Oracle synthesis

━━━ Optional Flags ━━━
  --no-jira      Skip Jira ticket fetch
  --no-impl      Review-only — produce plan but do not execute
  --with-arch    Generate architecture diagram via rna-mcp:arch-diagram
  --with-repl    Include /use-autominer-repl verification (AutoMiner only)
  --rounds N     Override adversarial round count
  --solo         No subagent delegation — main window only
  --plan         Stamp the active plan file with the planning-checkpoints
                 sentinel (reviewed-by: 1337-review @ <date>) on completion.
                 Consumed by pre-exit-plan-mode-offer-1337-review.sh hook.

━━━ Skill Integration ━━━
  --fix-scan     Include $fix safety scans (unsoundness, invariant, footgun, complexity)
  --trace        Include TRACE code quality analysis before changes
  --prove-it     Use prove-it gauntlet structure (implies --gauntlet)
  --simplify     Run /simplify after implementation
  --self-review  Run /code-review before PR

━━━ Presets ━━━
  --full         --deep --fix-scan --trace --simplify --self-review --with-arch
  --lite         --quick --no-jira
```

If invoked without flags, infer mode from context clues in the user's message. If ambiguous, present the menu and ask.

# Process

## Phase 0: Intake

1. Parse ticket ID, depth, flags
2. Invoke `/use-jira <ticket>` for full context (unless `--no-jira`)
3. **Autonomy gate** (from `$fix`) — verify before proceeding:
   - SIGNAL: Clear problem statement, ticket, or failing test?
   - CONTRACT: Can expected behavior be derived from code/tests/docs?
   - SCOPE: Is the change boundary well-defined?
   - If any gate fails, ask the user

## Phase 1: Context Gathering (Parallel Agents)

Launch up to 3 Explore agents simultaneously:

**Agent 1 — Current Flow Tracer**
- Trace the system flow end-to-end with exact file:line references
- If `--trace`: apply TRACE checklist to hotspots (Type / Readability / Atomic / Cognitive / Essential)
- Identify the "slice": entrypoint, inputs, outputs, state

**Agent 2 — Downstream Impact Analyzer**
- Apply `$fix` PROVEN_USED evidence checklist to all affected behavior tokens:
  1. Enumerate affected symbols, keys, formats, error codes
  2. For each: check tests, docs, callsites (stop at first evidence)
  3. Classify as PROVEN_USED or NON_PROVEN_USED
- Assess contract boundaries, persistence layers, external consumers

**Agent 3 — Production Data Scout** (only if `--deep` or `--gauntlet` + `/use-azure` available)
- Query logs/telemetry for frequency of the behavior being changed
- Sample real-world data to understand distribution

**Output**: Confirmed, code-backed current flow with PROVEN_USED classifications. Present to user before proceeding.

If `--with-arch` and `rna-mcp:arch-diagram` available, generate architecture diagram.

## Phase 2: Solution Design (Parallel Plan Agents)

Launch 1-3 Plan agents. Each option must include:

1. **Contract**: "Working means ..." (one sentence)
2. **Exact code changes**: files, methods, logic with line numbers
3. **Data flow trace**: input -> normalization -> storage -> all consumers
4. **Finding record** for each issue addressed (from `$fix`):
   - `location`: file:line
   - `issue`: one sentence
   - `invariant_before`: what is allowed/assumed today
   - `invariant_after`: what becomes guaranteed/rejected
   - `fix`: smallest sound change
   - `proof`: how to validate
5. **PROVEN_USED impact**: which classified behaviors change?
6. **Business implications**: what it enables/prevents for product and analytics

**Standard 3 options**: Minimal / Moderate / Comprehensive

## Phase 3: Adversarial Review (N Rounds)

Each round uses one challenge type from the gauntlet (adapted from `prove-it`):

| Round | Challenge Type | Focus |
|---|---|---|
| 1 | **Counterexamples** | Smallest concrete input that breaks the proposed solution |
| 2 | **Logic traps** | Missing quantifiers, unstated assumptions |
| 3 | **Boundary cases** | Zero/one/max/empty/extreme scale |
| 4 | **Adversarial inputs** | Worst-case distributions, abuse vectors |
| 5 | **Alternative paradigms** | Different model that flips the conclusion |
| 6 | **Operational constraints** | Latency/cost/compliance/observability |
| 7 | **Downstream contract safety** | Consumer-by-consumer breakage analysis |
| 8 | **Data fidelity & extensibility** | Is normalization lossy? Does it box us in? |
| 9 | **Meta-test** | Fastest experiment that would change our mind |
| 10 | **Oracle synthesis** | Tightest surviving recommendation with explicit boundaries |

**Per-round artifact** (from `prove-it`):
```
Round: <N>
Focus: <challenge type>
Challenge: <adversarial position>
Evidence: <code/data backing>
Rebuttal: <defense or concession>
Verdict: <conclusion>
Knowledge Delta:
  - New: <what we learned>
  - Updated: <what changed>
  - Invalidated: <what was wrong>
```

**Mode round selection**:
- `--quick`: rounds 1, 6, 10
- `--standard`: rounds 1, 2, 5, 7, 10
- `--deep`: all 10
- `--gauntlet`: all 10 + additional rounds until Oracle confidence is high

## Phase 4: Safety Scan (from `$fix`, requires `--fix-scan` or `--full`)

Run mandatory scans on the recommended approach before implementation:

**4a) Unsoundness scan** — For each applicable hazard class:
- Nullability/uninitialized state, ownership/lifetime, concurrency/ordering
- Bounds/arithmetic, persistence/atomicity, encoding/units, error handling

**4b) Invariant strengthening** — For each invariant:
- State before/after; choose strongest enforcement (compile-time > construction-time > runtime > assertion)
- Prefer "parse/refine once at boundary" over scattered validation

**4c) Footgun scan** — If touching an API surface:
- Identify top misuse paths; defuse (enums over booleans, richer returns, explicit units)

**4d) Complexity scan** — Reshape only when it reduces risk:
- Flatten -> rename -> extract -> replace branches with data

## Phase 5: Implementation Plan

### Recommended approach
- Contract: "Working means ..."
- Files to modify with exact locations
- Before/after flow diagrams
- Finding records for each issue

### Subagent execution strategy

Apply `/1337-subagent-strategy` to the recommended approach. The strategy skill will:
1. Inventory all tasks from this plan with judgment levels and file touch sets
2. Build the dependency graph and classify each task for delegation
3. Construct a wave table optimized for this specific implementation
4. Execute waves with proper foreground/background allocation

If `--solo` was passed, skip subagent delegation and execute everything in main window.

## Phase 6: Verification (from `validate`)

Ascending-cost verification loop:
1. Format: `dotnet format` / `prettier`
2. Compile: `dotnet build` / `tsc`
3. Targeted tests: `--filter` for changed area
4. Broader suite: if available
5. Integration/eval: clear `.evals_cache` first
6. Stability: `run-verification-loop` 10x (if `--deep` or `--gauntlet`)

## Phase 7: Finalization

1. `/TAM-group-and-commit` or `commit` surgeon's principle — logical micro-commits
2. `/use-git-workflow` (or `/pcugw` / `/ugw`) — push, open draft PR
3. CI monitoring: `watchCI` + `/use-azure` for failures
4. If `--self-review`: `/code-review` pass before marking ready

# Plan Mode Integration

When invoked with `--plan` (typically forwarded from `/1337-planning` Phase 4, but also valid for standalone use inside plan mode), this skill stamps the active plan file with a **planning-checkpoints sentinel** on completion. The sentinel is consumed by the `pre-exit-plan-mode-offer-1337-review.sh` PreToolUse hook to gate `ExitPlanMode` on adversarial review.

**Sentinel format** (HTML comment block, appended to the end of the plan file):

```
<!-- planning-checkpoints
  reviewed-by: 1337-review @ 2026-05-04
-->
```

If a `<!-- planning-checkpoints -->` block already exists, append the new line to the existing block instead of creating a duplicate. Sibling stamps (`decomposed-by: 1337-subagent-strategy @ <date>`, etc.) coexist in the same block.

**Stamping rules:**
- Stamp at end-of-review on success (review completed; HIGH findings either resolved or explicitly accepted).
- Do **not** stamp if the user aborts mid-review or if HIGH findings are outstanding without explicit accept.
- The user can manually stamp `reviewed-by: skipped @ <date> (reason)` to bypass review for trivial plans — the hook treats that as equivalent.
- Date format: ISO 8601 (`YYYY-MM-DD`).

# Skill Integration Reference

| Skill | Phase | When |
|---|---|---|
| `/use-jira` | 0 | Fetch ticket context |
| `/use-azure` | 1 | Production data (deep/gauntlet mode) |
| `rna-mcp:arch-diagram` | 1 | Architecture diagram (`--with-arch`) |
| `$fix` scans | 4 | Safety scans (`--fix-scan`) |
| `trace` TRACE lens | 1 | Code quality analysis (`--trace`) |
| `validate` loop | 6 | Ascending-cost verification |
| `prove-it` gauntlet | 3 | Structured adversarial rounds (`--prove-it`) |
| `/simplify` | post-6 | Quality gate (`--simplify`) |
| `/code-review` | 7 | Self-review (`--self-review`) |
| `/use-git-workflow` | 7 | Commits, branches, PRs |
| `/TAM-group-and-commit` | 7 | Logical commit splitting |
| `/use-autominer-repl` | 6 | REPL verification (`--with-repl`) |
| `run-verification-loop` | 6 | Flaky test detection (deep/gauntlet) |
