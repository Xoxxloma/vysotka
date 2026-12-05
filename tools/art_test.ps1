# Starts the art test of the workers' tier in a window (docs/tasks/01_test_room.md):
# the gutted communal flat by default, the same flat with its floor fallen in in the
# middle (-Room gutted_flat_hole) or the first plain arena (-Room arena); the hero and
# the brute of assets/ (or a crowd of creeps with blades and brutes) seen through the camera
# of the game.
# Not a part of the game: the build leaves art_test/* out.
#
#   powershell -ExecutionPolicy Bypass -File tools\art_test.ps1
#   powershell -ExecutionPolicy Bypass -File tools\art_test.ps1 -Pair -Zoom   # the two side by side, close up
#   powershell -ExecutionPolicy Bypass -File tools\art_test.ps1 -Highlight spot   # outline, spot, focus or none
#   powershell -ExecutionPolicy Bypass -File tools\art_test.ps1 -Toon off      # characters as Meshy painted them: off, bands or ink (the default)
#   powershell -ExecutionPolicy Bypass -File tools\art_test.ps1 -Room arena      # the first plain arena
#   powershell -ExecutionPolicy Bypass -File tools\art_test.ps1 -Crowd 8         # 6 creeps and 2 brutes round the hero
#   powershell -ExecutionPolicy Bypass -File tools\art_test.ps1 -Yaw 45          # the camera turned, as on the concepts
#   powershell -ExecutionPolicy Bypass -File tools\art_test.ps1 -Crowd 25 -Bench # frame times printed as BENCH ..., then quits
#
# Keys in the scene: WASD the hero (Shift: slowly), O the next highlight, C the crowd on / off,
# P a blow that throws a creep back (the one in focus, or the nearest),
# T the look of the characters (Meshy, light in steps, steps and ink),
# Y the camera turned by 45 degrees / back, G a glitch on the monitors, L the captions,
# Z close up, 1 / 2 the hero's animations, 3 / 4 the brute's, 0 back to walking, H the help.
param(
    [switch]$Pair,
    [switch]$Zoom,
    [switch]$NoOutline,
    # How the characters are picked out: outline, spot, focus or none.
    [ValidateSet("", "outline", "spot", "focus", "none")]
    [string]$Highlight = "",
    # How the characters are drawn: off, bands or ink (art_toon.gd; ink by default).
    [ValidateSet("", "off", "bands", "ink")]
    [string]$Toon = "",
    # Which room: gutted_flat (the default), gutted_flat_hole or arena.
    [ValidateSet("", "gutted_flat", "gutted_flat_hole", "arena")]
    [string]$Room = "",
    # A crowd of this many enemies from the start, three creeps to a brute (C puts 8 in and out without it).
    [ValidateRange(-1, 200)]
    [int]$Crowd = -1,
    # Degrees the camera of the game is turned by about the vertical (45: the concepts).
    [double]$Yaw = 0,
    # Measures frame times for a few seconds, prints a line BENCH ... and quits.
    [switch]$Bench
)

$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root "game"
# Godot's user:// inside the project (.logs\, gitignored), not %APPDATA%: the author's rule, and the
# author's own saves stay untouched.
$env:APPDATA = Join-Path $root ".logs\godot_appdata\art_test"
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
$godot = $env:GODOT_BIN
if (-not $godot) {
    $godot = Join-Path $root ".tools\godot\Godot_v4.7.2-stable_win64.exe"
}
if (-not (Test-Path $godot)) {
    Write-Host "Godot binary not found at $godot (set GODOT_BIN)"
    exit 2
}

$arguments = @("--path", $game, "res://art_test/art_test.tscn")
$userArgs = @()
if ($Pair) { $userArgs += "pair" }
if ($Zoom) { $userArgs += "zoom" }
if ($NoOutline) { $userArgs += "outline=off" }
if ($Highlight) { $userArgs += "highlight=$Highlight" }
if ($Toon) { $userArgs += "toon=$Toon" }
if ($Room) { $userArgs += "room=$Room" }
if ($Crowd -ge 0) { $userArgs += "crowd=$Crowd" }
if ($Yaw -ne 0) { $userArgs += "yaw=$Yaw" }
if ($Bench) { $userArgs += "bench" }
if ($userArgs.Count -gt 0) { $arguments += @("--") + $userArgs }
& $godot @arguments
