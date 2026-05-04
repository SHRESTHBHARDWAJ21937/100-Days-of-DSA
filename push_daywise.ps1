# ============================================================
# push_daywise.ps1
# Commits each Day_N file with its embedded date as the commit
# timestamp, then pushes all commits to origin/main.
# ============================================================

$git = "C:\Program Files\Git\bin\git.exe"
$repo = Split-Path -Parent $MyInvocation.MyCommand.Path

Set-Location $repo

# ---- Configure git identity if not already set ----
$userName  = & $git config user.name  2>$null
$userEmail = & $git config user.email 2>$null
if (-not $userName)  { & $git config user.name  "Shresth Bhardwaj" }
if (-not $userEmail) { & $git config user.email "SHRESTHBHARDWAJ21937@users.noreply.github.com" }

# ---- Collect all Day files and sort by day number ----
# Filenames follow patterns like:
#   Day_1(01-02-26).c   Day-29(01-03-26).c   Day_51(23-03-26),c
$files = Get-ChildItem -Path $repo -File |
         Where-Object { $_.Name -match '^Day' } |
         ForEach-Object {
             # Extract day number from "Day_N" or "Day-N"
             if ($_.Name -match '^Day[-_](\d+)') {
                 [PSCustomObject]@{ DayNum = [int]$Matches[1]; File = $_ }
             }
         } |
         Sort-Object DayNum

if ($files.Count -eq 0) {
    Write-Host "No Day files found. Exiting." -ForegroundColor Red
    exit 1
}

Write-Host "Found $($files.Count) files to commit." -ForegroundColor Cyan

foreach ($item in $files) {
    $f    = $item.File
    $day  = $item.DayNum
    $name = $f.Name

    # ---- Parse date from filename ----
    # Expect something like (DD-MM-YY) or (D-MM-YY) inside parentheses
    if ($name -match '\((\d{1,2})-(\d{2})-(\d{2})\)') {
        $dd = $Matches[1].PadLeft(2,'0')
        $mm = $Matches[2]
        $yy = $Matches[3]
        $commitDate = "20${yy}-${mm}-${dd}T12:00:00"
    } else {
        # Fallback: use 2026-02-01 + (day-1) days
        $base = [datetime]"2026-02-01"
        $d    = $base.AddDays($day - 1)
        $commitDate = $d.ToString("yyyy-MM-ddT12:00:00")
    }

    Write-Host "Day $day  ->  $name  ->  commit date: $commitDate" -ForegroundColor Yellow

    # Stage this file
    & $git add "$($f.FullName)"

    # Commit with backdated author + committer date
    $env:GIT_AUTHOR_DATE    = $commitDate
    $env:GIT_COMMITTER_DATE = $commitDate

    & $git commit -m "Day $day - DSA Practice ($($dd)-$($mm)-$($yy))" 2>&1

    # Clear env vars
    Remove-Item Env:\GIT_AUTHOR_DATE    -ErrorAction SilentlyContinue
    Remove-Item Env:\GIT_COMMITTER_DATE -ErrorAction SilentlyContinue
}

Write-Host "`nAll $($files.Count) commits done. Pushing to origin/main..." -ForegroundColor Cyan
& $git push -u origin main 2>&1

Write-Host "`nDone! Check https://github.com/SHRESTHBHARDWAJ21937/100-Days-of-DSA" -ForegroundColor Green
