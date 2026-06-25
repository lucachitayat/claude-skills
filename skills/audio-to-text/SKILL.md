---
name: audio-to-text
description: Transcribe an audio OR video file into text using openai-whisper (a bundled script wraps the whole recipe — model default, unbuffered live progress, output reporting). Whisper decodes the input through ffmpeg, so it transcribes speech in .m4a/.mp3/.wav audio AND the audio track of .mp4/.mov/.mkv video directly — no manual audio extraction needed. Use this whenever the user wants speech turned into text — transcribing a recording, interview, voice memo, podcast, meeting, lecture, or the talking in a video, or ingesting a raw audio/video document into the vault — even if they don't say "whisper" or "transcribe". Triggers: /audio-to-text, "turn this audio/recording/video into text", "transcribe this", "what did they say in this clip", ".m4a/.mp3/.wav/.mp4 → text". Skip for the REVERSE direction (text-to-speech / making an audiobook), for video/audio EDITING (burning captions into a video, splitting tracks, removing noise), for extracting text from non-speech sources (scanned-PDF or image OCR), for summarizing an already-text transcript, and for real-time/streaming transcription.
argument-hint: <audio-or-video-file> [--model turbo|small|large-v3|...] [--format txt|srt|vtt|json] [--out <dir>] [--lang <code>]
allowed-tools: Bash
version: 2026-06-24.2
---

# audio-to-text — audio / video → text via Whisper

Run the bundled engine with the user's arguments verbatim, then report the
output path(s) it prints (lines prefixed `OUTPUT:`):

```sh
bash "${CLAUDE_SKILL_DIR}/scripts/audio-to-text.sh" $ARGUMENTS
```

The input can be an audio **or** a video file — Whisper decodes it through
ffmpeg and transcribes the audio track either way, so hand it a `.mp4` as
readily as a `.m4a`.

The script owns all logic — argument parsing, validation, defaults, the
`whisper` invocation, line-buffered progress, and the output contract. Don't
re-derive any of it here or hand-roll a `whisper` command line; pass the args
through and relay the result.

## Usage

```
/audio-to-text interview.m4a                        # turbo model, txt, alongside the source
/audio-to-text clip.mp3 --model small               # faster, lower quality
/audio-to-text lecture.wav --format srt --out ./out # subtitles into ./out
/audio-to-text gamelan.m4a --lang id                # language hint when auto-detect struggles
```

Defaults: `--model turbo`, `--format txt`, output written alongside the source file.

## Why these defaults

- **`turbo`** is the sweet spot for the common "just get me the text" case: near
  `large-v3` accuracy at roughly 8× the speed, so a long recording finishes in
  minutes rather than hours on CPU. Reach for `large-v3` only when a passage is
  genuinely hard and accuracy matters more than wall-clock; `small`/`base` when
  speed matters more than fidelity.
- The script runs Whisper under **`PYTHONUNBUFFERED=1`** so per-segment timestamps
  stream live — without it, Python block-buffers when piped and shows nothing until
  the whole file is done, which reads as a hang on long recordings. (`stdbuf` does
  *not* help here — Python manages its own buffering and ignores it.)

## Long recordings

Whisper handles hour-plus files in one pass; no need to chunk. The transcription
is CPU-bound and can run for many minutes — if you want to keep working, launch
it as a background Bash command and report the `OUTPUT:` path when it finishes.

## Scope

- **Audio or video → text.** Whisper decodes the input via ffmpeg, so a video
  file (`.mp4`/`.mov`/`.mkv`) transcribes as directly as an audio file — its audio
  track is read transparently, no manual extraction needed. A standalone
  video→audio *extraction* step is only worthwhile when you want to keep the audio
  as its own file; it is not required to get text.
- **Out of scope** (these are different tools): text-to-speech (the reverse
  direction), video/audio *editing* (burning captions into a video, splitting
  tracks, denoising), OCR of non-speech sources (scanned PDFs, screenshots),
  summarizing an already-text transcript, and real-time/streaming transcription.
- The script transcribes **one file per invocation** (clear per-file progress and
  output reporting); for a batch, call it once per file.
