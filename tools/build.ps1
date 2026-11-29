# Builds the Windows release into build\windows\ and proves the build starts.
#
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1 -SkipCheck    # do not run the gate first
#
# Everything stays inside the project folder: Godot runs in self-contained mode
# (.tools\godot\_sc_), so export templates live in .tools\godot\editor_data\ and
# nothing is installed for the whole machine.
# Needs .tools\export_templates_4.7.2.tpz (the official templates archive) on first run.
param(
    [switch]$SkipCheck,
    [int]$SmokeFrames = 300
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root "game"
$godotDir = Join-Path $root ".tools\godot"
$godot = Join-Path $godotDir "Godot_v4.7.2-stable_win64_console.exe"
$templateVersion = "4.7.2.stable"
$templatesDir = Join-Path $godotDir "editor_data\export_templates\$templateVersion"
$archive = Join-Path $root ".tools\export_templates_4.7.2.tpz"
$outDir = Join-Path $root "build\windows"
# The name must match export_path of the "Windows Desktop" preset in game\export_presets.cfg.
$exe = Join-Path $outDir "vysotka.exe"
$zip = Join-Path $root "build\vysotka-windows.zip"
$needed = @("windows_release_x86_64.exe", "windows_release_x86_64_console.exe", "version.txt")

function Fail([string]$message) {
    Write-Host "BUILD FAILED: $message"
    exit 1
}

if (-not (Test-Path $godot)) { Fail "Godot binary not found at $godot" }

# 1. The gate first: a red tree is not built.
if (-not $SkipCheck) {
    & powershell -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "check.ps1")
    if ($LASTEXITCODE -ne 0) { Fail "tools\check.ps1 is red" }
}

# 2. Self-contained mode and export templates.
$marker = Join-Path $godotDir "_sc_"
if (-not (Test-Path $marker)) { New-Item -ItemType File $marker | Out-Null }
$missing = $needed | Where-Object { -not (Test-Path (Join-Path $templatesDir $_)) }
if ($missing) {
    if (-not (Test-Path $archive)) {
        Fail "export templates are missing and $archive does not exist. Download Godot_v4.7.2-stable_export_templates.tpz from the Godot releases page and save it there."
    }
    New-Item -ItemType Directory -Force $templatesDir | Out-Null
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $opened = [IO.Compression.ZipFile]::OpenRead($archive)
    try {
        foreach ($name in $needed) {
            $entry = $opened.Entries | Where-Object { $_.FullName -eq "templates/$name" }
            if (-not $entry) { Fail "the templates archive has no templates/$name" }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, (Join-Path $templatesDir $name), $true)
        }
    } finally {
        $opened.Dispose()
    }
    Write-Host "[ ok ] export templates unpacked to $templatesDir"
}
$version = (Get-Content (Join-Path $templatesDir "version.txt") -TotalCount 1).Trim()
if ($version -ne $templateVersion) { Fail "templates are version '$version', the editor needs '$templateVersion'" }

# 3. Export.
if (Test-Path $outDir) { Remove-Item -Recurse -Force $outDir }
New-Item -ItemType Directory -Force $outDir | Out-Null
$exportLog = Join-Path $root "build\export.log"
& $godot --headless --path $game --export-release "Windows Desktop" $exe *> $exportLog
if ($LASTEXITCODE -ne 0) {
    Get-Content $exportLog | Select-Object -Last 30 | ForEach-Object { Write-Host "       $_" }
    Fail "export exited with code $LASTEXITCODE (log: $exportLog)"
}
if (-not (Test-Path $exe)) { Fail "export reported success but $exe does not exist (log: $exportLog)" }
Write-Host ("[ ok ] exported {0} ({1:N1} MB)" -f $exe, ((Get-Item $exe).Length / 1MB))

# 4. Smoke-run the exported game itself: it must live for $SmokeFrames frames without errors.
$runLog = Join-Path $root "build\smoke.log"
if (Test-Path $runLog) { Remove-Item $runLog }
$proc = Start-Process -FilePath $exe -PassThru -NoNewWindow `
    -ArgumentList @("--headless", "--fixed-fps", "60", "--quit-after", "$SmokeFrames", "--log-file", "`"$runLog`"")
$null = $proc.Handle
if (-not $proc.WaitForExit(120000)) {
    try { $proc.Kill() } catch {}
    Fail "the exported game did not exit within 120 s"
}
if ($proc.ExitCode -ne 0) { Fail "the exported game exited with code $($proc.ExitCode) (log: $runLog)" }
if (-not (Test-Path $runLog)) { Fail "the exported game wrote no log at $runLog" }
$bad = @(Get-Content $runLog | Where-Object { $_ -match 'SCRIPT ERROR|^\s*ERROR:' })
if ($bad.Count -gt 0) {
    $bad | Select-Object -First 20 | ForEach-Object { Write-Host "       $_" }
    Fail "the exported game logged $($bad.Count) error line(s) (log: $runLog)"
}
# Proof that the game itself started, not only the engine.
if (-not (Get-Content $runLog | Where-Object { $_ -match '^run started: seed=\d+' })) {
    Fail "the exported game never started a run: no 'run started: seed=' line (log: $runLog)"
}
Write-Host "[ ok ] the exported game started a run and ran $SmokeFrames frames without errors"

# 5. Archive for sharing.
if (Test-Path $zip) { Remove-Item $zip }
# A fresh .exe stays locked for a few seconds (antivirus scan, process teardown): retry.
$zipped = $false
for ($attempt = 1; $attempt -le 15 -and -not $zipped; $attempt++) {
    try {
        Compress-Archive -Path (Join-Path $outDir "*") -DestinationPath $zip -ErrorAction Stop
        $zipped = $true
    } catch {
        if (Test-Path $zip) { Remove-Item $zip -ErrorAction SilentlyContinue }
        Start-Sleep -Seconds 2
    }
}
if (-not $zipped) { Fail "could not archive $outDir into $zip (files stayed locked)" }
Write-Host ("[ ok ] {0} ({1:N1} MB)" -f $zip, ((Get-Item $zip).Length / 1MB))
Write-Host ""
Write-Host "BUILD OK: $exe"
exit 0
