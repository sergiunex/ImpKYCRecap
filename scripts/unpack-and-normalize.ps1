# unpack-and-normalize.ps1
# Normalizes raw weekly exports from inbox/ into archive/ with ISO-week naming.
# Run manually, or let the agent invoke it as part of the "recap" flow.
#
# Usage:
#   pwsh ./unpack-and-normalize.ps1            # processes current ISO week
#   pwsh ./unpack-and-normalize.ps1 -Week 2026-W48   # processes a specific week

param(
    [string]$Week = ""
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot   # weekly-recap/
$inboxCal   = Join-Path $root "inbox/calendar"
$inboxMeet  = Join-Path $root "inbox/meet-notes"
$archCal    = Join-Path $root "archive/calendar"
$archMeet   = Join-Path $root "archive/meet-notes"

foreach ($d in @($inboxCal, $inboxMeet, $archCal, $archMeet)) {
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
}

# --- Resolve target ISO week -------------------------------------------------
if ([string]::IsNullOrWhiteSpace($Week)) {
    $now = Get-Date
    $iso = [Globalization.CultureInfo]::InvariantCulture.Calendar.GetIsoWeekOfYear($now)
    $isoYear = [DateTime]::new(2000, 1, 17).AddYears($now.Year - 2000).AddDays(($iso * 7) - 1)
    # Simpler: use .NET's ISO week via a known trick
    $thu = $now.AddDays(((4 - [int]$now.DayOfWeek) % 7) - ((7 - [int]$now.DayOfWeek) % 7))
    $isoYear = $thu.Year
    $weekNum = [Globalization.CultureInfo]::InvariantCulture.Calendar.GetIsoWeekOfYear($thu)
    $Week = "{0}-{1}" -f $isoYear, ("W{0:D2}" -f $weekNum)
}
Write-Host "Target ISO week: $Week"

# --- Sanitizer ----------------------------------------------------------------
function Sanitize-FileName([string]$s) {
    $invalid = [IO.Path]::GetInvalidFileNameChars() | ForEach-Object { [regex]::Escape([string]$_) }
    $pattern = ("[" + ($invalid -join "") + "]")
    $clean = [regex]::Replace($s, $pattern, "_")
    $clean = [regex]::Replace($clean, "\s+", " ").Trim()
    if ($clean.Length -gt 80) { $clean = $clean.Substring(0, 77).TrimEnd() + "..." }
    if ([string]::IsNullOrWhiteSpace($clean)) { $clean = "untitled" }
    return $clean
}

# --- Process calendar zips ----------------------------------------------------
$calZips = Get-ChildItem -Path $inboxCal -Filter *.zip -File
if ($calZips.Count -eq 0) {
    Write-Warning "No calendar zips in inbox/calendar/"
} else {
    $tmp = Join-Path $env:TEMP ("wc_cal_" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    $mergedEvents = @()
    foreach ($zip in $calZips) {
        Write-Host "Extracting $($zip.Name) ..."
        Expand-Archive -Path $zip.FullName -DestinationPath $tmp -Force
        # Preserve original zip in archive
        Copy-Item $zip.FullName (Join-Path $archCal "${Week}_$(Sanitize-FileName $zip.BaseName).zip")
    }
    # Concatenate all .ics into one combined file for the parser
    $icsFiles = Get-ChildItem -Path $tmp -Filter *.ics -File -Recurse
    $combined = Join-Path $archCal "${Week}.combined.ics"
    if ($icsFiles.Count -gt 0) {
        $icsFiles | ForEach-Object { Get-Content $_.FullName -Raw } | Set-Content -Path $combined -Encoding UTF8
        Write-Host "Combined $($icsFiles.Count) .ics files -> $combined"
    } else {
        Write-Warning "No .ics files found inside calendar zip(s)."
    }
    Remove-Item $tmp -Recurse -Force
    # Clear processed zips from inbox
    $calZips | Remove-Item -Force
}

# --- Process Meet-note zips ---------------------------------------------------
$meetZips = Get-ChildItem -Path $inboxMeet -Filter *.zip -File
$looseDocx = Get-ChildItem -Path $inboxMeet -Filter *.docx -File
if (($meetZips.Count -eq 0) -and ($looseDocx.Count -eq 0)) {
    Write-Warning "No Meet-note zips/docx in inbox/meet-notes/"
} else {
    $tmp = Join-Path $env:TEMP ("wc_meet_" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    $allDocx = @()
    foreach ($zip in $meetZips) {
        Write-Host "Extracting $($zip.Name) ..."
        Expand-Archive -Path $zip.FullName -DestinationPath $tmp -Force
        Copy-Item $zip.FullName (Join-Path $archMeet "${Week}_$(Sanitize-FileName $zip.BaseName).zip")
    }
    $allDocx += Get-ChildItem -Path $tmp -Filter *.docx -File -Recurse
    $allDocx += $looseDocx
    foreach ($doc in $allDocx) {
        $newName = "{0}_{1}.docx" -f $Week, (Sanitize-FileName $doc.BaseName)
        Copy-Item $doc.FullName (Join-Path $archMeet $newName) -Force
        Write-Host "  Archived: $newName"
    }
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
    $meetZips | Remove-Item -Force
    $looseDocx | Remove-Item -Force
}

Write-Host ""
Write-Host "Done. Inbox cleared; artifacts in archive/$Week*"
Write-Host "Next: tell the agent 'recap' to generate recaps/${Week}.md"
