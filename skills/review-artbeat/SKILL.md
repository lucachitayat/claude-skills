---
name: review-artbeat
description: Adversarial review of an existing Artbeat report. Use to verify PR accuracy against GitHub, run checklist/adversarial rounds, or produce a findings report with optional auto-fix. Skip to create a new Artbeat (use /create-artbeat).
version: 2026-05-19
---

# Review Artbeat

A structured review process for Artbeat reports that adapts adversarial rigor to content quality. Verifies accuracy against source data, checks compliance with the Artbeat Creation Guide, and surfaces issues through escalating challenge rounds.

# Invocation

```
/review-artbeat [target] [options]

━━━ Target ━━━
  #N             Review Artbeat #N (e.g., #18)
  --latest       Review the most recent Artbeat (default)
  --draft        Review the most recent draft (searches for "(DRAFT)" suffix)

━━━ Review Depth ━━━
  --quick        Checklist pass only — no adversarial rounds, no PR verification
  --standard     Checklist + 3 adversarial rounds + PR spot-check (default)
  --deep         Checklist + 5 adversarial rounds + full PR verification + voice drift analysis

━━━ Optional Flags ━━━
  --fix          Apply suggested fixes directly in Notion after user approval
  --diff         Show before/after for each fix (implies --fix)
  --no-gh        Skip GitHub PR verification (review content only)
  --against #M   Compare against Artbeat #M specifically (default: previous 2-3)
  --focus <area> Focus review on a specific area: accuracy | structure | tone | internal

━━━ Presets ━━━
  --full         --deep --fix --diff
  --lite         --quick --no-gh
```

If invoked without flags, default to `--standard`. If the target is ambiguous, search Notion and ask.

# Prerequisites

- Notion MCP server connected (for fetching/editing Artbeat pages)
- **Notion MCP tools are deferred** — you must call `ToolSearch` with `"select:mcp__claude_ai_Notion__notion-search,mcp__claude_ai_Notion__notion-fetch,mcp__claude_ai_Notion__notion-update-page,mcp__claude_ai_Notion__notion-create-comment,mcp__claude_ai_Notion__notion-get-comments"` before invoking any Notion tool
- GitHub CLI (`gh`) authenticated with access to `PureCarsLabs/Obelisk` (unless `--no-gh`)
- Previous Artbeats accessible in the PureCars > Artifacts database (data source ID: `2be34860-cd29-81a6-a666-000b34765efb`)

# Execution Strategy

## Wave Table

| Wave | Task | Who | Fg/Bg | Rationale |
|---|---|---|---|---|
| 0 | ToolSearch for Notion MCP tools | Main | — | Must complete before any Notion calls |
| 1a | `notion-search` + `notion-fetch` for target Artbeat | Main | Fg | Need content before any review |
| 1b | `notion-fetch` for previous 2-3 Artbeats | Main | Fg | Parallel with 1a; needed for de-dup check |
| 1c | GitHub PR queries (merged + open since cutoff) | Main | Fg | Parallel with 1a/1b; needed for accuracy check |
| 2 | Checklist pass | Main | — | Sequential; requires all Wave 1 outputs |
| 3 | Adversarial rounds (sequential) | Main | — | Each round builds on prior findings |
| 4 | Findings synthesis + report | Main | — | Judgment: prioritize and de-dup findings |
| 5 | Apply fixes (if `--fix`) + session comment | Main | — | Requires user approval per fix |

## Allocation Principles

- **Main window throughout**: Review is judgment-heavy. Every phase requires editorial assessment.
- **Parallelize only data gathering**: Wave 1 runs Notion and GitHub queries concurrently. Everything after is sequential.
- **No subagent delegation**: Content review cannot be meaningfully parallelized. The adversarial rounds must be serial because each builds on prior findings.

# Pipeline

## Phase 0: Intake

1. Parse target, depth, and flags
2. Call `ToolSearch` to load Notion MCP tools
3. Resolve target:
   - `#N` → search for "Artbeat #N" in the Artifacts database
   - `--latest` → search for "Artbeat" with `page_size: 5`, identify most recent by date
   - `--draft` → search for "Artbeat" and look for "(DRAFT)" suffix
4. If target not found, report and stop

## Phase 1: Data Gathering (Parallel)

### 1.1 Fetch Target Artbeat
- Use `notion-search` with `data_source_url: "collection://2be34860-cd29-81a6-a666-000b34765efb"` to find the target page
- Use `notion-fetch` to retrieve full page content
- Extract: title, all sections, PR references (numbers and links), structure

### 1.2 Fetch Previous Artbeats
- Fetch the 2-3 Artbeats immediately preceding the target
- Build a **reported items set**: every PR number, work item, and narrative topic already covered
- If `--against #M` is specified, include that specific Artbeat

### 1.3 Fetch GitHub PR Data (skip if `--no-gh`)
- Determine the cutoff date from the previous Artbeat's date
- Run these queries:

```bash
# Merged PRs from team members since cutoff
GH_PAGER=cat gh api "repos/PureCarsLabs/Obelisk/pulls?state=all&per_page=100" \
  --jq '[.[] | select(.merged_at != null and .merged_at >= "CUTOFF_DATE") | select(.user.login == "randroid88" or .user.login == "lucachitayat" or .user.login == "akrock") | {n: .number, t: .title, m: .merged_at, u: .user.login, l: [.labels[].name]}]'

# Open PRs from team members
GH_PAGER=cat gh api "repos/PureCarsLabs/Obelisk/pulls?state=open&per_page=50" \
  --jq '[.[] | select(.user.login == "randroid88" or .user.login == "lucachitayat" or .user.login == "akrock") | {n: .number, t: .title, u: .user.login, l: [.labels[].name], draft: .draft}]'
```

- Build a **ground truth PR set**: actual merged PRs, actual open PRs, actual labels, actual merge dates

### 1.4 Build Review Context

Assemble the review context:
- `artbeat_content`: full text of target Artbeat, section by section
- `reported_items`: set from previous Artbeats
- `pr_ground_truth`: actual PR states from GitHub
- `pr_references`: PR numbers/links extracted from the target Artbeat
- `previous_tone`: opening paragraphs from prior Artbeats (for voice drift analysis in `--deep`)

Present a brief summary to the user: "Reviewing Artbeat #N. Found X items in the report, Y PRs in the period, Z items in previous Artbeats for de-dup."

## Phase 2: Checklist Pass

Run the complete quality checklist from the Artbeat Creation Guide. This is a mechanical pass — no judgment calls, just boolean checks.

### Structural Checks
- [ ] Opening paragraph exists and starts with "Hi all,"
- [ ] Opening leads with the single biggest milestone
- [ ] Opening is narrative prose, not bullet points
- [ ] Non-PR activities appear in opening only, not repeated as bullets
- [ ] Closing has invitation for questions + sign-off + names
- [ ] "Things We Worked On" section exists with escaped heading (`# \> Things We Worked On`)
- [ ] Item count is in reasonable range (8-15)
- [ ] Related items grouped under thematic headers
- [ ] "Things We Plan to Work on Next" section exists
- [ ] Internal section separated by `---` divider
- [ ] "General Mood on The Ground" section exists
- [ ] "Updated Project Risks" section exists (content or "N/A this week")
- [ ] "Things We Need from Others at Artium" section exists (content or "N/A this week")
- [ ] "Things We Got Help on From Others at Artium" section exists (content or "N/A this week")

### Content Checks
- [ ] No unresolved `#TODO` items
- [ ] No items duplicated from previous Artbeats
- [ ] No `do-not-merge` labeled PRs included (cross-reference with GitHub)
- [ ] All items are autominer-scoped or directly influence autominer
- [ ] PR references are well-formed: `[PR #NNNN](url)` link or unlinked text both acceptable (selective de-linking happens in Step 2 cleanup)
- [ ] PR numbers cited match GitHub ground truth (verified in Round 1 / accuracy)
- [ ] Draft PRs (when linked) annotated `\[DRAFT\]` after the link
- [ ] Open PRs re-listed from previous Artbeats show only NEW progress
- [ ] Andrew Krock's items consolidated at end under thematic header
- [ ] Andrew Krock's items have "(Andrew Krock)" suffix on group header; same link rules as other contributors apply
- [ ] Demos section present only if screenshots/demos exist; omitted if not
- [ ] Screenshots with customer-like data include redaction note
- [ ] Internal section is balanced (not one-sided negative)
- [ ] Session log comment exists with version label

### Style Checks
- [ ] "cauri" is lowercase (not "Cauri")
- [ ] Sub-bullets explain "why/so what", not restate the feature
- [ ] Key items have contextual sub-bullets
- [ ] Tone is narrative and conversational in opening, direct in bullets
- [ ] GitHub user-attachment image URLs flagged (don't render in Notion)

Record each failure as a finding (see Finding Record format in Phase 4).

## Phase 3: Adversarial Review (N Rounds)

Skip if `--quick`. Each round applies a different lens to the Artbeat content.

| Round | Challenge Type | Focus |
|---|---|---|
| 1 | **Accuracy Audit** | Cross-reference every PR mentioned against GitHub ground truth. Are merge states correct? Are PR numbers valid? Do descriptions match actual PR content? |
| 2 | **Duplication Probe** | Compare every item against the reported items set from previous Artbeats. Challenge items that look like re-reports. Check that re-listed open PRs describe only genuinely new progress. |
| 3 | **Scope & Filtering** | Challenge every item's inclusion. Is it truly autominer-scoped? Are there PRs in the period that SHOULD be included but aren't (omission errors)? Is Andrew's section properly positioned and consolidated? |
| 4 | **Narrative & Tone** | Read the opening as an Artium stakeholder. Does it tell a coherent story? Is the internal section balanced? Would a reader understand the week's trajectory? Is credit distributed fairly? |
| 5 | **Structural Completeness** | Are all sections pulling their weight? Is the "Next Week" section specific enough to be useful? Are risks up to date? Does the mood section have strategy alongside friction? |
| 6 | **Reader Perspective** | Adopt the viewpoint of someone outside the team. What questions remain unanswered? What jargon is unexplained? What context is assumed? Is the link between work items and business value clear? |
| 7 | **Synthesis** | Consolidate all findings. Rank by impact. Identify the single most important fix. Produce the final findings table. |

**Mode round selection**:
- `--quick`: no rounds (checklist only)
- `--standard`: rounds 1, 3, 5, 7 (accuracy, scope, structure, synthesis)
- `--deep`: all 7

**If `--focus <area>` is specified**, weight the relevant rounds more heavily:
- `--focus accuracy` → expand round 1 to verify every single PR claim
- `--focus structure` → expand round 5 to check every formatting detail
- `--focus tone` → expand round 4 to analyze voice consistency across paragraphs
- `--focus internal` → expand rounds 4 + 5 for internal section depth

### Per-Round Artifact

```
Round: <N>
Focus: <challenge type>
Challenge: <adversarial position — what might be wrong?>
Evidence: <specific text from Artbeat vs. ground truth data>
Verdict: ISSUE_FOUND | CLEAN | NITPICK
Findings: [F-<N>, ...] (if ISSUE_FOUND)
```

## Phase 4: Findings Report

### Finding Record Format

Each issue discovered (from checklist or adversarial rounds) is recorded as:

```
Finding: F-<N>
Section: <"Opening" | "Things We Worked On" | "Demos" | "Next Week" | "Internal: Mood" | "Internal: Risks" | "Internal: Need" | "Internal: Got Help" | "Meta">
Severity: HIGH | MEDIUM | LOW
Category: accuracy | duplication | scope | tone | structure | completeness | style
Issue: <one sentence description>
Evidence: <what the Artbeat says vs. what should be true>
Suggested Fix: <specific text replacement, addition, or removal>
```

**Severity definitions**:
- **HIGH**: Factual error, duplicated content, missing required section, included `do-not-merge` PR, malformed PR reference (wrong number, broken link, draft missing `\[DRAFT\]` annotation)
- **MEDIUM**: Tone imbalance, missing context sub-bullet, scope edge case, weak narrative opening, incomplete internal section
- **LOW**: Style nitpick, minor wording improvement, optional structural enhancement

### Report Output

Present the findings as a ranked table:

```
## Artbeat #N Review — Findings Report

Depth: <quick|standard|deep>
Checklist: <X/Y passed>
Adversarial rounds: <N completed>
Findings: <H high, M medium, L low>

| ID | Sev | Category | Section | Issue | Fix |
|----|-----|----------|---------|-------|-----|
| F-1 | HIGH | accuracy | Things We Worked On | PR #8303 listed as open but was merged on 2024-03-15 | Remove link, update description to past tense |
| F-2 | MED | tone | Opening | Opening lists activities rather than telling a narrative arc | Rewrite to lead with milestone: "This week we shipped..." |
| ... | ... | ... | ... | ... | ... |
```

After presenting the table, ask the user:
- "Apply all fixes?" (if `--fix` or `--diff`)
- "Apply specific fixes? (list IDs)"
- "Review complete — no fixes needed"

## Phase 5: Fix Application (requires `--fix` or `--diff`)

Skip unless `--fix` or `--diff` is passed. Requires user approval.

### 5.1 Fix Preview (if `--diff`)
For each finding the user approves, show:
```
F-<N>: <issue summary>
Section: <section>

BEFORE:
> <current text>

AFTER:
> <replacement text>

Apply? [y/n]
```

### 5.2 Apply Fixes
- Use `notion-update-page` with `command: "update_content"` and `content_updates` array of `{old_str, new_str}` pairs
- Requires `properties: {}` even when only editing content
- Apply fixes in batch (one `notion-update-page` call with all approved `{old_str, new_str}` pairs)

### 5.3 Session Log Comment
After applying fixes, add a page-level comment via `notion-create-comment`:
- Format: `v{N} — review-artbeat: applied {X} fixes ({H} high, {M} medium, {L} low)`
- Increment version from the latest existing session log comment
- If no fixes applied: `v{N} — review-artbeat: reviewed, no fixes applied ({X} findings noted)`

# Quality Standards for the Review Itself

Before declaring the review complete, verify:

- [ ] All PR references cross-checked against GitHub (unless `--no-gh`)
- [ ] Previous Artbeats consulted for de-duplication (not just the immediate prior)
- [ ] Every finding has specific evidence, not vague assertions
- [ ] Suggested fixes are concrete text, not abstract advice
- [ ] Severity ratings are calibrated (HIGH = factual/structural error, not style preference)
- [ ] Findings are de-duplicated (checklist and adversarial rounds may find the same issue)
- [ ] If `--fix` was used: session log comment added with version increment
- [ ] Omission errors checked: PRs in the period that should be in the Artbeat but aren't

# Skill Integration Reference

| Skill | Phase | When | Purpose |
|---|---|---|---|
| ToolSearch (Notion MCP) | 0 | Always | Load deferred Notion tools |
| `notion-search` | 1 | Always | Find target and previous Artbeats |
| `notion-fetch` | 1 | Always | Retrieve Artbeat content |
| `notion-get-comments` | 0 | Always | Read existing session log for version tracking |
| `gh api` | 1 | Unless `--no-gh` | PR ground truth for accuracy checks |
| `notion-update-page` | 5 | `--fix` or `--diff` | Apply content fixes |
| `notion-create-comment` | 5 | After any fix application | Session log with version |
| `/create-artbeat-v2` | — | Reference only | Quality checklist and structural rules (not invoked) |
