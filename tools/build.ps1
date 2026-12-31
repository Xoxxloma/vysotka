# Builds the Windows release into build\windows\ and proves the build starts.
#
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1 -SkipCheck    # do not run the gate first
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1 -Commit 3dd03ba
#   powershell -ExecutionPolicy Bypass -File tools\build.ps1 -Commit 3dd03ba -Out task-50 -Public -Mac
#
# -Commit builds that commit, not the working folder: the folder all sessions
# share often holds somebody's uncommitted edits. The commit is checked out
# into a temporary git worktree (detached, the branch is not touched), its
# .tools is a junction to this .tools, and this very build.ps1 runs there (a
# commit's own may be older or broken; its check.ps1 is used: the gate on the
# commit unless -SkipCheck), then the export and the start check, and the exe,
# the zip and the logs are copied into this build\, with
# build\commit.txt naming the commit. Then the junction is removed (only the
# link: cmd /c rmdir) and so is the worktree.
#
# The build for people (task 49.P5), from a commit only: -Public is the Windows
# game, -Mac the macOS one; one or both. The export gets the feature "public"
# (Tuning.public_build: no F1 panel and no host's keys, the author's balance from
# game\public\tuning.cfg inside the game, the game's files in the user folder
# %APPDATA%\Vysotka or ~/Library/Application Support/Vysotka). Out:
# build\<Out>-public\vysotka-windows.zip and vysotka-mac.zip, each with
# the notes "how to start" (tools\public\windows.txt, mac.txt), made by
# tools\public_zip.py. Windows: the start check as always, and the game must say
# it is the build for people with the author's values. Mac: the "macOS" preset
# (public by itself; a universal app, arm64 and x86_64, signed ad-hoc by Godot's
# own signer, not notarized); nothing here can start it, so public_zip.py reads
# the zip instead: the .app, the executable's x bit, both halves signed, the .pck.
# Godot exports a universal app only from a project that imports ETC2/ASTC
# textures as well: the worktree's project.godot is told so, never the shared
# folder's (its import would grow for every session).
#
# The import cache: a worktree is new each time, and a first import takes about a
# quarter of an hour (the 3D world's pictures are compressed on the processor).
# So a good -Commit build leaves its import in .tools\import_cache\<win|mac>
# (apart: the mac one holds both formats) and the next one starts from a copy.
# Godot itself is the key: it compares each source's and each .import's md5 with
# the copy's records and imports anew only what differs. -NoImportCache builds
# from nothing and leaves a fresh cache.
#
# Before the export tools\art_gaps.py looks for what the game asks for that its
# game\ does not hold (a model, a clip, a prop left in assets\ only: build
# task-28's fixer) - a gap stops the build with its name. Its python is this
# folder's .venv; with -Commit the outer build checks the commit's worktree
# before the inner build (told -ArtChecked).
#
# Everything stays inside the project folder: Godot runs in self-contained mode
# (.tools\godot\_sc_), so export templates live in .tools\godot\editor_data\ and
# nothing is installed for the whole machine.
# Needs .tools\export_templates_4.7.2.tpz (the official templates archive) on first run.
param(
    [switch]$SkipCheck,
    [int]$SmokeFrames = 300,
    [string]$Commit = "",
    # The folder under build\ the exe goes to. Another name than "windows" leaves
    # the author's build\windows alone (a running game locks its exe): the zip is
    # then build\vysotka-<Out>.zip and the commit is named in build\<Out>\commit.txt.
    # The build for people goes to build\<Out>-public\.
    [string]$Out = "windows",
    # The slice for people from outside (rules 8n.12, 8n.15b): the export gets the
    # feature "slice" (OS.has_feature("slice"): "to be continued" after the first
    # breakthrough, no host keys). Only with -Commit: the preset is changed in the
    # commit's worktree, never in the shared folder. It stops if the strings table
    # (game\text\strings.csv) still holds a [TODO] stub, unless -AllowTodo.
    [switch]$Slice,
    [switch]$AllowTodo,
    # The build for people (task 49.P5, see above): Windows and/or macOS.
    [switch]$Public,
    [switch]$Mac,
    # Import everything anew (see "The import cache" above).
    [switch]$NoImportCache,
    # Set by the outer -Commit build: its worktree's art gaps are checked already.
    [switch]$ArtChecked
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root "game"
$godotDir = Join-Path $root ".tools\godot"
$godot = Join-Path $godotDir "Godot_v4.7.2-stable_win64_console.exe"
# Godot's user:// inside the project (.logs\, gitignored), not %APPDATA%: the author's rule.
# The exported game itself is untouched: it keeps the player's user:// where Godot puts it.
$env:APPDATA = Join-Path $root ".logs\godot_appdata\build"
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
$templateVersion = "4.7.2.stable"
$templatesDir = Join-Path $godotDir "editor_data\export_templates\$templateVersion"
$archive = Join-Path $root ".tools\export_templates_4.7.2.tpz"
$outDir = Join-Path $root "build\$Out"
# The name must match export_path of the "Windows Desktop" preset in game\export_presets.cfg.
$exe = Join-Path $outDir "vysotka.exe"
$zip = Join-Path $root "build\vysotka-$Out.zip"
$needed = @("windows_release_x86_64.exe", "windows_release_x86_64_console.exe", "version.txt")
if ($Mac) { $needed += "macos.zip" }
# The Windows game is built unless only the Mac one is asked for.
$windows = $Public -or -not $Mac
# What the "macOS" preset exports (Godot's zip of the .app, before the notes).
$macZip = Join-Path $root "build\mac\vysotka-mac.zip"
# The line the build for people writes at start (Tuning.load_public()).
$publicLine = '^public build: (\d+) values of res://public/tuning\.cfg, user folder (.+)$'
$publicFolder = "Vysotka"
# What the export makes in build\windows. Nothing else there is touched or
# zipped: the author plays from that folder, and the game keeps its run logs
# (logs\) and settings (tuning.cfg, host.cfg) next to the exe.
$exportExtensions = @(".exe", ".pck", ".dll")
# Writes the files to the pipeline one by one: none for an empty or missing
# folder (a returned empty array would reach the pipeline as one item).
function Get-ExportFiles([string]$dir) {
    if (-not (Test-Path $dir)) { return }
    Get-ChildItem $dir -File | Where-Object { $_.Extension -in $exportExtensions }
}

function Fail([string]$message) {
    Write-Host "BUILD FAILED: $message"
    exit 1
}

# The author's balance next to the exe (task 63, the lead: builds task-58..60 came with no
# tuning.cfg - task-50..55 had one, written by hand at each build - and the author played
# the styles' step 1): the [tuning] section of the commit's game\public\tuning.cfg (the
# balance the build for people reads inside the game, task 49.P5) and a line naming the
# commit. A tuning.cfg the folder holds already is the author's: kept as it is.
function Write-AuthorTuning([string]$dir, [string]$source, [string]$label) {
    $target = Join-Path $dir "tuning.cfg"
    if (Test-Path $target) {
        Write-Host "[ ok ] $target kept as it is (the author's settings)"
        return $true
    }
    if (-not (Test-Path $source)) {
        $script:tuningFailure = "no $source - the author's balance for tuning.cfg next to the exe"
        return $false
    }
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $section = @()
    $inside = $false
    foreach ($line in [IO.File]::ReadAllLines($source, $utf8)) {
        $bare = $line.Trim()
        if ($bare.StartsWith("[")) { $inside = ($bare -eq "[tuning]") }
        if ($inside) { $section += $line }
    }
    if ($section.Count -lt 2) {
        $script:tuningFailure = "$source has no [tuning] values"
        return $false
    }
    $text = @("; tools/build.ps1, commit ${label}: the author's balance - [tuning] of game/public/tuning.cfg") + $section
    [IO.File]::WriteAllText($target, (($text -join "`r`n") + "`r`n"), $utf8)
    Write-Host "[ ok ] $target - the author's balance ($($section.Count - 1) line(s) of [tuning], commit $label)"
    return $true
}

if (-not (Test-Path $godot)) { Fail "Godot binary not found at $godot" }

# A native command's stderr is no error here (git prints its progress there);
# its exit code decides. Gives the output as strings, read as UTF-8 (python's
# -X utf8 lines name the Cyrillic .app).
function Invoke-Native([string]$exe, [string[]]$arguments) {
    $previous = $ErrorActionPreference
    $previousEncoding = [Console]::OutputEncoding
    $ErrorActionPreference = "Continue"
    try {
        [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
        $out = & $exe @arguments 2>&1
    } finally {
        $ErrorActionPreference = $previous
        [Console]::OutputEncoding = $previousEncoding
    }
    # The comma keeps a one-line output an array: unrolled, it would be a string.
    return ,@($out | ForEach-Object { "$_" })
}

# The text of export_presets.cfg with $feature added to the custom_features of
# the preset named $name; $null when there is no such preset or line.
function Add-PresetFeature([string]$text, [string]$name, [string]$feature) {
    $sections = [regex]::Matches($text, '(?ms)^\[preset\.\d+\][ \t]*\r?$.*?(?=^\[|\z)')
    foreach ($section in $sections) {
        if ($section.Value -notmatch ('(?m)^name="' + [regex]::Escape($name) + '"')) { continue }
        $match = [regex]::Match($section.Value, '(?m)^custom_features="([^"]*)"')
        if (-not $match.Success) { return $null }
        $features = @($match.Groups[1].Value -split ',' | Where-Object { $_ -ne '' })
        if ($features -notcontains $feature) { $features += $feature }
        $line = 'custom_features="' + ($features -join ',') + '"'
        $at = $section.Index + $match.Index
        return $text.Substring(0, $at) + $line + $text.Substring($at + $match.Length)
    }
    return $null
}

# The parts of game\.godot that are the import; the rest Godot makes in seconds.
$importParts = @("imported", "editor")

# Copies the import between $from and $to (folders like game\.godot): $true when all of it is there.
function Copy-Import([string]$from, [string]$to) {
    foreach ($part in $importParts) {
        if (-not (Test-Path (Join-Path $from $part))) { return $false }
        $null = & robocopy (Join-Path $from $part) (Join-Path $to $part) /E /MT:16 /NFL /NDL /NJH /NJS /NP
        if ($LASTEXITCODE -ge 8) { return $false }
    }
    return $true
}

# Leaves the import of a good build in $cache, whole or not at all: gathered beside it, then renamed.
# No cache is no failure: the next build is only longer.
function Save-Import([string]$from, [string]$cache) {
    $new = "$cache.new-$PID"
    $old = "$cache.old-$PID"
    try {
        New-Item -ItemType Directory -Force $new | Out-Null
        foreach ($part in $importParts) { Move-Item (Join-Path $from $part) (Join-Path $new $part) }
        if (Test-Path $cache) { Rename-Item $cache (Split-Path -Leaf $old) }
        Rename-Item $new (Split-Path -Leaf $cache)
        Write-Host "[ ok ] the import is kept in $cache"
    } catch {
        Write-Host "[warn] the import is not kept, the next build may be longer: $_"
    }
    foreach ($left in @($new, $old)) { if (Test-Path $left) { Remove-Item -Recurse -Force $left -ErrorAction SilentlyContinue } }
}

# The slice (-Slice): in the worktree $dir, refuses a strings table with [TODO]
# stubs (unless -AllowTodo) and adds the feature "slice" to the Windows preset.
# $true when done; else $false with the reason in $script:sliceFailure.
$script:sliceFailure = ""
function Set-SliceExport([string]$dir) {
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $table = Join-Path $dir "game\text\strings.csv"
    if (-not (Test-Path $table)) {
        $script:sliceFailure = "the slice needs the strings table game\text\strings.csv (task 19), the commit has none"
        return $false
    }
    $todo = @([IO.File]::ReadAllLines($table, $utf8) | Where-Object { $_ -match '\[TODO\]' })
    if ($todo.Count -gt 0) {
        $keys = ($todo | Select-Object -First 5 | ForEach-Object { ($_ -split ',', 2)[0] }) -join ', '
        if (-not $AllowTodo) {
            $script:sliceFailure = "the strings table has $($todo.Count) [TODO] stub(s) ($keys ...): the slice does not go to people with stubs; -AllowTodo builds it anyway"
            return $false
        }
        Write-Host "[warn] slice with $($todo.Count) [TODO] stub(s) ($keys ...), -AllowTodo"
    }
    $presets = Join-Path $dir "game\export_presets.cfg"
    $text = Add-PresetFeature ([IO.File]::ReadAllText($presets, $utf8)) "Windows Desktop" "slice"
    if ($null -eq $text) {
        $script:sliceFailure = "no custom_features line of the Windows Desktop preset in $presets"
        return $false
    }
    [IO.File]::WriteAllText($presets, $text, $utf8)
    Write-Host "[ ok ] slice: the Windows export gets the feature 'slice'"
    return $true
}

# The build for people (-Public, -Mac) in the worktree $dir: the commit must hold
# what it needs (task 49.P5); -Public adds the feature "public" to the Windows
# preset; -Mac needs the "macOS" preset and makes the worktree's project import
# ETC2/ASTC textures. $true when done; else $false with the reason in
# $script:publicFailure.
$script:publicFailure = ""
function Set-PublicExport([string]$dir) {
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $missing = @("game\public\tuning.cfg") | Where-Object { -not (Test-Path (Join-Path $dir $_)) }
    if ($missing) {
        $script:publicFailure = "the build for people needs $($missing -join ', ') (task 49.P5), the commit has none"
        return $false
    }
    $presets = Join-Path $dir "game\export_presets.cfg"
    $text = [IO.File]::ReadAllText($presets, $utf8)
    if ($Public) {
        $text = Add-PresetFeature $text "Windows Desktop" "public"
        if ($null -eq $text) {
            $script:publicFailure = "no custom_features line of the Windows Desktop preset in $presets"
            return $false
        }
        [IO.File]::WriteAllText($presets, $text, $utf8)
        Write-Host "[ ok ] public: the Windows export gets the feature 'public'"
    }
    if ($Mac) {
        if ($text -notmatch '(?m)^name="macOS"') {
            $script:publicFailure = "the commit's game\export_presets.cfg has no macOS preset (task 49.P5)"
            return $false
        }
        $project = Join-Path $dir "game\project.godot"
        $settings = [IO.File]::ReadAllText($project, $utf8)
        $key = "textures/vram_compression/import_etc2_astc"
        if ($settings -match ('(?m)^' + [regex]::Escape($key) + '=')) {
            $settings = [regex]::Replace($settings, ('(?m)^' + [regex]::Escape($key) + '=.*$'), "$key=true")
        } elseif ($settings -match '(?m)^\[rendering\]') {
            $settings = ([regex]'(?m)^\[rendering\][ \t]*\r?$').Replace($settings, "[rendering]`n`n$key=true", 1)
        } else {
            $settings = $settings.TrimEnd("`r", "`n") + "`n`n[rendering]`n`n$key=true`n"
        }
        [IO.File]::WriteAllText($project, $settings, $utf8)
        Write-Host "[ ok ] mac: the worktree's project imports ETC2/ASTC textures too (a universal app needs them)"
    }
    return $true
}

# The art gaps of the project folder $dir (tools\art_gaps.py with this folder's
# .venv): $true when none; else $false with them in $script:gapFailure.
$script:gapFailure = ""
function Test-ArtGaps([string]$dir) {
    $python = Join-Path $root ".venv\Scripts\python.exe"
    $checker = Join-Path $PSScriptRoot "art_gaps.py"
    if (-not (Test-Path $python) -or -not (Test-Path $checker)) {
        $script:gapFailure = "the art gaps check needs $python and $checker"
        return $false
    }
    $lines = Invoke-Native $python @("-X", "utf8", $checker, "--root", $dir)
    $code = $LASTEXITCODE
    $lines | ForEach-Object { Write-Host "       $_" }
    if ($code -ne 0) {
        $gaps = @($lines | Where-Object { $_ -like "GAP *" })
        $script:gapFailure = "art gaps: the game asks for what its game\ does not hold ($($gaps.Count)): " + (($gaps | Select-Object -First 3) -join " | ")
        return $false
    }
    Write-Host "[ ok ] art gaps: none"
    return $true
}

# One zip of the build for people (tools\public_zip.py $kind, this folder's
# .venv): the game $from and the notes tools\public\$kind.txt into $to. $true
# when made and checked; else $false with the reason in $script:zipFailure.
$script:zipFailure = ""
function New-PublicZip([string]$kind, [string]$from, [string]$to) {
    $python = Join-Path $root ".venv\Scripts\python.exe"
    $tool = Join-Path $PSScriptRoot "public_zip.py"
    $notes = Join-Path $PSScriptRoot "public\$kind.txt"
    foreach ($needs in @($python, $tool, $notes, $from)) {
        if (-not (Test-Path $needs)) {
            $script:zipFailure = "the $kind zip for people needs $needs"
            return $false
        }
    }
    $lines = Invoke-Native $python @("-X", "utf8", $tool, $kind, "--game", $from, "--notes", $notes, "--out", $to)
    $code = $LASTEXITCODE
    $lines | ForEach-Object { Write-Host "       $_" }
    if ($code -ne 0) {
        $script:zipFailure = "the $kind zip for people: " + (($lines | Where-Object { $_ -like "FAIL*" }) -join " | ")
        return $false
    }
    return $true
}

if ($Slice -and -not $Commit) { Fail "-Slice builds a commit only: add -Commit <hash> (the preset is changed in its worktree, not in the shared folder)" }
if (($Public -or $Mac) -and -not $Commit -and -not $ArtChecked) {
    Fail "-Public and -Mac build a commit only: add -Commit <hash> (the presets and the project are changed in its worktree, not in the shared folder)"
}

# 0. A commit: built in a worktree of its own, see the top of the file.
if ($Commit) {
    $resolved = Invoke-Native "git" @("-C", $root, "rev-parse", "--verify", "--quiet", "$Commit^{commit}")
    if ($LASTEXITCODE -ne 0 -or $resolved.Count -eq 0) { Fail "'$Commit' is no commit of this repository" }
    $hash = $resolved[0].Trim()
    $short = $hash.Substring(0, 7)
    # Inside the project (.build_work\, gitignored): the author's rule, nothing is written outside it.
    $work = Join-Path $root (".build_work\vysotka-build-{0}-{1}" -f $short, $PID)
    New-Item -ItemType Directory -Force (Split-Path -Parent $work) | Out-Null
    $link = Join-Path $work ".tools"
    $buildRoot = Join-Path $root "build"
    $publicDir = Join-Path $buildRoot "$Out-public"
    $failure = ""
    Write-Host "[ .. ] building commit $short in $work"
    $added = Invoke-Native "git" @("-C", $root, "worktree", "add", "--detach", $work, $hash)
    if ($LASTEXITCODE -ne 0) {
        $added | Select-Object -Last 10 | ForEach-Object { Write-Host "       $_" }
        Fail "git worktree add failed"
    }
    try {
        # Git LFS: a file left as a pointer would be exported as text.
        $lfs = Invoke-Native "git" @("-C", $work, "lfs", "ls-files")
        $pointers = @($lfs | Where-Object { $_ -match '^\S+ - ' })
        $innerScript = Join-Path $work "tools\build.ps1"
        if ($LASTEXITCODE -ne 0) {
            $failure = "git lfs ls-files failed in the worktree"
        } elseif ($pointers.Count -gt 0) {
            $failure = "$($pointers.Count) Git LFS file(s) of $short are not here, only their pointers (run 'git lfs pull'): $($pointers[0])"
        } elseif ($Slice -and -not (Set-SliceExport $work)) {
            $failure = $script:sliceFailure
        } elseif (($Public -or $Mac) -and -not (Set-PublicExport $work)) {
            $failure = $script:publicFailure
        } elseif (-not (Test-ArtGaps $work)) {
            $failure = $script:gapFailure
        } else {
            New-Item -ItemType Directory -Force (Split-Path -Parent $innerScript) | Out-Null
            Copy-Item $PSCommandPath $innerScript -Force
            New-Item -ItemType Junction -Path $link -Target (Join-Path $root ".tools") | Out-Null
            $importCache = Join-Path $root (".tools\import_cache\" + $(if ($Mac) { "mac" } else { "win" }))
            $workImport = Join-Path $work "game\.godot"
            if (-not $NoImportCache -and (Test-Path $importCache)) {
                if (Copy-Import $importCache $workImport) {
                    Write-Host "[ ok ] the import starts from $importCache"
                } else {
                    if (Test-Path $workImport) { Remove-Item -Recurse -Force $workImport }
                    Write-Host "[warn] $importCache is not whole: everything is imported anew"
                }
            }
            $inner = @("-ExecutionPolicy", "Bypass", "-File", $innerScript, "-SmokeFrames", "$SmokeFrames", "-ArtChecked")
            if ($SkipCheck) { $inner += "-SkipCheck" }
            if ($Public) { $inner += "-Public" }
            if ($Mac) { $inner += "-Mac" }
            & powershell @inner
            $innerCode = $LASTEXITCODE
            if ($innerCode -eq 0) { Save-Import $workImport $importCache }
            New-Item -ItemType Directory -Force $buildRoot | Out-Null
            # The logs come along either way: a failed build is read from them.
            Get-ChildItem (Join-Path $work "build") -Filter "*.log" -ErrorAction SilentlyContinue |
                ForEach-Object { Copy-Item $_.FullName (Join-Path $buildRoot $_.Name) -Force }
            if ($innerCode -ne 0) {
                $failure = "the build of commit $short failed (its logs are in $buildRoot)"
            } elseif ($Public -or $Mac) {
                # The zips for people, from what the worktree's export made.
                New-Item -ItemType Directory -Force $publicDir | Out-Null
                Get-ChildItem $publicDir -Filter "vysotka-*.zip" | ForEach-Object { Remove-Item $_.FullName -Force }
                if ($Public -and -not (New-PublicZip "windows" (Join-Path $work "build\windows\vysotka.exe") (Join-Path $publicDir "vysotka-windows.zip"))) {
                    $failure = $script:zipFailure
                } elseif ($Mac -and -not (New-PublicZip "mac" (Join-Path $work "build\mac\vysotka-mac.zip") (Join-Path $publicDir "vysotka-mac.zip"))) {
                    $failure = $script:zipFailure
                } else {
                    Set-Content -Path (Join-Path $publicDir "commit.txt") -Value $hash -Encoding Ascii
                }
            } else {
                try {
                    # Only what the export made: build\windows also holds the author's
                    # run logs (logs\) and settings (tuning.cfg, host.cfg), kept as they are.
                    New-Item -ItemType Directory -Force $outDir | Out-Null
                    Get-ExportFiles $outDir | ForEach-Object { Remove-Item $_.FullName -Force }
                    Get-ExportFiles (Join-Path $work "build\windows") |
                        ForEach-Object { Copy-Item $_.FullName (Join-Path $outDir $_.Name) -Force }
                    Copy-Item (Join-Path $work "build\vysotka-windows.zip") $zip -Force
                    $commitFile = if ($Out -eq "windows") { Join-Path $buildRoot "commit.txt" } else { Join-Path $outDir "commit.txt" }
                    Set-Content -Path $commitFile -Value $hash -Encoding Ascii
                    if (-not (Write-AuthorTuning $outDir (Join-Path $work "game\public\tuning.cfg") $short)) { $failure = $script:tuningFailure }
                } catch {
                    $failure = "could not copy the build of $short into $buildRoot (is the game running?): $_"
                }
            }
        }
    } finally {
        # Only the link: a recursive delete through a junction empties the real .tools.
        if (Test-Path $link) { & cmd /c rmdir "$link" | Out-Null }
        if (Test-Path $link) {
            Write-Host "       the link $link is still there: the worktree is kept. Remove the link with 'cmd /c rmdir', then 'git worktree remove --force $work'."
        } else {
            $null = Invoke-Native "git" @("-C", $root, "worktree", "remove", "--force", $work)
            $null = Invoke-Native "git" @("-C", $root, "worktree", "prune")
        }
    }
    if ($failure) { Fail $failure }
    Write-Host ""
    if ($Public -or $Mac) {
        Write-Host "BUILD OK: $publicDir (commit $short)"
    } else {
        Write-Host "BUILD OK: $exe (commit $short)"
    }
    exit 0
}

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

# 2b. What the game asks for and its game\ lacks: no build with a gap.
if (-not $ArtChecked -and -not (Test-ArtGaps $root)) { Fail $script:gapFailure }

if ($windows) {
    # 3. Export. Only the files of the last export go: the author's logs and settings stay.
    New-Item -ItemType Directory -Force $outDir | Out-Null
    Get-ExportFiles $outDir | ForEach-Object { Remove-Item $_.FullName -Force }
    $exportLog = Join-Path $root "build\export.log"
    # Its stderr is no error: under "Stop" the first warning line on it (an FBX
    # import's "rest pose" warning, since the hologram's Exo Red, ac3c758) ended
    # the script mid-import. The exit code decides.
    $ErrorActionPreference = "Continue"
    & $godot --headless --path $game --export-release "Windows Desktop" $exe *> $exportLog
    $exportCode = $LASTEXITCODE
    $ErrorActionPreference = "Stop"
    if ($exportCode -ne 0) {
        Get-Content $exportLog | Select-Object -Last 30 | ForEach-Object { Write-Host "       $_" }
        Fail "export exited with code $exportCode (log: $exportLog)"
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
    # The build for people says so at start: the author's values taken, the user folder its own.
    if ($Public) {
        $said = @(Get-Content $runLog | Where-Object { $_ -match $publicLine })
        if ($said.Count -eq 0) { Fail "the build for people never said 'public build:' - no feature 'public' in its export? (log: $runLog)" }
        $null = $said[0] -match $publicLine
        if ([int]$Matches[1] -lt 1) { Fail "the build for people took no values of res://public/tuning.cfg - is game\public\*.cfg in the export? (log: $runLog)" }
        if ($Matches[2] -ne $publicFolder) { Fail "the build for people writes to the user folder '$($Matches[2])', not '$publicFolder' (log: $runLog)" }
        Write-Host "[ ok ] the build for people: $($said[0])"
    } else {
        # 5. Archive for sharing (the build for people is zipped by the outer build, with its notes).
        if (Test-Path $zip) { Remove-Item $zip }
        # A fresh .exe stays locked for a few seconds (antivirus scan, process teardown): retry.
        $zipped = $false
        for ($attempt = 1; $attempt -le 15 -and -not $zipped; $attempt++) {
            try {
                # The files of the export only: the author's logs and settings are no part of the game.
                $files = @(Get-ExportFiles $outDir | ForEach-Object { $_.FullName })
                if ($files.Count -eq 0) { Fail "nothing of the export to archive in $outDir" }
                Compress-Archive -LiteralPath $files -DestinationPath $zip -ErrorAction Stop
                $zipped = $true
            } catch {
                if (Test-Path $zip) { Remove-Item $zip -ErrorAction SilentlyContinue }
                Start-Sleep -Seconds 2
            }
        }
        if (-not $zipped) { Fail "could not archive $outDir into $zip (files stayed locked)" }
        Write-Host ("[ ok ] {0} ({1:N1} MB)" -f $zip, ((Get-Item $zip).Length / 1MB))
        $head = (Invoke-Native "git" @("-C", $root, "rev-parse", "--short=7", "HEAD")) | Select-Object -First 1
        $label = if ($head) { "$($head.Trim()) (the tree as it is)" } else { "(the tree as it is)" }
        if (-not (Write-AuthorTuning $outDir (Join-Path $root "game\public\tuning.cfg") $label)) { Fail $script:tuningFailure }
    }
}

# 6. The macOS app (the build for people): Godot's zip of the .app, signed ad-hoc.
# Nothing here runs it: the outer build's public_zip.py reads the zip instead.
if ($Mac) {
    New-Item -ItemType Directory -Force (Split-Path -Parent $macZip) | Out-Null
    if (Test-Path $macZip) { Remove-Item $macZip }
    $macLog = Join-Path $root "build\export-mac.log"
    $ErrorActionPreference = "Continue"
    & $godot --headless --path $game --export-release "macOS" $macZip *> $macLog
    $macCode = $LASTEXITCODE
    $ErrorActionPreference = "Stop"
    if ($macCode -ne 0 -or -not (Test-Path $macZip)) {
        Get-Content $macLog | Select-Object -Last 30 | ForEach-Object { Write-Host "       $_" }
        Fail "the macOS export exited with code $macCode, zip there: $(Test-Path $macZip) (log: $macLog)"
    }
    Write-Host ("[ ok ] exported {0} ({1:N1} MB)" -f $macZip, ((Get-Item $macZip).Length / 1MB))
}
Write-Host ""
Write-Host $(if ($windows) { "BUILD OK: $exe" } else { "BUILD OK: $macZip" })
exit 0
