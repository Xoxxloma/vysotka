# Starts the game in a window.
#
#   powershell -ExecutionPolicy Bypass -File tools\play.ps1                # the three assembled floors, 50 to 48
#   powershell -ExecutionPolicy Bypass -File tools\play.ps1 -Seed 424242   # a run with this seed
#   powershell -ExecutionPolicy Bypass -File tools\play.ps1 -Floor 49      # straight to a floor
#   powershell -ExecutionPolicy Bypass -File tools\play.ps1 -Planned       # the earlier run: planned floors from 50 to the boss on 41
#   powershell -ExecutionPolicy Bypass -File tools\play.ps1 -Playground    # grey test room with dummies
param(
    [int]$Seed = 0,
    # Debug: start on this floor without implants (50..48; with -Planned 50..41, 41 is the boss).
    [int]$Floor = 0,
    # The run planned from the seed (cleared floors, the boss on 41) instead of the assembled floors.
    [switch]$Planned,
    [switch]$Playground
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

$arguments = @("--path", $game)
if ($Playground) { $arguments += "res://playground.tscn" }
$userArgs = @()
if ($Seed -ne 0) { $userArgs += "seed=$Seed" }
if ($Floor -ne 0) { $userArgs += "floor=$Floor" }
if ($Planned) { $userArgs += "levels=0" }
if ($userArgs.Count -gt 0) { $arguments += @("--") + $userArgs }
& $godot @arguments
