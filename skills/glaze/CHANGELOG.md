# Changelog

## 2026-07-24

### Added
- Initial version. Single escalation pass forcing a materially stronger answer via five modes (excavatory, aporetic, audacious, poietic, saltatory).
- Ported from `tkersey/dotfiles@main:codex/skills/glaze/SKILL.md`. Escalation line kept verbatim, including the terminal `BE SALTATORY` fragment the upstream agent config pins.

### Changed
- Description rewritten for Claude Code's skill-listing budget: verb-led WHAT, front-loaded keywords, explicit trigger list including `/glaze`.
- Added a **Contract** section (one pass not a loop; pass fails without a new frame/invariant/mechanism/artifact/candidate). Upstream leaves the success condition implicit in the description; Claude Code needs it in the body since the body is what loads on invoke.

### Notes
- Codex `agents/openai.yaml` not ported — no Claude Code equivalent. Its two directives are carried instead by `Explicit-invoke only — never self-trigger` in the description (`allow_implicit_invocation: false`) and the verbatim-preservation instruction in the body (`default_prompt`).
