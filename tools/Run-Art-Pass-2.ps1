param([string]$Godot = 'C:\Users\USER\AppData\Local\Godot\4.7.2\Godot_v4.7.2-stable_win64.exe')
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path -LiteralPath $Godot)) { throw "Godot not found: $Godot" }
# Explicit interactive review session; no preference/save migration or export.
Start-Process -FilePath $Godot -ArgumentList @('--path',('"'+$projectRoot+'"'),'--','--map-art-pass2') -WorkingDirectory $projectRoot
