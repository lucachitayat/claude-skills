#!/usr/bin/env bash
# audio-to-text — transcribe one audio file to text via openai-whisper.
# This script owns ALL logic (arg parsing, validation, model/format defaults,
# line-buffered progress, output reporting). SKILL.md just passes args through.
# Version tracked in ../CHANGELOG.md.
set -euo pipefail

MODEL="turbo"      # near-large-v3 quality at ~8x the speed; sensible default on CPU
FORMAT="txt"
OUTDIR=""
LANG=""
INPUT=""

usage() {
  cat <<'EOF'
Usage: audio-to-text.sh <audio-or-video-file> [options]
  --model  <name>   whisper model (default: turbo). e.g. tiny base small medium large-v3 turbo
  --format <fmt>    output format (default: txt). txt srt vtt tsv json all
  --out    <dir>    output directory (default: alongside the source file)
  --lang   <code>   language hint, e.g. en, id (default: auto-detect)
  -h|--help         show this help
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --model)  MODEL="$2"; shift 2;;
    --format) FORMAT="$2"; shift 2;;
    --out)    OUTDIR="$2"; shift 2;;
    --lang)   LANG="$2"; shift 2;;
    -h|--help) usage; exit 0;;
    -*) echo "Unknown option: $1" >&2; usage >&2; exit 2;;
    *)  if [ -z "$INPUT" ]; then INPUT="$1"
        else echo "Only one input file is supported (extra: $1)" >&2; exit 2; fi
        shift;;
  esac
done

[ -n "$INPUT" ] || { echo "Error: no audio file given." >&2; usage >&2; exit 2; }
[ -f "$INPUT" ] || { echo "Error: file not found: $INPUT" >&2; exit 1; }

# whisper must be installed. We do NOT auto-install (surprising + needs sudo-ish flags);
# print a precise hint instead, covering the uv-shim case seen on Homebrew Python.
if ! command -v whisper >/dev/null 2>&1; then
  cat >&2 <<'EOF'
Error: `whisper` not found. Install openai-whisper, then re-run:
  pip install -U openai-whisper
If pip is a uv shim and errors "No virtual environment found", use:
  pip install -U --system --break-system-packages openai-whisper
EOF
  exit 127
fi

OUTDIR="${OUTDIR:-$(dirname "$INPUT")}"
mkdir -p "$OUTDIR"

# Best-effort duration + expectation note (needs ffprobe; harmless if absent).
if command -v ffprobe >/dev/null 2>&1; then
  DUR=$(ffprobe -v error -show_entries format=duration \
        -of default=noprint_wrappers=1:nokey=1 "$INPUT" 2>/dev/null || echo "")
  if [ -n "$DUR" ]; then
    MIN=$(awk -v d="$DUR" 'BEGIN{printf "%.1f", d/60}')
    echo "Audio length: ~${MIN} min. Model: ${MODEL}. On CPU, turbo ≈ realtime; large-v3 is much slower." >&2
  fi
fi

LANG_ARG=()
[ -n "$LANG" ] && LANG_ARG=(--language "$LANG")

echo "Transcribing → ${OUTDIR} (format: ${FORMAT})…" >&2
# Stream per-segment progress live. Whisper is a Python program, and Python manages
# its OWN stdio buffering that `stdbuf` cannot override — so the working lever is
# PYTHONUNBUFFERED=1, which flushes each --verbose segment as it is emitted. Without
# it, output block-buffers when piped to a file and reads as a hang on long files.
PYTHONUNBUFFERED=1 whisper "$INPUT" --model "$MODEL" --output_format "$FORMAT" \
  --output_dir "$OUTDIR" --verbose True "${LANG_ARG[@]}"

# Report what landed, with a stable prefix the caller can grep.
base="$(basename "${INPUT%.*}")"
for ext in txt srt vtt tsv json; do
  f="${OUTDIR}/${base}.${ext}"
  if [ -f "$f" ]; then echo "OUTPUT: $f"; fi
done
exit 0
