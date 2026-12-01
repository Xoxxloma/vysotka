# Starts the game in a window.
#
#   powershell -ExecutionPolicy Bypass -File tools\play.ps1                # a run with a random seed
#   powershell -ExecutionPolicy Bypass -File tools\play.ps1 -Seed 424242   # a run with this seed
#   powershell -ExecutionPolicy Bypass -File tools\play.ps1 -Level 2       # start on the second level (run/start_level)
#   powershell -ExecutionPolicy Bypass -File tools\play.ps1 -Playground    # grey test room with dummies
param(
    [int]$Seed = 0,
    # 1 or 2: the level the run starts on. 0 leaves the knob run/start_level as it is.
    [int]$Level = 0,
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
if ($Level -ne 0) { $userArgs += "level=$Level" }
if ($userArgs.Count -gt 0) { $arguments += @("--") + $userArgs }
& $godot @arguments
