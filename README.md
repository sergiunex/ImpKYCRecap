# Weekly Recap — Root

Personal weekly meeting résumé. Separate from any work project.

---

## Quick Start Guide

Everything you need to do each week, start to finish. Takes ~2 minutes.

### Step 1 — Export your calendar

1. Open **Google Calendar** in your browser.
2. Go to `https://calendar.google.com/calendar/exportcal`
3. Tick the calendars you want (e.g. your work calendar).
4. Click **Export** → a `.zip` downloads.
5. **Drop the zip into:** `inbox/calendar/`

> **Can't use the export URL?** (admin-disabled)
> Switch to **Week view** for the target week → `Ctrl+P` → **Save as PDF** → drop the PDF into `inbox/calendar/` instead. The agent handles both formats.

### Step 2 — Download your Meet notes

1. Open **Google Drive** in your browser.
2. Navigate to the folder named **"Google Meet"** (where Meet auto-files its generated Docs).
3. Sort by **Date modified** (newest first).
4. Select all the Docs from the past 7 days (click first, `Shift+Click` last).
5. Right-click → **Download** → Drive bundles them into a single `.zip`.
6. **Drop the zip into:** `inbox/meet-notes/`

> Loose `.docx` files also work if you prefer downloading individually.

### Step 3 — (Optional) Add personal call notes

If you have calls where no Meet doc was generated (or you want to add context), create a `.md` file in `call-notes/` following `_TEMPLATE.md`.

### Step 4 — Trigger the recap

Open this folder in VS Code (with Copilot) and simply say:

```
recap
```

That's it. The agent will:
- Parse your calendar + Meet notes
- Match meetings to transcripts
- Write a clean summary to `recaps/<ISOweek>.md`
- Archive the raw files so `inbox/` stays clean

### Where to find your recap

Open `recaps/` → the latest file (e.g. `2026-W49.md`). It has three sections:

1. **Summary of projects** — what you worked on per client
2. **Wins** — sign-offs, go-lives, positive feedback
3. **Blockers** — anything stuck

---

## The loop (TL;DR)

| # | Action | Where |
|---|--------|-------|
| 1 | Export calendar zip | → `inbox/calendar/` |
| 2 | Download Meet notes zip | → `inbox/meet-notes/` |
| 3 | (Optional) personal notes | → `call-notes/` |
| 4 | Say **"recap"** in Copilot | → output in `recaps/` |

## Layout

```
weekly-recap/
├── RECAP-INSTRUCTIONS.md      ← the agent's playbook (read this if curious)
├── inbox/                     ← drop raw exports here each Friday
│   ├── calendar/
│   └── meet-notes/
├── archive/                   ← processed inputs, kept for audit/history
│   ├── calendar/
│   └── meet-notes/
├── call-notes/                ← your optional personal notes per call
├── recaps/                    ← final output, one .md per ISO week
└── scripts/
    └── unpack-and-normalize.ps1
```

## Principles

- **Read-only mindset**: nothing in this tree is uploaded anywhere. It's local.
- **Append-friendly history**: old recaps and archives stick around; nothing is deleted without asking.
- **Swappable ingestion**: if/when API access arrives, only the ingestion step changes — the rest of the pipeline is source-agnostic.
