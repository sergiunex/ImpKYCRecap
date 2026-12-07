# 🎤 Drop Meet Notes Here

## How to export (Google Drive → "Google Meet" folder)

1. Open **Google Drive** in your browser.
2. Navigate to the folder named **"Google Meet"** (this is where Meet auto-files its generated Docs).
3. Sort by **Date modified** (descending) so the newest are on top.
4. **Select the Docs from the past 7 days**:
   - Click the first one, then `Shift+Click` the last one in range.
5. Right-click the selection → **Download**.
   - Drive will bundle them into a single `.zip` of `.docx` files.
6. Drop that zip into this folder.

## Tips

- If you have a lot of meetings, consider downloading in two halves (Mon–Wed, Thu–Fri) to keep zips manageable. Multiple zips in this folder are fine — the agent merges them.
- If a specific meeting's Doc is missing from the folder (Meet occasionally skips generation), note it in `../../call-notes/` so the agent knows to flag it.

## Naming

No renaming needed. Drop the zip(s) as-is. The agent will:
- Extract each `.docx`
- Rename to `<ISOweek>_<sanitized-title>.docx`
- Move to `../archive/meet-notes/`

## What ends up here

- `*.zip` — Drive-downloaded bundles of `.docx` Meet docs (preferred)
- Loose `*.docx` files also accepted if you prefer downloading individually

Processed files are archived; this folder is cleared after each recap.
