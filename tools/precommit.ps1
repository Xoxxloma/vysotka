# The check before a commit (task 112, the author's decision 5): the code rules of the commit's scripts and the
# tools' own tests, in under 20 seconds. The gate (tools\check.ps1) keeps the whole-tree rules and the Godot tests.
#
#   powershell -ExecutionPolicy Bypass -File tools\precommit.ps1                  # the staged files (the git hook)
#   powershell -ExecutionPolicy Bypass -File tools\precommit.ps1 -Commit <rev>    # HEAD..<rev>: a commit made by
#                                                                                 # commit-tree, before update-ref
#   powershell -ExecutionPolicy Bypass -File tools\precommit.ps1 -Paths a.gd,b.gd # those files
#
# The team commits through a temporary index and commit-tree, where no hook runs: call it with -Commit <new commit>
# and move HEAD (update-ref) only on exit 0. `git commit` runs it as .git/hooks/pre-commit (tools\install_hooks.ps1);
# the staged files are those of the index git gives the hook (GIT_INDEX_FILE, a partial commit's too).
# Steps: code rules - `code_rules.py --fast --paths <the commit's scripts>` when the script has --fast, else the full
# run with only the errors that name a file of the commit counted (another's unfinished work in the shared tree is
# not this commit's); the full run too when the commit changes a list of tools\ (code_rules_*.txt, layers,
# sublayers). Tool tests - `python -I -m unittest discover tools\tests`, when the commit changes a file of tools\.
# The files read are the working tree's: the same as the commit's when it was made from them; another's unfinished
# tool in the shared tree can fail the tool tests - its red names its test.
# Last line «PRECOMMIT OK (<n> files, <s> s)» or «PRECOMMIT FAILED: <steps> (<s> s)»; exit 1 on a red step.
param(
    [string]$Commit = "",
    [string]$Paths = ""
)

$ErrorActionPreference = "Continue"
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$budget = 20
$clock = [Diagnostics.Stopwatch]::StartNew()
$failed = @()

function Invoke-Native([string]$Exe, [string[]]$Arguments) {
    # Windows PowerShell 5.1 turns a native program's stderr into error records: read both as plain lines.
    $out = @(& $Exe @Arguments 2>&1 | ForEach-Object { "$_" })
    return [pscustomobject]@{ Code = $LASTEXITCODE; Lines = $out }
}

if ($Paths) {
    $files = @($Paths.Split(",", [StringSplitOptions]::RemoveEmptyEntries) |
        ForEach-Object { $_.Trim() -replace '\\', '/' })
} elseif ($Commit) {
    $files = @((Invoke-Native "git" @("-C", $root, "-c", "core.quotepath=off", "diff", "--name-only",
        "--diff-filter=ACMR", "HEAD", $Commit)).Lines)
} else {
    $files = @((Invoke-Native "git" @("-C", $root, "-c", "core.quotepath=off", "diff", "--cached", "--name-only",
        "--diff-filter=ACMR")).Lines)
}
$files = @($files | Where-Object { $_ -and $_ -notmatch '^(fatal|error|warning):' })
$scripts = @($files | Where-Object { $_ -like "game/*.gd" })
$lists = @($files | Where-Object { $_ -match '^tools/(code_rules_[a-z_]+|layers|sublayers|knob_variants)\.txt$' })
$range = if ($Commit) { " (HEAD..$Commit)" } else { "" }
Write-Host ("precommit: {0} files, {1} scripts{2}" -f $files.Count, $scripts.Count, $range)

$rules = Join-Path $root "tools\code_rules.py"
if ($scripts.Count -eq 0 -and $lists.Count -eq 0) {
    Write-Host "[skip] code-rules: no script of game/ and no list of tools/ in the commit"
} else {
    $fast = (Select-String -Path $rules -Pattern '--fast' -SimpleMatch -Quiet) -and $lists.Count -eq 0
    $mode = if ($fast) { "--fast" } else { "full" }
    $step = [Diagnostics.Stopwatch]::StartNew()
    $snapshot = ""
    if ($lists.Count -gt 0 -and -not $Paths) {
        # A list changes every file's ceiling: the full run on the commit's own scripts and lists, not on the shared
        # tree with another's unfinished work (the lead, 23.12, task 112). checkout-index of a temporary index.
        $tree = if ($Commit) { $Commit } else { ((Invoke-Native "git" @("-C", $root, "write-tree")).Lines | Select-Object -Last 1) }
        $snapshot = Join-Path $root (".logs\precommit-" + $PID)
        Remove-Item -Recurse -Force $snapshot -ErrorAction SilentlyContinue
        $index = "$snapshot.index"
        $keep = $env:GIT_INDEX_FILE
        $env:GIT_INDEX_FILE = $index
        & git -C $root read-tree $tree 2>&1 | Out-Null
        $want = @((Invoke-Native "git" @("-C", $root, "-c", "core.quotepath=off", "ls-files", "--", "game", "tools", "docs")).Lines |
            Where-Object { $_ -match '^(tools/|docs/|game/.*\.(gd|tscn|tres|uid|txt|csv|json|cfg|godot)$)' })
        $want | & git -C $root checkout-index --stdin "--prefix=$snapshot/" 2>&1 | Out-Null
        if ($null -eq $keep) { Remove-Item Env:GIT_INDEX_FILE } else { $env:GIT_INDEX_FILE = $keep }
        Remove-Item -Force $index -ErrorAction SilentlyContinue
        $fast = $false
        $mode = "full on the commit's tree"
        $run = Invoke-Native "python" @((Join-Path $snapshot "tools\code_rules.py"), "--root", $snapshot)
        Remove-Item -Recurse -Force $snapshot -ErrorAction SilentlyContinue
    } elseif ($fast) {
        $run = Invoke-Native "python" @($rules, "--root", $root, "--fast", "--paths", ($scripts -join ","))
    } else {
        $run = Invoke-Native "python" @($rules, "--root", $root)
    }
    $last = @($run.Lines | Where-Object { $_ -match '^CODE RULES ' } | Select-Object -Last 1)
    $errors = @($run.Lines | Where-Object { $_ -match '^RULE ERROR ' })
    if (-not $snapshot) {
        # Both runs read the whole shared tree (a class list, the graph): only the errors that name a file of the
        # commit are its own; another's unfinished work is named, not counted (the lead, 23.12, task 112).
        $mine = @($errors | Where-Object { $line = $_
            @($scripts | Where-Object { $line.Contains($_) }).Count -gt 0 })
        foreach ($line in @($errors | Where-Object { $mine -notcontains $_ })) { Write-Host "       not this commit's: $line" }
        $errors = $mine
    }
    $ok = $last.Count -gt 0 -and $errors.Count -eq 0
    foreach ($line in $errors) { Write-Host "       $line" }
    if ($last.Count -eq 0) {
        $run.Lines | Select-Object -Last 15 | ForEach-Object { Write-Host "       $_" }
        Write-Host "       code_rules.py printed no CODE RULES line (exit $($run.Code)): it did not run through"
    }
    $tag = if ($ok) { "ok" } else { "FAIL" }
    Write-Host ("[{0}] code-rules ({1}, {2:N1} s): {3}" -f $tag, $mode, $step.Elapsed.TotalSeconds,
        $(if ($last.Count -gt 0) { $last[0] } else { "no result" }))
    if (-not $ok) { $failed += "code-rules" }
}

if (@($files | Where-Object { $_ -like "tools/*" }).Count -eq 0) {
    Write-Host "[skip] tool-tests: no file of tools/ in the commit"
} else {
    $step = [Diagnostics.Stopwatch]::StartNew()
    $tests = Join-Path $root "tools\tests"
    $run = Invoke-Native "python" @("-I", "-m", "unittest", "discover", "-s", $tests, "-t", $tests, "-p", "test_*.py")
    $summary = @($run.Lines | Where-Object { $_ -match '^(Ran \d+ tests|OK|FAILED)' })
    if ($run.Code -ne 0) {
        $run.Lines | Where-Object { $_ -match '^(FAIL|ERROR):' } | ForEach-Object { Write-Host "       $_" }
        $failed += "tool-tests"
    }
    Write-Host ("[{0}] tool-tests ({1:N1} s): {2}" -f $(if ($run.Code -eq 0) { "ok" } else { "FAIL" }),
        $step.Elapsed.TotalSeconds, ($summary -join "; "))
}

$sec = $clock.Elapsed.TotalSeconds
if ($sec -gt $budget) { Write-Host ("WARN: {0:N1} s, over the {1} s of the hook" -f $sec, $budget) }
if ($failed.Count -gt 0) {
    Write-Host ("PRECOMMIT FAILED: {0} ({1:N1} s)" -f ($failed -join ", "), $sec)
    exit 1
}
Write-Host ("PRECOMMIT OK ({0} files, {1:N1} s)" -f $files.Count, $sec)
exit 0
