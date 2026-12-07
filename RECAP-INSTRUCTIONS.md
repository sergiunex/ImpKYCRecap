# Weekly Recap — Agent Playbook

This file is the contract between the user and the agent. When the user says **"recap"** (or "do the weekly recap", "generate this week's summary", etc.), follow this playbook exactly.

---

## 1. Inputs

### Primary (expected every week)
| Input | Location | Format |
|-------|----------|--------|
| Calendar export | `inbox/calendar/*.zip` | Google Calendar zip containing `.ics` files |
| Meet notes | `inbox/meet-notes/*.zip` | Google Drive zip containing `.docx` files from the **"Google Meet"** Drive folder |

### Optional
| Input | Location | Format |
|-------|----------|--------|
| Personal call notes | `call-notes/**/*.md` (or `.txt`) | Freeform, loosely following `_TEMPLATE.md` |

### Missing-input handling
- **No calendar zip** → warn the user, proceed with Meet notes only, mark the recap as partial.
- **No Meet zip** → warn the user, proceed with calendar only (résumé will be thinner — titles/attendees but no discussion content).
- **Both missing** → stop and ask the user to drop files into `inbox/`.

---

## 2. Processing Pipeline

### Step A — Normalize & archive raw inputs
Run `scripts/unpack-and-normalize.ps1` (or replicate its logic):
1. Determine the **current ISO week** (e.g., `2026-W49`).
2. For each zip in `inbox/calendar/`:
   - Extract to a temp dir.
   - Merge all `.ics` files into one combined stream (they share the same time window).
   - Move the original zip to `archive/calendar/<ISOweek>_original.zip`.
   - Save the merged/parsed event list to `archive/calendar/<ISOweek>.events.json`.
3. For each zip in `inbox/meet-notes/`:
   - Extract to a temp dir.
   - Rename each `.docx` to `<ISOweek>_<sanitized-title>.docx` (sanitize: strip chars illegal in filenames, collapse whitespace, cap at 80 chars).
   - Move originals to `archive/meet-notes/`.
   - Leave the renamed `.docx` files in `archive/meet-notes/` for the parsing step.
4. Clear `inbox/calendar/` and `inbox/meet-notes/` of processed zips (keep `_HOW-TO-EXPORT.md`).

### Step B — Parse calendar events
From the merged `.ics`:
- Extract every `VEVENT` whose `DTSTART` falls in the **past 7 days** ending today (Friday).
- For each event capture: `summary`, `dtstart`, `dtend`, `location`, `description`, `organizer`, `attendeelist` (with RSVP status if present).
- Ignore: pure reminders, all-day "holiday" stubs with no attendees, events marked `CANCELLED`.
- Sort ascending by start time.

### Step C — Parse Meet docs
For each `.docx` in `archive/meet-notes/`:
- Read the document (use a DOCX-to-text approach — e.g., unzip the `.docx` and parse `word/document.xml`, or shell out to a converter if available).
- Extract:
  - **Title** (first heading / document title)
  - **Date/time** (usually in the first paragraph or a metadata line)
  - **Attendees** (look for a line like "Attendees:" or a bulleted list near the top)
  - **AI Summary** (if present — Meet sometimes prepends a "Summary" section)
  - **Transcript** (speaker-labeled paragraphs: `Name HH:MM:SS\n  text`)
- From the transcript, distill:
  - **Topics discussed** (cluster by shift in subject)
  - **Decisions made** (sentences with "we decided", "agreed", "will do", "going forward")
  - **Action items** (sentences with owners + verbs: "X will Y by Z")
  - **Open questions** (questions not answered in-thread)

### Step D — Match meetings ↔ transcripts
Fuzzy-match each parsed event to a parsed doc using:
1. Exact title match (normalized: lowercase, strip punctuation)
2. If no exact match, title similarity ≥ 0.8 (Levenshtein or token overlap)
3. Tie-break by temporal proximity (event start time vs. doc timestamp, ±90 min window)

Unmatched events → listed in the recap as "no transcript available".
Unmatched docs → listed in an "Other notes" section.

### Step E — Incorporate personal call notes
Scan `call-notes/` for files dated within the target week. Append their content to the matching meeting's deep-dive (or to "Other notes" if unmatched).

---

## 3. Output

Write to: `recaps/<ISOweek>.md`

If the file already exists, **ask the user** whether to overwrite, append, or save-as-draft (`recaps/<ISOweek>-draft.md`).

### Template

```markdown
# Week <ISOweek> — <Mon DD MMM> to <Fri DD MMM YYYY>

_Generated: <timestamp>_

**1. Summary of projects/important projects worked on**

**<Client/Project A>**

- <concise point — what was done>
- <concise point>

**<Client/Project B>**

- <concise point>
- <concise point>

**<Client/Project C>**

- <concise point>

**2. Wins (achievements, signed off, feedback from customers)**

- <achievement or sign-off>
- <positive feedback, if any>

**3. Blockers**

- <blocker or "None">
```

### Format rules
- **3 sections only**: Projects, Wins, Blockers. No tables, no "at a glance", no deep-dive subsections.
- **External customers only**: Include only calls with external parties (non-@nexudus.com attendees). Exclude internal meetings (standups, team syncs, 1:1s between Nexudus staff), travel days, focus blocks, and anything without a transcript.
- **Transcripts are the source of truth**: A meeting appears in the recap only if a corresponding Meet doc exists in `inbox/meet-notes/`. No transcript → not included.
- **Group by client/project name** as a bold header. One bold line per client.
- **Concise bullets**: 2–6 short points per client max. Focus on *what was done*, not exhaustive action-item tracking. Group related items together.
- **No checkbox syntax** (`- [ ]`). Plain bullets only.
- **Wins**: sign-offs, go-lives, positive customer feedback, milestones hit.
- **Blockers**: anything preventing progress. If none, write "None."
- **Tone**: terse, blunt, abbreviations OK. Personal-use. No fluff.

### Tone
- **Personal-use**: terse, blunt, abbreviations OK. No fluff, no "I hope this finds you well" energy.
- Prioritize **signal over completeness** — a 1-page sharp recap beats a 5-page exhaustive log.
- Flag uncertainty explicitly: if a transcript was cut off or a name is ambiguous, say so inline (`_[unclear]_`).

---

## 4. Future-proofing hooks

### INGESTION (currently: manual drop)
Today the agent reads from `inbox/`. If/when IT approves the OAuth path, **only this section changes**:
- Replace "read zips from `inbox/`" with "call Calendar API + Drive API for the past 7 days".
- Everything downstream (Steps B–E, output template) stays identical.

### PARSER SWAPS
- If PDF fallback is needed (admin-disabled ICS export): add a branch in Step B that detects `.pdf` in `inbox/calendar/` and routes to a PDF parser instead of ICS.
- If Meet starts emitting `.txt` or `.md` instead of `.docx`: extend Step C's file-type dispatch.

---

## 5. Edge cases & guardrails

- **Timezone**: Assume **Europe/London** (user's locale). Convert all event times to local before displaying.
- **Multi-day events**: Show only the day(s) falling in the target week; annotate "(continues)".
- **Cancelled/rescheduled events**: Skip cancelled; for rescheduled, show the new slot and footnote the original.
- **Sensitive content**: If a transcript contains obviously sensitive material (HR, compensation, legal), include it but flag the section with `> ⚠️ Sensitive — review before sharing`.
- **Empty week**: If fewer than 2 substantive meetings, say so plainly and skip the deep-dive section.
- **Honesty rule**: Never invent content. If a transcript is missing, say "no transcript". If an action item's owner is unclear, write `_[owner unclear]_` rather than guessing.
