param([string]$Blender = 'C:\Program Files\Blender Foundation\Blender 4.2\blender.exe')
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$stage = Join-Path $projectRoot 'asset_staging'
New-Item -ItemType Directory -Force -Path $stage | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $projectRoot 'builds/validation') | Out-Null
if (-not (Test-Path -LiteralPath $Blender)) { throw "Blender not found: $Blender" }
$listener = Get-NetTCPConnection -LocalPort 9876 -State Listen -ErrorAction SilentlyContinue
if ($listener) { Write-Output 'A Blender listener already owns port 9876. It was not replaced.'; exit 0 }
$marker = Join-Path $stage 'stop_blender_service'
if (Test-Path -LiteralPath $marker) { Remove-Item -LiteralPath $marker }
$taskScript = Join-Path $PSScriptRoot 'blender_service.py'
$process = Start-Process -FilePath $Blender -ArgumentList @('--factory-startup','--disable-autoexec','--python',('"'+$taskScript+'"')) -WindowStyle Hidden -PassThru -WorkingDirectory $projectRoot -RedirectStandardOutput (Join-Path $projectRoot 'builds/validation/3d-blender-service.log') -RedirectStandardError (Join-Path $projectRoot 'builds/validation/3d-blender-service-error.log')
Set-Content -LiteralPath (Join-Path $stage 'blender-service.pid') -Value $process.Id
Write-Output "Started disposable Blender PID $($process.Id), loopback 127.0.0.1:9876. No private .blend was loaded."
