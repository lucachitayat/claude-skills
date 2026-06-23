---
name: use-generic-git-workflow
description: Generic git workflow — branch per task, commit per progress, formatted PRs via gh CLI. Use when starting new task, mid-task commit, opening PR, formatting PR title/body. Skip for language-specific git skills if present.
version: 2026-05-19
---

# Overview

Use the following information to engage in an active git workflow while iterating on tasks, maintaining a clean history of the steps that lead to task completion.

# CLI Availability

Before using `gh` commands, check if the GitHub CLI is available:

```bash
command -v gh &> /dev/null
```

**If `gh` is not available**, skip all `gh` commands and instead output PR titles, descriptions, and review content as formatted markdown to the terminal so the user can copy and paste them manually. The commit formatting, branch naming, and PR content guidelines in this skill are still useful without `gh`.

# Important Safety Rules

- NEVER push to the main/master branch
- NEVER discard uncomitted changes via checkout -- or restore
- NEVER use the following git commands: restore, reset, clean, stash
- NEVER force push
- NEVER delete branches
- NEVER use recursive deletion
- In the extremely rare case you think that one of these commands is necessary, alert the user by creating a text document that justifies the command's usage, and then stop iteration immediately - never attempt to run it yourself

# Active Git Workflow

- Pull the latest main branch before starting a new task (`git checkout <main-branch> && git pull`)
- Determine the default branch name by checking `git symbolic-ref refs/remotes/origin/HEAD` or inspecting the repo; common names are `main`, `master`, `develop`
- Create a branch for new tasks (`git checkout -b <identifier>`) (use a case/ticket identifier as branch name when available)
- Create commits while working on bug fixes, features, and other code iterations (`git commit -m "lorem ipsum"`)
- Work should be split across multiple commits if the task is large enough, without being overly granular; one commit can contain related changes
- Create PRs after the higher level task or collection of tasks is complete

# Commits and PRs Shared Structure

- Use "Conventional Commits" formatting
- Select appropriate type: fix, feat - or other less common: chore, docs, refactor, test, style, ci, build
- Determine what area/module the work was primarily done in and use its name as the scope/project
- Determine what the case/ticket identifier is and insert it if available
- Do not add links in the commit message
- Do not exceed 72 characters in the first line of a commit message (its title), to avoid truncation

# Create Commit

## Commit Message Template

[type]([scope/project]): [description]

[optional body]

[optional footer(s)]

## Example Commit Message Full

feat(auth): Set up OAuth2 token refresh flow

- Added token refresh middleware
- Modified auth service to handle expiry
- Fixed race condition in concurrent requests

# Finishing Task & Creating PR

- Before finalizing PR: Run any project linter (e.g. `yarn run lint`, `npm run lint`), fix listed issues if applicable, re-check `git status` for unstaged formatting changes, and create a new final chore commit if necessary

- Use "Conventional Commits" formatting for the title, similar to the first line of commit messages
- Use a concise description in the title that is a high-level representation of the main goal/task
- If `gh` is not available, output the title and description content to the console so the user can copy it

## PR Title Template

[type]([scope/project]): [[case identifier]] [description]

## Example PR Title Full

feat(auth): [AUTH-66] - Add OAuth2 token refresh support

## PR Description

- Use markdown formatting
- Use short bullet points
- Be concise and specific; Ex. "Fix unresponsive button on budget edit page" instead of "Fix bug"
- Avoid vague language; Ex. "Refine editor grid layout for better option access" instead of "Update editor styling"
- Use imperative mood; Ex. "Remove" instead of "Removing"

- Include ONLY the three sections shown in the template
- Do not include small implementation details
- If you make the PR description too long it will intimidate readers and discourage proper review

## PR Description Template

```markdown
## Scope

<!-- Brief description of WHAT you're doing and WHY. -->

[TICKET-###](link-to-ticket)

## Implementation

<!--

Some description of HOW you achieved it. Perhaps give a high level description of the program flow. Did you need to refactor something? What tradeoffs did you take? Are there things in here which you'd particularly like people to pay close attention to?

-->

## Notable Changes

<!--

Call outs to any important code that folks should pay more attention to in cases where there are a LOT of changes that may obfuscate a subset of critical changes
-->
```

# Checking CI Status

**Always use `./tools/watchCI`** to check CI status. Do not run `gh pr checks` directly.

```bash
./tools/watchCI [--wait SECONDS]
```

- `--wait 1` -- check immediately (use when you just want current status)
- `--wait 300` -- wait 5 minutes before checking (use when waiting for builds to finish)
- Default is 300 seconds if omitted

Run in the background after pushing or when the user asks to watch CI. If real checks are still pending, run it again. Feedback loop: push -> watchCI -> read results -> run again if needed -> investigate failures.

## Deploy Gates vs Real Checks

Some CI systems have two kinds of checks:

- **Real checks** -- build steps, linters, security scans, and test suites. These pass or fail.
- **Deploy gates** -- checks that stay QUEUED indefinitely waiting on a deployment trigger and should be ignored when evaluating CI health.

The `watchCI` tool handles this automatically -- it counts deploy gates separately and reports "All checks passed" when only deploy gates remain pending.

# GitHub CLI: PR Review Posting

When posting PR review comments via `gh api`, follow these instructions exactly. Each pitfall was discovered through real failures.

## Calculate Diff Positions

The GitHub review API uses `position` -- the line number within the **diff hunk**, NOT the source file line number.

1. Read `/tmp/pr-diff.txt` (the saved `gh pr diff` output)
2. Find the file section: `diff --git a/<path> b/<path>`
3. The first `@@` hunk header for that file = **position 1**
4. Count every line from there: context lines, `+` lines, `-` lines, and subsequent `@@` headers all increment the position
5. Your target line's position = its count from that first `@@`

For each comment, note both the calculated position AND the line content so you can verify correctness. Off-by-one errors place comments on the wrong line.

## Get the HEAD Commit SHA

```bash
gh api repos/{owner}/{repo}/pulls/{number} --jq '.head.sha'
```

Fetch this immediately before posting. If new commits were pushed since you read the diff, positions may be wrong.

## Build the Review Payload

```json
{
  "commit_id": "<HEAD SHA>",
  "event": "COMMENT",
  "body": "Review summary.",
  "comments": [
    {
      "path": "relative/path/from/repo/root.tsx",
      "position": 42,
      "body": "**Label.** Comment text."
    }
  ]
}
```

- `path`: relative to repo root (matches diff output paths)
- `event`: `"COMMENT"`, `"APPROVE"`, or `"REQUEST_CHANGES"`
- `body`: top-level review summary (appears above inline comments)

## Present for Approval

Before posting, display a formatted terminal summary:

- Each comment: file path, the diff line being commented on, and the comment text
- Total comment count
- The review event type (`COMMENT`, `APPROVE`, or `REQUEST_CHANGES`)

**Ask the user to approve before posting.** They may want to edit, add, or remove comments.

## Post the Review

Write JSON to a temp file using a **single-quoted heredoc** and post with `--input`:

```bash
cat <<'JSONEOF' > /tmp/pr-review.json
{ ... the full payload ... }
JSONEOF

gh api repos/{owner}/{repo}/pulls/{number}/reviews \
  --method POST \
  --input /tmp/pr-review.json
```

Report the review URL back to the user. Clean up temp files after success.

## Critical Pitfalls

- **Never use `-f`/`-F` flags for comment arrays.** The `comments[][path]` bracket syntax scatters fields across phantom array entries, producing null values and 422 errors. Always use `--input` with a JSON file.
- **Never use `-F` with numeric values.** It can interpret bare numbers as file paths, causing silent failures.
- **Always use single-quoted heredoc delimiter.** Comment bodies contain markdown (backticks, asterisks, quotes). `<<'JSONEOF'` prevents shell expansion. Unquoted delimiters will corrupt your payload.
- **Position is diff-relative, not file-relative.** `position: 42` means line 42 of that file's diff output, not line 42 of the source file.
- **Use the single-review endpoint.** `POST /repos/{owner}/{repo}/pulls/{number}/reviews` creates one review with all inline comments. Do not use the individual comments endpoint.
- **Commit SHA must be current.** Stale SHAs produce misplaced comments or API errors.
