# Installs the project's git hooks (task 112, the author's decision 5) in .git/hooks (or core.hooksPath's folder):
#   pre-commit  runs tools\precommit.ps1 on the staged files - a red step stops `git commit`;
#   commit-msg  runs tools\commit_shape.py on the message - a subject over 100 signs stops it.
#
#   powershell -ExecutionPolicy Bypass -File tools\install_hooks.ps1           # install (again: rewrites ours)
#   powershell -ExecutionPolicy Bypass -File tools\install_hooks.ps1 -Remove   # take ours out
#
# A hook that is not ours stays: the script names it and goes on with the other. commit-tree runs no hook - the team
# calls tools\precommit.ps1 -Commit <new commit> itself before update-ref (it checks the commit's shape too).
param([switch]$Remove)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$mark = "# vysotka: tools/precommit.ps1"
$hooks = (& git -C $root rev-parse --git-path hooks).Trim()
if (-not [IO.Path]::IsPathRooted($hooks)) { $hooks = Join-Path $root $hooks }
# Git for Windows runs a hook with its own sh; the lines end in LF, no BOM.
$bodies = [ordered]@{
    "pre-commit" = @(
        "# The code rules of the staged scripts and the tools' tests; written by tools/install_hooks.ps1.",
        'root="$(git rev-parse --show-toplevel)"',
        'exec powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$root/tools/precommit.ps1"'
    )
    "commit-msg" = @(
        "# The message's subject at most 100 signs; written by tools/install_hooks.ps1.",
        'root="$(git rev-parse --show-toplevel)"',
        'exec python "$root/tools/commit_shape.py" --file "$1"'
    )
}
$foreign = 0
foreach ($name in $bodies.Keys) {
    $hook = Join-Path $hooks $name
    $ours = (Test-Path $hook) -and (Select-String -Path $hook -Pattern $mark -SimpleMatch -Quiet)
    if ((Test-Path $hook) -and -not $ours) {
        Write-Host "FAIL: $hook is not ours (no line '$mark'): left as it is"
        $foreign += 1
        continue
    }
    if ($Remove) {
        if ($ours) { Remove-Item -LiteralPath $hook -Force }
        Write-Host ("HOOK {0}: {1}" -f $(if ($ours) { "removed" } else { "none of ours" }), $hook)
        continue
    }
    $text = (@("#!/bin/sh", $mark) + $bodies[$name]) -join "`n"
    New-Item -ItemType Directory -Force -Path $hooks | Out-Null
    [IO.File]::WriteAllText($hook, $text + "`n", (New-Object Text.UTF8Encoding $false))
    Write-Host "HOOK installed: $hook"
}
if ($foreign -gt 0) { exit 1 }
exit 0
