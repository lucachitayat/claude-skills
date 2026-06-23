# Changelog — 1337-copy2cb

## [1.0.0] — 2026-06-22

### Added
- Initial skill: copy any output, command result, or inline text to the system clipboard
- Platform support: macOS (`pbcopy`), Linux (`xclip`/`xsel`), Windows (`clip`)
- Multi-line safe approach via `printf '%s'` / temp file
- Missing-tool detection with install hint
