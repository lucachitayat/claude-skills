---
name: 1337-write-pr-review
description: 'Convert PR assessment markdown into PENDING GitHub PR review with inline line-comments via gh api. Triggers: /1337-write-pr-review, severity-tagged draft to post, leave inline comments unsubmitted. Skip AI review from scratch (coderabbit).'
version: 2026-05-19
---

# 1337 Write PR Review

Assessment markdown → PENDING GitHub PR review with inline comments + summary body. Review is left in PENDING state; the human edits and submits.

# Invocation

```
/1337-write-pr-review <pr-ref> [--from <path>] [--event COMMENT|REQUEST_CHANGES|APPROVE]
```

- `<pr-ref>` — PR number (`8243`), `#8243`, full URL, or `current` (infer from `gh pr view`).
- `--from <path>` — assessment markdown. Default: most recent `.reviews/PR*.md` in the current worktree.
- `--event` — omit for PENDING (default, recommended). Explicit value only when user asks.

# Expected assessment shape

Markdown with severity headers. Each inline-eligible finding needs a file path and line number in the body text. Parser is lenient (accepts `file:line`, `file.cs:123`, or prose referencing both).

```
## BLOCKERS
1. **Name of blocker.** `path/to/File.cs:111` — problem. **Fix:** ...

## HIGH-PRIORITY
5. **Name.** `path:line` — problem. **Fix:** ...

## MEDIUM
## LOW / POLISH
```

Findings without a usable `file:line` are routed to the summary body, not inline.

# Rendering guidance

Output rules — apply on every review the skill produces. Pattern source: rtk-ai/rtk PR #1635 issuecomment-4347513048 (automated PR analysis 2-axis tag table).

- **Mandatory inline**: every inline comment leads with a 2×2 markdown table.
  - `Severity` — 🔴 `blocker` / 🟡 `medium` / 🟢 `low` / ⚪ `nit`.
  - `Type` — pick from canonical list: `bug`, `design`, `documentation`, `refactor`, `tests`, `style`, `security`, `performance`. Extend with a one-line justification only when none fit.
- **Recommended in body**: top-level verdict table (`Verdict` / `Top issue` / `Clean win`) plus per-finding tables when there are 2+ findings. Skip body tables on single-finding reviews — the inline already carries the table.
- Separate findings with `---` for visual relief in dense reviews.
- Reproducer examples go in fenced code blocks with aligned `input:` / `result:` labels — never inline backticks split by `→` (the arrow visually merges with the surrounding code spans).
- Heading first-word capitalization (sentence case), unless the first lexical token is a code identifier (`[dev-notes]`) or all-caps proper noun (`SKILL.md`).

## Body layout

All findings live in the body as numbered sections; inline comments are line-anchored detail, not the source of truth. Collapse non-headline findings via `<details>` so the body reads as a TOC. Pattern proven on Obelisk PR #8503.

- **Body H2 title**: `## /1337-review Verdict` — single canonical title across all reviews, no per-PR variation. The literal slash-command form anchors the body in the skill's identity and gives GitHub's TOC sidebar a consistent entry point.
- **Open** by default: verdict block (verdict table + Actionable headline + one-sentence prose), Finding #1 (the headline), and the `## ✅ Positive` section.
- **Collapsed** via `<details><summary><h2>...</h2></summary>`: Findings #2..N, the Recommended-fix subsection inside Finding #1 (when sketch is heavy), and the Verification section.
- **Threshold**: skip collapse entirely for 1–2 findings — the page is already short.
- **Finding #1 selection**: highest-severity finding; ties broken by author judgment of impact. With ≥2 blockers, all blockers stay open (un-collapsed); the most-impactful gets the un-collapsed Finding #1 slot.
- **Headline line** directly under the verdict table: `**Actionable comments posted: N** — 🔴 a / 🟡 b / 🟢 c / ⚪ d` where `N = total body findings`. List only severities present (omit `⚪ 0`, etc.).
- **Inline-anchor convention**: each body finding with an inline comment leads with `*Inline anchor: \`<file:line>\`.*` (italic) directly under its heading. Multi-anchor findings use `Inline anchors: <file:line>, <file:line>`. Findings with no inline anchor (off-diff) omit the line entirely.
- **Recommended fix collapse threshold** — wrap the Recommended-fix subsection inside Finding #1 in `<details><summary><h2>💡 Recommended fix</h2></summary>` when the sketch contains 2+ code blocks OR any single block >20 lines. Author judgment for borderline. When wrapped, inline comments at the bug line point to "Finding #N of the review body" instead of duplicating.
- **`<summary>` heading technique**: `<h2>` for findings (so collapsed titles match Finding #1's heading size); `<strong>` for meta-sections like Verification (visually subordinate, not a finding). Plain `<strong>` on a finding renders too small.
- **`<summary>` HTML constraints**: only inline elements allowed — `<h2>`, `<code>`, `<strong>`, emoji, plain text. No tables, no fenced code, no markdown headings inside `<summary>`. Tables and fences go in the collapsed body.
- **Severity emoji + `<code>` tag** in `<summary>` are deliberately redundant (emoji for skim, `<code>` for unambiguous severity name). Keep both.

### Caveats
- Email/Slack notifications expand all `<details>` — readers on email lose the TOC effect.
- `Cmd-F` doesn't reach into collapsed `<details>`. Findability tax acknowledged.
- Mobile GitHub may auto-expand `<details>` on touch — minor inconsistency with desktop.
- GitHub renders `<h2>` inside `<summary>` at H2 size on the same line as the disclosure triangle (verified live on PR #8503).

## Worked example — body layout

````markdown
## /1337-review Verdict

| | |
|---|---|
| 🔴 **Verdict** | `request-changes` |
| 🐛 **Top issue** | <one-line description of the headline finding> |
| ✅ **Clean win** | <one-line — what's unambiguously good> |

**Actionable comments posted: 5** — 🔴 1 / 🟡 2 / 🟢 2

<one-sentence verdict prose pointing at the headline finding's inline anchor>

---

## 1. <Title of headline finding>

*Inline anchor: `<file:line>`.*

| | |
|---|---|
| 🔴 **Severity** | `blocker` |
| 🐛 **Type** | `bug` |

[full content — prose + repro blocks]

<details>
<summary><h2>💡 Recommended fix</h2></summary>

[fix sketch — code blocks]

</details>

---

<details>
<summary><h2>🟡 2. <Title> — <code>medium</code> / <code>design</code></h2></summary>

*Inline anchor: `<file:line>`.*

| | |
|---|---|
| 🟡 **Severity** | `medium` |
| 🎨 **Type** | `design` |

[full content]

</details>

[Findings #3..N — same shape as Finding #2]

---

## ✅ Positive

- [short tone-balancing bullet]

---

<details>
<summary>🧪 <strong>Verification (post-fix)</strong></summary>

[verification commands]

</details>
````

# Process

1. Resolve PR: `gh pr view <ref> --json number,url,headRefOid,baseRefName,headRefName,title` → extract owner/repo from URL, capture `headRefOid`.
2. Read assessment file (Read tool).
3. Parse findings into `[{severity, path, line, title, body}]`. Preserve author's ordering within each severity tier.
4. For each finding, verify `line` is in the PR diff: `gh pr diff <n> --patch` and confirm the file hunk covers that line. If not in the diff, either retarget to the nearest changed line in that file or demote to the summary body.
5. Render each inline body as markdown with a severity prefix and a concrete fix section.
6. Write payload JSON to `/tmp/pr<n>-review.json` via the Write tool (not Bash heredoc).
7. Post: `gh api --method POST /repos/{owner}/{repo}/pulls/{n}/reviews --input /tmp/pr<n>-review.json`. Capture the returned review `id` and `html_url`.
   - Omit `event` for PENDING (default). Use `event: COMMENT` only when (a) the user explicitly asks for atomic submit, or (b) as the recovery path when Step 9 fails. Never infer COMMENT from convenience.
8. Verify inline comments: `gh api /repos/{owner}/{repo}/pulls/{n}/reviews/{id}/comments --jq '[.[] | {path, original_position}]'`. Every comment must show a non-null `original_position`.
9. **Verify body landed** — `gh api /repos/{owner}/{repo}/pulls/{n}/reviews/{id} --jq '{state, body_len: (.body | length)}'`. Assert `body_len > 0`. If zero, the body did not survive the post (see Common pitfalls); recover via `PUT` (see Scripts → Edit submitted reviews). Keep `/tmp/pr<n>-review.json` around until this check passes — the PUT call reuses it.
10. Print the review `html_url` and a one-line severity-distribution summary.

# Rules

- **PENDING by default.** Omit the top-level `event` field. Never default to `APPROVE` or `REQUEST_CHANGES`.
- **Never use `gh pr review`** — its CLI does not support atomic inline comments. Always use `gh api`.
- **`line` must be in the diff.** `side` is always `"RIGHT"` for added/modified lines. Off-diff findings go to the summary body.
- **One concern per inline comment.** Stack only when multiple concerns share the same literal line (acknowledge the stacking in the body).
- **Severity & Type via the 2×2 table** (Rendering guidance). The table replaces the old `**BLOCKER #N — ...**` / `**HIGH — ...**` prefix; an optional `**BLOCKER #N — ...**` serial prefix is still allowed when multiple blockers need numbering.
- **Low-priority / polish items go in the summary body**, not inline. PR-body nits and branch-name typos are summary-only.
- **Summary body must contain**: verdict line, top 3–5 risks ordered by severity, platform context if material, and a `### Correction` section if the assessment was revised mid-draft.
- **`--event APPROVE`** requires the user to have passed the flag explicitly. Never infer approval.
- **Never write file content via Bash** (heredoc, echo). Use the Write tool for the payload JSON.

# Payload schema

```json
{
  "commit_id": "<headRefOid>",
  "body": "<summary markdown>",
  "comments": [
    { "path": "<repo-relative path>", "line": <file-line-number>, "side": "RIGHT", "body": "<markdown>" }
  ]
}
```

Omit `event` → PENDING. Include `"event": "REQUEST_CHANGES"` (or `COMMENT` / `APPROVE`) only when the user asked.

# Scripts

Fetch PR metadata:
```
GH_PAGER=cat gh pr view <ref> --json number,url,headRefOid,baseRefName,headRefName,title
```

Post pending review:
```
GH_PAGER=cat gh api --method POST /repos/<owner>/<repo>/pulls/<n>/reviews --input /tmp/pr<n>-review.json
```

Verify comments landed:
```
GH_PAGER=cat gh api /repos/<owner>/<repo>/pulls/<n>/reviews/<review-id>/comments \
  --jq '[.[] | {path, original_position, body: (.body | split("\n")[0])}]'
```

Confirm a line is in the diff:
```
GH_PAGER=cat gh pr diff <n> --patch
```
Search the output for `<path>` and the `@@ -X,Y +A,B @@` hunk covering the target line.

Edit submitted reviews — `PUT` for the review body, `PATCH` for inline-comment bodies. Both work on `COMMENTED` / `REQUEST_CHANGES` / `APPROVED` reviews; `DELETE` works only on `PENDING`. Prefer in-place edits over delete-and-repost so the review record and `original_position` anchors are preserved:
```
GH_PAGER=cat gh api --method PUT /repos/<owner>/<repo>/pulls/<n>/reviews/<id> --input /tmp/body.json
GH_PAGER=cat gh api --method PATCH /repos/<owner>/<repo>/pulls/comments/<comment-id> --input /tmp/comment.json
```
Each input file contains a single `{"body": "..."}` object.

# Common pitfalls

- GitHub's `line` field is the **file line number**, not a diff position. Pass `line` + `side: "RIGHT"`; GitHub resolves to `position`. Verification returns `original_position` non-null on success, null on silent failure.
- `gh pr diff --patch` is the source of truth for diff coverage. Do not trust the assessment's line numbers blindly — the PR may have been force-pushed since the assessment was written.
- If the assessment was revised mid-draft (a finding was retracted, or severity changed after re-exploration), add a `### Correction` section to the summary body naming what changed and why.
- Multiple inline comments on the same line are permitted but noisy. Prefer combining into one body with a separator.
- Low-priority polish items (branch-name typos, PR-description wording) belong in the summary body, never inline.
- If `headRefOid` changes between drafting and posting, the review attaches to the old SHA and shows as outdated. Re-fetch immediately before posting.
- **PENDING-review body does not survive a UI submit.** GitHub's "Submit Review" form does not pre-fill from the API-supplied `body` field on a PENDING review — when the user submits via the UI, the resulting `COMMENTED` review takes whatever body the form contained (often empty), not the body the skill posted. Always run Process Step 9 (`gh api .../reviews/{id} --jq '.body | length'`) immediately after post; if zero, recover via `PUT` (Scripts → Edit submitted reviews). Submitted reviews cannot be deleted via API — only PENDING ones can — so in-place `PUT` / `PATCH` is the only clean recovery.

# Example

PR #8243 (TAM-483 opt-out review) — 8 inline comments + summary body, PENDING review id `4102104382`. Eight comments covered 5 blockers, 2 high-priority, 1 medium stacked on a single line. Three low-priority items moved to the summary body. See `.reviews/PR8243-1337-review.md` in the Obelisk repo for the source assessment.
