# The deterministic gate. One command, exit code 0 = everything is green.
#
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1 -Filter test_core   # tests only matching a name
#
# Steps: import -> project references -> script compilation -> tests -> smoke run of the
# main scene -> soak (a bot plays whole runs of the tier; skipped with -Filter) -> the
# same bot on the Concept preset in both arms of the task 6 playtest.
# Logs of every step land in .logs\check-<pid>\ (git-ignored); the path is printed at the end.
param(
    [string]$Filter = "",
    [int]$SmokeFrames = 300,
    # The tests' step in this many Godot processes (with no -Filter): one process held every
    # test's memory, and on 6 December 2026 Claude Code's low-memory guard took it twice at the
    # arena of test_art_test (QA; the lead's rule in .claude\roles\_common.md). 1 - one process.
    [int]$Chunks = 3
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root "game"
# Each run writes into its own folder: several sessions run the gate in one tree at once.
$logsRoot = Join-Path $root ".logs"
$logs = Join-Path $logsRoot ("check-" + $PID)
$compileCheck = Join-Path $root ".claude\skills\godot-gdscript\assets\check_scripts_compile.gd"
$refCheck = Join-Path $root ".claude\skills\godot-nodes-scenes\scripts\check_godot_project.py"
$smoke = Join-Path $root "tools\smoke.gd"
$soak = Join-Path $root "tools\soak.gd"

$godot = $env:GODOT_BIN
if (-not $godot) {
    $godot = Join-Path $root ".tools\godot\Godot_v4.7.2-stable_win64_console.exe"
}
if (-not (Test-Path $godot)) {
    Write-Host "FAIL: Godot binary not found at $godot (set GODOT_BIN)"
    exit 2
}
New-Item -ItemType Directory -Force $logs | Out-Null
# Godot's user:// (its log, the tests' files) is %APPDATA%\Godot\app_userdata\<project>: outside the
# project and shared with the author's own game. Godot reads APPDATA from the environment, so every
# Godot this run starts keeps user:// in this run's folder: nothing is written outside the project
# (the author's rule), and gates running at once no longer share one user://.
$env:APPDATA = Join-Path $logs "appdata"
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
# Drop log folders of runs that ended more than an hour ago.
Get-ChildItem $logsRoot -Directory -Filter "check-*" -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddHours(-1) } |
    ForEach-Object { Remove-Item -Recurse -Force $_.FullName -ErrorAction SilentlyContinue }

$script:failed = @()
$errorPattern = 'SCRIPT ERROR|^\s*ERROR:|^FAIL |^BROKEN '

function Invoke-Step {
    param(
        [string]$Name,
        [string]$Exe,
        [string[]]$Arguments,
        [int]$TimeoutSec = 180,
        [bool]$ScanLog = $true,
        # Regexes that must each match a stdout line: proof the step ran to its end.
        [string[]]$MustMatch = @()
    )
    $out = Join-Path $logs "$Name.out.log"
    $err = Join-Path $logs "$Name.err.log"
    $quoted = $Arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
    $proc = Start-Process -FilePath $Exe -ArgumentList $quoted -NoNewWindow -PassThru `
        -RedirectStandardOutput $out -RedirectStandardError $err
    # Touch the handle now: without it ExitCode is empty after WaitForExit in PowerShell 5.1.
    $null = $proc.Handle
    $reasons = @()
    if (-not $proc.WaitForExit($TimeoutSec * 1000)) {
        try { $proc.Kill() } catch {}
        $reasons += "timed out after $TimeoutSec s"
    } else {
        $proc.WaitForExit()
        if ($proc.ExitCode -ne 0) { $reasons += "exit code $($proc.ExitCode)" }
    }
    $bad = @()
    if ($ScanLog) {
        $bad = @(Get-Content $out, $err -ErrorAction SilentlyContinue | Where-Object { $_ -match $errorPattern })
        if ($bad.Count -gt 0) { $reasons += "$($bad.Count) error line(s) in the log" }
    }
    $stdout = @(Get-Content $out -ErrorAction SilentlyContinue)
    foreach ($pattern in $MustMatch) {
        if (-not ($stdout | Where-Object { $_ -match $pattern })) {
            $reasons += "the output has no line matching '$pattern' (the step ended early)"
        }
    }
    if ($Name -like "4-tests*") {
        # Every planned test must be accounted for: a test that calls quit() ends the run early.
        $planned = $stdout | Where-Object { $_ -match '^Planned: (\d+)' } | Select-Object -Last 1
        $results = $stdout | Where-Object { $_ -match '^Results: (\d+) passed, (\d+) failed' } | Select-Object -Last 1
        if ($planned -and $results) {
            $null = $planned -match '^Planned: (\d+)'
            $plannedCount = [int]$Matches[1]
            $null = $results -match '^Results: (\d+) passed, (\d+) failed'
            $ranCount = [int]$Matches[1] + [int]$Matches[2]
            if ($ranCount -ne $plannedCount) { $reasons += "$plannedCount tests planned but $ranCount reported" }
        }
    }
    if ($reasons.Count -eq 0) {
        Write-Host ("[ ok ] {0}" -f $Name)
        return
    }
    $script:failed += $Name
    Write-Host ("[FAIL] {0}: {1}" -f $Name, ($reasons -join "; "))
    if ($bad.Count -gt 0) {
        $bad | Select-Object -First 40 | ForEach-Object { Write-Host "       $_" }
    } else {
        Get-Content $out, $err -ErrorAction SilentlyContinue | Select-Object -Last 25 |
            ForEach-Object { Write-Host "       $_" }
    }
    Write-Host "       logs: $out"
}

# The import step prints transient errors on a first run; its job is only to build .godot/.
Invoke-Step -Name "1-import" -Exe $godot -ScanLog $false `
    -Arguments @("--headless", "--path", $game, "--import")

Invoke-Step -Name "2-references" -Exe "python" -ScanLog $false `
    -Arguments @($refCheck, $game, "--strict")

# The project's code rules (docs/engineering.md §2-5; the tech pass's T8): a file over 1000 lines, a
# function over 80, a knob no code reads, a test reading the code's text, a class_name not listed. An old
# one listed in tools/code_rules_exceptions.txt is a warning; a new one, or a listed one grown past its
# max, fails the step.
Invoke-Step -Name "2b-code-rules" -Exe "python" -ScanLog $false -MustMatch @('^CODE RULES \d+ errors') `
    -Arguments @((Join-Path $root "tools\code_rules.py"), "--root", $root)

Invoke-Step -Name "3-compile" -Exe $godot `
    -Arguments @("--headless", "--path", $game, "--script", $compileCheck)

$testBase = @("--headless", "--path", $game, "--fixed-fps", "60", "--script", "res://tests/test_runner.gd")
$testLogs = @()
# 1500 s, not 900: on 4 December 2026 the set itself took 604 s on a free
# machine (about 11 minutes with start and import), and a build timed out at
# 900 with the author's game open beside it.
if ($Filter -or $Chunks -le 1) {
    $testArgs = $testBase
    if ($Filter) { $testArgs += @("--", $Filter) }
    # One process for every file it runs (the tech pass's T5, game-developer's measure: chunk 1 of 149 files
    # 1356 s with the caches let go; all QA's sets as a filter ~1450 s): 4500 s. A chunk keeps its 1500.
    Invoke-Step -Name "4-tests" -Exe $godot -Arguments $testArgs -TimeoutSec 4500 `
        -MustMatch @('^Planned: \d+', '^Results: \d+ passed, \d+ failed')
    $testLogs += Join-Path $logs "4-tests.out.log"
} else {
    # Every test file the runner would run (res://tests/**/test_*.gd but its own two), split in
    # $Chunks parts by their place in the order; each part its own process, by exact paths.
    $files = [string[]]@(Get-ChildItem (Join-Path $game "tests") -Recurse -File -Filter "test_*.gd" |
        Where-Object { $_.Name -ne "test_runner.gd" -and $_.Name -ne "test_case.gd" } |
        ForEach-Object { $_.FullName.Substring($game.Length + 1) -replace '\\', '/' })
    [Array]::Sort($files, [StringComparer]::Ordinal)
    $size = [Math]::Ceiling($files.Count / [double]$Chunks)
    for ($part = 0; $part -lt $Chunks; $part++) {
        $mine = @($files | Select-Object -Skip ($part * $size) -First $size)
        if ($mine.Count -eq 0) { continue }
        $name = "4-tests-{0}" -f ($part + 1)
        Invoke-Step -Name $name -Exe $godot -Arguments ($testBase + @("--", ($mine -join ","))) -TimeoutSec 1500 `
            -MustMatch @('^Planned: \d+', '^Results: \d+ passed, \d+ failed')
        $testLogs += Join-Path $logs "$name.out.log"
    }
}

# The tech pass's T5: what each test process held, file by file (the runner's «mem» lines) - the peak, the
# files that grew it most, the slowest, the caches let go; never fails the check. Its text in 4-tests.mem.txt.
$memOut = Join-Path $logs "4-tests.mem.txt"
Invoke-Step -Name "4m-memory" -Exe "python" -ScanLog $false `
    -Arguments @((Join-Path $root "tools\mem_summary.py"), $logs, "--out", $memOut)
if (Test-Path $memOut) { Get-Content $memOut -Encoding UTF8 | Select-Object -First 40 | ForEach-Object { Write-Host "       $_" } }

Invoke-Step -Name "5-smoke" -Exe $godot -MustMatch @('^SMOKE DONE') `
    -Arguments @("--headless", "--path", $game, "--fixed-fps", "60", "--script", $smoke, "--", "$SmokeFrames")

# A bot plays whole runs of the real scene, both levels, through real input:
# catches rooms that never clear, doors that lead nowhere and errors that only
# show up when systems meet. Seeds 1 and 2 are healed every tick and must be won
# (the odd one grabs and throws and takes the fight door, the even one fights with
# the fists and takes the rest); seed 3 plays without healing, and how far it gets
# is a number about balance, not a failure. 600 s since task 31.8b (the lead): the
# Brigade's fight takes the bot 139-155 s (was 48-85), the step 480 s beside others.
if (-not $Filter) {
    Invoke-Step -Name "6-soak" -Exe $godot -TimeoutSec 600 -MustMatch @('^SOAK DONE') `
        -Arguments @("--headless", "--path", $game, "--fixed-fps", "60", "--script", $soak, "--", "seeds=1,2", "raw=3")
    # The tier's playtest with task 8 (rules 8b) is played in two arms, the drum's
    # preset the one variable (docs/playtest/task-8_step3.cfg, task-8_nagan.cfg):
    # the bot must climb the tier on each with the rewards of 8b on - seed 1 on
    # Step 3, seed 2 on the Nagan 4A. For the time of that playtest (the lead).
    Invoke-Step -Name "7-soak-task8-step3" -Exe $godot -TimeoutSec 300 -MustMatch @('^SOAK DONE') `
        -Arguments @("--headless", "--path", $game, "--fixed-fps", "60", "--script", $soak, "--", "seeds=1",
            "tune=run/rewards:1,drum/preset:3")
    Invoke-Step -Name "8-soak-task8-nagan" -Exe $godot -TimeoutSec 300 -MustMatch @('^SOAK DONE') `
        -Arguments @("--headless", "--path", $game, "--fixed-fps", "60", "--script", $soak, "--", "seeds=2",
            "tune=run/rewards:1,drum/preset:4")
    # Task 10 (rules 8c): the drum's loop on the knobs of docs/playtest/task-10.cfg - the bot
    # strikes with ПКМ when the drum is charged; with the strike on and no strikes it fails.
    Invoke-Step -Name "9-soak-task10-loop" -Exe $godot -TimeoutSec 300 -MustMatch @('^SOAK DONE') `
        -Arguments @("--headless", "--path", $game, "--fixed-fps", "60", "--script", $soak, "--", "seeds=1",
            "tune=player/max_hp:120,tier/rest_heal:25,run/rewards:1,drum/preset:7,grab/enabled:0,psychosis/bonus_max:0,tier/wave_next_share:0.6,tier/wave_timeout:20,tier/fight_healer:1,boss/hp:3000,drum/cursed_unseal:2,psychosis/per_glitch:7,tier/late_specials:1")
}

if ($script:failed.Count -gt 0) {
    Write-Host ""
    Write-Host ("CHECK FAILED: {0}" -f ($script:failed -join ", "))
    Write-Host "logs: $logs"
    exit 1
}
$passedAll = 0
$failedAll = 0
foreach ($log in $testLogs) {
    $line = Get-Content $log -ErrorAction SilentlyContinue | Where-Object { $_ -match '^Results: (\d+) passed, (\d+) failed' } | Select-Object -Last 1
    if ($line -and $line -match '^Results: (\d+) passed, (\d+) failed') {
        $passedAll += [int]$Matches[1]
        $failedAll += [int]$Matches[2]
    }
}
$summary = "Results: $passedAll passed, $failedAll failed" + $(if ($testLogs.Count -gt 1) { " ($($testLogs.Count) processes)" } else { "" })
Write-Host ""
if ($Filter) {
    Write-Host "CHECK OK (PARTIAL: only tests matching '$Filter'). $summary"
} else {
    Write-Host "CHECK OK. $summary"
}
exit 0
