# 📅 Drop Calendar Exports Here

## How to export (Google Calendar)

1. Open **Google Calendar** in your browser.
2. Try the direct URL first:
   ```
   https://calendar.google.com/calendar/exportcal
   ```
3. If that works: tick the calendars you want → **Export** → a `.zip` downloads.
4. If the direct URL is blocked (admin-disabled), use **Print-to-PDF fallback**:
   - Switch to **Week view** for the target week.
   - `Ctrl+P` → Destination: **Save as PDF** → save the PDF here.
   - The agent will detect `.pdf` and use the fallback parser.

## Naming

You don't need to rename anything. Just drop the file(s) in this folder.
The agent will normalize and archive them automatically when you say **"recap"**.

## What ends up here

- `*.zip` — Google Calendar export (preferred)
- `*.pdf` — printed week-view (fallback)

Old files are moved to `../archive/calendar/` after processing, so this folder stays clean.
