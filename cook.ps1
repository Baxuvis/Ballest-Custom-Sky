# Custom Sky - one-step build: creates the material in UE 5.8, then cooks it into .\assets\.
#
# Usage (from this folder):
#   powershell -ExecutionPolicy Bypass -File cook.ps1
#   powershell -ExecutionPolicy Bypass -File cook.ps1 -Engine "D:\Your\UE_5.8"
#
# What it does:
#   1. Runs content\make_assets.py in UnrealEditor-Cmd -> content\Content\Mods\custom_sky\M_Sky_Panorama.uasset
#   2. Runs ballest-plugin-manager\tools\make_mod_container.py -> assets\custom_sky_bNNNN-Windows.utoc / .ucas / .pak
# Only needed when the MATERIAL changes. Sky PNG/JPG images do not need a rebuild.
param(
    [string]$Engine = ""
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Definition
$project = Join-Path $root "content\custom_sky.uproject"
$script = Join-Path $root "content\make_assets.py"
$assets = Join-Path $root "assets"
$workspace = Split-Path -Parent $root
$modTool = Join-Path $workspace "ballest-plugin-manager\tools\make_mod_container.py"

# --- find UE 5.8 -------------------------------------------------------------------------------------------------
if (-not $Engine) {
    $builds = Get-ItemProperty "HKCU:\Software\Epic Games\Unreal Engine\Builds" -ErrorAction SilentlyContinue
    if ($builds -and $builds.'5.8') { $Engine = $builds.'5.8'.TrimEnd('\') }
}
$candidates = @(
    $Engine,
    "A:\Program Files (x86)\Epic Games\UE_5.8",
    "C:\Program Files\Epic Games\UE_5.8"
) | Where-Object { $_ }
$found = $null
foreach ($c in $candidates) {
    if (Test-Path (Join-Path $c "Engine\Binaries\Win64\UnrealEditor-Cmd.exe")) { $found = $c; break }
}
if (-not $found) {
    throw "UE 5.8 not found. Pass its folder: powershell -ExecutionPolicy Bypass -File cook.ps1 -Engine ""D:\path\to\UE_5.8"""
}
$Engine = $found
$editor = Join-Path $Engine "Engine\Binaries\Win64\UnrealEditor-Cmd.exe"

Write-Host ""
Write-Host "=== Custom Sky build ==="
Write-Host "UE 5.8 : $Engine"
Write-Host "Project: $project"
Write-Host "Output : $assets"
Write-Host ""

# --- 1. material asset ----------------------------------------------------------------------------------------------
Write-Host "[1/2] Creating /Game/Mods/custom_sky/M_Sky_Panorama in UE..."
& $editor $project "-run=pythonscript" "-script=$script" "-unattended" "-nop4" "-nosplash"
if ($LASTEXITCODE -ne 0) { throw "UnrealEditor-Cmd failed while creating the material (exit $LASTEXITCODE)" }
$mat = Join-Path $root "content\Content\Mods\custom_sky\M_Sky_Panorama.uasset"
if (-not (Test-Path $mat)) { throw "Material was not created: $mat" }
Write-Host "      OK: $mat"

# --- 2. cook + package into assets\ ---------------------------------------------------------------------------------
Write-Host "[2/2] Cooking and packaging into assets\ (takes about 1-2 minutes)..."
New-Item -ItemType Directory -Force $assets | Out-Null
& python $modTool $project $assets --engine $Engine
if ($LASTEXITCODE -ne 0) { throw "make_mod_container.py failed (exit $LASTEXITCODE)" }

Write-Host ""
Write-Host "=== Done ==="
Get-ChildItem $assets -Filter "custom_sky_b*-Windows.*" | ForEach-Object {
    Write-Host ("  {0}  ({1:N0} bytes)" -f $_.Name, $_.Length)
}
Write-Host ""
Write-Host "Next: copy the plugin folder (info.toml, main.as, models\, assets\, skies\) into:"
Write-Host "  ...\Ballest\Binaries\Win64\plugins\custom-sky\"
Write-Host ""
