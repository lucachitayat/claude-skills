---
name: gh-pr-comments
description: Fetch a GitHub PR's review comments (inline / reviews / issues / all) in compact one-line-per-comment form. Writes to `/tmp/pr<N>_<kind>.txt`; you Read back. Triggers: enumerate review feedback on a PR, /1337-review, /1337-write-pr-review.
version: 2026-05-19
---

# gh-pr-comments

Fetch PR review comments cleanly. One call, one file, one `Read`.

## Why this exists

Pulling `gh api .../comments --paginate` directly into context window floods it: each CodeRabbit / Copilot comment carries a multi-KB `<details>` walkthrough block, and a single PR can have 40+ comments = 150KB+ of noise. Stuffing that through `ctx_batch_execute` overflows token caps *and* gives you FTS5 retrieval when what you actually want is enumeration.

This skill bypasses both paths: `gh api` with source-side `--jq` truncation → `/tmp/pr<N>_<kind>.txt` → native `Read`. 2 hops, bounded size.

## Invocation

```
/gh-pr-comments <pr#> [repo] [kind]

━━━ Args ━━━
  pr#      PR number (required)
  repo     OWNER/REPO (default: current gh repo)
  kind     inline | reviews | issues | all (default: inline)

━━━ Kinds ━━━
  inline    Line-level review comments (most common — has path, line, body)
  reviews   Review summaries (APPROVED / CHANGES_REQUESTED / COMMENTED + body)
  issues    PR-level discussion comments (filtered: skips walkthrough + paused-review auto-comments)
  all       Runs inline + reviews + issues sequentially
```

## What to do when invoked

1. Run the bundled script:
   ```bash
   bash ~/.claude/skills/gh-pr-comments/scripts/fetch.sh <pr#> [repo] [kind]
   ```
   It prints `wrote <N> <kind> comments to /tmp/pr<N>_<kind>.txt`.
2. `Read` the file. Bodies are capped at 1500 chars, `<details>` blocks stripped, one entry per comment separated by `===END===`.
3. If you need all three kinds, pass `kind=all` — the script writes three files and prints three counts.

## Output format per entry

```
[<comment_id>] <user> <path>:<line>
---
<body, <details> stripped, truncated to 1500 chars>
===END===
```

For `reviews`: `<path>:<line>` is replaced by `<state> <submitted_at>`.
For `issues`: `<path>:<line>` is replaced by `<created_at>`.

## When NOT to use

- You want a *single* specific comment by ID — use `gh api repos/.../pulls/comments/<id>` directly.
- You want the PR diff, not comments — that's a different fetch.
- You need the *full* untruncated body of a particular comment — grab its ID from this skill's output, then fetch that one directly.

## Related skills

- `/1337-review` — this skill is the standard comment-fetch reflex inside adversarial review workflows.
- `/1337-write-pr-review` — uses the same one-line format to post inline comments back.
