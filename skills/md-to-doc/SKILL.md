---
name: md-to-doc
description: Convert any markdown file(s) into a polished PDF and/or standalone HTML via pandoc + headless Chrome. Handles a single file or a glob; the macOS/Chrome conversion recipe and all its gotchas are pre-baked into a bundled script. Use when asked to "make a PDF/doc from this markdown", export notes to a document, or render .md for sharing or printing. Skip for plain text extraction or non-markdown input.
argument-hint: <file-or-glob> [--format pdf|html|both] [--style <css>] [--out <dir>] [--title <str>] [--math]
allowed-tools: Bash
version: 2026-06-08.1
---

# md-to-doc — markdown → polished PDF + HTML

Run the bundled engine with the user's arguments verbatim, then report the
artifact paths it prints (lines prefixed `PDF:` / `HTML:`):

```sh
bash "${CLAUDE_SKILL_DIR}/scripts/md-to-doc.sh" $ARGUMENTS
```

The script owns all logic — argument parsing, validation, Chrome resolution,
glob iteration (one file per Chrome invocation), and the conversion contract.
Do not re-derive any of it here; pass the args through and relay the output.

## Usage

```
/md-to-doc report.md                       # PDF + HTML, alongside the source
/md-to-doc '*.md' --format pdf             # every match, PDF only, one at a time
/md-to-doc a.md b.md --out ./dist --title "My Doc"
/md-to-doc note.md --style ./custom.css    # override the bundled CSS
/md-to-doc paper.md --math                 # enable LaTeX $math$ (off by default)
```

Defaults: `--format both`, bundled `assets/document.css`, output alongside each
source. Override Chrome via the `MD_TO_DOC_CHROME` env var.

By default a bare `$` renders **literally** (e.g. `${GITHUB_TOKEN}` in prose), so
markdown is not mangled by accidental `$…$` LaTeX-math parsing. Pass `--math`
when a document genuinely uses LaTeX dollar-math (`$x^2$`, `$$…$$`).

## Scope (v1)

- Core formats are **PDF + HTML**; the HTML is a self-contained file (CSS inlined).
- DOCX is deferred to a future `--format docx` (the pandoc docx writer ignores print CSS).
- Obsidian `[[wikilinks]]` render literally — this is expected v1 behavior.
