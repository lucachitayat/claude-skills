---
name: 1337-search-conversations
description: 'Search Claude Code transcripts across all CLAUDE_CONFIG_DIR profiles; copy chosen session into active profile for /resume. Triggers: conversation in different profile, forgot which profile holds it. Skip when session in active profile (use /resume).'
version: 2026-05-19
---

# 1337 Search Conversations

Cross-profile transcript locator. `/resume` only sees the active profile's `projects/<encoded-cwd>/`. When the wanted session is under a different `CLAUDE_CONFIG_DIR` (master / pc / art / lc), this skill finds it by query keyword across all profiles, displays human-readable titles, and brings the chosen JSONL into the active profile so `/resume` can open it. Read-only on source profiles; the only write is one `cp -p` into the active profile.

## Invocation

```
/1337-search-conversations [query] [options]

━━━ Scope ━━━
  --profiles <a,b,...>   Profile dirs (default: auto-detect ~/.claude*)
  --active <dir>         Override active-profile detection
                         (default: $CLAUDE_CONFIG_DIR or ~/.claude)
  --cwd <path>           Cwd to scope to (default: $PWD; matched against
                         existing project dirs by glob)
  --all-cwd              Search every project dir, not just current

━━━ Output ━━━
  --limit <N>            Max results (default: 10)
  --no-copy              List only; don't offer copy step
```

If invoked without a `[query]`, list the most recent N transcripts across all profiles for the current cwd (no filter).

## Process

The heavy lifting lives in `scripts/search.sh`. The orchestrator runs it once, parses the TSV, formats a display, and (unless `--no-copy`) handles the picker + `cp -p`. `jq` and `grep` are required on PATH.

### Phase 1: Search

```bash
bash ~/.claude/skills/1337-search-conversations/scripts/search.sh "<query>" [flags]
```

Forwards `--profiles`, `--active`, `--cwd`, `--all-cwd`, `--limit` verbatim. Shallow phase first (streaming `jq` over each candidate JSONL for `custom-title` / `ai-title` / first user prompt); on zero shallow hits with a non-empty query, falls back to `grep -lZ -i -F` over the same set.

### Phase 2: Parse TSV

The script emits one row per match (no header), tab-separated, sorted by mtime desc and capped at `--limit`. Columns:

| # | Column | Meaning |
|---|---|---|
| 1 | `idx` | 1-based row number |
| 2 | `profile` | Basename of profile dir (`.claude-art`, `.claude-lc`, …) |
| 3 | `is_active` | `*` if profile == active (cannot copy onto itself), else empty |
| 4 | `is_live` | `L` if src mtime > now − 60s (possible live-session hazard), else empty |
| 5 | `dest_status` | `same` / `none` / `equal` / `older` / `newer` — see below |
| 6 | `title` | Resolved title: `customTitle` ∥ `aiTitle` ∥ first-prompt ∥ `(no title)` |
| 7 | `mtime` | `YYYY-MM-DD HH:MM` |
| 8 | `size` | Bytes (orchestrator humanises for display) |
| 9 | `id8` | First 8 chars of session UUID |
| 10 | `src` | Full path to source JSONL |
| 11 | `dest` | Full path to where copy would land in active profile (empty if `is_active=*`) |

`dest_status` semantics:

- `same` — row's profile *is* the active profile; nothing to copy. Display only.
- `none` — dest does not exist; safe to `cp -p`.
- `equal` — dest exists with same mtime; idempotent skip ("already present").
- `newer` — src mtime > dest mtime; offer overwrite.
- `older` — src mtime < dest mtime; **would downgrade** the active profile to an older transcript. Require explicit confirm before overwriting.

### Phase 3: Display

Render a numbered table to the user. Build flag column from `is_active` and `is_live`:

```
# │   │ profile     │ title                             │ mtime              │  size  │ id8
1 │ ◎ │ .claude-art │ ntk-exposure-risk-decision        │ 2026-05-08 17:43   │  1.9M  │ f10a0e62  (active)
2 │   │ .claude-lc  │ ntk-exposure-risk-decision        │ 2026-05-08 17:35   │  1.7M  │ f10a0e62  (would downgrade)
```

Suggested glyphs: `◎` for `is_active=*`, `⚠` for `is_live=L`. Append parenthetical notes from `dest_status` (`(active)`, `(already present)`, `(would downgrade)`, `(newer than active)`).

### Phase 4: Pick & copy

1. If `--no-copy`, stop after display.
2. Build the `AskUserQuestion` option set from rows where `dest_status != same` (active-profile rows can't be copied onto themselves). If zero copyable rows, print `Nothing to copy — already in active profile or no matches` and stop.
3. On selection, branch on the row's `dest_status`:
   - `none` → `mkdir -p "$(dirname "$dest")"`, then `cp -p "$src" "$dest"`.
   - `equal` → print `already present` and skip.
   - `newer` → confirm via `AskUserQuestion` ("overwrite older active copy?"), then `cp -p`.
   - `older` → strong confirm ("source is older than active by N seconds — would downgrade. Overwrite anyway?"). Default no.
4. After a successful cp, print: `Copied <id8> to <dest>. Run /resume <id8> to open. If it doesn't appear in the resume list, restart Claude Code.`

## DO-NOT-USE

- **Not a transcript editor.** Read-only on source profiles. The only write is one `cp -p` into the active profile.
- **Not a session manager.** No delete, no merge, no archive, no rename.
- **No cross-cwd copy without `--all-cwd`.** Avoids silently importing transcripts from a different project root.
- **No live-session copy.** Copying a JSONL while another Claude Code instance is writing to it produces a truncated transcript. Rows with `is_live=L` (mtime within 60s of now) get a `⚠` flag — let the user decide.
- **Not a search-inside-conversation tool.** Full-text fallback is a *file-level* `grep -l` to find which transcript mentions the term. To inspect *what* was said, open the JSONL with `Read` or `jq` after copying.

## Notes

- Title resolution priority (verified in transcript JSONL): latest `custom-title` event's `customTitle` → latest `ai-title` event's `aiTitle` → first `user` event's `message.content` truncated. `ai-title` is async-generated by Claude Code; `custom-title` comes from `/rename`. References: [issue #47176](https://github.com/anthropics/claude-code/issues/47176), [issue #52411](https://github.com/anthropics/claude-code/issues/52411), [Claude Code sessions docs](https://code.claude.com/docs/en/sessions).
- Encoded-cwd format observed: `/` → `-` with a leading `-` prepended (`/Users/lucachitayat/code` → `-Users-lucachitayat-code`). Untested for cwds containing spaces, dots, or unicode — that's why the script uses *glob-and-match* against existing project dirs rather than hand-rolling the encoder.
- Streaming `jq` over the whole file is mandatory: `custom-title` and `ai-title` events scatter through the JSONL (e.g. 35 `ai-title` events sprinkled across a 1.7MB transcript), so head-only reads will miss them.
