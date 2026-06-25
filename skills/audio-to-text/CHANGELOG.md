# Changelog — audio-to-text

## [1.1.0] — 2026-06-24

### Changed
- **Video input is now in scope.** Verified that Whisper decodes its input via
  `ffmpeg -i <input> -f s16le -ac 1 -ar 16000` regardless of extension, so it
  transcribes the audio track of `.mp4`/`.mov`/`.mkv` directly — no manual audio
  extraction needed. v1.0.x wrongly excluded video. Description, scope, usage, and
  `argument-hint` updated to "audio or video"; out-of-scope now names the genuine
  non-transcription neighbors (TTS, video/audio editing, OCR, summarizing existing
  text, real-time). No script logic change — it already passed any path to Whisper.

## [1.0.1] — 2026-06-24

### Fixed
- Live progress now uses `PYTHONUNBUFFERED=1` instead of `stdbuf -oL -eL`. Whisper
  is a Python program and manages its own stdio buffering, which `stdbuf` cannot
  override — so v1.0.0 still block-buffered and showed no progress until done on
  long files. `PYTHONUNBUFFERED=1` genuinely flushes each `--verbose` segment.
  (Caught in a live ~90-min transcription run.)

## [1.0.0] — 2026-06-24

### Added
- Initial skill: transcribe one audio file to text via openai-whisper.
- Bundled `scripts/audio-to-text.sh` owns all logic (arg parsing, validation,
  defaults, whisper invocation, output reporting) — SKILL.md just passes args
  through, per the `md-to-doc` lean-wrapper convention.
- Defaults: `--model turbo` (near-large-v3 quality at ~8× speed), `--format txt`,
  output alongside the source file. Options: `--model`, `--format`, `--out`, `--lang`.
- Line-buffered progress via `stdbuf -oL -eL` so per-segment timestamps stream
  live (Whisper block-buffers when piped, hiding progress until completion).
- Best-effort duration + expectation note via `ffprobe`.
- Missing-`whisper` detection with a precise install hint, including the uv-shim
  `--system --break-system-packages` case observed on Homebrew Python.

### Scope
- Audio → text only. Video input is out of scope for v1 (extract audio first); a
  one-step video→audio→text path is planned for a future version.
- One file per invocation.
