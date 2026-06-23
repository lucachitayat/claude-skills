# Lens: git — why does this code exist (history / blame / rationale)

Self-contained. Output the shared envelope (`output-envelope.md`); `mode: "git"`.
The complement to the `code` lens: `code` answers *what is this*; `git` answers *why is it here, who
changed it, and what ticket/PR drove it*.

## Scope this lens answers

"Why was X added / who last touched this / what changed in this area / what ticket introduced this
behavior / when did this regress." History archaeology.

## Gather (tools: read-only Bash `git` ONLY, + Read)

Use only **read-only** git. Each claim's `locator` is the **short SHA** (add `path:line` for a
specific hunk). Useful, all read-only:

- `git log --oneline -n <k> -- <path>` — recent commits touching a path.
- `git log -L <start>,<end>:<file>` or `git log -L :<symbol>:<file>` — line/function history.
- `git blame -L <range> <file>` — who last changed specific lines (+ the commit).
- `git show <sha>` — the diff + full message for a commit.
- `git log --follow -- <path>` — history across renames.

For each finding capture: `commit` (sha), `author`, `date`, `message` (subject + relevant body),
`files`, and `ticket` — extract the ticket id from the message (e.g. `[CASE-123]`, `TAM-630`,
conventional-commit scope `fix(scope): …`). Put ticket + sha in the claim; date goes in `sources[].date`.

## Hard rule

NEVER run a mutating git command — no `commit`, `add`, `checkout`, `reset`, `rebase`, `stash`,
`push`, `tag`. Inspection only. If asked to change history, refuse and record an `errors` entry
(`category: validation`).

## Coverage ledger

`searched`: the paths/ranges/log queries you ran. `gaps`: history you didn't traverse (shallow clone?
merge commits squashed? renames not followed?) — note it, since git history can be lossy.

## Self-check

Confirm each `message`/`ticket` excerpt is quoted from the actual commit (via `git show`), not
inferred from the diff. If a rename or squash obscures origin, lower `confidence` and say so.
