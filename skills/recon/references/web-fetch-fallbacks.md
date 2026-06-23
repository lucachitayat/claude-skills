# Web fetch fallbacks — when WebFetch is blocked or redirected

Read this ONLY when a `WebFetch` call (or Bash `curl`/`wget`) returns a redirect/instruction error
instead of page content — i.e. a host PreToolUse hook is gating outbound fetch. That is NOT the page
being unreachable; it means "fetch through the host's proxy." Match the error to a fallback below so you
reach the primary source instead of degrading to search-snippet depth.

## context-mode hosts

If the error names **context-mode**, or `mcp__plugin_context-mode_context-mode__*` tools are available,
fetch through context-mode (these tools are granted in recon's frontmatter, so they are directly
callable on such hosts — no `ToolSearch` needed):

1. `mcp__plugin_context-mode_context-mode__ctx_fetch_and_index(requests:[{url, source}], concurrency:N)`
   — fetches + indexes the page(s) (batch many in one call with `concurrency` 2-8); raw bytes stay in
   the store and you get a small preview window back. **The store is SHARED across all concurrent recon
   dispatches**, so give every request a UNIQUE, self-identifying `source` label — include the repo or
   subject (`"headroom-readme"`, `"headroom-gh-api"`), never a generic `"repo"`/`"page"`.
2. `mcp__plugin_context-mode_context-mode__ctx_search(queries:[...], source:"<your-label>")`
   — **ALWAYS pass `source:`** scoped to a label YOU fetched. Without it the search returns sibling
   dispatches' pages too → cross-repo bleed (wrong-tool facts). **Batch ALL your questions into the one
   `queries:[]` array**: `ctx_search` is rate-limited (~8 calls / 60s, counted across the whole session
   incl. sibling recons), so one batched call beats many.

Full network access, real page bodies → primary-source depth. Use the indexed text for `excerpt`/`date`.
If `ctx_search` hits its rate guard, fall back to read-only `gh api <repo-or-endpoint>` (or `curl` of a
`raw.githubusercontent.com` URL) for the specific facts — this may itself be gated on some hosts, in
which case record the gap rather than fabricating.

## No matching fallback

If `WebFetch` works on this host, just use it — none of the above applies. If `WebFetch` is blocked and
NO matching fallback tool is available, do NOT fabricate: record the `errors` entry
(`category: transient`, `isRetryable: true`) and note the snippet-depth degradation in `coverage.gaps`.
