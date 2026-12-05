param(
    [string]$GodotPath = "$env:LOCALAPPDATA\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe",
    [string]$JavaSdk = 'C:\Program Files\Java\jdk-23',
    [string]$AndroidSdk = "$env:LOCALAPPDATA\Android\Sdk"
)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$output = Join-Path $projectRoot 'builds\android'
$apk = Join-Path $output 'MortalBlade-BossTest.apk'
$pending = Join-Path $output 'MortalBlade-BossTest.pending.apk'
$settings = Join-Path $env:APPDATA 'Godot\editor_settings-4.7.tres'
$settingsText = [IO.File]::ReadAllText($settings)
$debugKey = [regex]::Match($settingsText,'(?m)^export/android/debug_keystore = "([^"]+)"').Groups[1].Value
if (-not $debugKey -or -not (Test-Path -LiteralPath $debugKey)) { throw 'Existing configured Godot debug keystore is required; refusing to generate a different key.' }
$preset = [regex]::Match([IO.File]::ReadAllText((Join-Path $projectRoot 'export_presets.cfg')),'(?s)\[preset\.1\].*?(?=\[preset\.2\])').Value
$version = [regex]::Match($preset,'(?m)^version/name="([^"]+)"').Groups[1].Value
$code = [int][regex]::Match($preset,'(?m)^version/code=(\d+)').Groups[1].Value
$package = [regex]::Match($preset,'(?m)^package/unique_name="([^"]+)"').Groups[1].Value
if ($package -ne 'org.sekiromobile.bosstest' -or $preset -notmatch 'custom_features="boss_asset_testing"') { throw 'Unexpected Test preset identity/features.' }
$buildTools = Get-ChildItem -LiteralPath (Join-Path $AndroidSdk 'build-tools') -Directory | Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } | Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
$signer = Join-Path $buildTools.FullName 'apksigner.bat'
$aapt = Join-Path $buildTools.FullName 'aapt.exe'
$align = Join-Path $buildTools.FullName 'zipalign.exe'
$savedJava = $env:JAVA_HOME
try {
    $env:JAVA_HOME = $JavaSdk
    if (Test-Path -LiteralPath $apk) {
        & $signer verify --print-certs $apk *> (Join-Path $output 'boss-test-previous-certificate.txt')
        if ($LASTEXITCODE -ne 0) { throw 'Previous Test APK signature is invalid.' }
    }
    $privateLog = Join-Path (Split-Path -Parent $debugKey) 'last-mortal-blade-test-export.log'
    $ErrorActionPreference = 'Continue'
    & $GodotPath --headless --path $projectRoot --export-debug 'Android Boss Test' $pending --quit *> $privateLog
    $exportExit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $log = [IO.File]::ReadAllText($privateLog)
    foreach ($match in [regex]::Matches($settingsText,'(?m)^export/android/\w*pass\w* = "([^"]+)"')) { $log = $log.Replace($match.Groups[1].Value,'[REDACTED]') }
    $log = [regex]::Replace($log,'(?im)^.*(?:ks-pass|key-pass|password|keystore_pass).*$','[SIGNING ARGUMENTS REDACTED]')
    [IO.File]::WriteAllText((Join-Path $output 'boss-test-export.log'),$log)
    if ($exportExit -ne 0 -or -not (Test-Path -LiteralPath $pending) -or $log -match 'SCRIPT ERROR:|ERROR: Project export|Cannot export project') { throw 'Test export failed; previous APK retained. See redacted export log.' }
    & $signer verify --verbose --print-certs $pending *> (Join-Path $output 'boss-test-signature.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Test APK signature verification failed.' }
    & $aapt dump badging $pending *> (Join-Path $output 'boss-test-package.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Test APK manifest verification failed.' }
    & $align -c -P 16 -v 4 $pending *> (Join-Path $output 'boss-test-alignment.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Test APK alignment verification failed.' }
    if (Test-Path -LiteralPath $apk) {
        $pattern = 'certificate SHA-256 digest:\s*([a-f0-9]{64})'
        $before = [regex]::Match([IO.File]::ReadAllText((Join-Path $output 'boss-test-previous-certificate.txt')),$pattern).Groups[1].Value
        $after = [regex]::Match([IO.File]::ReadAllText((Join-Path $output 'boss-test-signature.txt')),$pattern).Groups[1].Value
        if (-not $before -or $before -ne $after) { throw 'Test signing identity changed; previous APK retained.' }
        $backup = Join-Path $output ("MortalBlade-BossTest-before-"+$version+'.apk')
        if (Test-Path -LiteralPath $backup) { $backup = Join-Path $output ('MortalBlade-BossTest-before-'+$version+'-'+[DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss')+'.apk') }
        Move-Item -LiteralPath $apk -Destination $backup
        if (Test-Path -LiteralPath ($apk+'.idsig')) { Move-Item -LiteralPath ($apk+'.idsig') -Destination ($backup+'.idsig') }
    }
    Move-Item -LiteralPath $pending -Destination $apk
    if (Test-Path -LiteralPath ($pending+'.idsig')) { Move-Item -LiteralPath ($pending+'.idsig') -Destination ($apk+'.idsig') }
    $hash = (Get-FileHash -LiteralPath $apk -Algorithm SHA256).Hash.ToLowerInvariant()
    Set-Content -LiteralPath ($apk+'.sha256') -Encoding ascii -Value "$hash  MortalBlade-BossTest.apk"
    $contract = [regex]::Match([IO.File]::ReadAllText((Join-Path $projectRoot 'scripts/network_manager.gd')),'const BUILD_COMPATIBILITY := "([^"]+)"').Groups[1].Value
    [ordered]@{file='MortalBlade-BossTest.apk';package=$package;version=$version;version_code=$code;bytes=(Get-Item -LiteralPath $apk).Length;sha256=$hash;built_utc=[DateTime]::UtcNow.ToString('o');network_contract=$contract;dev_mode='Enabled';demo_mode='Enabled';free_mode='Enabled';architectures=@('armeabi-v7a','arm64-v8a');signing='Existing Godot debug key; debug engine';android_device_boot='Not tested'} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $output 'boss-test-build-info.json') -Encoding utf8
    Write-Output "Test APK ready: $apk / $version ($code) / $([math]::Round((Get-Item -LiteralPath $apk).Length/1MB,1)) MiB"
} finally { $env:JAVA_HOME = $savedJava }
