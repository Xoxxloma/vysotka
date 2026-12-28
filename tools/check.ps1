# The deterministic gate. One command, exit code 0 = everything is green.
#
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1 -Filter test_core   # tests only matching a name
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1 -Changed            # the tests the diff touches
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1 -All -Jobs 3        # every test, no soak (K1, K2...)
#   powershell -ExecutionPolicy Bypass -File tools\check.ps1 -Filter torsion -Alone   # each file in its own Godot
#
# -Changed: the tests tools\affected_tests.py chooses by the change - `git diff` of the working tree
# against HEAD and the untracked files; -Since <rev> against a commit, -Since <a>..<b> a range of
# commits; -Paths <file>,<file> those files whole (the same choice before an edit and after it); -Since or -Paths
# alone means -Changed. Each test is printed with why. An empty diff: nothing runs, exit 0. A change under game/ that
# chooses no test fails at once («CHECK FAILED: no tests selected for a game change»; -Filter adds tests to it).
# The choice walks the game's graph back from each changed file to its users -Hops steps (1 by default: the tests
# that name a changed file or a file using one; 0: the changed files only).
# -Results <file>: the tests' results kept in a file. -Baseline <file or check folder>: the reds
# new against that earlier run apart from the reds it had too; only new reds fail the tests.
#
# The tests run in chunks, each its own Godot process with its own timeout and user://: tools\affected_tests.py plan
# cuts the files in their order, at most -ChunkFiles files and about -ChunkSeconds of the files' times a chunk (the
# runner's seconds of earlier runs, kept in .logs\test_times.txt). -Jobs chunks at once (3, at most 6); a chunk
# starts only with -MinFreeGB GB of memory free, else it waits. A chunk that times out runs again once in two halves
# (a hung test is the last «run» line of a half that times out too). One summary of all the chunks (step 4b): the
# counts, each red with its file and test, each hung test; -Baseline compares over it.
# The memory watch: every 2-3 s the memory of each Godot this run started, its children's added (the larger of the
# working set and the private bytes); one over -MaxProcGB GB loses its tree and its step is red with OOM and the
# test it was at; with under -KillFreeGB GB free on the machine the biggest of this run's goes. Only this run's
# processes: one test process grew to 22 GB on 23 December 2026 and took the author's machine down (task 111).
# -Alone: each chosen test file a chunk of its own (its own Godot process and user://), with -Filter, -Changed/-Paths
# or -All; -Jobs and -MinFreeGB as ever. A file green alone and red in a chunk (or the other way) leans on the order.
#
# Steps: (-Changed: the choice) -> import -> project references -> code rules -> the catalog's copy, the sounds'
# sources and the tools' tests (python) -> script compilation
# and its GDScript warnings -> tests (-Results/-Baseline: their comparison) -> smoke run of the main
# scene -> soak (a bot plays whole runs of the tier; skipped with -Filter, -Changed and -All).
# Logs of every step land in .logs\check-<pid>\ (git-ignored); the path is printed at the end.
param(
    [string]$Filter = "",
    [int]$SmokeFrames = 300,
    # Every test through the chunks with no soak (the full run of the control points, task 111).
    [switch]$All,
    # Chunks at once; each starts only with $MinFreeGB free (the lead's rule for a heavy run, task 111). At most 6:
    # the author allowed six heavy Godot runs on the machine on 22 December 2026 (four before).
    [int]$Jobs = 3,
    [int]$ChunkFiles = 40,
    [int]$ChunkSeconds = 300,
    [double]$MinFreeGB = 4,
    # The machine's Godot runs at most (all runs of all sessions; the exported game is not counted): 14 cores,
    # 20 threads; past about 12 at once the CPU stays at 100 % and every run slows (the lead, 23.12, task 112).
    [int]$MaxMachineGodot = 14,
    # The critical path's run (the lead names it): its chunks may go 6 over the machine's cap. While the lead keeps
    # .logs\lead\critical.txt (the run on the critical path), every other run yields: its cap is 4 lower.
    [switch]$Priority,
    # The memory watch's limits (task 111): one process tree of this run over $MaxProcGB GB is killed (OOM); with
    # under $KillFreeGB GB free on the machine the biggest of this run's is killed.
    [double]$MaxProcGB = 6,
    [double]$KillFreeGB = 1.5,
    # The files' seconds of earlier runs: .logs\test_times.txt (a copy under .logs finds the project's own).
    [string]$TimesFile = "",
    [switch]$Changed,
    [string]$Since = "",
    [string]$Paths = "",
    # The steps back from a changed file to its users (tools\affected_tests.py select --hops; -1: its default).
    [int]$Hops = -1,
    [string]$Results = "",
    [string]$Baseline = "",
    # Each test file in its own Godot process: catches a test that leans on what the files before it left.
    [switch]$Alone
)

$ErrorActionPreference = "Stop"
# -Since and -Paths are -Changed's: alone they no longer fall through to every test with the soak.
if (($Since -or $Paths) -and -not $Changed) { $Changed = [switch]$true }
if ($Alone) { $ChunkFiles = 1 }
if ($All -and ($Changed -or $Filter)) {
    Write-Host "FAIL: -All runs every test; it goes without -Changed and -Filter"
    exit 2
}
if ($MaxProcGB -le 0 -or $KillFreeGB -lt 0) {
    Write-Host "FAIL: -MaxProcGB must be above 0 and -KillFreeGB not below 0"
    exit 2
}
if ($Jobs -lt 1 -or $Jobs -gt 6) {
    Write-Host "-Jobs $Jobs is out of 1..6 (the machine's limit of heavy runs): $([Math]::Min(6, [Math]::Max(1, $Jobs)))"
    $Jobs = [Math]::Min(6, [Math]::Max(1, $Jobs))
}
# The steps run in other folders: the files named are read from where the gate was started.
if ($Results) { $Results = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Results) }
if ($Baseline) { $Baseline = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Baseline) }
if ($TimesFile) { $TimesFile = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($TimesFile) }
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root "game"
# Each run writes into its own folder: several sessions run the gate in one tree at once.
$logsRoot = Join-Path $root ".logs"
$logs = Join-Path $logsRoot ("check-" + $PID)
$compileCheck = Join-Path $root ".claude\skills\godot-gdscript\assets\check_scripts_compile.gd"
$refCheck = Join-Path $root ".claude\skills\godot-nodes-scenes\scripts\check_godot_project.py"
$smoke = Join-Path $root "tools\smoke.gd"
if (-not $TimesFile) {
    # A private copy under the project's .logs keeps the project's times: the first .logs\test_times.txt upward.
    $TimesFile = Join-Path $logsRoot "test_times.txt"
    $up = Split-Path -Parent $root
    while ($up -and -not (Test-Path $TimesFile)) {
        if (Test-Path (Join-Path $up ".logs\test_times.txt")) { $TimesFile = Join-Path $up ".logs\test_times.txt" }
        $up = Split-Path -Parent $up
    }
}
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
# The memory watch's kills, one line each, told after the tests' summary.
$script:oomLines = @()
# Each step's reasons to fail, by its name: -Baseline forgives a tests step red only by its old reds.
$script:reasonsOf = @{}
$errorPattern = 'SCRIPT ERROR|^\s*ERROR:|^FAIL |^BROKEN '
$resultsPattern = '^Results: (\d+) passed, (\d+) failed(?:, (\d+) skipped)?'
# The test files known to leave Tuning moved: «file | owner | until | note», the list only shrinks.
$knownLeaks = @(Get-Content (Join-Path $root "tools\test_leaks_known.txt") -Encoding UTF8 -ErrorAction SilentlyContinue |
    Where-Object { $_ -match '^\s*[^#\s]' } | ForEach-Object { ($_ -split '\|')[0].Trim() })

function Start-Step {
    param([string]$Name, [string]$Exe, [string[]]$Arguments, [string]$StdinFile = "")
    $out = Join-Path $logs "$Name.out.log"
    $err = Join-Path $logs "$Name.err.log"
    $quoted = $Arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
    $redirect = @{ RedirectStandardOutput = $out; RedirectStandardError = $err }
    if ($StdinFile) { $redirect.RedirectStandardInput = $StdinFile }
    $proc = Start-Process -FilePath $Exe -ArgumentList $quoted -NoNewWindow -PassThru @redirect
    # Touch the handle now: without it ExitCode is empty after WaitForExit in PowerShell 5.1.
    $null = $proc.Handle
    return [pscustomobject]@{ Name = $Name; Proc = $proc; Out = $out; Err = $err; Started = (Get-Date); TimedOut = $false
        Oom = ""; PeakGB = 0.0 }
}

# The whole tree: Godot's console exe runs the game's exe as its child, and Kill() alone left that one running.
function Stop-Tree {
    param($Proc)
    & cmd /c "taskkill /T /F /PID $($Proc.Id) >nul 2>&1"
    try { $Proc.Kill() } catch {}
}

# GB each step's process holds with its children (the console exe runs the game's exe as its child): the larger of
# the working set and the private bytes, so pages pushed out to the page file still count. A child is a process
# whose parent id is one of the tree's and that started after that parent: an id reused after its owner ended is
# no child. Only the trees of these steps, the ones this run started.
function Get-TreeGB {
    param([object[]]$Steps)
    $all = @(Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId, WorkingSetSize, PrivatePageCount,
        CreationDate -ErrorAction SilentlyContinue)
    $byId = @{}
    $kids = @{}
    foreach ($p in $all) {
        $byId[[int]$p.ProcessId] = $p
        $parent = [int]$p.ParentProcessId
        if (-not $kids.ContainsKey($parent)) { $kids[$parent] = New-Object System.Collections.ArrayList }
        [void]$kids[$parent].Add($p)
    }
    $gb = @{}
    foreach ($step in $Steps) {
        $sum = 0.0
        $root = $byId[[int]$step.Proc.Id]
        $todo = New-Object System.Collections.Queue
        if ($root) { $todo.Enqueue($root) }
        $seen = @{}
        while ($todo.Count -gt 0) {
            $p = $todo.Dequeue()
            if ($seen.ContainsKey([int]$p.ProcessId)) { continue }
            $seen[[int]$p.ProcessId] = $true
            $sum += [Math]::Max([double]$p.WorkingSetSize, [double]$p.PrivatePageCount)
            if ($kids.ContainsKey([int]$p.ProcessId)) {
                foreach ($kid in $kids[[int]$p.ProcessId]) {
                    if (-not $p.CreationDate -or -not $kid.CreationDate -or $kid.CreationDate -ge $p.CreationDate) {
                        $todo.Enqueue($kid)
                    }
                }
            }
        }
        $gb[$step.Name] = [Math]::Round($sum / 1GB, 2)
        if ($gb[$step.Name] -gt $step.PeakGB) { $step.PeakGB = $gb[$step.Name] }
    }
    return $gb
}

# The memory watch over the running steps: a tree over $MaxProcGB GB is killed; with under $KillFreeGB GB free on the
# machine the biggest of these goes. The step keeps why in .Oom, its red reason (Complete-Step).
function Watch-Memory {
    param([object[]]$Steps)
    $Steps = @($Steps | Where-Object { $_ -and -not $_.Proc.HasExited -and -not $_.Oom })
    if ($Steps.Count -eq 0) { return }
    $gb = Get-TreeGB $Steps
    $killed = @()
    foreach ($step in $Steps) {
        if ($gb[$step.Name] -gt $MaxProcGB) {
            $step.Oom = "its process held $($gb[$step.Name]) GB, over -MaxProcGB $MaxProcGB"
            $killed += $step
        }
    }
    if ($killed.Count -eq 0) {
        $free = Get-FreeGB
        if ($free -lt $KillFreeGB) {
            $big = $Steps | Sort-Object -Property @{ Expression = { $gb[$_.Name] } } -Descending | Select-Object -First 1
            $big.Oom = "the machine had $free GB free, under -KillFreeGB $KillFreeGB; it was this run's biggest at $($gb[$big.Name]) GB"
            $killed += $big
        }
    }
    foreach ($step in $killed) {
        Stop-Tree $step.Proc
        Write-Host ("[oom ] {0}: killed - {1}" -f $step.Name, $step.Oom)
    }
}

# The last test a step's log began (the runner's «run» line): the one a killed or hung chunk was at.
function Get-LastRun {
    param($Step)
    $last = @(Get-Content $Step.Out -ErrorAction SilentlyContinue | Where-Object { $_ -match '^run\s+' }) | Select-Object -Last 1
    return ("$last" -replace '^run\s+', '')
}

function Complete-Step {
    param(
        $Step,
        [int]$TimeoutSec,
        [bool]$ScanLog = $true,
        # Regexes that must each match a stdout line: proof the step ran to its end.
        [string[]]$MustMatch = @()
    )
    $Name = $Step.Name
    $out = $Step.Out
    $err = $Step.Err
    $reasons = @()
    if ($Step.Oom) {
        $at = Get-LastRun $Step
        $reasons += "OOM: $($Step.Oom)$(if ($at) { "; the last test begun: $at" })"
        $script:oomLines += "OOM   $Name`: $($Step.Oom); the last test begun: $(if ($at) { $at } else { 'none (at its start)' })"
    } elseif ($Step.TimedOut) {
        $reasons += "timed out after $TimeoutSec s"
    } else {
        $Step.Proc.WaitForExit()
        if ($Step.Proc.ExitCode -ne 0) { $reasons += "exit code $($Step.Proc.ExitCode)" }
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

function Invoke-Step {
    param(
        [string]$Name,
        [string]$Exe,
        [string[]]$Arguments,
        [int]$TimeoutSec = 180,
        [bool]$ScanLog = $true,
        [string[]]$MustMatch = @(),
        # A file for the step's standard input.
        [string]$StdinFile = ""
    )
    $step = Start-Step -Name $Name -Exe $Exe -Arguments $Arguments -StdinFile $StdinFile
    # Waits in 2 s slices, the memory watch between them.
    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    while (-not $step.Proc.WaitForExit(2000)) {
        if ((Get-Date) -gt $deadline) {
            Stop-Tree $step.Proc
            $step.TimedOut = $true
            break
        }
        Watch-Memory @($step)
        if ($step.Oom) { break }
    }
    Complete-Step -Step $step -TimeoutSec $TimeoutSec -ScanLog $ScanLog -MustMatch $MustMatch
}

# The console build starts the windowed one: a run is two processes, counted by the windowed one (as machine_free of
# tools\soak_chambers.py does).
function Get-MachineGodot {
    return @(Get-Process -ErrorAction SilentlyContinue |
        Where-Object { $_.ProcessName -like 'Godot*' -and $_.ProcessName -notlike '*console*' }).Count
}

function Get-FreeGB {
    return [Math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 1)
}

# The chunks of the tests' step, $Jobs at once, each with its own user:// (tests write files there) and timeout.
# A chunk starts only with $MinFreeGB free and 15 s after the last start (its memory grows after it starts); one that
# times out goes back to the queue's head as two halves with its timeout, once. Fills $script:testLogs.
function Invoke-TestChunks {
    param([object[]]$Chunks, [string]$PlanFile)
    $mustMatch = @('^Planned: \d+', '^Results: \d+ passed, \d+ failed')
    $queue = New-Object System.Collections.ArrayList
    # The longest first: the last chunks to start are short, and the jobs end close together.
    foreach ($chunk in @($Chunks | Sort-Object -Property Seconds -Descending)) { [void]$queue.Add($chunk) }
    $running = New-Object System.Collections.ArrayList
    $lastStart = [datetime]::MinValue
    $lastWait = [datetime]::MinValue
    $lastWatch = [datetime]::MinValue
    while ($queue.Count -gt 0 -or $running.Count -gt 0) {
        # The memory watch every 2 s or so (the loop's own sleep is 2 s).
        if ($running.Count -gt 0 -and ((Get-Date) - $lastWatch).TotalSeconds -ge 2) {
            Watch-Memory @($running | ForEach-Object { $_.Step })
            $lastWatch = Get-Date
        }
        foreach ($job in @($running)) {
            $over = ((Get-Date) - $job.Step.Started).TotalSeconds -gt $job.Chunk.Timeout
            if (-not $job.Step.Proc.HasExited -and -not $over) { continue }
            if (-not $job.Step.Proc.HasExited) {
                Stop-Tree $job.Step.Proc
                $job.Step.TimedOut = $true
            }
            $running.Remove($job)
            $chunk = $job.Chunk
            $lastRun = Get-LastRun $job.Step
            # An OOM chunk is not run again: its halves would grow the same way.
            if ($job.Step.TimedOut -and -not $job.Step.Oom -and -not $chunk.Retry -and $chunk.Files.Count -gt 1) {
                $retired = Join-Path $logs "timed-out"
                New-Item -ItemType Directory -Force $retired | Out-Null
                Start-Sleep -Milliseconds 500
                foreach ($log in @($job.Step.Out, $job.Step.Err)) {
                    try { Move-Item -Force $log $retired } catch { Copy-Item -Force $log $retired -ErrorAction SilentlyContinue }
                }
                $half = [Math]::Ceiling($chunk.Files.Count / 2.0)
                $halves = @(
                    [pscustomobject]@{ Name = "$($chunk.Name)-a"; Files = @($chunk.Files | Select-Object -First $half)
                        Seconds = $chunk.Seconds / 2; Timeout = $chunk.Timeout; Retry = $true },
                    [pscustomobject]@{ Name = "$($chunk.Name)-b"; Files = @($chunk.Files | Select-Object -Skip $half)
                        Seconds = $chunk.Seconds / 2; Timeout = $chunk.Timeout; Retry = $true })
                foreach ($each in $halves) {
                    Add-Content -Path $PlanFile -Encoding UTF8 -Value ("CHUNK {0} {1:0} {2} {3}" -f $each.Name, $each.Seconds,
                        $each.Timeout, ($each.Files -join ","))
                }
                $queue.Insert(0, $halves[1])
                $queue.Insert(0, $halves[0])
                Write-Host ("[again] {0}: timed out after {1} s at {2}; runs again as {3} ({4} files) and {5} ({6})" -f
                    $chunk.Name, $chunk.Timeout, $(if ($lastRun) { $lastRun } else { "its start" }), $halves[0].Name,
                    $halves[0].Files.Count, $halves[1].Name, $halves[1].Files.Count)
                continue
            }
            if ($job.Step.TimedOut -and -not $job.Step.Oom -and $lastRun) { Write-Host ("[hung] {0}: {1}" -f $chunk.Name, $lastRun) }
            Complete-Step -Step $job.Step -TimeoutSec $chunk.Timeout -MustMatch $mustMatch
            $script:testLogs += $job.Step.Out
        }
        $idle = $true
        if ($queue.Count -gt 0 -and $running.Count -lt $Jobs -and
                ($running.Count -eq 0 -or ((Get-Date) - $lastStart).TotalSeconds -ge 15)) {
            $free = Get-FreeGB
            $machine = Get-MachineGodot
            $cap = if ($Priority) { $MaxMachineGodot + 6 }
                elseif (Test-Path (Join-Path $root ".logs\lead\critical.txt")) { $MaxMachineGodot - 4 }
                else { $MaxMachineGodot }
            if ($free -ge $MinFreeGB -and $machine -lt $cap) {
                $chunk = $queue[0]
                $queue.RemoveAt(0)
                $env:APPDATA = Join-Path $logs ("appdata-" + $chunk.Name)
                New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
                $step = Start-Step -Name $chunk.Name -Exe $godot -Arguments ($testBase + @("--", ($chunk.Files -join ",")))
                [void]$running.Add([pscustomobject]@{ Step = $step; Chunk = $chunk })
                $lastStart = Get-Date
                $idle = $false
                Write-Host ("[run ] {0}: {1} files, ~{2:0} s, timeout {3} s; {4} GB free, {5} running, {6} waiting" -f
                    $chunk.Name, $chunk.Files.Count, $chunk.Seconds, $chunk.Timeout, $free, $running.Count, $queue.Count)
            } elseif (((Get-Date) - $lastWait).TotalSeconds -ge 60) {
                Write-Host ("[wait] {0}: {1} GB free ({2} needed), {3} Godot on the machine ({4} at most), {5} of mine running" -f
                    $queue[0].Name, $free, $MinFreeGB, $machine, $cap, $running.Count)
                $lastWait = Get-Date
            }
        }
        if ($idle) { Start-Sleep -Seconds 2 }
    }
    $env:APPDATA = Join-Path $logs "appdata"
}

$affected = Join-Path $root "tools\affected_tests.py"
$chosen = @()
if ($Changed) {
    # docs/engineering.md §9: the agent does not pick the tests by hand - tools\affected_tests.py does, by the diff.
    $choice = @($affected, "select", "--root", $root)
    if ($Since) { $choice += @("--since", $Since) }
    if ($Paths) { $choice += @("--paths", $Paths) }
    if ($Hops -ge 0) { $choice += @("--hops", "$Hops") }
    Invoke-Step -Name "0-affected" -Exe "python" -ScanLog $false -MustMatch @('^FILTER') -Arguments $choice
    $lines = @(Get-Content (Join-Path $logs "0-affected.out.log") -Encoding UTF8 -ErrorAction SilentlyContinue)
    if ($script:failed.Count -gt 0) { exit 1 }
    $lines | Where-Object { $_ -cnotmatch '^(FILTER|CHANGED|GAME) ' } | ForEach-Object { Write-Host "       $_" }
    $chosen = @((($lines | Where-Object { $_ -match '^FILTER' } | Select-Object -Last 1) -replace '^FILTER\s*', '').Split(
        ',', [StringSplitOptions]::RemoveEmptyEntries))
    if ($lines -contains "CHANGED 0") {
        Write-Host ""
        Write-Host "CHECK SKIPPED: the diff is empty - no tests chosen, nothing to check."
        exit 0
    }
    # Plan 112 §3.1 `tests-selected`: a change of the game that no test reaches is red, not «CHECK OK».
    $gameLine = @($lines | Where-Object { $_ -cmatch '^GAME \d+$' } | Select-Object -Last 1)
    $gameCount = if ($gameLine.Count -gt 0) { [int]($gameLine[0] -replace '^GAME ', '') } else { -1 }
    if ($gameCount -lt 0) {
        Write-Host ""
        Write-Host "CHECK FAILED: tools\affected_tests.py printed no GAME line (an old copy of it?)"
        exit 1
    }
    if ($chosen.Count -eq 0 -and $gameCount -gt 0 -and -not $Filter) {
        Write-Host ""
        Write-Host "CHECK FAILED: no tests selected for a game change ($gameCount changed files under game/; add -Filter with the tests that see it, or a test)"
        Write-Host "logs: $logs"
        exit 1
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

# Checks of the project's files against its documents and of the tools themselves, python only (engineering §13):
# a test reads no document (§8.1), so these do. docs/catalog.md's tables against the tests' copy of them
# (game/tests/qa/catalog_table.gd); every sound file of the game recorded in assets/audio/SOURCES*.csv (rules §13.1,
# §13.10); the tools' own tests (tools/tests/test_*.py).
Invoke-Step -Name "2c-catalog" -Exe "python" -ScanLog $false -MustMatch @('^CATALOG TABLE as docs/catalog.md') `
    -Arguments @("-I", (Join-Path $root "tools\catalog_table.py"), "--root", $root, "--check")
Invoke-Step -Name "2d-sound-sources" -Exe "python" -ScanLog $false -MustMatch @('^SOUND SOURCES 0 misses') `
    -Arguments @("-I", (Join-Path $root "tools\audio\sources_check.py"), "--root", $root)
Invoke-Step -Name "2e-tool-tests" -Exe "python" -ScanLog $false `
    -Arguments @("-I", "-m", "unittest", "discover", "-s", (Join-Path $root "tools\tests"), "-t", (Join-Path $root "tools\tests"),
        "-p", "test_*.py")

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
$script:testLogs = @()
# The test files: -Changed's choice; with -Filter those whose res:// path holds one of its parts (the runner's own
# match, game/tests/test_runner.gd); else every file the runner would run (res://tests/**/test_*.gd but its own two).
$every = [string[]]@(Get-ChildItem (Join-Path $game "tests") -Recurse -File -Filter "test_*.gd" |
    Where-Object { $_.Name -ne "test_runner.gd" -and $_.Name -ne "test_case.gd" } |
    ForEach-Object { $_.FullName.Substring($game.Length + 1) -replace '\\', '/' })
$files = @()
if ($Changed) { $files += $chosen }
if ($Filter) {
    $parts = @($Filter.Split(",", [StringSplitOptions]::RemoveEmptyEntries) | ForEach-Object { $_.Trim() })
    $files += @($every | Where-Object { $path = "res://" + $_; @($parts | Where-Object { $path.Contains($_) }).Count -gt 0 })
}
if (-not $Changed -and -not $Filter) { $files = $every }
$files = [string[]]@($files | Sort-Object -Unique)
if ($files.Count -gt 0) { [Array]::Sort($files, [StringComparer]::Ordinal) }
if ($Changed -and $chosen.Count -eq 0 -and -not $Filter) {
    Write-Host "[skip] 4-tests: the change touches no test"
} elseif ($files.Count -eq 0) {
    $script:failed += "4-tests"
    $script:reasonsOf["4-tests"] = @("no test file matches")
    Write-Host "[FAIL] 4-tests: no test file matches '$Filter'"
} else {
    $listFile = Join-Path $logs "4-tests.list"
    $planFile = Join-Path $logs "4-tests.plan"
    Set-Content -Path $listFile -Value $files -Encoding UTF8
    Invoke-Step -Name "4p-plan" -Exe "python" -ScanLog $false -MustMatch @('^PLAN ') -Arguments @($affected, "plan",
        "--list", $listFile, "--times", $TimesFile, "--files", "$ChunkFiles", "--seconds", "$ChunkSeconds", "--out", $planFile)
    $planLines = @(Get-Content (Join-Path $logs "4p-plan.out.log") -Encoding UTF8 -ErrorAction SilentlyContinue)
    $planLines | Where-Object { $_ -match '^PLAN ' } | ForEach-Object { Write-Host "       $_" }
    $chunks = @($planLines | Where-Object { $_ -match '^CHUNK ' } | ForEach-Object {
        $part = $_.Split(" ", 5)
        [pscustomobject]@{ Name = $part[1]; Seconds = [double]$part[2]; Timeout = [int]$part[3]
            Files = @($part[4].Split(",")); Retry = $false } })
    if ($chunks.Count -gt 0) { Invoke-TestChunks -Chunks $chunks -PlanFile $planFile }
}

# One summary of every chunk (counts, each red with its file and test, each hung test); the files' seconds go into the
# times file. -Results keeps the tests' results; -Baseline compares them with an earlier run's (the same tests before
# the change and after it, no new red). A tests step red only by exit code 1 and error lines - the failed tests and
# the error lines the comparison found old - is forgiven; a timeout, a short run, a leak never.
$oldReds = ""
$testLogs = $script:testLogs
if ($testLogs.Count -gt 0) {
    $resultsStep = if ($Baseline) { "4b-baseline" } else { "4b-summary" }
    $compare = @($affected, "results", "--logs", ($testLogs -join ","), "--plan", (Join-Path $logs "4-tests.plan"),
        "--times", $TimesFile)
    if ($Results) { $compare += @("--save", $Results) }
    if ($Baseline) { $compare += @("--baseline", $Baseline) }
    Invoke-Step -Name $resultsStep -Exe "python" -ScanLog $false -MustMatch @('^SUMMARY ', '^(BASELINE|RESULTS) ') -Arguments $compare
    if ($script:failed -notcontains $resultsStep) {
        # The counts and the reds first, the comparison's line last: a long list is cut in its middle.
        $told = @(Get-Content (Join-Path $logs "$resultsStep.out.log") -Encoding UTF8 -ErrorAction SilentlyContinue)
        if ($told.Count -gt 80) { $told = @($told | Select-Object -First 60) + @("... $($told.Count - 70) lines more in $resultsStep.out.log") + @($told | Select-Object -Last 10) }
        $told | ForEach-Object { Write-Host "       $_" }
    }
    if ($Baseline -and $script:failed -notcontains $resultsStep) {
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

# The summary above calls a killed chunk HUNG (its log has no Results line): the memory watch says which were OOM.
$script:oomLines | ForEach-Object { Write-Host "       $_" }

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
if (-not $Filter -and -not $Changed -and -not $All) {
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
$summary = "Results: $passedAll passed, $failedAll failed, $skippedAll skipped" + $(if ($testLogs.Count -gt 1) { " ($($testLogs.Count) processes)" } else { "" }) +
    $(if ($Alone) { ", each file alone" } else { "" })
Write-Host ""
if ($Changed) {
    Write-Host "CHECK OK (PARTIAL: $($chosen.Count) test files the change touches$(if ($Filter) { " and '$Filter'" })). $summary$oldReds"
} elseif ($Filter) {
    Write-Host "CHECK OK (PARTIAL: only tests matching '$Filter'). $summary$oldReds"
} elseif ($All) {
    Write-Host "CHECK OK (ALL TESTS, no soak: $($files.Count) test files). $summary$oldReds"
} else {
    Write-Host "CHECK OK. $summary"
}
exit 0
