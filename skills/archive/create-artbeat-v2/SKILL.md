---
name: create-artbeat-v2
description: Create a weekly Artbeat report for the PureCars Artifacts Notion database. Gathers PRs from GitHub, de-duplicates against previous Artbeats, asks clarifying questions, drafts in Notion, and logs session comments. Follows the Artbeat Creation Guide v7 (refined from Artbeats #15-17).
version: 2026-04-11
---

# Artbeat Creation Skill

Create a weekly Artbeat report following the Artbeat Creation Guide v7.

# Invocation

```
/create-artbeat-v2 [options]

━━━ Options ━━━
  --quick        Skip clarifying questions, publish PR-derived v1 with #TODO placeholders
  --refresh      Status-only update: refresh PR statuses on an existing draft (merge links, drop draft labels)
  --1by1         Ask clarifying questions one at a time instead of batching
```

If invoked without flags, default to the full interactive flow.

# Prerequisites

- GitHub CLI (`gh`) authenticated with access to `PureCarsLabs/Obelisk`
- Notion MCP server connected (for creating/editing the Artbeat page)
- **Notion MCP tools are deferred** — you must call `ToolSearch` with `"select:mcp__claude_ai_Notion__notion-search,mcp__claude_ai_Notion__notion-fetch,mcp__claude_ai_Notion__notion-update-page,mcp__claude_ai_Notion__notion-create-pages,mcp__claude_ai_Notion__notion-create-comment"` before invoking any Notion tool
- **Notion markdown spec** (if needed for unfamiliar formatting): fetch via `ReadMcpResourceTool` with `server: "claude.ai Notion"`, `uri: "notion://docs/enhanced-markdown-spec"`. Do NOT use `notion-fetch` for this — it will fail. In practice, reference the patterns from previous Artbeats instead of fetching the full spec (see condensed reference in Phase 3).
- **`Date` property is `created_time` (auto-set, read-only)** — do not attempt to set it when creating pages

# Execution Strategy

## Wave Table

| Wave | Task | Who | Fg/Bg | Rationale |
|---|---|---|---|---|
| 0 | ToolSearch for Notion MCP tools | Main | — | Must complete before any Notion calls |
| 1a | `notion-search` for previous Artbeats | Main | Fg | Determines cutoff date and detects existing drafts |
| 1b | GitHub PR queries (merged + open) | Main | Fg | Parallel with 1a; use generous cutoff, refine later |
| 2a | Fetch last 2-3 Artbeats content | Main | Fg | Needs page IDs from Wave 1a |
| 2b | Screenshot detection on candidate PRs | Agent | Bg | Independent once PR list exists; low-priority |
| 3 | Scope filter + de-duplication | Main | — | Judgment: which items are new vs. repeats |
| 4 | Clarifying questions | Main | — | Interactive — requires user input |
| 5 | Draft content | Main | — | Narrative tone, structure, editorial judgment |
| 6 | Notion page creation + session comment | Main | — | Depends on draft content |
| 7 | Final PR status sweep | Main | — | Quick re-check before declaring done |

## Allocation Principles

- **Main window by default**: Artbeat creation is narrative-heavy. Keep drafting, de-duplication, and editorial decisions in the main window.
- **Delegate only mechanical data gathering**: PR queries, screenshot scanning, and PR status re-checks are safe to delegate.
- **Maximize Wave 1 parallelism**: The biggest time save is running Notion search and GitHub queries concurrently. Always do this.

# Pipeline

## Phase 1: Discovery

### 1.1 Find Previous Artbeats
- Use `notion-search` with `data_source_url: "collection://2be34860-cd29-81a6-a666-000b34765efb"` to search within the **PureCars > Artifacts** database. **The `collection://` prefix is required** — the raw data source ID alone won't work as a `data_source_url`.
- Query for "Artbeat" with `page_size: 10` — results are returned in **relevance order, NOT date order**. You must manually identify the most recent by comparing timestamps.
- Identify the most recent Artbeat number and its date — this is the **cutoff date**
- **Check for existing drafts:** If a page named "Artbeat #N (DRAFT)" already exists, ask the user whether to edit the existing draft (use `--edit` flow) or create a new one. Do not silently create a duplicate.
- Read the last 2-3 Artbeats to build a de-duplication set of already-reported items

### 1.2 Gather PRs
Run these GitHub API queries to collect PR data:

```bash
# Merged PRs from team members since cutoff date
GH_PAGER=cat gh api "repos/PureCarsLabs/Obelisk/pulls?state=all&per_page=100" \
  --jq '[.[] | select(.merged_at != null and .merged_at >= "CUTOFF_DATE") | select(.user.login == "randroid88" or .user.login == "lucachitayat" or .user.login == "akrock") | {n: .number, t: .title, m: .merged_at, u: .user.login}]'

# Open PRs (including drafts) from team members
GH_PAGER=cat gh api "repos/PureCarsLabs/Obelisk/pulls?state=open&per_page=50" \
  --jq '[.[] | select(.user.login == "randroid88" or .user.login == "lucachitayat" or .user.login == "akrock") | {n: .number, t: .title, u: .user.login, l: [.labels[].name], draft: .draft}]'
```

### 1.3 Scope Filter
**Only include autominer-scoped PRs or work that directly influences autominer.**

- Include: titles containing `(autominer)`, `[TAM-###]`, or autominer-related keywords
- Include: Artium agent skills, dev workflow tools, and internal tooling PRs built during the engagement (group under "AI-assisted development workflow improvements")
- Exclude: PRs scoped to other domains — `(interconnect)`, `(Accounts)`, `(Incentives)`, `(menu)`, etc.
- Exclude: PRs with the `do-not-merge` label
- Global security/dependency patches: only include if they specifically affect autominer

**Curate, don't dump.** Apply judgment to present a focused draft. For any PRs you choose to exclude, list them in a session log comment with reasoning (e.g., "Omitted: #1234 — interconnect-only, no autominer impact; #5678 — do-not-merge, stalled"). The user can review and add back anything they want. Over-inclusion creates more editing work than under-inclusion.

### 1.4 De-duplication
Cross-reference gathered PRs against previous Artbeats:
- PR listed as open/in-progress before and now merged → mention as "Completed" (consolidated, not repeated in full)
- Work already described as completed → do NOT re-list
- PRs on hold with no status change → omit
- Open PRs from previous Artbeat with no status change → omit
- Open PRs with significant new progress → re-list with only NEW work in sub-bullets

### 1.5 Screenshot Detection & Download
Check PR bodies for potential demo content:

```bash
GH_PAGER=cat gh api "repos/PureCarsLabs/Obelisk/pulls/$PR_NUM" \
  --jq '{n: .number, has_images: (.body | test("!\\[|png|jpg|gif|screenshot|image"; "i"))}'
```

For PRs with images, extract URLs and context labels:
```bash
GH_PAGER=cat gh api "repos/PureCarsLabs/Obelisk/pulls/$PR_NUM" \
  --jq '.body' | grep -B2 'user-attachments'
```

**Download strategy:** GitHub `user-attachments` URLs require auth and do NOT render in Notion (404 for unauthenticated requests). Download them locally using the `gh` auth token:

```bash
mkdir -p ~/code/PureCars/ArtbeatScreenshots/Artbeat${N}
GH_TOKEN=$(gh auth token)
curl -sL -H "Authorization: token $GH_TOKEN" \
  -o ~/code/PureCars/ArtbeatScreenshots/Artbeat${N}/descriptive-name.png \
  "https://github.com/user-attachments/assets/UUID"
```

Verify each download: `file *.png` (should show PNG/GIF image data, not "ASCII text").

After downloading, inform the user the screenshots are saved and ready to drag into the Notion page's Demos section. The Notion MCP does not support binary file uploads — manual drag-and-drop is required.

## Phase 2: Clarifying Questions

**Do NOT draft the Artbeat until answers are received.**

Unless `--quick` is specified, ask these questions (use `--1by1` for one-at-a-time flow):

**Required:**
1. Theme of the week / major milestones?
2. Non-PR work (meetings, demos, planning, research)?
3. For each major item: what problem did it solve and who benefits?
4. What's planned for next week?

**Internal section (required):**
5. General mood and any friction — but also positives and wins
6. Your strategy/approach to any friction
7. Anything needed from Artium colleagues?
8. Help received from Artium colleagues?
9. Any updated project risks?

If `--quick`, skip questions and use `#TODO` placeholders for answers.

## Phase 3: Drafting

### 3.0 Notion Markdown Quick Reference
These are the Notion-flavored Markdown patterns used in Artbeats. Reference this instead of fetching the full spec:
- Empty line between sections: `<empty-block/>` (must be on its own line)
- Divider: `---`
- Synced block reference (for risks): `<synced_block_reference url="{{URL}}">\n\tChildren\n</synced_block_reference>`
- User mention: `<mention-user url="user://UUID"/>`
- Page mention (inline ref, not child page): `<mention-page url="{{URL}}">Title</mention-page>`
- Indentation: use tabs, not spaces
- Escape `>` in headings: `# \> Things We Worked On`
- Bold: `**text**`, Italic: `*text*`
- Line break: `<br>` for line breaks within a block, `<br><br>` for visual paragraph separation within a single Notion text block
- GitHub user-attachment image URLs do NOT render in Notion — download via `gh` auth token to `~/code/PureCars/ArtbeatScreenshots/Artbeat{N}/` and have user drag-and-drop into the page (see Phase 1.5)

### 3.1 Structure
Follow this exact structure:

#### Opening Paragraph
- Narrative, conversational style — NOT blockquote bullets
- Start with "Hi all,"
- **Lead with the single biggest milestone of the week.** Before drafting, explicitly identify the #1 milestone. If a release shipped, that's always the lead. Do not bury it in subsequent sentences.
- 2-3 sentences describing the week's arc
- Non-PR activities go here, NOT repeated as bullets
- **Closing is flexible.** Core elements: (1) invitation for questions/feedback, (2) a sign-off — "Thank you!" or "have a great weekend!" both work, (3) names — order ("Randy and Luca" or "Luca & Randy") and format ("&" vs "and", with or without dash) are all acceptable. During clarifying questions, ask which closing feels right for the week.

#### # \> Things We Worked On
- Target ~10-12 items, but this is soft guidance — work waxes and wanes. High-activity weeks may reach 15; quieter weeks may be 8. Use thematic grouping (below) to keep longer lists scannable.
- **Thematic grouping:** Cluster related items under a plain-text header line (not a markdown heading). Common groups:
	- "Development tooling and code improvements"
	- "AI-assisted development workflow improvements"
	- "Platform / interconnect improvements (Andrew Krock)"
- **Merged PRs:** Description only, NO link. The absence of a link signals "merged". Reword PR titles into natural language.
- **Open/Draft PRs:** Include `[PR](url)` link with context sub-bullet. The link itself signals "still open" — no explicit "In Progress" label needed.
- **Partially complete work:** Add parenthetical status annotation
- **Consolidated items:** Multiple related PRs → one line
- **Milestone achievements:** Bold + optional emoji
- **Previously open, now completed:** Optionally consolidate multiple completed items into one summary bullet (e.g., "Finalized and deployed several open items from last week: X, Y, Z"). This is a style choice — individual "Completed: X" lines also work.
- **Andrew Krock's contributions:** Listed at END under a thematic grouping header with "(Andrew Krock)" suffix (e.g., "Platform / interconnect performance improvements (Andrew Krock)"). Same link rules as everyone — links on open, none on merged. Omit the section entirely if he had no notable activity that week.
- Sub-bullets explain "why" and "so what" — not restate the feature. Only add when context adds real value.

#### # \> Demos
- Only include if screenshots/demos are provided — omit entirely if none
- Each demo: `## Subtitle` + screenshot below
- If not yet available: `#TODO: Add screenshot for <description>`
- If screenshots contain customer-like data: add redaction note
- GitHub user-attachment URLs do NOT work in Notion — images are downloaded in Phase 1.5 to `~/code/PureCars/ArtbeatScreenshots/Artbeat{N}/` for user to drag-and-drop

#### # \> Things We Plan to Work on Next
- Bullet points of upcoming focus areas

#### --- (separator)

#### # INTERNAL ONLY:

#### # General Mood on The Ground
Must be balanced and strategic — never one-sided negative. Include:
1. Strategy/approach to any friction
2. Balanced positives alongside negatives with specific examples
3. Honest self-assessment where applicable
4. Client relationship dynamics with nuance
5. Notable meetings or collaborations
6. Potential sales opportunities (highlight these)
7. Technical blockers
8. Company-wide announcements

Screenshots can appear in internal sections when they add context (e.g., relationship-building evidence, Slack excerpts). Same manual-upload caveat applies.

#### # Updated Project Risks
- Reference synced blocks from previous Artbeats for ongoing risks
- If no risks: "N/A this week"

#### # Things We Need from Others at Artium
- Tag specific people when needed
- If nothing: "N/A this week"

#### # Things We Got Help on From Others at Artium
- Reference Slack discussions with links, name person and what they helped with
- If none: "N/A this week"

### 3.2 TODO Pattern
Use `#TODO: <action needed>` anywhere user confirmation or action is required. All TODOs must be resolved before publishing.

## Phase 4: Notion Publishing

### 4.1 Create Page
- **Database:** PureCars > Artifacts
- **Data source ID:** `2be34860-cd29-81a6-a666-000b34765efb`
- **Properties:** Name = "Artbeat #N" (increment from previous), Type = "Artbeat"
- Use `notion-create-pages` with `parent: { type: "data_source_id", data_source_id: "2be34860-cd29-81a6-a666-000b34765efb" }`
- **Quirk:** `notion-update-page` requires the `properties` field even for `update_content` commands — pass `properties: {}` when only editing content

### 4.2 Session Log Comment
After creating or editing, add a page-level comment:
- Format: `v{N} — {brief summary of changes}`
- v1 is always the initial draft
- Sequential labels: v1, v2, v3, etc.

### 4.3 Final PR Status Sweep
Right before publishing, re-check PR statuses:
- Remove links from newly-merged items
- Update draft labels
- Catch new PRs submitted since initial query

## Phase 5: Post-Draft

Ask the user:
- Any screenshots or demos to include? (live UI, before/after comparisons, tooling screenshots)
- Flag PRs with screenshots detected in Phase 1.5

# Quality Checklist

Before declaring the Artbeat complete, verify ALL of the following:

- [ ] All `#TODO` items resolved
- [ ] No items duplicated from previous Artbeats
- [ ] No `do-not-merge` PRs included
- [ ] All items are autominer-scoped or directly influence autominer (including Artium workflow/tooling PRs)
- [ ] Opening leads with the single biggest milestone of the week
- [ ] Opening tells a narrative (not just bullet points in prose)
- [ ] Non-PR activities are in the opening only, not repeated as bullets
- [ ] Related items grouped under thematic headers (not a flat list)
- [ ] Key items have contextual "why/so what" sub-bullets
- [ ] Open PRs have links; merged PRs do not (links = status signal)
- [ ] Open PRs re-listed from previous Artbeats describe only NEW progress
- [ ] Andrew's contributions under thematic group header at end (if any notable activity)
- [ ] Excluded PRs listed in session log comment with reasoning
- [ ] Demos section included if screenshots provided; omitted if not
- [ ] Screenshots with customer-like data include redaction note
- [ ] Internal section is balanced: strategy + positives + negatives
- [ ] Internal section is separated by ---
- [ ] All three internal subsections present (Risks, Need, Got Help) — "N/A this week" if empty
- [ ] Final PR status sweep completed before publishing
- [ ] No links on merged items
- [ ] Session log comment added with incremented version (v1 for creation, v2+ for every subsequent update including --refresh and --edit)

# Tone Guidelines

- Narrative and conversational in the opening
- Professional but friendly throughout
- Direct and concise in bullet points
- Contextual — explain why things matter with sub-bullets
- Team-oriented ("Hi all", "Meanwhile, Andrew has been...")
- Candid and balanced in internal section
- Credit contributions appropriately
- **Name capitalization:** cauri — lowercase c

# Workflow Variations

## --quick (Quick V1 Exception Flow)
Skip clarifying questions. Publish a PR-derived v1 with `#TODO` placeholders for:
- Opening narrative beyond PR data
- Internal sections
- Next week plans
- Screenshots/demos

## --1by1 (One-by-One Question Flow)
Ask clarifying questions individually instead of batching. Produces faster, more focused answers with less cognitive overhead.

## --refresh (Status-Only Update)
Only change PR statuses on an existing draft:
- Remove links from newly-merged items
- Drop "draft" labels
- Don't touch descriptions unless asked
- Add a session log comment summarizing the status changes (e.g., "v2 — refresh: merged #8303, #8282; dropped draft from #8329")

## --edit (Edit Existing Draft)
Update an existing Artbeat draft with new content (not just PR statuses):
1. Search for the target Artbeat by name using `notion-search` with `data_source_url: "collection://2be34860-cd29-81a6-a666-000b34765efb"`
2. Fetch the page with `notion-fetch` to get current content
3. Use `notion-update-page` with `command: "update_content"` and `content_updates` array of `{old_str, new_str}` pairs (requires `properties: {}` even though no properties are being changed)
4. Add a session log comment with the edit summary
