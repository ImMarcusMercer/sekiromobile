$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$logDirectory = Join-Path $projectRoot 'docs\isshin\test_logs'
New-Item -ItemType Directory -Force -Path $logDirectory | Out-Null
$godotCommand = (Get-Command godot -ErrorAction Stop).Source
$versionOutput = & $godotCommand --version
$checks = @('boss_move_catalog_smoke', 'boss_move_sequence_smoke', 'boss_move_effects_smoke', 'level_combat_smoke', 'animation_preview_smoke', 'animation_continuity_smoke', 'combat_smoke')
foreach ($check in $checks) {
    Write-Output "Running $check"
    $ErrorActionPreference = 'Continue'
    $result = & $godotCommand --headless --path $projectRoot --script "res://tests/$check.gd" 2>&1 | Out-String
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $log = "Godot: $versionOutput`nCommand: godot --headless --path . --script tests/$check.gd`nExit: $code`n$result"
    Set-Content -LiteralPath (Join-Path $logDirectory "$check.txt") -Value $log -Encoding UTF8
    if ($code -ne 0 -or $result -match '(SCRIPT ERROR:|ERROR:)' -or $result -notmatch 'PASS') {
        throw "Failed $check. Inspect docs/isshin/test_logs/$check.txt (engine errors fail even when the exit code is zero)."
    }
    Write-Output "PASS $check"
}
Write-Output 'PASS: all seven checks; logs include engine version, command, exit and engine output.'
