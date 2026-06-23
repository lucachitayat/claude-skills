---
name: create-artbeat
description: Create weekly Artbeat report in PureCars Artifacts Notion DB. Use when drafting a new Artbeat, gathering PRs from GitHub, or de-duplicating against prior Artbeats. Skip to review an existing Artbeat (use /review-artbeat).
version: 2026-05-19
---

# Artbeat Creation Skill

Create a weekly Artbeat report following the Artbeat Creation Guide v6.

# Invocation

```
/create-artbeat [options]

━━━ Options ━━━
  --quick        Skip clarifying questions, publish PR-derived v1 with #TODO placeholders
  --refresh      Status-only update: refresh PR statuses on an existing draft (merge links, drop draft labels)
  --1by1         One `AskUserQuestion` call per question (default batches up to 4)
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
- Exclude: PRs scoped to other domains — `(interconnect)`, `(Accounts)`, `(Incentives)`, `(menu)`, etc.
- Exclude: PRs with the `do-not-merge` label
- Global security/dependency patches: only include if they specifically affect autominer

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

Use `AskUserQuestion`. Batch up to 4 per call; `--1by1` sends one per call. Provide pre-filled options tailored to the filtered PR set; user can always select Other to free-text. Do NOT draft until answers received.

**Batch 1 (required):**
1. Theme / biggest milestone (single-select + Other)
2. Non-PR work to mention in opening (multiSelect)
3. Carried-over open PRs: progress vs. merged vs. omit (one question per PR when >1)
4. Next-week focus (multiSelect)

**Batch 2 (internal):**
5. Mood + strategy for any friction (single-select; free-text for specifics via Other)
6. Needs from Artium (single-select + Other)
7. Help received from Artium (single-select + Other)
8. Updated risks (multiSelect over carry-forwards + new-risk options)
9. Demoable reference Artbeat: which was the last live demo? (default: previous Artbeat)

If `--quick`, skip all and use `#TODO` placeholders.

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
- GitHub user-attachment image URLs do NOT render in Notion — download via `gh` auth token to `~/code/PureCars/ArtbeatScreenshots/Artbeat{N}/` and have user drag-and-drop into the page (see Phase 1.5)

### 3.1 Structure
Follow this exact structure:

#### Opening Paragraph
- Narrative, conversational style — NOT blockquote bullets
- Start with "Hi all,"
- Lead with the biggest milestone
- 1-3 short paragraphs covering the week's arc; lead paragraph names the biggest milestone, follow-on paragraphs cover parallel threads or context
- Non-PR activities go here, NOT repeated as bullets
- End with a friendly closing followed by signoff. Acceptable closing variants:
  - "Please let us know if you have any questions or feedback, and have a great weekend!"
  - "As always, please let us know if you have any questions or feedback. Thank you!"
  - "Please let us know if you have any questions or feedback."
- Signoff: "Randy and Luca" (default) or "Luca & Randy" — either order is acceptable

#### # \> Things We Worked On
- Aim for ~10-12 items max — fewer, higher-impact items
- **PR-cited item** — an item whose primary identifier is a specific PR number — leads with `[PR #NNNN](url)` link followed by a reworded natural-language description, regardless of merge state. Sub-bullets that reference a PR contextually do not need their own link.
- Links serve as both scan-handles for readers and verification handles during review. The `/review-artbeat` pass (or manual cleanup) may selectively strip links from items being folded into milestone narratives before final send.
- **Draft PRs:** Append `\[DRAFT\]` after the link.
- **Partially complete work:** Add parenthetical status annotation (e.g., "(In Progress)") on the group header.
- **Consolidated items:** Multiple related PRs → one line, multiple links acceptable.
- **Milestone achievements:** Bold + optional emoji; a milestone may be a multi-PR theme listed without a single PR link, with sub-bullets describing what shipped.
- **Previously open, now completed:** Use "Completed" prefix; link still present.
- **Andrew Krock's contributions:** Listed at END, consolidated into ≤5 thematic groups, with "(Andrew Krock)" suffix. Use the same `[PR #NNNN](url)` link format as other team members.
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

#### # Updated Project Risks
- Reference synced blocks from previous Artbeats for ongoing risks
- If no risks: `#TODO: Confirm no new or updated risks this week`

#### # Things We Need from Others at Artium
- Tag specific people when needed
- If nothing: `#TODO: Confirm nothing needed from Artium colleagues this week`

#### # Things We Got Help on From Others at Artium
- Reference Slack discussions with links, name person and what they helped with
- If none: `#TODO: Confirm no help received from Artium colleagues this week`

#### # Demoable (since Artbeat #N)
- N = Artbeat covering the last live demo (from Phase 2 Q9; default: previous Artbeat)
- Scope: everything demoable shipped or in-progress since #N, not just this week
- Rank in tiers:
  - **Tier A: Flagship** — customer-facing, high visual impact (3 items max)
  - **Tier B: Strong supporting** — solid visible wins
  - **Tier C: Technical / engineering audience** — traces, platform work
- Each item: title, ticket, PR number(s), status, one-line demo action
- End with **Recommended arc:** 3-item sequence (flagship → win → story)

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
- [ ] All items are autominer-scoped or directly influence autominer
- [ ] Opening tells a narrative (not just bullet points in prose)
- [ ] Non-PR activities are in the opening only, not repeated as bullets
- [ ] ~10-12 items max in "Things We Worked On"
- [ ] Key items have contextual "why/so what" sub-bullets
- [ ] Every PR-cited item leads with `[PR #NNNN](url)` regardless of merge state, including Andrew Krock's
- [ ] Draft PRs included as "In Progress" items with links
- [ ] Open PRs re-listed from previous Artbeats describe only NEW progress
- [ ] Andrew's contributions consolidated (≤5 groups) at end with (Andrew Krock)
- [ ] Demos section included if screenshots provided; omitted if not
- [ ] Screenshots with customer-like data include redaction note
- [ ] Internal section is balanced: strategy + positives + negatives
- [ ] Internal section is separated by ---
- [ ] All three internal subsections present (Risks, Need, Got Help) — with TODOs if empty
- [ ] Demoable section present with tiered ranking + recommended arc
- [ ] Final PR status sweep completed before publishing
- [ ] Draft PRs annotated `\[DRAFT\]` after the link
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

# Gotchas (learned in prod)

- **`synced_block_reference` often fails** `Failed to create block` when the referenced block lives on another page. Fall back: create the page without the risks block, then patch in plain `### Title {toggle="true"}` toggle headings copied from the source Artbeat. Flag `#TODO` to convert back to synced_block_references manually in the Notion UI.
- **`<br>` inline in non-synced toggle bodies** triggers the same create-block failure. Use period-separated prose instead.
- **Em-dashes (`—`)**: avoid. Use `:` for title separators, `;` or `,` for clause joins, plain hyphen `-` only for compound words.
- **`update_content` with `replace_all_matches: true`** can cause Notion to re-serialize unrelated paragraphs; eyeball the full page after bulk text replaces, not just the targeted region.

# Workflow Variations

## --quick (Quick V1 Exception Flow)
Skip clarifying questions. Publish a PR-derived v1 with `#TODO` placeholders for:
- Opening narrative beyond PR data
- Internal sections
- Next week plans
- Screenshots/demos

## --1by1 (Strict One-per-Call)
Send one `AskUserQuestion` call per question instead of batching up to 4. Use when answers are likely to inform subsequent options.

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
