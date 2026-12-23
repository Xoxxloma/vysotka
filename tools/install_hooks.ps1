# Installs the project's git hook before a commit (task 112, the author's decision 5): .git/hooks/pre-commit (or
# core.hooksPath's folder) runs tools\precommit.ps1 on the staged files; a red step stops `git commit`.
#
#   powershell -ExecutionPolicy Bypass -File tools\install_hooks.ps1           # install (again: rewrites ours)
#   powershell -ExecutionPolicy Bypass -File tools\install_hooks.ps1 -Remove   # take ours out
#
# A pre-commit hook that is not ours stays: the script stops and names it. commit-tree runs no hook - the team calls
# tools\precommit.ps1 -Commit <new commit> itself before update-ref.
param([switch]$Remove)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$mark = "# vysotka: tools/precommit.ps1"
$hooks = (& git -C $root rev-parse --git-path hooks).Trim()
if (-not [IO.Path]::IsPathRooted($hooks)) { $hooks = Join-Path $root $hooks }
$hook = Join-Path $hooks "pre-commit"
$ours = (Test-Path $hook) -and (Select-String -Path $hook -Pattern $mark -SimpleMatch -Quiet)
if ((Test-Path $hook) -and -not $ours) {
    Write-Host "FAIL: $hook is not ours (no line '$mark'): left as it is"
    exit 1
}
if ($Remove) {
    if ($ours) { Remove-Item -LiteralPath $hook -Force }
    Write-Host ("HOOK {0}: {1}" -f $(if ($ours) { "removed" } else { "none of ours" }), $hook)
    exit 0
}
# Git for Windows runs a hook with its own sh; the lines end in LF, no BOM.
$text = @(
    "#!/bin/sh",
    $mark,
    "# The code rules of the staged scripts and the tools' tests; written by tools/install_hooks.ps1.",
    'root="$(git rev-parse --show-toplevel)"',
    'exec powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$root/tools/precommit.ps1"'
) -join "`n"
New-Item -ItemType Directory -Force -Path $hooks | Out-Null
[IO.File]::WriteAllText($hook, $text + "`n", (New-Object Text.UTF8Encoding $false))
Write-Host "HOOK installed: $hook"
exit 0
