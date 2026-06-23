# Technique — headless upload into a FILES property

Use this technique when attaching an image to a database row's FILES column (e.g., PureCars PR Screenshots DB). For an inline image inside a page body, use `body-image.md` instead.

**Prerequisite:** one-time headed login completed (see parent `SKILL.md`).
**Anchor:** the database row open as a panel or page, with the FILES property cell visible.

## Procedure

```bash
# Snapshot and find the "Empty" cell for the FILES property row
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser snapshot | grep -B1 "Screenshots"
# look for: button "Empty" [ref=eXX]
# Note: "Screenshots" here is the column name. Adapt the grep filter to the
# FILES property column name in your target database.

AGENT_BROWSER_ARGS="--no-sandbox" agent-browser click "@eXX"
sleep 1
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser find text "Choose a file" click
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser upload "input[type='file']" /tmp/<file>.png
sleep 3

# For additional files: click "Add a file or image", repeat "Choose a file" → upload
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser find text "Add a file or image" click
sleep 1
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser find text "Choose a file" click
AGENT_BROWSER_ARGS="--no-sandbox" agent-browser upload "input[type='file']" /tmp/<file2>.png
sleep 3
```

The "Choose a file" → upload sequence is the same shape as the body procedure, just reached via a different anchor (FILES cell button instead of `/image` slash menu).
