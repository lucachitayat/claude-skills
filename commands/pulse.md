Configure your Claude status bars — themes, colours, animations, peak hours, and more. $ARGUMENTS

---

**Invocation:** all pulse subcommands below run through `~/.claude/scripts/pulse-cli.sh`. That wrapper sets the per-profile `XDG_CONFIG_HOME` / `XDG_CACHE_HOME` (so config edits land in the active profile, not the global `~/.config/claude-status/`) and locates the python binary + `claude_status.py` script. Treat `~/.claude/scripts/pulse-cli.sh <flag>` as a drop-in replacement for `python <path-to-claude_status.py> <flag>`.

If `pulse-cli.sh` is missing, tell the user: "Run `~/.claude/scripts/setup-pulse.sh` first to install the status bar."

---

## ROUTING — decide what to do based on $ARGUMENTS

### Direct commands (skip the menu, run immediately):

If $ARGUMENTS matches a **theme name** (`default`, `ocean`, `sunset`, `mono`, `neon`, `pride`, `frost`, `ember`, `candy`, `rainbow`):
-> Run `~/.claude/scripts/pulse-cli.sh --theme <name>` directly, no menu.
-> Confirm: "Theme set to **<name>**. The status line will update on the next refresh."

If $ARGUMENTS is `config` or `settings`:
-> Run `~/.claude/scripts/pulse-cli.sh --config` silently.
-> Summarise the settings in your response text (don't show raw ANSI output).

If $ARGUMENTS is exactly `show` (no parts after it), or `show all`, or `colors`, or `colours`, or `preview`:
-> Run TWO separate Bash commands (in parallel):
   1. `~/.claude/scripts/pulse-cli.sh --show-themes`
   2. `~/.claude/scripts/pulse-cli.sh --show-colors`
-> Show the raw output to the user (coloured ANSI text with live previews).
-> After both commands, say ONLY: "Press **Ctrl+O** to expand and see the colours."

If $ARGUMENTS contains `hide <parts>` or `show <parts>` (with specific parts):
-> Run the corresponding `--hide` or `--show` command directly.
-> Valid parts: session, weekly, context, timer, weekly_timer, cost, model, branch, heartbeat, activity, update, claude_update, opus, sonnet, effort, worktree, pomodoro, context_warning, staleness, plan, extra, burn_rate, sessions, last_tool, sparkline, runway, status_message, streak, pace, git_drift, files_changed

If $ARGUMENTS matches `animate <mode>` (where mode is `off`, `rainbow`, `pulse`, `glow`, `shift`, `on`):
-> Run `--animate <mode>` directly.
-> Explain what the mode does:
  - **off** — Static, no animation
  - **rainbow** — Flowing rainbow gradient across the entire bar
  - **pulse** — Bars cycle through vivid colours each refresh
  - **glow** — Per-character gradient that shifts across the bar
  - **shift** — Bright highlight slides across the bar

If $ARGUMENTS matches `text-color <name>` or `text-colour <name>`:
-> Run `--text-color <name>` directly.

If $ARGUMENTS matches `currency <symbol>` (e.g. `currency £`, `currency €`, `currency $`):
-> Run `--currency <symbol>` directly.
-> Explain: cost is auto-converted from USD using a live exchange rate (cached 24h).

If $ARGUMENTS matches `bar-size <size>`:
-> Run `--bar-size <size>` directly.

If $ARGUMENTS matches `bar-style <name>` or `style <name>`:
-> Run `--bar-style <name>` directly.

If $ARGUMENTS matches `layout <name>`:
-> Run `--layout <name>` directly.

If $ARGUMENTS matches `peak-hours <value>` or `peak <value>`:
-> Run `--peak-hours <value>` directly.
-> Examples: `peak-hours 13:00-19:00`, `peak-hours off`, `peak-hours on`

If $ARGUMENTS matches `animation-speed <speed>` or `speed <speed>`:
-> Run `--animation-speed <speed>` directly.

If $ARGUMENTS matches `focus start [minutes]` or `focus stop` or `focus status`:
-> Run `--focus <action> [minutes]` directly.
-> Default is 25 minutes if no duration given.

If $ARGUMENTS matches `clock <format>` (where format is `12h` or `24h`):
-> Run `--clock-format <format>` directly.

If $ARGUMENTS matches `preset <name>` or `minimal` or `default preset`:
-> Run the corresponding `--preset` command.

If $ARGUMENTS is `update`:
-> First detect whether `~/.claude-pulse` is a fork. Inspect the origin URL:
   `git -C ~/.claude-pulse remote get-url origin`
-> If the URL contains `NoobyGains/claude-pulse` (case-insensitive), run
   `~/.claude/scripts/pulse-cli.sh --update` and show the output. (Upstream-direct install.)
-> Otherwise — fork mode. Verify an `upstream` remote exists:
   `git -C ~/.claude-pulse remote get-url upstream`
   - If absent, tell the user: "On a fork without `upstream` remote — pulse's
     `--update` would refuse. Add `upstream` with
     `git -C ~/.claude-pulse remote add upstream https://github.com/NoobyGains/claude-pulse.git`."
   - If present, run the fork-update flow as a single sequence:
     ```
     git -C ~/.claude-pulse fetch upstream
     git -C ~/.claude-pulse rebase upstream/main
     git -C ~/.claude-pulse push
     ```
     Show concise output. If `rebase` reports conflicts, surface the conflicting
     files and stop — do NOT auto-resolve. If everything succeeds, also clear
     the active profile's update-check cache so the indicator re-checks fresh:
     `rm -f "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/xdg-cache/claude-status/update_check.json"`
     (and `~/.cache/claude-status/update_check.json` if a single-profile install
     wrote there before the multi-profile migration).

If $ARGUMENTS is `hooks` or `install-hooks`:
-> Run `~/.claude/scripts/pulse-cli.sh --install-hooks` and show the output.
-> Remind user to restart Claude Code.

If $ARGUMENTS is `stats`:
-> Run `~/.claude/scripts/pulse-cli.sh --stats` and show the output.

If $ARGUMENTS is `heatmap`:
-> Run `~/.claude/scripts/pulse-cli.sh --heatmap` and show the output.

### Interactive menu (when $ARGUMENTS is empty, `themes`, `theme`, or `menu`):

**Step 0 — Quick tips:**

> **Quick commands:** `/pulse show` preview all themes · `/pulse ocean` set a theme · `/pulse config` see settings · `/pulse update` check for updates · `/pulse focus start` start a focus timer

Run `~/.claude/scripts/pulse-cli.sh --config` silently to check for updates.

**Step 1:** Run `~/.claude/scripts/pulse-cli.sh --themes-demo` and show the output.

**Step 2:** Theme picker (paginated as 3 pages):

Page 1:
```
Question: "Pick a theme from the preview above"
Options:
  - "rainbow" — "Full-spectrum flowing colours"
  - "default" — "Classic green → yellow → red"
  - "ocean" — "Cool cyan → blue → magenta"
  - "More themes..." — "See all 10 themes"
```

Page 2 (if "More themes..."):
```
Options:
  - "frost" — "Icy blue → steel → white"
  - "ember" — "Gold → hot orange → red"
  - "candy" — "Pink → purple → cyan"
  - "More themes..." — "See neon, sunset, pride, mono"
```

Page 3 (if "More themes..." again):
```
Options:
  - "neon" — "Vivid bright green → yellow → red"
  - "sunset" — "Warm yellow → orange → red"
  - "pride" — "Violet → green → pink"
  - "mono" — "White → white → bright white"
```

Apply with `--theme <name>`.

**Step 3:** Text colour (skip for rainbow):

Theme-specific recommendations: ocean→cyan, sunset/ember→yellow, frost→cyan, candy→pink, neon→green, pride→violet, default/mono→white.

```
Question: "What colour for labels and percentages?"
Options:
  - "<recommendation> (Recommended)" — "<reason>"
  - "White" — "Neutral, works with any theme"
  - "Auto" — "Best match for your theme"
```

Apply with `--text-color <colour>`.

**Step 4:** Animation:

```
Question: "Choose an animation style"
Options:
  - "Off (Recommended)" — "Static theme colours, clean and simple"
  - "Rainbow" — "Flowing rainbow gradient"
  - "Pulse" — "Bars cycle through vivid colours"
  - "Glow" — "Gradient shifts across the bar"
  - "Shift" — "Bright highlight slides across"
```

Apply with `--animate <mode>`.

**Step 5:** Bar size:

```
Question: "How wide should the progress bars be?"
Options:
  - "Large (Recommended)" — "12 characters — detailed bars"
  - "Medium" — "8 characters — balanced"
  - "Small" — "4 characters — compact"
```

Apply with `--bar-size <size>`.

**Step 6:** Currency:

```
Question: "What currency for the cost ticker?"
Options:
  - "$ (USD)" — "US Dollar (base currency)"
  - "£ (GBP)" — "British Pound (auto-converted)"
  - "€ (EUR)" — "Euro (auto-converted)"
  - "Other" — "Type any symbol (¥, ₹, C$, kr, etc.)"
```

Apply with `--currency <symbol>`. Explain: the cost shows what this session would cost at API rates, converted to their currency via live exchange rate.

**Step 7:** Peak hours:

```
Question: "Enable peak hours indicator? (Anthropic's 2x consumption window)"
Options:
  - "On — 1pm-7pm (Recommended)" — "Default window matching known peak times"
  - "Custom" — "Set your own peak window"
  - "Off" — "Don't show peak indicator"
```

If "Custom", ask for start and end time (HH:MM format). Apply with `--peak-hours <start>-<end>`.
If "On", apply `--peak-hours on`.
If "Off", apply `--peak-hours off`.

**Step 8:** Clock format:

```
Question: "Clock format for timers?"
Options:
  - "12h" — "Fri 5pm"
  - "24h" — "Fri 17:00"
```

Apply with `--clock-format <12h|24h>`.

**Step 9:** Live heartbeat hook:

```
Question: "Install the live heartbeat hook? (shows tool counter during active work)"
Options:
  - "Yes (Recommended)" — "Adds [/] 42 tools 5m to your status bar"
  - "No" — "Skip — you can install later with /pulse hooks"
```

If "Yes", run `~/.claude/scripts/pulse-cli.sh --install-hooks`. Remind to restart Claude Code.

**Step 10:** Confirm everything:
"All set! Your status bar is configured with **<theme>**, **<animation>** animation, **<currency>** cost tracking, and peak hours **<on/off>**. It updates on every interaction."

If hooks were installed: "Restart Claude Code to activate the live heartbeat."

---

## DISPLAY RULES

- After any change, tell the user it will update on the next refresh.
- When running `--config`, summarise — don't show raw ANSI.
- Be brief and enthusiastic.
