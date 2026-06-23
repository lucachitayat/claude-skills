---
name: 1337-copy2cb
description: Copy a specified output, file, command result, or inline text to the system clipboard. Triggers: /1337-copy2cb, "copy2cb", "copy to clipboard", "copy X to clipboard".
version: 2026-06-22
---

# 1337-copy2cb — Copy to Clipboard

Identify the content the user specified (prior output, command result, or inline text) and pipe it to the clipboard:

- macOS: `pbcopy`
- Linux: `xclip -selection clipboard`
- Windows: `clip`

Confirm with a single line: `Copied to clipboard.`
