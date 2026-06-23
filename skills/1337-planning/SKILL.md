---
name: 1337-planning
description: 'Plan-mode orchestrator hardening plans via adversarial review + wave decomposition. Triggers: /1337-planning, plan that survives adversarial gauntlet, pre-decompose execution into waves. Skip for quick plans where built-in plan mode suffices.'
version: 2026-05-19
---

# 1337 Planning

Thin orchestrator over built-in plan mode. Runs the normal Explore → Design → Review phases on a topic, then **always** applies two finalization steps before writing the plan file:

1. `/1337-review --no-impl` — adversarial architecture review of the draft approach
2. `/1337-subagent-strategy --dry-run` — wave decomposition of the surviving approach

The result is a plan file that has already survived the adversarial gauntlet and ships with an execution wave table attached.

Order is **review first, strategy second**. Review hardens the approach; strategy lays out execution on the approved design.

# Invocation

```
/1337-planning <topic-or-ticket-id> [options]

━━━ Review Depth (passed through to /1337-review) ━━━
  --quick       1 adversarial round
  --standard    3 adversarial rounds (default)
  --deep        5 adversarial rounds + fix-scan
  --gauntlet    10 adversarial rounds

━━━ Optional Flags ━━━
  --no-jira     Skip Jira fetch (forwarded to /1337-review)
  --solo        Forwarded to /1337-subagent-strategy; wave table produced but flagged for main-window execution
  --fix-scan    Forwarded to /1337-review; add $fix safety scan
```

If invoked without flags, default to `--standard`.

# Pipeline Overview

```
Phase 0: Intake
    ↓
Phase 1: Exploration (up to 3 parallel Explore agents)
    ↓
Phase 2: Design (up to 3 parallel Plan agents — draft approach)
    ↓
Phase 3: Draft Review (read critical files, AskUserQuestion on ambiguity)
    ↓
Phase 4: /1337-review --no-impl   ← always applied
    ↓
Phase 5: /1337-subagent-strategy --dry-run   ← always applied
    ↓
Phase 6: Final Plan Write
    ↓
Phase 7: ExitPlanMode
```

# Phase 0: Intake

1. Parse `<topic-or-ticket-id>` and flags from invocation.
2. Plan mode is active (the harness handles `/plan` activation when `/1337-planning` is invoked). Confirm the plan file path provided in the plan-mode system reminder.
3. If the topic is a ticket ID and `--no-jira` is not set, invoke `/use-jira <ticket>` for context.
4. If the topic is ambiguous (one sentence with no concrete scope), ask one clarifying question with `AskUserQuestion` before proceeding.

# Phase 1: Exploration

Mirror built-in `/plan` Phase 1 guidance:

- **1 agent** when the task is isolated to known files or the user provided specific paths.
- **Up to 3 agents in parallel** (single message, multiple tool calls) when scope is uncertain or multiple areas are involved.

Default agent split when using 3:

- **Flow tracer** — trace the relevant system flow end-to-end with `file:line` references.
- **PROVEN_USED analyzer** — for each symbol/behavior to change, find evidence (tests, docs, callsites) and classify PROVEN_USED vs NON_PROVEN_USED.
- **Pattern & reuse scout** — existing clients, handlers, helpers, and fixtures that can be reused.

Report findings concisely in the main window — no speculative code.

# Phase 2: Design

Launch up to 3 Plan agents in parallel when complexity warrants. For straightforward tasks, 1 agent is enough; for trivial tasks (single-line renames), skip this phase.

Example perspective splits:

- Simplicity vs performance vs maintainability.
- Minimal change vs clean architecture vs prevention.

Produce a **draft recommended approach** — not the final plan. It goes into Phase 4 as input.

# Phase 3: Draft Review

1. Read the critical files identified by Phase 1 agents.
2. Use `AskUserQuestion` **only** for scope or approach ambiguity that is cheaper to resolve now than during adversarial rounds. Do not ask plan-approval questions here — that is `ExitPlanMode`'s job in Phase 7.
3. Bundle the draft approach and the user's clarifications into a handoff packet for Phase 4.

# Phase 4: Adversarial Review (always applied)

Invoke `/1337-review` on the draft approach:

```
/1337-review <topic-or-ticket> --no-impl --plan <depth-flag> [--no-jira] [--fix-scan]
```

- `<depth-flag>` forwards the depth flag selected in Phase 0 (default `--standard`).
- `--no-impl` is **required**. It stops `/1337-review` after Phase 4 (Safety Scan), skipping its internal Phase 5 (Implementation Plan, which would otherwise invoke `/1337-subagent-strategy` a second time).
- `--plan` is **required**. It tells `/1337-review` to stamp the active plan file with the `planning-checkpoints` sentinel (`reviewed-by: 1337-review @ <date>`) on completion. Consumed by the `pre-exit-plan-mode-offer-1337-review.sh` hook to gate `ExitPlanMode`.
- `--no-jira` forwards if set.
- `--fix-scan` forwards if set.

Capture the adversarial findings table (ID | Severity | Finding | Mitigation). If the review produces findings marked HIGH severity that invalidate the draft approach, loop back to Phase 2 with the findings in hand — do not silently patch them.

# Phase 5: Subagent Wave Decomposition (always applied)

Invoke `/1337-subagent-strategy` against the post-review approach:

```
/1337-subagent-strategy --plan --dry-run [--solo]
```

- `--plan` applies the strategy to the current active plan context.
- `--dry-run` is **required**. Planning-only — outputs the wave table without executing. Execution happens after the user approves the plan via `ExitPlanMode`.
- `--solo` forwards if set (table produced but flagged main-window-only).

Capture the wave table and the critical-path / reconciliation notes.

# Phase 6: Final Plan Write

Write to the plan file path from the plan-mode system reminder. Sections in order:

1. **Context** — why this change, what prompted it, intended outcome.
2. **Recommended approach** — single approach only (not alternatives).
3. **Adversarial Findings Table** — output from Phase 4, ranked by severity, with mitigations.
4. **PROVEN_USED / Reuse Table** — existing functions and utilities to reuse, with `file:line` references from Phase 1.
5. **Subagent Wave Table** — output from Phase 5.
6. **Critical Files** — paths to be modified.
7. **Verification** — how to test the changes end-to-end (build, tests, manual steps).
8. **Planning checkpoints** (trailing HTML comment block, machine-readable):

   ```
   <!-- planning-checkpoints
     reviewed-by: 1337-review @ <YYYY-MM-DD>
     decomposed-by: 1337-subagent-strategy @ <YYYY-MM-DD>
   -->
   ```

   If `/1337-review --plan` already stamped `reviewed-by:`, do not duplicate — append `decomposed-by:` to the existing block. Consumed by the `pre-exit-plan-mode-offer-1337-review.sh` PreToolUse hook to gate `ExitPlanMode`.

Keep the plan concise enough to scan quickly, detailed enough to execute without guessing.

# Phase 7: ExitPlanMode

Call `ExitPlanMode` to request user approval. Do not ask approval via text or `AskUserQuestion` — `ExitPlanMode` is the approval mechanism.

# Skill Integration Reference

| Phase | Skill | Condition | Purpose |
|-------|-------|-----------|---------|
| 0 | `/use-jira` | Topic is a ticket ID and not `--no-jira` | Fetch ticket context, ACs, dev notes |
| 1 | Explore agents | Always | Map codebase, trace flows, PROVEN_USED |
| 2 | Plan agents | Default | Draft approach |
| 4 | `/1337-review --no-impl` | **Always** | Adversarial review of draft |
| 5 | `/1337-subagent-strategy --dry-run` | **Always** | Wave decomposition |
| 7 | `ExitPlanMode` | Always | Request user approval |

# Safety Rules

1. **Never skip Phase 4 or Phase 5.** They are the defining steps of this skill — without them, this is just `/plan`.
2. **Always pass `--no-impl` to `/1337-review`.** Otherwise its Phase 5 produces a wave table that collides with Phase 5 here.
3. **Always pass `--dry-run` to `/1337-subagent-strategy`.** Planning-only. Execution happens after approval.
4. **Only the plan file is writable during planning.** Plan mode enforces this; do not attempt other edits.
5. **No AI co-author lines** in any artifact, per global CLAUDE.md.
6. **Verify file paths before citing them.** Memory and older agent reports may be stale — confirm with `Read`/`Grep` before putting a `file:line` reference into the plan.
7. **Do not ask plan-approval via text or AskUserQuestion.** Use `ExitPlanMode`.
8. **`/1337-review` gates `ExitPlanMode`, enforced via blocking hook.** A PreToolUse hook (`~/.claude/hooks/pre-exit-plan-mode-offer-1337-review.sh`) returns `permissionDecision: "deny"` when the plan file lacks `reviewed-by: 1337-review` (or `reviewed-by: skipped`) inside a `planning-checkpoints` HTML comment block. The agent **cannot** call `ExitPlanMode` until the sentinel is present. The deny reason instructs the agent to offer the user (via `AskUserQuestion`) Run / Skip / Cancel. Do not bypass by hand-stamping `reviewed-by:` unless the user has explicitly waived review.
