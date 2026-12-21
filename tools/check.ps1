# The deterministic gate. One command, exit code 0 = everything is green.
#
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1 -Filter test_core   # tests only matching a name
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1 -Changed            # the tests the diff touches
#
# -Changed: the tests tools\affected_tests.py chooses by the change - `git diff` of the working tree
# against HEAD and the untracked files; -Since <rev> against a commit, -Since <a>..<b> a range of
# commits; -Paths <file>,<file> those files whole (the same choice before an edit and after it).
# Each test is printed with why. An empty diff: nothing runs, exit 0.
# -Results <file>: the tests' results kept in a file. -Baseline <file or check folder>: the reds
# new against that earlier run apart from the reds it had too; only new reds fail the tests.
#
# Steps: (-Changed: the choice) -> import -> project references -> code rules -> script compilation
# and its GDScript warnings -> tests (-Results/-Baseline: their comparison) -> smoke run of the main
# scene -> soak (a bot plays whole runs of the tier; skipped with -Filter and -Changed).
# Logs of every step land in .logs\check-<pid>\ (git-ignored); the path is printed at the end.
param(
    [string]$Filter = "",
    [int]$SmokeFrames = 300,
    # The tests' step in this many Godot processes (with no -Filter): one process held every
    # test's memory, and on 6 December 2026 Claude Code's low-memory guard took it twice at the
    # arena of test_art_test (QA; the lead's rule in .claude\roles\_common.md). 1 - one process.
    [int]$Chunks = 3,
    [switch]$Changed,
    [string]$Since = "",
    [string]$Paths = "",
    [string]$Results = "",
    [string]$Baseline = ""
)

$ErrorActionPreference = "Stop"
# The steps run in other folders: the files named are read from where the gate was started.
if ($Results) { $Results = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Results) }
if ($Baseline) { $Baseline = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Baseline) }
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
# Each step's reasons to fail, by its name: -Baseline forgives a tests step red only by its old reds.
$script:reasonsOf = @{}
$errorPattern = 'SCRIPT ERROR|^\s*ERROR:|^FAIL |^BROKEN '
$resultsPattern = '^Results: (\d+) passed, (\d+) failed(?:, (\d+) skipped)?'
# The test files known to leave Tuning moved: «file | owner | until | note», the list only shrinks.
$knownLeaks = @(Get-Content (Join-Path $root "tools\test_leaks_known.txt") -Encoding UTF8 -ErrorAction SilentlyContinue |
    Where-Object { $_ -match '^\s*[^#\s]' } | ForEach-Object { ($_ -split '\|')[0].Trim() })

function Invoke-Step {
    param(
        [string]$Name,
        [string]$Exe,
        [string[]]$Arguments,
        [int]$TimeoutSec = 180,
        [bool]$ScanLog = $true,
        # Regexes that must each match a stdout line: proof the step ran to its end.
        [string[]]$MustMatch = @(),
        # A file for the step's standard input.
        [string]$StdinFile = ""
    )
    $out = Join-Path $logs "$Name.out.log"
    $err = Join-Path $logs "$Name.err.log"
    $quoted = $Arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
    $redirect = @{ RedirectStandardOutput = $out; RedirectStandardError = $err }
    if ($StdinFile) { $redirect.RedirectStandardInput = $StdinFile }
    $proc = Start-Process -FilePath $Exe -ArgumentList $quoted -NoNewWindow -PassThru @redirect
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
        $results = $stdout | Where-Object { $_ -match $resultsPattern } | Select-Object -Last 1
        if ($planned -and $results) {
            $null = $planned -match '^Planned: (\d+)'
            $plannedCount = [int]$Matches[1]
            $null = $results -match $resultsPattern
            $ranCount = [int]$Matches[1] + [int]$Matches[2] + [int]("0" + $Matches[3])
            if ($ranCount -ne $plannedCount) { $reasons += "$plannedCount tests planned but $ranCount reported" }
        }
        # docs/engineering.md §8.5: a file that leaves Tuning moved (the runner's «tuning: <file> left ...») fails
        # the step, unless tools/test_leaks_known.txt lists it (an old one, its owner and date there).
        $leaks = @($stdout | Where-Object { $_ -match '^tuning: (\S+) left ' } | ForEach-Object {
            $null = $_ -match '^tuning: (\S+) left '; $Matches[1] } | Sort-Object -Unique)
        $newLeaks = @($leaks | Where-Object { $knownLeaks -notcontains $_ })
        if ($newLeaks.Count -gt 0) {
            $reasons += "state left by $($newLeaks -join ', ') (docs/engineering.md 8.5; not in tools\test_leaks_known.txt)"
        }
    }
    $script:reasonsOf[$Name] = $reasons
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

$affected = Join-Path $root "tools\affected_tests.py"
$chosen = @()
if ($Changed) {
    # docs/engineering.md §9: the agent does not pick the tests by hand - tools\affected_tests.py does, by the diff.
    $choice = @($affected, "select", "--root", $root)
    if ($Since) { $choice += @("--since", $Since) }
    if ($Paths) { $choice += @("--paths", $Paths) }
    Invoke-Step -Name "0-affected" -Exe "python" -ScanLog $false -MustMatch @('^FILTER') -Arguments $choice
    $lines = @(Get-Content (Join-Path $logs "0-affected.out.log") -Encoding UTF8 -ErrorAction SilentlyContinue)
    if ($script:failed.Count -gt 0) { exit 1 }
    $lines | Where-Object { $_ -notmatch '^(FILTER|CHANGED) ' } | ForEach-Object { Write-Host "       $_" }
    $chosen = @((($lines | Where-Object { $_ -match '^FILTER' } | Select-Object -Last 1) -replace '^FILTER\s*', '').Split(
        ',', [StringSplitOptions]::RemoveEmptyEntries))
    if ($lines -contains "CHANGED 0") {
        Write-Host ""
        Write-Host "CHECK SKIPPED: the diff is empty - no tests chosen, nothing to check."
        exit 0
    }
}

# The import step prints transient errors on a first run; its job is only to build .godot/.
Invoke-Step -Name "1-import" -Exe $godot -ScanLog $false `
    -Arguments @("--headless", "--path", $game, "--import")

Invoke-Step -Name "2-references" -Exe "python" -ScanLog $false `
    -Arguments @($refCheck, $game, "--strict")

# The project's code rules (docs/engineering.md §13): sizes, knobs and the ratchets - an old violation
# listed in tools/code_rules_exceptions.txt or under its ceiling in tools/code_rules_ceilings.txt is no
# error; a new one, or a count past its ceiling, fails the step.
Invoke-Step -Name "2b-code-rules" -Exe "python" -ScanLog $false -MustMatch @('^CODE RULES \d+ errors') `
    -Arguments @((Join-Path $root "tools\code_rules.py"), "--root", $root)

# -d: only with the local debugger does Godot print the GDScript warnings (docs/engineering.md §3.4). A
# script error under it waits at a «debug>» prompt: «q» on its input ends the run there (red).
$quitInput = Join-Path $logs "debugger-quit.txt"
Set-Content -Path $quitInput -Value "q" -Encoding Ascii
Invoke-Step -Name "3-compile" -Exe $godot -StdinFile $quitInput `
    -Arguments @("--headless", "--audio-driver", "Dummy", "-d", "--path", $game, "--script", $compileCheck)

# Its warnings against their ceilings per script (tools/code_rules_ceilings.txt, rule gd-warning).
Invoke-Step -Name "3w-warnings" -Exe "python" -ScanLog $false -MustMatch @('^GD WARNINGS \d+ errors') `
    -Arguments @((Join-Path $root "tools\code_rules.py"), "--root", $root, "--warnings",
        ((Join-Path $logs "3-compile.out.log") + "," + (Join-Path $logs "3-compile.err.log")))

$testBase = @("--headless", "--path", $game, "--fixed-fps", "60", "--script", "res://tests/test_runner.gd")
$testLogs = @()
# Exact test paths split in processes (the whole set; -Changed's choice), or one process with the runner's filter.
$files = $null
$parts = $Chunks
if ($Changed -and -not $Filter) {
    $files = [string[]]$chosen
    # A process's command line holds about 32 000 characters: 8000 a process.
    $parts = [Math]::Max(1, [Math]::Ceiling(($chosen -join ",").Length / 8000.0))
} elseif (-not $Filter -and $Chunks -gt 1) {
    # Every test file the runner would run (res://tests/**/test_*.gd but its own two), split in
    # $Chunks parts by their place in the order; each part its own process, by exact paths.
    $files = [string[]]@(Get-ChildItem (Join-Path $game "tests") -Recurse -File -Filter "test_*.gd" |
        Where-Object { $_.Name -ne "test_runner.gd" -and $_.Name -ne "test_case.gd" } |
        ForEach-Object { $_.FullName.Substring($game.Length + 1) -replace '\\', '/' })
    [Array]::Sort($files, [StringComparer]::Ordinal)
}
# 1500 s, not 900: on 4 December 2026 the set itself took 604 s on a free
# machine (about 11 minutes with start and import), and a build timed out at
# 900 with the author's game open beside it.
if ($Changed -and $chosen.Count -eq 0 -and -not $Filter) {
    Write-Host "[skip] 4-tests: the change touches no test"
} elseif ($null -eq $files -or $parts -le 1) {
    $testArgs = $testBase
    $wanted = @($chosen) + @($(if ($Filter) { $Filter } else { @() }))
    if ($wanted.Count -gt 0) { $testArgs += @("--", ($wanted -join ",")) }
    # One process for every file it runs (the tech pass's T5, game-developer's measure: chunk 1 of 149 files
    # 1356 s with the caches let go; all QA's sets as a filter ~1450 s): 4500 s. A chunk keeps its 1500.
    Invoke-Step -Name "4-tests" -Exe $godot -Arguments $testArgs -TimeoutSec 4500 `
        -MustMatch @('^Planned: \d+', '^Results: \d+ passed, \d+ failed')
    $testLogs += Join-Path $logs "4-tests.out.log"
} else {
    $size = [Math]::Ceiling($files.Count / [double]$parts)
    for ($part = 0; $part -lt $parts; $part++) {
        $mine = @($files | Select-Object -Skip ($part * $size) -First $size)
        if ($mine.Count -eq 0) { continue }
        $name = "4-tests-{0}" -f ($part + 1)
        Invoke-Step -Name $name -Exe $godot -Arguments ($testBase + @("--", ($mine -join ","))) -TimeoutSec 1500 `
            -MustMatch @('^Planned: \d+', '^Results: \d+ passed, \d+ failed')
        $testLogs += Join-Path $logs "$name.out.log"
    }
}

# -Results keeps the tests' results; -Baseline compares them with an earlier run's (the same
# tests before the change and after it, no new red). A tests step red only by exit code 1 and error lines - the
# failed tests and the error lines the comparison found old - is forgiven; a timeout, a short run, a leak never.
$oldReds = ""
if (($Results -or $Baseline) -and $testLogs.Count -gt 0) {
    $compare = @($affected, "results", "--logs", ($testLogs -join ","))
    if ($Results) { $compare += @("--save", $Results) }
    if ($Baseline) { $compare += @("--baseline", $Baseline) }
    Invoke-Step -Name "4b-baseline" -Exe "python" -ScanLog $false -MustMatch @('^(BASELINE|RESULTS) ') -Arguments $compare
    if ($script:failed -notcontains "4b-baseline") {
        Get-Content (Join-Path $logs "4b-baseline.out.log") -Encoding UTF8 -ErrorAction SilentlyContinue |
            Select-Object -Last 60 | ForEach-Object { Write-Host "       $_" }
    }
    if ($Baseline -and $script:failed -notcontains "4b-baseline") {
        foreach ($step in @($script:failed | Where-Object { $_ -like "4-tests*" })) {
            $hard = @($script:reasonsOf[$step] | Where-Object { $_ -notmatch '^(exit code 1|\d+ error line\(s\) in the log)$' })
            if ($hard.Count -eq 0) {
                $script:failed = @($script:failed | Where-Object { $_ -ne $step })
                Write-Host ("[old ] {0}: red as in the baseline, no new red" -f $step)
                $oldReds = " Old reds kept from $Baseline."
            }
        }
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
if (-not $Filter -and -not $Changed) {
    Invoke-Step -Name "6-soak" -Exe $godot -TimeoutSec 600 -MustMatch @('^SOAK DONE') `
        -Arguments @("--headless", "--path", $game, "--fixed-fps", "60", "--script", $soak, "--", "seeds=1,2", "raw=3")
}

if ($script:failed.Count -gt 0) {
    Write-Host ""
    Write-Host ("CHECK FAILED: {0}" -f ($script:failed -join ", "))
    Write-Host "logs: $logs"
    exit 1
}
$passedAll = 0
$failedAll = 0
$skippedAll = 0
foreach ($log in $testLogs) {
    $line = Get-Content $log -ErrorAction SilentlyContinue | Where-Object { $_ -match $resultsPattern } | Select-Object -Last 1
    if ($line -and $line -match $resultsPattern) {
        $passedAll += [int]$Matches[1]
        $failedAll += [int]$Matches[2]
        $skippedAll += [int]("0" + $Matches[3])
    }
}
$summary = "Results: $passedAll passed, $failedAll failed, $skippedAll skipped" + $(if ($testLogs.Count -gt 1) { " ($($testLogs.Count) processes)" } else { "" })
Write-Host ""
if ($Changed) {
    Write-Host "CHECK OK (PARTIAL: $($chosen.Count) test files the change touches$(if ($Filter) { " and '$Filter'" })). $summary$oldReds"
} elseif ($Filter) {
    Write-Host "CHECK OK (PARTIAL: only tests matching '$Filter'). $summary$oldReds"
} else {
    Write-Host "CHECK OK. $summary"
}
exit 0
