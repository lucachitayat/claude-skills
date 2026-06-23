# Technique — headless upload into a Notion page body

Use this technique when uploading an image as a block inside a Notion page (not a FILES property — that's `files-property.md`).

**Prerequisite:** one-time headed login completed (see parent `SKILL.md`).
**Anchor:** an existing paragraph in the page that the image should land **after**. (For an empty page with no paragraph anchor, the empty-page technique is captured in `vault/raw/2026-04-26-notion-empty-page-upload-and-quirks.md` and pending land via `/self-improve`.)

## Procedure

```bash
# 1. Open target page (re-uses persistent profile, no login needed)
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser --profile ~/.agent-browser/notion-profile open "<notion-page-url>"

# 2. Snapshot to get a ref for the target paragraph (the one the image should land AFTER)
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser snapshot | grep -E "textbox.*<anchor text>"
# outputs something like: textbox [ref=e30]: "Hovering the disabled Send..."

# 3. Click the paragraph, go to end of line, open new line
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser click "@e30"
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser press End
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser press Enter

# 4. Invoke Notion's image block via slash menu
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser keyboard type "/image"
sleep 1
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser press Enter   # selects Image block; picker opens

# 5. Click the "Upload image" drop-zone (REQUIRED — this is what materializes the file input)
sleep 1
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser find text "Upload image" click

# 6. Upload the file
sleep 1
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser upload "input[type='file']" /tmp/<file>.png
sleep 3   # wait for upload + render
```

## Multiple images

Do them in **reverse document order** so earlier refs stay valid, or re-snapshot between operations. (Inserting a block shifts every ref below it — see Pitfall 4 in parent `SKILL.md`.)
