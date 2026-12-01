$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$stage = Join-Path $projectRoot 'asset_staging'
$pidFile = Join-Path $stage 'blender-service.pid'
if (-not (Test-Path -LiteralPath $pidFile)) { Write-Output 'No owned Blender service receipt.'; exit 0 }
$serviceId = [int](Get-Content -LiteralPath $pidFile)
$process = Get-CimInstance Win32_Process -Filter "ProcessId=$serviceId"
if (-not $process -or $process.Name -ne 'blender.exe' -or $process.CommandLine -notmatch 'blender_service.py') { Write-Output 'Owned service is absent; no other Blender process was stopped.'; exit 0 }
New-Item -ItemType File -Force -Path (Join-Path $stage 'stop_blender_service') | Out-Null
Write-Output 'Requested graceful stop of the disposable pipeline service.'
