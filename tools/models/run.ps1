# Task 28: one model's edit - its Blender stage (props, cuts), the injection into the
# untouched original fixed.glb, the emission maps, a render sheet. Nothing outside
# the project: Blender's settings and temp files go to the work folder.
#   powershell -ExecutionPolicy Bypass -File tools\models\run.ps1 <model> [<stage.py or ->] [<focus bone or ->] [-Work <dir>]
# <stage.py> "-": emission only (the original's geometry). The result:
# <work>\<model>\fixed_t28.glb (copy it next to assets\characters\<model>\fixed.glb).
param([string]$Model, [string]$Stage = "-", [string]$Focus = "-", [string]$Work = "")
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$t = $PSScriptRoot
if (-not $Work) { $Work = "$root\.logs\models" }
New-Item -ItemType Directory -Force "$Work\appdata", "$Work\tmp" | Out-Null
$env:APPDATA = "$Work\appdata"; $env:TEMP = "$Work\tmp"; $env:TMP = "$Work\tmp"
$blender = "$root\.tools\blender\blender.exe"
$python = "$root\.venv\Scripts\python.exe"
$src = "$root\assets\characters\$Model\fixed.glb"
$dir = "$Work\$Model"
New-Item -ItemType Directory -Force $dir | Out-Null
if ($Stage -ne "-") {
    cmd /c "`"$blender`" -b --factory-startup -P `"$t\$Stage`" -- `"$src`" `"$dir`" > `"$Work\${Model}_stage.log`" 2>&1"
    "stage exit $LASTEXITCODE"
    Select-String -Path "$Work\${Model}_stage.log" -Pattern "DONE|Error|Traceback|line \d" | ForEach-Object { $_.Line }
    & $python "$t\inject.py" $src $dir "$dir\fixed_geom.glb"
} elseif (Test-Path "$dir\fixed_geom.glb") {
    Remove-Item "$dir\fixed_geom.glb"
}
& $python "$t\emission.py" $Work "$root\assets\characters" $Model
if (Test-Path "$dir\shots") { Remove-Item -Recurse -Force "$dir\shots" }
cmd /c "`"$blender`" -b --factory-startup -P `"$t\render.py`" -- `"$dir\fixed_t28.glb`" `"$dir\shots`" $Focus 9 > `"$Work\${Model}_render.log`" 2>&1"
"render exit $LASTEXITCODE"
& $python -c "from PIL import Image; import glob; fs=sorted(glob.glob(r'$dir\shots\*.jpg')); ims=[Image.open(f) for f in fs]; s=Image.new('RGB',(280*len(ims),380)); [s.paste(im.resize((280,380)),(i*280,0)) for i,im in enumerate(ims)]; s.save(r'$Work\${Model}_sheet.jpg',quality=88); print('sheet', len(ims))"
