#!/usr/bin/env bash
# 1337-search-conversations · search.sh
#
# Single-shot search across Claude Code profile dirs. Emits TSV (no header)
# with columns the orchestrator can parse to build a picker:
#
#   idx  profile  is_active  is_live  dest_status  title  mtime  size  id8  src  dest
#
# Columns:
#   is_active   "*" if profile == active profile (cannot copy onto itself), else ""
#   is_live     "L" if src mtime > now-60s (possible live-session hazard), else ""
#   dest_status none | equal | older | newer | same
#                 same   → src is in active profile (no copy needed)
#                 none   → no file at dest, safe to cp
#                 equal  → dest has same mtime, idempotent skip
#                 newer  → src newer than dest, offer overwrite
#                 older  → src older than dest, would downgrade — confirm required
#
# Usage:
#   search.sh [query] [--active <dir>] [--profiles a,b,...] [--all-cwd]
#             [--limit N] [--cwd <path>]
#
# Notes:
#   - Empty query lists most-recent N transcripts across all profiles for $PWD.
#   - Streams jq over the entire JSONL (custom-title and ai-title events
#     scatter through the file; head-only reads miss them).
#   - Falls back to grep -lZ -i -F across the same JSONL set if shallow
#     phase returns zero rows AND query was non-empty.
#   - Read-only on source profiles. This script does not copy anything;
#     the orchestrator runs `cp -p` after AskUserQuestion.

set -u

QUERY=""
ACTIVE="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
PROFILES_OPT=""
ALL_CWD=0
LIMIT=10
CWD_OVERRIDE=""

while [ $# -gt 0 ]; do
  case "$1" in
    --active)   ACTIVE="$2"; shift 2 ;;
    --profiles) PROFILES_OPT="$2"; shift 2 ;;
    --all-cwd)  ALL_CWD=1; shift ;;
    --limit)    LIMIT="$2"; shift 2 ;;
    --cwd)      CWD_OVERRIDE="$2"; shift 2 ;;
    --)         shift; QUERY="$*"; break ;;
    -*)         echo "unknown flag: $1" >&2; exit 2 ;;
    *)          QUERY="${QUERY:+$QUERY }$1"; shift ;;
  esac
done

PWD_RAW="${CWD_OVERRIDE:-$(pwd)}"
PWD_DIR="$(printf '%s' "$PWD_RAW" | sed 's|/|-|g')"
NOW=$(date +%s)
ACTIVE_CWD_DIR="$ACTIVE/projects/$PWD_DIR"

# discover profiles
profiles=()
if [ -n "$PROFILES_OPT" ]; then
  IFS=',' read -ra raw <<< "$PROFILES_OPT"
  for p in "${raw[@]}"; do
    p="${p/#~/$HOME}"
    [ -d "$p/projects" ] && profiles+=("$p")
  done
else
  for p in "$HOME/.claude" "$HOME"/.claude-*; do
    [ -d "$p/projects" ] && profiles+=("$p")
  done
fi

# enumerate candidate JSONLs
candidates=()
for profile in "${profiles[@]}"; do
  if [ "$ALL_CWD" -eq 1 ]; then
    while IFS= read -r d; do
      for f in "$d"/*.jsonl; do
        [ -f "$f" ] && candidates+=("$profile|$f")
      done
    done < <(find "$profile/projects" -mindepth 1 -maxdepth 1 -type d 2>/dev/null)
  else
    cwd_dir="$profile/projects/$PWD_DIR"
    [ -d "$cwd_dir" ] || continue
    for f in "$cwd_dir"/*.jsonl; do
      [ -f "$f" ] && candidates+=("$profile|$f")
    done
  fi
done

# extract title/preview fields once per file (cached in memo file)
extract_one() {
  local f="$1"
  local ct at fp
  ct=$(jq -nr 'inputs | select(.type=="custom-title") | .customTitle // empty' "$f" 2>/dev/null | tail -1)
  at=$(jq -nr 'inputs | select(.type=="ai-title") | .aiTitle // empty' "$f" 2>/dev/null | tail -1)
  fp=$(jq -nr 'inputs | select(.type=="user") | (.message.content // empty) | tostring' "$f" 2>/dev/null | head -1 | tr '\n' ' ' | cut -c1-120)
  printf '%s\t%s\t%s' "$ct" "$at" "$fp"
}

# match phase: build "mtime|profile|f|haystack" lines
matched=()
for entry in "${candidates[@]:-}"; do
  [ -z "${entry:-}" ] && continue
  IFS='|' read -r profile f <<< "$entry"
  data=$(extract_one "$f")
  haystack=$(printf '%s' "$data" | tr '\t' ' ')
  mtime_e=$(stat -f '%m' "$f" 2>/dev/null)
  if [ -z "$QUERY" ] || printf '%s' "$haystack" | grep -qiF -- "$QUERY"; then
    matched+=("$mtime_e|$profile|$f|$data")
  fi
done

# fallback to full-text grep if shallow miss
if [ "${#matched[@]}" -eq 0 ] && [ -n "$QUERY" ]; then
  echo "(shallow miss; running full-text grep fallback)" >&2
  for entry in "${candidates[@]:-}"; do
    [ -z "${entry:-}" ] && continue
    IFS='|' read -r profile f <<< "$entry"
    if grep -qiF -- "$QUERY" "$f" 2>/dev/null; then
      data=$(extract_one "$f")
      mtime_e=$(stat -f '%m' "$f" 2>/dev/null)
      matched+=("$mtime_e|$profile|$f|$data")
    fi
  done
fi

# emit sorted, capped TSV
idx=0
printf '%s\n' "${matched[@]:-}" \
  | grep -v '^$' \
  | sort -t'|' -k1,1nr \
  | head -n "$LIMIT" \
  | while IFS='|' read -r mtime_e profile f rest; do
      idx=$((idx + 1))
      ct=$(printf '%s' "$rest" | cut -f1)
      at=$(printf '%s' "$rest" | cut -f2)
      fp=$(printf '%s' "$rest" | cut -f3)
      title="${ct:-${at:-${fp:-(no title)}}}"
      mtime=$(date -r "$mtime_e" '+%Y-%m-%d %H:%M' 2>/dev/null)
      size=$(stat -f '%z' "$f" 2>/dev/null)
      sid=$(basename "$f" .jsonl)
      id8="${sid:0:8}"
      pname=$(basename "$profile")

      is_active=""
      [ "$profile" = "$ACTIVE" ] && is_active="*"

      is_live=""
      if [ "$((NOW - mtime_e))" -lt 60 ]; then is_live="L"; fi

      if [ -n "$is_active" ]; then
        dest=""
        dest_status="same"
      else
        dest="$ACTIVE_CWD_DIR/${sid}.jsonl"
        if [ ! -f "$dest" ]; then
          dest_status="none"
        else
          dst_e=$(stat -f '%m' "$dest" 2>/dev/null)
          if [ "$mtime_e" = "$dst_e" ]; then
            dest_status="equal"
          elif [ "$mtime_e" -gt "$dst_e" ]; then
            dest_status="newer"
          else
            dest_status="older"
          fi
        fi
      fi

      printf '%d\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
        "$idx" "$pname" "$is_active" "$is_live" "$dest_status" \
        "$title" "$mtime" "$size" "$id8" "$f" "$dest"
    done
