Switch and manage Claude Code hook sound packs (per profile). $ARGUMENTS

---

**Invocation:** all subcommands run through `~/.claude/sounds/bin/sounds.sh`. Sound packs live in
`~/.claude/sounds/packs/<name>/{question,done}/`; a random clip plays on `PermissionRequest`
(question) and `Stop` (done). The active pack is stored per profile in `<config-dir>/sound-pack`
(absent ⇒ `navi`). Profiles: `master` (`~/.claude`) + `art`/`lc`/`pc`/`rock` (`~/.claude-<name>`).

If `~/.claude/sounds/bin/sounds.sh` is missing, tell the user the sound-pack system isn't installed.

---

## ROUTING — decide what to do based on $ARGUMENTS

If $ARGUMENTS is empty, `list`, or `status`:
-> Run `~/.claude/sounds/bin/sounds.sh list` and show the output (packs + active pack per profile).

If $ARGUMENTS starts with a **pack name** (e.g. `kidpix`, `navi`) — i.e. "use kidpix", "kidpix",
"switch to navi", "kidpix --all", "kidpix on art":
-> Map it to `~/.claude/sounds/bin/sounds.sh use <pack> [--profile <P>|--all]`.
   - "for all"/"everywhere"/"--all" -> `--all`
   - "on <profile>"/"for <profile>"/"--profile <P>" -> `--profile <P>`
   - otherwise sets the **current** profile only.
-> Confirm which profile(s) now use which pack. Sounds take effect on the next hook fire (no restart).

If $ARGUMENTS is `current`:
-> Run `~/.claude/sounds/bin/sounds.sh current` and report the active pack.

If $ARGUMENTS starts with `preview` (e.g. "preview kidpix", "preview navi done"):
-> Run `~/.claude/sounds/bin/sounds.sh preview <pack> [question|done]`.

If $ARGUMENTS is `doctor` or `check`:
-> Run `~/.claude/sounds/bin/sounds.sh doctor` and report any packs missing clips.

For anything ambiguous, run `~/.claude/sounds/bin/sounds.sh list` first, then ask which pack/profile.

## Notes
- Adding a pack = make `~/.claude/sounds/packs/<name>/question/` and `.../done/` and drop in
  `.wav`/`.mp3`/`.aiff`/`.m4a` files. It appears in `list` automatically.
- The kidpix pack ships a `MAPPING.md` and a `_library/` audition pool — see
  `~/.claude/sounds/packs/kidpix/MAPPING.md`.
