# Many soak runs (rules §8ю.1-2, task 21, idea 14): the soak bot plays whole runs on many
# seeds, headless with --fixed-fps 60, one Godot process a seed (tools/soak_many.gd), each
# to the run's end. Per seed: the exit code, SCRIPT ERROR / ERROR lines, stuck (60 s of game
# time with no progress in a room), the static memory and the tree's node count after each
# room (a leak: more than 50 MB of growth over 20 rooms), the run's length. A table at the end.
#
#   powershell -ExecutionPolicy Bypass -File tools\soak_many.ps1 -Seeds 1-20
#   powershell -ExecutionPolicy Bypass -File tools\soak_many.ps1 -Seeds 3,7,11 -Root .logs\me\gate41
#
# -Seeds      "1-20", "3,7,11" or both ("1-5,9").
# -Raw        the bot is not healed (it dies on the way); by default healed - to the run's end.
# -Runs       the seed's runs one after another in one process (2): the first run loads what
#             the rooms need - hundreds of MB that are no leak; the leak is judged by the trend
#             of the last run (MB per 20 rooms, least squares) and the memory it carried over.
#             With -Runs 1 (half the time) the trend from the 5th room on is shown, not judged:
#             tier 2's and the roof's first loads are still in it.
# -StuckSec   game seconds with no progress in a room before the run is called stuck (60).
# -TimeoutSec wall seconds a seed may take before it is killed (1200).
# -Root       the project to run (a clean export, e.g. a gate copy); this repository by default.
# -Tune       knobs before the run, "key:value,key:value" (as tools/soak.gd's tune=); over the
#             pins of the story's screens (story/comics 0, story/intro 0 - as TestCase pins them:
#             since aeec61b a new game's first start plays the intro comic, and each seed's
#             user:// is a new game - the bot stood in the shelter on every seed; the lead, 8 Dec).
# -Out        the folder of the logs; .logs\soak_many\<date-time> by default.
# -NoImport   no --import before the runs (it is run every time by default: about a minute).
# -Summarize  a folder of an earlier run: its seeds' logs summed up again, no Godot started
#             (-Seeds and -Runs as that run had them).
# -NoFight    task 26's A4: every enemy falls as it comes in, the bot only walks the rooms -
#             the room audit on many seeds, fast.
# -Trace      <role>@<place> (e.g. shock@2.8): every 2nd physics frame in that room each enemy
#             of that role's body, motion, knockback, state, path and slides, the belt under it,
#             the events since the last line and a brute's or a loader's own timers (own=[...]),
#             the bot's target and route (TRACE / TRACEBOT lines of the seed's log). hero@<place>:
#             the hero, the body he is inside and the Trio's chunks near him (TRACEHERO).
# -Shots      windowed, not headless: a frame of each place a problem was found at, in
#             <Out>\shots (for the seeds a headless run found bad).
#
# Task 26 (A3-A4), with game/tests/qa/qa_room_audit.gd in the project: each room checked as
# built (ROOMCHECK lines), the hero and the enemies inside a body (HEROCHECK, ENEMYCHECK), the
# rooms' frame times (FRAMES; the CPU's when headless). A check found makes the seed not clean.
# A fused one (rules 8t.2: he never moves) more than 0.1 m from his first place in the room: a
# FUSEDMOVE line once each (room type, how far, who is near). UNSTUCK's "went" is the body's path in
# the half second before the guard's put-back; the jump itself is from -> to.
# Rules 8я-и (ways in for the wide): the audit's way_in_walk_tight / line_blocked / end_blocked /
# no_path / elite_short and room_no_wide_way per way (the widest grown body 0.78, the elite ~0.90);
# in a fight a wide one (EntryPoints.WIDE_FROM) come in by a way that does not hold for its radius
# while another does - ENEMYCHECK wide_by_bad_way_<kind>_<wall>; with none holding - a WIDEWAY line.
#
# Everything is written under the project: each seed's user:// (APPDATA) in its own folder of
# -Out (the author's rule: nothing outside the project). Exit code 0 - every seed clean (won
# or died raw, no stuck, no crash, no error line, no leak); 1 - something found; 2 - no Godot.
param(
    [string]$Seeds = "1-10",
    [switch]$Raw,
    [int]$StuckSec = 60,
    [int]$TimeoutSec = 1200,
    [string]$Root = "",
    [string]$Tune = "",
    [string]$Out = "",
    [int]$Runs = 2,
    [switch]$NoImport,
    [string]$Summarize = "",
    [switch]$NoFight,
    [switch]$Shots,
    [string]$Trace = ""
)

$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $PSScriptRoot
if (-not $Root) { $Root = $here }
$Root = (Resolve-Path $Root).Path
$game = Join-Path $Root "game"
$script = Join-Path $Root "tools\soak_many.gd"
if (-not (Test-Path $script)) { $script = Join-Path $here "tools\soak_many.gd" }

$godot = $env:GODOT_BIN
if (-not $godot) {
    foreach ($base in @($Root, $here)) {
        $candidate = Join-Path $base ".tools\godot\Godot_v4.7.2-stable_win64_console.exe"
        if (Test-Path $candidate) { $godot = $candidate; break }
    }
}
if (-not $godot -or -not (Test-Path $godot)) {
    Write-Host "FAIL: Godot binary not found (set GODOT_BIN)"
    exit 2
}

if ($Summarize) { $Out = $Summarize; $NoImport = $true }
if (-not $Out) { $Out = Join-Path $here (".logs\soak_many\" + (Get-Date -Format "yyyyMMdd-HHmmss")) }
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path

# The seeds.
$list = New-Object System.Collections.Generic.List[int]
foreach ($part in $Seeds.Split(",")) {
    $part = $part.Trim()
    if ($part -match '^(-?\d+)-(-?\d+)$') {
        for ($s = [int]$Matches[1]; $s -le [int]$Matches[2]; $s++) { $list.Add($s) }
    } elseif ($part -match '^-?\d+$') {
        $list.Add([int]$part)
    } elseif ($part) {
        Write-Host "FAIL: `"$part`" is not a seed or a range"
        exit 2
    }
}

# Runs Godot with `arguments`, its user:// in `appdata`, stdout and stderr into files; kills
# its whole tree after `timeout` seconds. Returns @{code; timeout; sec}.
function Invoke-Godot([string[]]$arguments, [string]$appdata, [string]$stdout, [string]$stderr, [int]$timeout) {
    New-Item -ItemType Directory -Force $appdata | Out-Null
    $saved = $env:APPDATA
    $env:APPDATA = $appdata
    try {
        $quoted = $arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
        $started = Get-Date
        $process = Start-Process -FilePath $godot -ArgumentList $quoted -NoNewWindow -PassThru `
            -RedirectStandardOutput $stdout -RedirectStandardError $stderr
        $null = $process.Handle
        $finished = $process.WaitForExit($timeout * 1000)
        if (-not $finished) {
            & taskkill /T /F /PID $process.Id 2>&1 | Out-Null
            $process.WaitForExit(10000) | Out-Null
            return @{ code = $null; timeout = $true; sec = ((Get-Date) - $started).TotalSeconds }
        }
        $process.WaitForExit()
        return @{ code = $process.ExitCode; timeout = $false; sec = ((Get-Date) - $started).TotalSeconds }
    } finally {
        $env:APPDATA = $saved
    }
}

# The import first, every time: a fresh export has none, and a copied or old .godot may lack a
# class added since (its global class cache) - the bot then fails to compile.
if (-not $NoImport) {
    Write-Host "import of $game ..."
    $r = Invoke-Godot @("--headless", "--path", $game, "--import") (Join-Path $Out "appdata_import") `
        (Join-Path $Out "import.out.log") (Join-Path $Out "import.err.log") 1200
    if ($r.timeout) { Write-Host "FAIL: the import did not finish"; exit 1 }
}

# The trend of `values` (one a room) by least squares: its growth per `per` rooms. A room's own
# load (its kits and enemies, hundreds of nodes up and down) averages out; a leak does not.
function Get-Trend([double[]]$values, [int]$per) {
    $n = $values.Count
    if ($n -lt 3) { return 0.0 }
    $mx = ($n - 1) / 2.0
    $my = ($values | Measure-Object -Average).Average
    $num = 0.0; $den = 0.0
    for ($i = 0; $i -lt $n; $i++) {
        $num += ($i - $mx) * ($values[$i] - $my)
        $den += ($i - $mx) * ($i - $mx)
    }
    return ($num / $den) * $per
}

$inv = [Globalization.CultureInfo]::InvariantCulture

$rows = New-Object System.Collections.Generic.List[object]
$allChecks = New-Object System.Collections.Generic.List[string]
$allUnstuck = New-Object System.Collections.Generic.List[string]
$bad = 0
foreach ($seed in $list) {
    $stdout = Join-Path $Out ("seed_{0}.log" -f $seed)
    $stderr = Join-Path $Out ("seed_{0}.err.log" -f $seed)
    $arguments = @("--headless", "--path", $game, "--fixed-fps", "60", "--script", $script, "--", "seed=$seed", "stuck=$StuckSec", "runs=$Runs")
    if ($Shots) {
        # A window: the frames of the places found (no --headless; vsync off - the fixed
        # step decides the game's time, the window only draws it).
        $arguments = @("--path", $game, "--fixed-fps", "60", "--disable-vsync", "--resolution", "1600x900", "--script", $script, "--", "seed=$seed", "stuck=$StuckSec", "runs=$Runs", ("shots=" + ((Join-Path $Out "shots") -replace '\\', '/')))
    }
    if ($Raw) { $arguments += "raw" }
    # The story's screens off by default (the bot needs none of them); -Tune over them.
    $tuneArg = "story/comics:0,story/intro:0"
    if ($Tune) { $tuneArg = "$tuneArg,$Tune" }
    $arguments += "tune=$tuneArg"
    if ($NoFight) { $arguments += "nofight" }
    if ($Trace) { $arguments += "trace=$Trace" }
    Write-Host ("seed {0} ..." -f $seed) -NoNewline
    if ($Summarize) {
        $r = @{ code = 0; timeout = $false; sec = 0 }
    } else {
        $r = Invoke-Godot $arguments (Join-Path $Out ("appdata_{0}" -f $seed)) $stdout $stderr $TimeoutSec
    }

    $outLines = @(); if (Test-Path $stdout) { $outLines = @(Get-Content $stdout -Encoding UTF8) }
    $errLines = @(); if (Test-Path $stderr) { $errLines = @(Get-Content $stderr -Encoding UTF8) }
    $all = $outLines + $errLines
    # Each run's rooms: memory (MB) and nodes.
    $mem = @{}; $nodes = @{}
    foreach ($line in $outLines) {
        if ($line -match '^ROOM .*run=(\d+) .*static_mb=([\d.]+) nodes=(\d+)') {
            $k = [int]$Matches[1]
            if (-not $mem.ContainsKey($k)) { $mem[$k] = New-Object System.Collections.Generic.List[double]; $nodes[$k] = New-Object System.Collections.Generic.List[double] }
            $mem[$k].Add([double]::Parse($Matches[2], $inv))
            $nodes[$k].Add([double]$Matches[3])
        }
    }
    $ends = @($outLines | Where-Object { $_ -like "END *" })
    $stuck = $outLines | Where-Object { $_ -like "STUCK *" } | Select-Object -First 1
    $errors = @($all | Where-Object { $_ -match '^(ERROR:|SCRIPT ERROR)' -or $_ -match 'SCRIPT ERROR' })
    $fails = @($all | Where-Object { $_ -like "FAIL soak*" })
    # Task 26: the rooms' checks and frame times (none with an older tree: no audit there).
    $checks = @($outLines | Where-Object { $_ -match '^(ROOMCHECK|HEROCHECK|ENEMYCHECK) ' })
    # 0890207: the enemies put back out of a wall (Events.enemy_unstuck) - counted, listed apart.
    $unstuck = @($outLines | Where-Object { $_ -like 'UNSTUCK *' })
    $frameMax = 0.0; $frameAt = ""; $over16 = 0
    foreach ($line in $outLines) {
        if ($line -match '^FRAMES .*place=(\S+) frames=\d+ first_s_max_ms=[\d.]+ max_ms=([\d.]+) p99_ms=[\d.]+ over16=(\d+)') {
            $value = [double]::Parse($Matches[2], $inv)
            if ($value -gt $frameMax) { $frameMax = $value; $frameAt = $Matches[1] }
            $over16 += [int]$Matches[3]
        }
    }
    $firstCheck = ""
    if ($checks.Count -gt 0 -and $checks[0] -match '^(\w+) .*place=(\S+) room=(\S+) what=(\S+) at=(\S+) by=(\S+)') {
        $firstCheck = "$($Matches[4]) $($Matches[2]) $($Matches[3]) $($Matches[5]) $($Matches[6])"
    }
    $outcome = "no end"; $rooms = 0; $tiers = 0; $gameSec = 0.0
    $outcomes = @()
    $endMem = @{}
    foreach ($end in $ends) {
        if ($end -match 'run=(\d+) .*static_mb=([\d.]+)') { $endMem[[int]$Matches[1]] = [double]::Parse($Matches[2], $inv) }
        if ($end -match 'run=(\d+) outcome=(\w+) rooms=(\d+) tiers=(\d+) place=\S+ t=([\d.]+)') {
            $outcomes += $Matches[2]
            if ([int]$Matches[1] -eq 1) {
                $rooms = [int]$Matches[3]; $tiers = [int]$Matches[4]
                $gameSec = [double]::Parse($Matches[5], $inv)
            }
        }
    }
    if ($outcomes.Count -gt 0) {
        $outcome = $(if (@($outcomes | Select-Object -Unique).Count -eq 1) { "$($outcomes[0]) x$($outcomes.Count)" } else { $outcomes -join "," })
    }
    if ($stuck -and $stuck -match 'run=(\d+) place=(\S+) state=(\S+) t=([\d.]+)') {
        $outcome = "stuck run $($Matches[1]) $($Matches[2]) $($Matches[3])"
    }
    if ($r.timeout) { $outcome = "timeout" }
    elseif ($r.code -ne 0 -and $r.code -ne 1 -and $r.code -ne 3) { $outcome = "crash ($($r.code))" }
    # The leak: the trend over the last run (warm: what the rooms need loaded by the first);
    # with one run, past its first 4 rooms (the first loads are most of it, not all).
    # The keys are ints; Measure-Object gives a double, which the hashtable does not find.
    $last = 0
    foreach ($k in $mem.Keys) { if ([int]$k -gt $last) { $last = [int]$k } }
    $memTrend = 0.0; $nodeTrend = 0.0; $carry = 0.0
    if ($last -gt 0) {
        $mw = $mem[$last].ToArray(); $nw = $nodes[$last].ToArray()
        if ($last -eq 1 -and $mw.Count -gt 6) { $mw = $mw[4..($mw.Count - 1)]; $nw = $nw[4..($nw.Count - 1)] }
        $memTrend = Get-Trend $mw 20
        $nodeTrend = Get-Trend $nw 20
        # What a whole run left behind: the memory at the last run's end less the run's before
        # (the same seed, the same rooms - the loads of the first run are in both).
        if ($last -gt 1 -and $endMem.ContainsKey($last) -and $endMem.ContainsKey($last - 1)) { $carry = $endMem[$last] - $endMem[$last - 1] }
    }
    # A leak is judged on a warm run only (-Runs 2 and more): one run's trend still carries tier 2's
    # and the roof's first loads (+90..+115 MB/20 rooms on 1-50, dc97338) - shown, not judged.
    $leak = $last -gt 1 -and $memTrend -gt 50.0
    $won = ($outcomes.Count -eq $Runs) -and (@($outcomes | Where-Object { $_ -ne "victory" -and -not ($Raw -and $_ -eq "death") }).Count -eq 0)
    $clean = $won -and -not $stuck -and -not $r.timeout -and $errors.Count -eq 0 -and -not $leak -and $checks.Count -eq 0
    if (-not $clean) { $bad++ }
    foreach ($line in $checks) { $allChecks.Add($line) }
    foreach ($line in $unstuck) { $allUnstuck.Add($line) }
    $row = [pscustomobject]@{
        seed = $seed; result = $outcome; rooms = $rooms; tiers = $tiers; game_s = [Math]::Round($gameSec)
        wall_s = [Math]::Round($r.sec); exit = $(if ($r.timeout) { "-" } else { $r.code })
        mem_20 = [Math]::Round($memTrend, 1); carry_mb = [Math]::Round($carry, 1); leak = $(if ($leak) { "LEAK" } else { "" })
        nodes_20 = [int][Math]::Round($nodeTrend); errors = $errors.Count
        unstuck = $unstuck.Count; checks = $checks.Count; first_check = $(if ($firstCheck.Length -gt 140) { $firstCheck.Substring(0, 140) } else { $firstCheck })
        frame_max_ms = [Math]::Round($frameMax, 1); frame_at = $frameAt; over16 = $over16
        first_error = $(if ($errors.Count -gt 0) { ($errors[0] -replace '\s+', ' ').Substring(0, [Math]::Min(120, ($errors[0] -replace '\s+', ' ').Length)) } elseif ($fails.Count -gt 0) { ($fails[0]).Substring(0, [Math]::Min(120, $fails[0].Length)) } else { "" })
        log = $stdout
    }
    $rows.Add($row)
    Write-Host (" {0}, rooms {1}, tiers {2}, memory {3:+0.0;-0.0} MB/20 rooms (warm), carried {4:+0.0;-0.0} MB, nodes {5:+0;-0}/20 rooms, errors {6}, checks {7}, unstuck {11}, frame max {8} ms ({9}), {10} s" -f $outcome, $rooms, $tiers, $row.mem_20, $row.carry_mb, $row.nodes_20, $errors.Count, $checks.Count, $row.frame_max_ms, $frameAt, $row.wall_s, $unstuck.Count)
}

# The table.
$table = $rows | Select-Object seed, result, rooms, tiers, game_s, wall_s, exit, mem_20, carry_mb, leak, nodes_20, errors, checks, unstuck, frame_max_ms, over16, first_error, first_check
$table | Format-Table -AutoSize | Out-String -Width 300 | Write-Host
$rows | Export-Csv -Path (Join-Path $Out "summary.csv") -NoTypeInformation -Encoding UTF8
$md = New-Object System.Collections.Generic.List[string]
$md.Add("# soak_many: seeds $Seeds$(if ($Raw) { ' (raw)' } else { ' (healed)' })$(if ($NoFight) { ', no fight' }), $Runs run(s) a seed, stuck $StuckSec s, root $Root")
$md.Add("")
$md.Add("Memory and nodes: the trend over the last run of a seed (warm - the first run loads what the rooms need), per 20 rooms; a leak over 50 MB. Carried: the static memory at the last run's end less the run's before (a whole run of the same seed left behind).")
$md.Add("")
$md.Add("Checks (task 26): the rooms as built, the hero and the enemies inside a body - ROOMCHECK / HEROCHECK / ENEMYCHECK lines of the seed's log. Frame max: the worst frame of a room past its first second (the CPU's when headless), over 16.7 ms counted.")
$md.Add("")
$md.Add("| seed | result | rooms (run 1) | tiers | game s | wall s | exit | memory MB/20 rooms | carried MB | nodes/20 rooms | errors | checks | frame max ms (room) | frames over 16.7 | first error / failure | first check |")
$md.Add("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
foreach ($row in $rows) {
    $md.Add("| $($row.seed) | $($row.result) | $($row.rooms) | $($row.tiers) | $($row.game_s) | $($row.wall_s) | $($row.exit) | $($row.mem_20) $($row.leak) | $($row.carry_mb) | $($row.nodes_20) | $($row.errors) | $($row.checks) | $($row.frame_max_ms) ($($row.frame_at)) | $($row.over16) | $($row.first_error -replace '\|', '/') | $($row.first_check -replace '\|', '/') |")
}
$md.Add("")
$md.Add("$($list.Count - $bad) of $($list.Count) seeds clean.")
Set-Content -Path (Join-Path $Out "summary.md") -Value $md -Encoding UTF8
# Every check of every seed in one file (task 26's report: what, where, the seed).
Set-Content -Path (Join-Path $Out "checks.txt") -Value $allChecks -Encoding UTF8
Set-Content -Path (Join-Path $Out "unstuck.txt") -Value $allUnstuck -Encoding UTF8
Write-Host ("{0} of {1} seeds clean. Logs and summary: {2}" -f ($list.Count - $bad), $list.Count, $Out)
exit $(if ($bad -eq 0) { 0 } else { 1 })
