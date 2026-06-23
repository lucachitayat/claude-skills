---
name: notion-upload-via-agent-browser
description: Upload images to Notion via headless agent-browser when Notion MCP can't. Use on FILES-property `data.startsWith` errors, broken `user-attachments` images, or PureCars PR Screenshots/Artbeat staging. Skip when source URL is public+stable.
version: 2026-05-19
---

# Notion Upload via agent-browser

Drive Notion's native file upload UI from a headless agent-browser so files end up in Notion's own storage (`prod-files-secure.s3.us-west-2.amazonaws.com/...`) without relying on the Notion MCP's missing `/v1/file_uploads` endpoint or auth-gated external URLs.

## When to use

- Populating the PureCars `PR Screenshots` DB or any Notion FILES property from automation.
- After hitting `data.startsWith is not a function` from `notion-create-pages` / `notion-update-page` when passing external-URL JSON to a FILES property.
- When a previously-embedded `github.com/user-attachments/...` image shows "This image couldn't be loaded." in Notion.
- Any time you need the image to be natively Notion-hosted (survives the source URL going 404 or auth-gating).

## When NOT to use

- The source URL is public and stable (e.g., an S3 bucket without auth, Unsplash, etc.) — just embed with Markdown `![](url)`.
- A real human is driving the browser — they can drag-drop or use the native picker.
- Target is Google Docs, Confluence, or any non-Notion tool — they need their own procedures.
- Bulk migration of many files — consider writing a batch script with explicit sleeps and retry instead of reusing this interactive procedure.

## Prerequisite: one-time headed login

Run once per machine to establish the Notion session. Cookies persist in the profile directory.

```bash
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser --headed --profile ~/.agent-browser/notion-profile open "https://www.notion.so"
# sign in via SSO (Google / Microsoft / Apple / email)
# close when done — session persists
```

Verify by opening a page headless and checking the title:

```bash
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser --profile ~/.agent-browser/notion-profile open "<any notion page url>" 2>&1 | grep -v "Welcome to Artium"
```

If the title returns the page name instead of "Welcome to Artium" (or a login screen), auth is working.

## Techniques (load on demand)

Pick the technique that matches the upload target. Each technique file is **self-contained** — read it, follow it, you don't need to come back here for the procedure.

| Target | Technique file | Use when |
|---|---|---|
| Image block inside a Notion page body | [`techniques/body-image.md`](techniques/body-image.md) | Inline image in a doc/status/Artbeat with an existing paragraph anchor. |
| FILES property on a database row | [`techniques/files-property.md`](techniques/files-property.md) | Attaching to a database row's FILES column (e.g., PR Screenshots DB). |

## Pitfalls all techniques share

1. **MCP FILES property silently rejects external URL JSON** with a cryptic `data.startsWith is not a function` — not a "format not supported" message. Without this skill you waste a round trying to debug the JSON shape.
2. **GitHub `user-attachments` URLs are auth-gated.** They render in PR bodies but fail in Notion, Slack, and anywhere else without a GitHub session. The "This image couldn't be loaded." in Notion is the only signal.
3. **`<input type="file">` is lazy.** Calling `agent-browser upload "input[type='file']" ...` before clicking "Upload image" / "Choose a file" returns `Element not found`. Always: click the drop-zone first, then upload.
4. **Accessibility refs (`@e27`, `@e28`) regenerate per snapshot.** Inserting a block shifts every subsequent ref. Either snapshot-before-each-operation or operate in reverse document order.
5. **Setting `.value` directly won't trigger React's change detection** if you ever need to type into Notion's inputs (not common in upload flow, but good to know). Use the native prototype setter + dispatch `input` event.

## Verification

After upload, fetch the page via the Notion MCP and confirm the image block uses a `prod-files-secure.s3.us-west-2.amazonaws.com` URL (Notion-hosted) rather than the original `github.com/user-attachments` URL (auth-gated external).

## Vault references

- Original session notes with failed approaches, Notion MCP error traces, and the PR Screenshots DB schema: `vault/raw/2026-04-23-notion-native-upload-via-agent-browser.md`.
- Empty-page anchor flow + Notion MCP quirks discovered 2026-04-26: `vault/raw/2026-04-26-notion-empty-page-upload-and-quirks.md`. Pending land via `/self-improve` as `techniques/empty-page.md` (one of three findings; the other two are Notion-MCP quirks belonging on a different shelf).

## Known gaps

- Untested for non-image files (PDFs, videos). Notion's slash menu has `/pdf`, `/video`, `/file` with different picker flows.
- Untested under a fresh `~/.agent-browser/notion-profile` on a new machine — the bootstrap flow assumes SSO completes uninterrupted.
- No retry logic for flaky uploads. If `sleep 3` isn't enough on a slow network, upload may complete but the next snapshot refs won't have updated.
- Doesn't yet know how to *replace* an existing image block in-place — currently only adds new ones.
- Empty-page anchor procedure pending (see Vault references).
