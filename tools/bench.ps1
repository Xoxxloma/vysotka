# The frame bench (rules 8n.6, 8n.15b - the frames' bench; task 19). Every
# situation played by the gate's bot for -Seconds of wall clock in a full-screen
# window (the monitor's own size, vsync off, no frame cap), -Runs times; first
# one cold run with the shader cache emptied. The frame times by the clock of
# every frame (tools\bench.gd); the table: mean FPS, 1 % low FPS, p99 frame
# time, and the spread over the runs.
#
#   powershell -ExecutionPolicy Bypass -File tools\bench.ps1 [-Game <dir of project.godot>] [-Seconds 60] [-Runs 3] [-Situations fight,horde,...] [-Seeds fight:7,...] [-NoCold] [-Force] [-Audio]
#
# Silent by default (--audio-driver Dummy: Godot runs without sound, .claude/roles/_common.md). -Audio plays the
# sound too - the full measure (the sound takes the processor as well); only with the author told first.
#
# Fair only with no other Godot on the machine: it stops when one runs (-Force
# skips the check). Its user:// in .logs\bench-<pid>\appdata (never the author's).
param(
    [string]$Game = "",
    [int]$Seconds = 60,
    [int]$Runs = 3,
    [string]$Situations = "fight,horde,horde_psy75,boss,shelter",
    [string]$Seeds = "fight:7,horde:7,horde_psy75:7,boss:7,shelter:7",
    [switch]$NoCold,
    [switch]$Force,
    [switch]$Audio
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (-not $Game) { $Game = Join-Path $root "game" }
$bench = Join-Path $root "tools\bench.gd"
$godot = $env:GODOT_BIN
if (-not $godot) { $godot = Join-Path $root ".tools\godot\Godot_v4.7.2-stable_win64_console.exe" }
if (-not (Test-Path $godot)) { Write-Host "FAIL: Godot binary not found at $godot"; exit 2 }

# Another Godot or the author's built game (vysotka.exe) takes the GPU too.
$others = @(Get-Process | Where-Object { $_.ProcessName -like "Godot*" -or $_.ProcessName -like "vysotka*" })
if ($others.Count -gt 0 -and -not $Force) {
    Write-Host "FAIL: $($others.Count) process(es) of Godot or the built game already run ($(($others | ForEach-Object { $_.ProcessName }) -join ', ')) - the bench measures alone (-Force to skip)"
    exit 2
}

$logs = Join-Path $root (".logs\bench-" + $PID)
New-Item -ItemType Directory -Force $logs | Out-Null
$env:APPDATA = Join-Path $logs "appdata"
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
$out = Join-Path $logs "bench.jsonl"
$seedOf = @{}
foreach ($pair in $Seeds.Split(",")) { $kv = $pair.Split(":"); $seedOf[$kv[0]] = $kv[1] }
$list = $Situations.Split(",")
if ($Audio) { Write-Host "sound: on (-Audio) - the full measure" } else { Write-Host "sound: off (--audio-driver Dummy; -Audio for the full measure)" }

function Invoke-Bench([string]$situation, [string]$label) {
    $seed = if ($seedOf.ContainsKey($situation)) { $seedOf[$situation] } else { "7" }
    $log = Join-Path $logs ("{0}_{1}.log" -f $situation, $label)
    $arguments = @("--path", "`"$Game`"", "--script", "`"$bench`"", "--", "situation=$situation", "seed=$seed", "seconds=$Seconds", "out=`"$out`"", "label=$label")
    if (-not $Audio) { $arguments = @("--audio-driver", "Dummy") + $arguments }
    $proc = Start-Process -FilePath $godot -ArgumentList $arguments -PassThru -NoNewWindow -RedirectStandardOutput $log -RedirectStandardError ($log + ".err")
    $proc.WaitForExit()
    $line = Get-Content $log | Where-Object { $_ -like "BENCH {*" } | Select-Object -Last 1
    if (-not $line) { Write-Host ("[FAIL] {0} {1}: no result (log {2})" -f $situation, $label, $log); return }
    $r = ($line.Substring(6) | ConvertFrom-Json)
    Write-Host ("[ ok ] {0,-12} {1,-5} avg {2,6} fps  1% low {3,6} fps  p99 {4,6} ms  gpu {5,5} ms  draws {6,5}  {7}" -f $situation, $label, $r.avg_fps, $r.low1_fps, $r.p99_ms, $r.gpu_ms_avg, $r.draw_calls_avg, $r.window)
}

if (-not $NoCold) {
    # The first run with an empty shader cache: the project's and user://'s.
    $caches = @((Join-Path $Game ".godot\shader_cache"))
    $userData = Join-Path $env:APPDATA "Godot\app_userdata"
    if (Test-Path $userData) { $caches += @(Get-ChildItem $userData -Directory | ForEach-Object { Join-Path $_.FullName "shader_cache" }) }
    foreach ($cache in $caches) {
        if (Test-Path $cache) { Remove-Item -Recurse -Force $cache }
    }
    Invoke-Bench $list[0] "cold"
}
foreach ($situation in $list) {
    for ($i = 1; $i -le $Runs; $i++) { Invoke-Bench $situation ("run" + $i) }
}

# The table: per situation the mean of the runs and their spread (min-max).
$rows = @(Get-Content $out | ForEach-Object { $_ | ConvertFrom-Json })
Write-Host ""
Write-Host "situation     runs   avg fps (min-max)      1% low fps (min-max)   p99 ms (min-max)"
foreach ($situation in $list) {
    $set = @($rows | Where-Object { $_.situation -eq $situation -and $_.label -ne "cold" })
    if ($set.Count -eq 0) { continue }
    $avg = $set | Measure-Object avg_fps -Average -Minimum -Maximum
    $low = $set | Measure-Object low1_fps -Average -Minimum -Maximum
    $p99 = $set | Measure-Object p99_ms -Average -Minimum -Maximum
    Write-Host ("{0,-13} {1,4}   {2,6:N1} ({3:N1}-{4:N1})   {5,6:N1} ({6:N1}-{7:N1})   {8,6:N2} ({9:N2}-{10:N2})" -f $situation, $set.Count, $avg.Average, $avg.Minimum, $avg.Maximum, $low.Average, $low.Minimum, $low.Maximum, $p99.Average, $p99.Minimum, $p99.Maximum)
}
$cold = @($rows | Where-Object { $_.label -eq "cold" })
foreach ($r in $cold) { Write-Host ("cold cache: {0} avg {1} fps, 1% low {2} fps, p99 {3} ms, max {4} ms" -f $r.situation, $r.avg_fps, $r.low1_fps, $r.p99_ms, $r.max_ms) }
Write-Host "results: $out"
