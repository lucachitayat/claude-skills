# Changelog

## 2026-06-15

### Added
- Initial `mcp-manage` skill. Fronts the per-profile MCP **presence** controls so the user never hunts for a script — wraps `claude-multi-mcp-add.sh`/`-rm.sh` (the only enforced enablement lever; `/mcp` UI toggle + `disabledMcpServers` are cosmetic, #13311) and adds `status` + a gated `curate`.
- Verbs: `on <name>` (add --force), `off <name>` (rm, idempotent), `status` (read-only presence of active profile + master catalog, points to built-in `/mcp` for live state/auth), `curate` (compute real removal candidates from dead `projects.*.disabledMcpServers` ∩ catalog presence, propose profile-wide removals, execute only on explicit confirm).
- Hard carve-outs in `curate` (never auto-remove): **`rider`** (now conditional-load via PR-4 [3.29.0] — removing undoes the fix) and **`serena`** (actively-used code MCP; inconsistent disable-intent).
- Honest framing: NOT a context saver (deferred-tool loading already caps unused-MCP context at name-only). Value is ease + fewer startup server-processes + lower latency + shorter deferred-tool list + tidy per-profile set.
- Critical mechanics baked in: active profile = `$CLAUDE_CONFIG_DIR` (helpers refuse on master/unset); changes take effect NEXT session (presence read at MCP init); script path resolved via `${CLAUDE_CONFIG_DIR:-$HOME/.claude}/scripts`.

**Source:** CLAUDE.CHANGELOG.md [3.30.0]; reframed PR-3 of the dot-claude follow-up chain (`~/.claude-art/plans/next-prs-handoff-2026-06-15.md` § PR-3); RESOLVE-FIRST gate finding (deferred-tool loading caps context cost) resolved same session. Built via /1337-cc-creator. **Rationale:** the gate killed the context-saving rationale for an `mcp on/off` feature, but "I don't want to find a script and run it manually" is a separate, valid motivation — a discoverable skill that bakes in the #13311 cosmetic-toggle fact, next-session timing, and the rider/serena carve-outs.
