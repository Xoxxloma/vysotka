# Starts the art test of the workers' tier in a window (docs/tasks/01_test_room.md):
# the hero and the brute of assets/ in one arena, seen through the camera of the game.
# Not a part of the game: the build leaves art_test/* out.
#
#   powershell -ExecutionPolicy Bypass -File tools\art_test.ps1
#   powershell -ExecutionPolicy Bypass -File tools\art_test.ps1 -Pair -Zoom   # the two side by side, close up
#   powershell -ExecutionPolicy Bypass -File tools\art_test.ps1 -Highlight spot   # outline, spot, focus or none
#
# Keys in the scene: WASD the hero (Shift: slowly), O the next highlight, L the captions,
# Z close up, 1 / 2 the hero's animations, 3 / 4 the brute's, 0 back to walking, H the help.
param(
    [switch]$Pair,
    [switch]$Zoom,
    [switch]$NoOutline,
    # How the characters are picked out: outline, spot, focus or none.
    [ValidateSet("", "outline", "spot", "focus", "none")]
    [string]$Highlight = ""
)

$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root "game"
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
if ($userArgs.Count -gt 0) { $arguments += @("--") + $userArgs }
& $godot @arguments
