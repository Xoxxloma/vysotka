# The animation sheet before every playtest (the author's plan 26, A1; the
# critic's criteria). Every clip of the hero, the enemies of tiers 1 and 2, the
# Trio, the Brigade's worker close up from four sides, 8 frames a cycle; the
# walks and runs at 0.3 / 0.6 / 1.0 of the full speed (the hero backwards and
# calm too) as real tempo GIFs on a floor in metres; the shelter's three at
# their desk, bench and seat (forearms through the desk, in their clips and the
# blends between them; the hips on the seat; facing their pose's +Z). Numbers
# by the critic's rules, the marked clips first on the pages.
#
#   powershell -ExecutionPolicy Bypass -File tools\anim_sheet.ps1 [-Game <dir of project.godot>] [-Out <dir>] [-Who hero,creep] [-NoShelter] [-NoGifs]
#
# Out (default .logs\anim_sheet-<date>): sheet\marks.md (every mark: who, clip,
# what, frame, number, severity - blocker / important / look / minor),
# sheet\<who>_NN.jpg (the pages), sheet\gif\*.gif, sheet\finds.jpg (the author's
# five finds, each its own frame). A window opens for some minutes: it renders.
# Its user:// in <Out>\appdata (never the author's). One Godot at a time: ask
# for a slot (the team's queue).
param(
    [string]$Game = "",
    [string]$Out = "",
    [string]$Who = "",
    [switch]$NoShelter,
    [switch]$NoGifs
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (-not $Game) { $Game = Join-Path $root "game" }
if (-not $Out) { $Out = Join-Path $root (".logs\anim_sheet-" + (Get-Date -Format "yyyyMMdd-HHmm")) }
$godot = $env:GODOT_BIN
if (-not $godot) { $godot = Join-Path $root ".tools\godot\Godot_v4.7.2-stable_win64_console.exe" }
if (-not (Test-Path $godot)) { Write-Host "FAIL: Godot binary not found at $godot"; exit 2 }
$python = Join-Path $root ".venv\Scripts\python.exe"
if (-not (Test-Path $python)) { Write-Host "FAIL: the project's .venv (Pillow) not found at $python"; exit 2 }
$tool = Join-Path $root "tools\anim_sheet.gd"

New-Item -ItemType Directory -Force $Out | Out-Null
$env:APPDATA = Join-Path $Out "appdata"
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null

function Invoke-Sheet([string[]]$extra, [string]$tag) {
    $log = Join-Path $Out "run_$tag.txt"
    $arguments = @("--path", "`"$Game`"", "--fixed-fps", "60", "--resolution", "1280x720", "--script", "`"$tool`"", "--", "out=`"$Out`"") + $extra
    Write-Host "anim_sheet: $tag ..."
    $proc = Start-Process -FilePath $godot -ArgumentList $arguments -PassThru -NoNewWindow -Wait -RedirectStandardOutput $log -RedirectStandardError ($log + ".err")
    $done = Select-String -Path $log -Pattern "ANIM done" -Quiet
    if (-not $done) { Write-Host "FAIL: $tag did not finish (exit $($proc.ExitCode)); see $log"; exit 1 }
    Select-String -Path ($log + ".err") -Pattern "SCRIPT ERROR" | Select-Object -First 5 | ForEach-Object { Write-Host "  $($_.Line)" }
}

# The shelter runs in a process of its own (the game's main scene, its rooms).
$castWho = (($Who -split ",") | Where-Object { $_ -and $_ -ne "shelter" }) -join ","
$cast = @()
if ($castWho) { $cast += "who=$castWho" }
if ($NoGifs) { $cast += "gifs=0" }
if (-not $Who -or $castWho) { Invoke-Sheet $cast "cast" }
if (-not $NoShelter -and (-not $Who -or $Who -match "shelter")) {
    Invoke-Sheet @("who=shelter") "shelter"
}

& $python -X utf8 (Join-Path $root "tools\anim_sheet.py") $Out
if ($LASTEXITCODE -ne 0) { Write-Host "FAIL: the sheet's pages"; exit 1 }
Write-Host "anim_sheet: $Out\sheet (marks.md first)"
exit 0
