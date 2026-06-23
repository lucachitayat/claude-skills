---
name: 1337-easy-wins
description: Scan Jira backlog for easy-win tickets — small, low-risk, unblocked. Ranks by effort-to-value and hands to /1337-ticket-pipeline. Use for warm-up tickets, low-effort debt burndown, or onboarding. Skip for general backlog grooming.
version: 2026-05-19
---

# 1337 Easy Wins

Scan the Jira backlog and surface tickets that are cheap to finish and unlikely to blow up. Use when:
- The user wants a warm-up ticket between larger pieces of work
- Sprint has capacity and the team wants to burn down low-effort debt
- Onboarding someone who needs a gentle first issue

The skill is **read-only against Jira**. It never transitions tickets, assigns anyone, or comments. Its only side effect is an optional local report file.

## Invocation

```
/1337-easy-wins [options]

━━━ Scope ━━━
  --project <KEY>       Jira project key (e.g. OBEL, PC). Required unless inferable from cwd/AGENTS.md
  --board <id>          Restrict to a specific board/sprint backlog
  --component <name>    Filter by component
  --label <label>       Filter by label (repeatable)
  --assignee <user>     Filter by assignee (default: unassigned + current user)
  --limit <N>           Max candidates to surface (default: 10)

━━━ Heuristics ━━━
  --max-story-points <N>  Cap story points (default: 3)
  --include-bugs          Include Bug issuetype (default: true)
  --include-chores        Include Task/Chore issuetype (default: true)
  --exclude-epics         Skip anything tagged as an Epic (default: true)
  --fresh-only            Only tickets created/updated in last 90 days (default: on)
  --stale-ok              Allow tickets untouched >90 days (default: off — stale often = hidden blockers)

━━━ Output ━━━
  --report <path>       Write markdown report (default: ~/.claude/plans/easy-wins-<YYYY-MM-DD>.md)
  --no-report           Print shortlist only, no file
  --json                Also emit machine-readable JSON alongside the report

━━━ Presets ━━━
  --warmup              --limit 3 --max-story-points 2   (pick-me-one mode)
  --sprint-sweep        --limit 20 --max-story-points 5  (fill remaining capacity)
```

If `--project` is omitted, try to infer from `AGENTS.md` / `AGENTS.local.md` in cwd or git root before prompting.

## Workflow

### Phase 0: Scope & inference

1. Parse flags. Resolve project key (flag → AGENTS.md → prompt).
2. If running inside a worktree, read `AGENTS.local.md` from the master path, not the worktree copy (per core.md).
3. Confirm scope with the user **only if** the project key had to be guessed or the filter set returns 0 candidates.

### Phase 1: Backlog fetch

Pull candidate tickets via the available Jira integration in this order of preference:
1. `/use-jira` skill if present in the project
2. Atlassian MCP (`mcp__claude_ai_Atlassian__*`) if authenticated
3. `jira` CLI / `acli` if on PATH
4. Raw `gh` / REST as last resort (requires `JIRA_TOKEN` env)

Base JQL template:
```
project = <KEY>
  AND statusCategory != Done
  AND issuetype in (Bug, Task, Chore, Story)
  AND (assignee = currentUser() OR assignee is EMPTY)
  AND resolution = Unresolved
  AND (labels is EMPTY OR labels not in (blocked, needs-design, needs-spec))
ORDER BY updated DESC
```
Adjust clauses from flags. Fetch ≤ 100 rows; let the scoring step trim.

### Phase 2: Scoring

Score each candidate on four axes (0–3 each; higher = easier):

| Axis | 3 (great) | 2 (ok) | 1 (meh) | 0 (disqualify) |
|------|-----------|--------|---------|----------------|
| **Spec clarity** | ACs present + repro steps | Clear title + description | Vague description | No description / placeholder |
| **Size** | ≤1 SP or obvious one-liner | 2 SP or single-file | 3 SP or single-module | > 3 SP / "needs investigation" |
| **Risk** | No compliance/PII/billing/auth | Peripheral to hot paths | Touches shared infra | Touches compliance/billing/auth |
| **Readiness** | No open questions, no blockers | Minor unanswered comment | Waiting on design | Blocked-by link / "needs X first" |

Any `0` in any axis disqualifies the ticket. Rank remaining by total score desc, then by `updated` desc as tiebreaker.

**Red flags that force disqualification** regardless of score:
- Linked blocker issue still open
- Description contains "spike", "investigate", "figure out", "TBD"
- Labelled `needs-design`, `needs-spec`, `blocked`, `on-hold`
- Compliance-sensitive areas (opt-out, PII, billing, auth) — these deserve the full pipeline, not the easy-wins lane
- Tickets older than 180 days without updates (almost always a hidden reason they're still open)

### Phase 3: Enrichment

For the top N survivors, fetch additionally:
- Comment count + whether latest comment is from reporter (open question) or closed-loop
- Linked issues (blocks / is-blocked-by / relates-to)
- Branch/PR links if present (a ticket with an abandoned branch is NOT an easy win — it's a revival)

Skip enrichment for candidates that won't make the shortlist — keep it cheap.

### Phase 4: Report

Produce a shortlist table:

| Rank | Key | Title | SP | Score | Why easy | Watch out for |
|------|-----|-------|----|----|----------|---------------|
| 1 | OBEL-1234 | Short title | 2 | 11/12 | Clear ACs, single handler | Touches shared DTO |

Plus a short "passed over" section listing 3–5 tickets that looked close but were disqualified, with the reason. This teaches the user what the skill filters on and catches mis-scoring.

Finally, a **next step** line:

> Pick one and I'll queue it into `/1337-ticket-pipeline <KEY> --standard`. Or say "more detail on <KEY>" for a deeper read.

### Phase 5: Handoff (only if the user picks one)

Do **not** auto-invoke the ticket pipeline. Wait for the user to choose. When they do:
1. Echo the chosen ticket key back
2. Suggest the pipeline flags (`--quick` for 1 SP, `--standard` for 2–3 SP)
3. Hand off — the user runs the pipeline, not this skill

## Output

- Markdown report at `~/.claude/plans/easy-wins-<YYYY-MM-DD>.md` (unless `--no-report`)
- In-chat shortlist table (always)
- Optional JSON sidecar (`--json`) for scripting

## Safety rules

1. **Read-only**: never transition, comment, assign, or edit Jira tickets.
2. **No auto-pipeline**: surfacing a ticket ≠ committing to work it. User picks.
3. **Don't cache**: re-query every invocation. Backlogs change.
4. **Respect compliance scope**: compliance-sensitive tickets are disqualified here by design. Route those through `/1337-ticket-pipeline --standard` instead.
5. **Verify before recommending**: if a ticket claims "1-line change", eyeball the referenced file/line before calling it an easy win — links rot.
