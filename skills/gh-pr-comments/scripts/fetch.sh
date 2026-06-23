#!/usr/bin/env bash
# Fetch PR comments with bodies truncated at source. One line per comment.
# Writes to /tmp/pr<N>_<kind>.txt. Prints: wrote <N> <kind> comments to <path>.
set -euo pipefail

pr="${1:?usage: fetch.sh <pr#> [repo] [kind]}"
repo="${2:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}"
kind="${3:-inline}"
out="/tmp/pr${pr}_${kind}.txt"

case "$kind" in
  inline)
    GH_PAGER=cat gh api "repos/${repo}/pulls/${pr}/comments" --paginate \
      --jq '.[] | "[\(.id)] \(.user.login) \(.path):\(.line // .original_line)\n---\n\(.body | gsub("\\r"; "") | split("\n<details>")[0] | .[0:1500])\n===END==="' \
      > "$out"
    ;;
  reviews)
    GH_PAGER=cat gh api "repos/${repo}/pulls/${pr}/reviews" \
      --jq '.[] | "[\(.id)] \(.user.login) \(.state) \(.submitted_at)\n---\n\(.body // "" | gsub("\\r"; "") | split("\n<details>")[0] | .[0:1500])\n===END==="' \
      > "$out"
    ;;
  issues)
    GH_PAGER=cat gh api "repos/${repo}/issues/${pr}/comments" --paginate \
      --jq '.[] | select(.body | test("walkthrough_start|Reviews paused") | not) | "[\(.id)] \(.user.login) \(.created_at)\n---\n\(.body | gsub("\\r"; "") | split("\n<details>")[0] | .[0:1500])\n===END==="' \
      > "$out"
    ;;
  all)
    "$0" "$pr" "$repo" inline
    "$0" "$pr" "$repo" reviews
    "$0" "$pr" "$repo" issues
    exit 0
    ;;
  *)
    echo "unknown kind: $kind (want: inline|reviews|issues|all)" >&2
    exit 1
    ;;
esac

n=$(grep -c '===END===' "$out" 2>/dev/null || echo 0)
echo "wrote $n ${kind} comments to $out"
