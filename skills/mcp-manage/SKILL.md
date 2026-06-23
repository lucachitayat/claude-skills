---
name: mcp-manage
description: Turn MCP servers on/off per profile, show which are present, and curate stale per-project disable-intent — by editing presence in the active profile's mcpServers (the ONLY enforced lever; the /mcp UI toggle is cosmetic, #13311). Triggers on "turn off/on an mcp", "disable/enable <name> mcp", "manage/curate my mcps", "remove an mcp from this profile", "which mcps are on", or /mcp-manage. Changes take effect NEXT session. SKIP for: live connection status or OAuth/login (that's the built-in /mcp — this skill complements, not replaces it); one-off catalog edits to the master ~/.claude.json (edit master directly); anything that isn't enabling/disabling/listing a profile's MCP servers.
version: 2026-06-15
---

# mcp-manage

Front the per-profile MCP **presence** controls so you never hunt for a script. The active
profile's `mcpServers` block is the **only** thing Claude Code enforces for "this MCP is on
here" — the `/mcp` UI toggle and `disabledMcpServers` are cosmetic and **not enforced at
session startup** ([anthropics/claude-code#13311](https://github.com/anthropics/claude-code/issues/13311),
closed not-planned). This skill drives the `claude-multi-mcp-{add,rm}.sh` helpers, shows
current presence, and runs a gated curation of the dead `disabledMcpServers` arrays.

**What this is worth (framed honestly):** turning a server off here does **not** reclaim much
context — this harness loads MCP tool *schemas* lazily (tools appear "deferred", name-only ≈ a
few tokens each; the full JSONSchema enters context only on `ToolSearch`/first call). The real
wins are: fewer **server processes spawned** at startup (a hung/closed upstream can stall
session init — cf. the rider conditional-load fix), lower **startup latency**, a shorter
**deferred-tool list** (less clutter/ranking noise), and a tidy **per-profile** MCP set. Don't
sell it as a context saver.

## When to use

- "turn off gmail", "disable the rider mcp here", "enable serena", "free up my mcps"
- "which mcps are on in this profile?"
- "curate / clean up the mcps", "remove the ones I keep trying to disable"
- explicit `/mcp-manage [on|off|status|curate] [name]`

## When NOT to use (SKIP)

- **Live connection status (Connected/Failed) or login/OAuth** → that's the built-in **`/mcp`**.
  This skill manages *presence*; `/mcp` shows *runtime state* and runs *auth*. They complement.
- **Editing the master catalog** (`~/.claude.json` `mcpServers`) → edit master directly; this
  skill operates on the **active subprofile** only (the helpers refuse to write to master).
- Anything that isn't enabling/disabling/listing/curating a profile's MCP servers.

## Critical mechanics (do not get these wrong)

1. **Active profile = `$CLAUDE_CONFIG_DIR`.** All four verbs operate on the currently-running
   profile. The helpers **refuse** when `$CLAUDE_CONFIG_DIR` is master (`$HOME/.claude`) or
   unset — if so, tell the user the skill only manages subprofiles (pc/art/lc/rock) and stop.
2. **Changes take effect NEXT session.** Presence is read once, at MCP init (session start).
   After any `on`/`off`/`curate`, tell the user: *"active on your next session — restart to
   apply."* Never imply a live effect.
3. **Always go through the helpers** (atomic temp+mv, mode 600, active-profile guard). Never
   hand-edit a subprofile's `.claude.json`.
4. **`on` copies the def from the master catalog.** If master lacks `mcpServers.<name>`, the
   add helper errors — surface that (the server must exist in the master catalog first).

Resolve the script path with the path rule so it works from any profile (scripts/ is symlinked):

```sh
SCRIPTS="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/scripts"
```

## Verbs

### `on <name>` — enable in this profile
```sh
bash "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/scripts/claude-multi-mcp-add.sh" <name> --force
```
Report the result + "active next session — restart to apply." (`--force` makes re-enabling an
already-present entry idempotent and refreshes it from the master catalog.)

### `off <name>` — disable in this profile
```sh
bash "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/scripts/claude-multi-mcp-rm.sh" <name>
```
Idempotent (warns + exit 0 if already absent). Report + "active next session."

### `status` — what's present here (read-only)
```sh
jq -r '.mcpServers | keys[]' "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/.claude.json"
```
List the active profile's present servers. Also show what's available to add (master catalog
keys: `jq -r '.mcpServers|keys[]' "$HOME/.claude.json"`). Remind the user that **live**
Connected/Failed state + auth is the built-in **`/mcp`**, not this. Do not mutate anything.

### `curate` — clean up stale disable-intent (PROPOSE → confirm → execute)

The dead `projects.*.disabledMcpServers` arrays encode servers the user *tried* to disable
per-project (the toggle never stuck — #13311). Curation converts that intent into real
profile-level removals.

1. **Compute candidates** for the active profile — servers that are BOTH still present in
   `mcpServers` AND appear in some project's `disabledMcpServers`:
   ```sh
   CFG="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/.claude.json"
   jq -r '
     (.mcpServers // {} | keys) as $cat
     | [ (.projects // {}) | to_entries[] | .value.disabledMcpServers // [] ] | add // []
     | unique
     | map(select(IN($cat[])))[]
   ' "$CFG"
   ```
   Each line printed is a real removal candidate (present in `mcpServers` AND in some project's
   `disabledMcpServers`). The cross-project intent is usually near-uniform ("off ~everywhere"),
   so a profile-wide removal matches the signal.
2. **Apply the hard carve-outs — never auto-remove these; require an explicit per-item yes:**
   - **`rider`** — KEEP. It's now conditional-load (wrapper no-ops when Rider is closed);
     removing it undoes that fix. Its old disable-intent is superseded by the wrapper.
   - **`serena`** — KEEP by default (actively-used code MCP; disable-intent is inconsistent).
3. **PROPOSE** the removal set to the user explicitly (profile-wide MCP removal is broad and
   affects daily tooling) — use `AskUserQuestion` or a clear confirm. **Never fire `rm`
   without an explicit yes.**
4. On confirm, run `off <name>` (the rm helper) for each approved server. Report + "active next
   session." Leave the master catalog untouched (re-add later with `on` if needed).

## Soul

- **Presence is the lever; `/mcp` is the dashboard.** Enable/disable here; status/auth there.
- **Next-session, not live.** Always say so.
- **Curate proposes, never auto-removes.** Carve out `rider`/`serena`; confirm the rest.
- **Honest value.** Ease + fewer processes + less startup/clutter — not a context saver.
