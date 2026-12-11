# Opens the team of Claude Code sessions of this project, one Windows Terminal tab each.
#
#   powershell -ExecutionPolicy Bypass -File tools\team.ps1 -New        # first time: fresh sessions with their role briefs
#   powershell -ExecutionPolicy Bypass -File tools\team.ps1             # later: resume the same named sessions, context kept
#   powershell -ExecutionPolicy Bypass -File tools\team.ps1 -WithLead   # the lead too (rename the lead session to "lead" once: /rename lead)
#   powershell -ExecutionPolicy Bypass -File tools\team.ps1 -Roles critic,game-qa-setup
#   powershell -ExecutionPolicy Bypass -File tools\team.ps1 -PermissionMode acceptEdits
#
# A role is a file .claude\roles\<name>.md; the session gets it appended to Claude Code's own system
# prompt (--append-system-prompt-file), so the default prompt and CLAUDE.md stay. The session name is
# the role name: that is how the sessions address each other with SendMessage.
# Close the old sessions with the same names before -New, or two sessions will answer to one name.
param(
    [switch]$New,
    [switch]$WithLead,
    [string[]]$Roles = @("game-developer", "game-developer-3", "game-qa-setup", "critic", "scriptwriter"),
    # The same mode for every session, so messages between them are not held for approval.
    [string]$PermissionMode = "",
    # Print the commands, open nothing.
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (-not (Get-Command wt -ErrorAction SilentlyContinue)) {
    Write-Host "Windows Terminal (wt) not found"
    exit 2
}
if ($WithLead) { $Roles = @("lead") + $Roles }

foreach ($role in $Roles) {
    $brief = Join-Path $root ".claude\roles\$role.md"
    if (-not (Test-Path $brief)) {
        Write-Host "no role file $brief, skipped"
        continue
    }
    $mode = ""
    if ($PermissionMode) { $mode = " --permission-mode $PermissionMode" }
    if ($New) {
        # The first message lives in a UTF-8 file: Windows PowerShell 5.1 reads this script as ANSI.
        $helloFile = Join-Path $root ".claude\roles\_hello.md"
        if ($role -eq "lead") { $helloFile = Join-Path $root ".claude\roles\_hello_lead.md" }
        $hello = (Get-Content -Raw -Encoding UTF8 $helloFile).Trim().Replace("{role}", $role)
        $cmd = "claude -n $role$mode --append-system-prompt-file '.claude\roles\$role.md' '$hello'"
    } else {
        $cmd = "claude -r $role$mode"
    }
    # Encoded, so quotes and Cyrillic survive the trip through wt and powershell.
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))
    Write-Host ("{0}: {1}" -f $role, $cmd)
    if ($DryRun) { continue }
    wt -w 0 new-tab --title $role -d $root powershell -NoExit -EncodedCommand $encoded
    Start-Sleep -Milliseconds 700
}
