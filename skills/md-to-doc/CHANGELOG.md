# Changelog

## 2026-06-08.1 — [1.1.0]

### Fixed
- Bare `$` in source is now rendered literally instead of being parsed as LaTeX
  math. pandoc's default `markdown` reader has the `tex_math_dollars` extension
  ON, so any `$…$` span (real case: a verbatim `${GITHUB_TOKEN}` in CCA-F lesson
  question text) was parsed as TeX math — emitting `[WARNING] Could not convert
  TeX math …`, or **silently** mangling the passage when the span happened to
  parse as valid TeX. The engine now reads with `--from markdown-tex_math_dollars`
  by default. This removes the prior manual workaround of re-rendering affected
  files by hand with `pandoc --from markdown-tex_math_dollars …`.

### Added
- `--math` flag — opt back into LaTeX dollar-math (`$x^2$`, `$$…$$`) for
  documents that genuinely use it. Off by default; restores pandoc's default
  `markdown` reader for that run only.

## 2026-06-08 — [1.0.0]

### Added
- Initial release of the `md-to-doc` skill: convert any markdown file(s) into a
  polished PDF and/or standalone HTML via `pandoc` + headless Chrome.
- `scripts/md-to-doc.sh` — the conversion engine. Encodes the validated recipe
  and its non-negotiable macOS/Chrome gotchas: NO `--user-data-dir` (fresh-profile
  hang), a `perl -e 'alarm N; exec @ARGV'` guard in place of the absent macOS
  `timeout` binary, and one Chrome invocation per file (never a shell loop over
  many files). `--embed-resources` inlines the CSS so the `.html` is self-contained.
- `assets/document.css` — generic print/screen typography (generalized verbatim
  from `obsidian-rag/build/lesson-print.css`).
- CLI surface: `<file-or-glob>... [--format pdf|html|both] [--style <css>] [--out <dir>] [--title <str>]`;
  defaults `--format both`, bundled CSS, output alongside source. Chrome path
  overridable via `MD_TO_DOC_CHROME`.

**Source:** built via `/1337-cc-creator` from `obsidian-rag/handoffs/2026-06-08-md-to-doc-skill-spec.md`.
