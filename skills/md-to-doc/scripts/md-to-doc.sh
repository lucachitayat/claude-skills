#!/usr/bin/env bash
# md-to-doc — convert markdown into a polished PDF and/or standalone HTML.
#
# Engine for the md-to-doc skill. ALL conversion logic and the macOS/Chrome
# gotchas live here (validated 2026-06-08) so the SKILL.md body stays lean and
# the conversion is deterministic. One file per Chrome invocation, sequential.
set -euo pipefail

# Resolve the skill dir from the script's own location so the bundled CSS
# default works whether invoked via ${CLAUDE_SKILL_DIR} or directly.
SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# --- defaults ---
FORMAT="both"
STYLE="$SKILL_DIR/assets/document.css"
OUT=""                 # empty => write alongside each source file
TITLE=""               # empty => derive from the source filename stem
MATH=0                 # 0 => render bare `$` literally; 1 => enable LaTeX $math$
CHROME="${MD_TO_DOC_CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
SRCS=()

usage() {
  cat >&2 <<'EOF'
Usage: md-to-doc <file-or-glob>... [--format pdf|html|both] [--style <css>] [--out <dir>] [--title <str>] [--math]
  --format  pdf | html | both    (default: both)
  --style   path to a CSS file   (default: bundled assets/document.css)
  --out     output directory     (default: alongside each source file)
  --title   document title       (default: source filename stem)
  --math    enable LaTeX $math$  (default: off; bare `$` renders literally)
Chrome is resolved from MD_TO_DOC_CHROME, else the standard macOS path.
EOF
}

# --- parse args ---
while [ $# -gt 0 ]; do
  case "$1" in
    --format) [ $# -ge 2 ] || { echo "md-to-doc: --format requires a value" >&2; exit 2; }; FORMAT="$2"; shift 2 ;;
    --style)  [ $# -ge 2 ] || { echo "md-to-doc: --style requires a value"  >&2; exit 2; }; STYLE="$2";  shift 2 ;;
    --out)    [ $# -ge 2 ] || { echo "md-to-doc: --out requires a value"    >&2; exit 2; }; OUT="$2";    shift 2 ;;
    --title)  [ $# -ge 2 ] || { echo "md-to-doc: --title requires a value"  >&2; exit 2; }; TITLE="$2";  shift 2 ;;
    --math)   MATH=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --) shift; while [ $# -gt 0 ]; do SRCS+=("$1"); shift; done ;;
    -*) echo "md-to-doc: unknown flag: $1" >&2; usage; exit 2 ;;
    *)  SRCS+=("$1"); shift ;;
  esac
done

# --- validate ---
case "$FORMAT" in pdf|html|both) ;; *) echo "md-to-doc: --format must be pdf|html|both (got '$FORMAT')" >&2; exit 2 ;; esac
[ "${#SRCS[@]}" -gt 0 ] || { echo "md-to-doc: no source file given" >&2; usage; exit 2; }
[ -f "$STYLE" ] || { echo "md-to-doc: style not found: $STYLE" >&2; exit 2; }
if [ "$FORMAT" = pdf ] || [ "$FORMAT" = both ]; then
  [ -x "$CHROME" ] || { echo "md-to-doc: Chrome not executable at: $CHROME (override via MD_TO_DOC_CHROME)" >&2; exit 2; }
fi
if [ -n "$OUT" ]; then mkdir -p "$OUT"; fi

# --- convert: one file per Chrome invocation, sequential ---
rc=0
for md in "${SRCS[@]}"; do
  if [ ! -f "$md" ]; then
    echo "md-to-doc: not a file (glob may have matched nothing): $md" >&2
    rc=1; continue
  fi

  stem="$(basename "$md")"; stem="${stem%.*}"
  srcdir="$(cd "$(dirname "$md")" && pwd)"
  outdir="${OUT:-$srcdir}"
  out_html="$outdir/$stem.html"
  out_pdf="$outdir/$stem.pdf"

  # An explicit --title renders a visible title block; otherwise just set the
  # HTML <title> (browser-tab name, silences pandoc's empty-title warning)
  # via pagetitle, with no visible duplicate heading above the document's own H1.
  if [ -n "$TITLE" ]; then
    meta=(--metadata "title=$TITLE")
  else
    meta=(--metadata "pagetitle=$stem")
  fi

  # For pdf-only, render the HTML into a throwaway temp dir; otherwise the
  # standalone HTML IS a kept output.
  if [ "$FORMAT" = pdf ]; then
    tmpd="$(mktemp -d -t mdtodoc)"
    tmp_html="$tmpd/$stem.html"
  else
    tmpd=""
    tmp_html="$out_html"
  fi

  # Reader: disable `tex_math_dollars` by default so a bare `$` (e.g. a literal
  # ${GITHUB_TOKEN} in prose) renders verbatim instead of being parsed as a
  # `$...$` LaTeX math span (which mangles the passage, sometimes silently).
  # --math restores the pandoc default for documents that genuinely want LaTeX.
  if [ "$MATH" = 1 ]; then from="markdown"; else from="markdown-tex_math_dollars"; fi

  # pandoc -> standalone, self-contained HTML (CSS inlined via --embed-resources
  # so the file renders from a bare file:// URL).
  if ! pandoc "$md" --from="$from" --standalone --embed-resources --css="$STYLE" \
        "${meta[@]}" -o "$tmp_html"; then
    echo "md-to-doc: pandoc failed for: $md" >&2
    [ -n "$tmpd" ] && rm -rf "$tmpd"
    rc=1; continue
  fi
  if [ "$FORMAT" = html ] || [ "$FORMAT" = both ]; then
    echo "HTML: $out_html"
  fi

  if [ "$FORMAT" = pdf ] || [ "$FORMAT" = both ]; then
    abs_html="$(cd "$(dirname "$tmp_html")" && pwd)/$(basename "$tmp_html")"
    # macOS has no `timeout` binary -> perl alarm guards against a Chrome hang.
    # Never pass a custom user-data-dir: a fresh profile triggers first-run
    # setup that hangs Chrome. Use the default profile (no such flag below).
    if perl -e 'alarm 90; exec @ARGV' "$CHROME" --headless=new --disable-gpu \
         --no-pdf-header-footer --virtual-time-budget=15000 \
         --print-to-pdf="$out_pdf" "file://$abs_html"; then
      echo "PDF: $out_pdf"
    else
      echo "md-to-doc: Chrome PDF render failed or timed out for: $md" >&2
      rc=1
    fi
  fi

  [ -n "$tmpd" ] && rm -rf "$tmpd"
done

exit $rc
