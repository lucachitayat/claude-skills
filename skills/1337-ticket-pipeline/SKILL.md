---
name: 1337-ticket-pipeline
description: "End-to-end Jira ticket pipeline: research → adversarial review → Kent Beck TDD → parallel subagent execution → self-review. Use to implement a Jira ticket fully. Skip for plan-only (use /1337-planning) or quick fixes."
version: 2026-05-19
---

# 1337 Ticket Pipeline

End-to-end ticket implementation pipeline that takes a Jira ticket (plus optional meeting notes, API specs, and screenshots) through structured research, adversarial review, Kent Beck TDD planning, parallel subagent execution, and self-review. Prompts the user for context at 5 mandatory checkpoints.

# Invocation

```
/1337-ticket-pipeline <ticket-id> [options]

━━━ Pipeline Depth ━━━
  --quick        Research + implement (skip adversarial, skip TDD wave tables)
  --standard     Research + adversarial + TDD + implement (default)
  --deep         Full pipeline + /1337-review of PR + /use-azure live data
  --plan-only    Research + adversarial + plan file, no implementation

━━━ Optional Flags ━━━
  --no-jira      Skip Jira fetch (user provides context directly)
  --no-review    Skip post-implementation /1337-review
  --with-arch    Generate architecture diagram via rna-mcp
  --solo         No subagent delegation — main window only
  --no-commit    Skip commit/push/PR (just implement and verify)

━━━ Presets ━━━
  --full         --deep --with-arch
  --lite         --quick --no-jira --no-review
```

If invoked without flags, default to `--standard`. If ambiguous, present the menu and ask.

# Pipeline Overview

```
Phase 0: Intake ←── user provides context (CP-0)
    ↓
Phase 1: Research (parallel Explore agents)
    ↓ ←── user confirms scope (CP-1)
Phase 2: Adversarial Review (parallel Plan agents)
    ↓ ←── user reviews findings (CP-2)
Phase 3: Implementation Plan (TDD wave tables)
    ↓ ←── user approves plan (CP-3)
Phase 4: Execution (RED → GREEN → REFACTOR)
    ↓
Phase 5: Verification (build, test, format)
    ↓ ←── user approves ship (CP-4)
Phase 6: Ship (commit, push, draft PR)
    ↓
Phase 7: Self-Review (/1337-review on PR)
```

# Phase 0: Intake & User Prompting

1. Parse ticket ID and flags from invocation
2. If not `--no-jira`: invoke `/use-jira <ticket>` for full context (ACs, description, dev notes)
3. **CP-0 — Prompt the user**:

> **Context gathering** — I'm starting work on `<TICKET-ID>`.
>
> Please share any of the following that apply:
> - Meeting notes or transcripts (Krisp, etc.)
> - API specs or endpoint screenshots
> - Design docs or architecture diagrams
> - Constraints, deadlines, or dependencies
> - Related PRs or branches to reference
> - Anything the ticket description doesn't capture
>
> Or say **"just the ticket"** to proceed with Jira context only.

4. Wait for user response. Absorb all provided context.
5. **Autonomy gates** (from /1337-review):
   - SIGNAL: Clear problem statement, ticket, or failing test?
   - CONTRACT: Can expected behavior be derived from code/tests/docs?
   - SCOPE: Is the change boundary well-defined?
   - If any gate fails → ask the user before proceeding

# Phase 1: Research (Parallel Agents)

Launch up to 3 Explore agents simultaneously. Tailor agent focus to the ticket type.

## Default Agent Allocation

**Agent 1 — Current Flow Tracer**
- Trace the system flow end-to-end with exact file:line references
- Identify the "slice": entrypoint, inputs, outputs, state mutations
- Map event/message flows, API call chains, data persistence paths

**Agent 2 — PROVEN_USED Analyzer**
- Enumerate all symbols/behaviors being changed
- For each: check tests, docs, callsites (stop at first evidence)
- Classify as PROVEN_USED or NON_PROVEN_USED
- Report: symbol | evidence (file:line or "none found") | classification

**Agent 3 — Pattern & Reuse Scout**
- Find existing patterns to reuse (clients, handlers, repositories, test helpers)
- Check for related branches or PRs in the same feature area
- Identify test fixtures and helpers that can be extended

## After Research

**CP-1 — Prompt the user**:

> Based on research, this ticket involves:
> 1. [discovered sub-task A]
> 2. [discovered sub-task B]
> 3. [discovered sub-task C]
>
> Should all be in scope, or defer any to follow-up tickets?

Present the PROVEN_USED table and key architectural findings. Wait for user confirmation.

# Phase 2: Adversarial Review

Skip if `--quick`. Launch 3 parallel Plan agents, each attacking the proposed approach from a different angle.

**Agent 1 — Architecture Risks**
- Coupling, event flow correctness, race conditions
- Error handling gaps, failure cascades
- Does the plan fight existing patterns or create inconsistencies?

**Agent 2 — Contract & API Risks**
- Payload mismatches with external consumers
- Missing error states, backwards compatibility
- HTTP semantics, naming, backwards compatibility

**Agent 3 — Edge Cases & Failure Modes**
- Concurrent requests, deployment ordering, data integrity
- Rollback scenarios, operational concerns (monitoring, debugging)
- Compliance-sensitive operations (opt-out, PII, billing)

## After Adversarial Review

Synthesize findings into a ranked table:

| ID | Severity | Finding | Mitigation |
|----|----------|---------|------------|

**CP-2 — Prompt the user**:

> Here are the adversarial findings ranked by severity.
> [table]
>
> Any to override, accept differently, or add?
> Or say **"looks good"** to proceed.

Incorporate user feedback into the plan.

# Phase 3: Implementation Plan (Kent Beck TDD)

## Core XP Principles

1. **Test first** — tests express intent before implementation exists. The test IS the spec.
2. **Fake it till you make it** — start with the simplest possible implementation. Then generalize.
3. **Triangulation** — add tests that force generalization. One test can be faked; multiple tests with different inputs demand real logic.
4. **Obvious implementation** — when the path is clear, just write it. Don't fake what's obvious.
5. **Small steps** — each RED-GREEN cycle should be < 10 minutes of work. If bigger, break it down.
6. **One behavior per test** — each test asserts one thing. Test names describe the behavior, not the implementation.

## Red-Green-Refactor Cycle

```
┌──────────────────────────────────────────────────────────┐
│  RED: Write a test that describes ONE new behavior       │
│  ↓                                                       │
│  Verify: test fails for the RIGHT reason (not a typo)    │
│  ↓                                                       │
│  GREEN: Write the SIMPLEST code to make it pass          │
│  ↓  (fake it, then make it real via triangulation)       │
│  Verify: all tests pass (new + existing)                 │
│  ↓                                                       │
│  REFACTOR: Remove duplication, improve names, extract    │
│  ↓  helpers — WITHOUT changing behavior                  │
│  Verify: all tests still pass                            │
│  ↓                                                       │
│  Loop: next RED for next behavior                        │
└──────────────────────────────────────────────────────────┘
```

## Batch RED for Subagent Efficiency

Beck's cycle is one-test-at-a-time in a human loop. With subagents, batch: write ALL failing tests for a phase in one RED wave (agents parallelize across test files), then GREEN all at once.

Key discipline: **after GREEN, every test must pass. No skipping. No `[Skip]` attributes. No "we'll fix that later."**

## Wave Table Template

For each implementation phase, produce a wave table:

| Wave | Step | Task | Who | Fg/Bg | Files | Rationale |
|------|------|------|-----|-------|-------|-----------|
| N | RED/GREEN/REFACTOR | Description | Main/Agent | Fg/Bg | file paths | Why this allocation |

### Subagent Allocation Rules

**Never delegate** (quality ceiling):
- Core architecture decisions (branching logic, concurrency strategy)
- Compliance-sensitive logic (opt-out, PII, billing, auth)
- Commit messages and PR descriptions
- Final review / reconciliation after parallel work
- Scope decisions and tradeoff calls

**Always delegate** (context conservation):
- Test writing when spec is clear from the plan
- Formatting runs (dotnet format, prettier, rustfmt)
- Test execution (background)
- Scaffolding files that mirror existing patterns (new handler mirroring existing one)
- Documentation updates

**Parallel when**: different files, non-overlapping changes
**Sequential when**: one task depends on types/interfaces from another

### Reconciliation Protocol

After parallel agent work on the same phase:
1. Main reads all changed files
2. Verify no conflicts or overlapping edits
3. Build to confirm compilation
4. Format to normalize style
5. Run tests on affected project

## Plan File

Write the implementation plan to the plan file. Include:
- Adversarial findings table with mitigations
- PROVEN_USED impact table
- Wave tables for each phase
- Open items / blocking dependencies

**CP-3 — Enter plan mode and present for user approval.**

# Phase 4: Execution

Execute each implementation phase following its wave table and RGR cycle.

## Per-Phase Execution

```
1. RED wave:
   - Launch agent(s) to write failing tests per wave table
   - Build → verify tests fail for the RIGHT reason (compilation errors, not typos)

2. GREEN wave:
   - Main handles design-judgment files
   - Agent(s) handle well-specified scaffolding (parallel where possible)
   - Build + run tests → verify ALL tests pass

3. REFACTOR wave:
   - Format changed files (dotnet format / prettier / rustfmt)
   - Review for duplication, extract helpers if warranted
   - Run tests → verify still pass

4. Move to next phase
```

## Handling Test Failures in GREEN

If tests fail after GREEN implementation:
1. Read the failure message — is it a real bug or a test setup issue?
2. Fix the implementation, not the test (tests express intent)
3. If the test expectation is wrong (spec changed), update test AND document why
4. Re-run full suite before proceeding

# Phase 5: Verification

Ascending-cost validation loop:

1. **Format**: `dotnet format` / `prettier` / `rustfmt` on changed files
2. **Compile**: `dotnet build` / `tsc` / `cargo build` — zero errors
3. **Targeted tests**: `--filter` for changed area — zero failures
4. **Broader suite**: full test project — zero regressions
5. **Integration tests**: if applicable and available
6. **Live data check**: `/use-azure` for production data verification (`--deep` only)

**CP-4 — Prompt the user**:

> All phases complete. Build passes. [N] tests pass, 0 failures.
>
> Changed files:
> [list]
>
> Ready to commit and push? Or review changes first?

# Phase 6: Ship

Skip if `--no-commit`.

1. Stage only intentional files (no accidental formatter changes to unrelated files)
2. Create commit with conventional commit format:
   ```
   feat(scope): [TICKET-ID] Summary of what changed
   
   - Phase A: description
   - Phase B: description
   ```
3. Push to remote with `-u` flag
4. Create draft PR using `/use-git-workflow` or `/ugw`:
   - Title: conventional commit format
   - Body: Scope, Implementation (per phase), Notable Changes, Open Items
   - Reference the ticket: `[TICKET-ID](https://purecars.atlassian.net/browse/TICKET-ID)`

# Phase 7: Self-Review

Skip if `--no-review` or `--quick`.

1. Invoke `/1337-review <TICKET-ID> --no-impl --no-jira` on the PR
2. Report findings to the user
3. If `--deep`: also invoke `/code-review` for a second pass
4. Fix any HIGH severity findings before marking PR ready

# User Prompting Protocol

The pipeline has 5 mandatory checkpoints. **Never skip these.**

| Checkpoint | Phase | What to Ask | Default |
|------------|-------|-------------|---------|
| **CP-0** | Phase 0 | Context: meeting notes, specs, constraints | "just the ticket" |
| **CP-1** | After Phase 1 | Scope: confirm/defer discovered sub-tasks | "all in scope" |
| **CP-2** | After Phase 2 | Findings: override, accept, or add | "looks good" |
| **CP-3** | After Phase 3 | Plan approval via plan mode | approve/edit |
| **CP-4** | After Phase 5 | Ship: commit/push or review first | "ship it" |

### How to prompt
- Use AskUserQuestion at each checkpoint
- Present information concisely (tables, bullets)
- Always offer a default in parentheses
- Wait for response before proceeding

### When to prompt additionally
- Ambiguous requirements discovered during research
- Multiple valid architectural approaches (present options)
- Compliance-sensitive decisions (opt-out, PII, billing)
- Destructive operations (branch deletion, force push)
- External team dependencies (feature flags, API contracts)

# Skill Integration Reference

| Phase | Skill | Condition | Purpose |
|-------|-------|-----------|---------|
| 0 | `/use-jira` | Unless `--no-jira` | Fetch ticket context, ACs, dev notes |
| 1 | Explore agents | Always | Trace flows, PROVEN_USED, pattern discovery |
| 2 | `/1337-review --no-impl` | `--standard`+ | Adversarial review of the plan |
| 3 | Plan agents | Always | TDD wave tables, subagent allocation |
| 4 | Subagents per wave table | Unless `--solo` | Parallel RED/GREEN execution |
| 5 | `/use-azure` | `--deep` only | Live data verification |
| 6 | `/use-git-workflow` or `/ugw` | Unless `--no-commit` | Branch, commit, push, PR |
| 7 | `/1337-review` | `--standard`+ unless `--no-review` | Post-implementation review |
| 7 | `/code-review` | `--deep` only | Second-pass self-review |
| any | `/use-create-case` | When sub-tasks need new tickets | Create follow-up Jira issues |
| any | `rna-mcp:arch-diagram` | `--with-arch` | Architecture visualization |

# Safety Rules

1. **Never skip user checkpoints** — even if the answer seems obvious
2. **Never commit without user approval** (CP-4)
3. **Feature-flag anything** that depends on external team deployments
4. **Defense-in-depth** for compliance operations (opt-out, PII, billing)
5. **No AI co-author lines** in commits (per global CLAUDE.md)
6. **Preserve images** in PR descriptions and issue bodies
7. **Apply artium label** to Jira issues (per global CLAUDE.md)
8. **Verify before recommending from memory** — file paths, functions, flags may have changed
9. **Restore unintentional changes** — if formatter touches unrelated files, `git checkout` them before committing
10. **Run tests before AND after formatting** — format can break compilation in rare cases
