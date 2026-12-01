param(
    [string]$GodotPath = "$env:LOCALAPPDATA\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe",
    [string]$JavaSdk = 'C:\Program Files\Java\jdk-23',
    [string]$AndroidSdk = "$env:LOCALAPPDATA\Android\Sdk",
    [string]$SigningDirectory = "$env:USERPROFILE\.android\mortal-blade-upload",
    [switch]$SignExistingUnsignedExport
)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$outputDirectory = Join-Path $projectRoot 'builds\android'
$apkPath = Join-Path $outputDirectory 'MortalBlade.apk'
$pendingApk = Join-Path $outputDirectory 'MortalBlade.pending.apk'
$keystore = Join-Path $SigningDirectory 'mortalblade-upload.keystore'
$passwordPath = Join-Path $SigningDirectory 'upload-password.txt'
$keyAlias = 'mortalblade-upload'
# Select the first preset without assuming a historical package/version.
$presetText = [regex]::Split((Get-Content -LiteralPath (Join-Path $projectRoot 'export_presets.cfg') -Raw),'\[preset\.1\]')[0]
$versionName = [regex]::Match($presetText, '(?m)^version/name="([^"\r\n]+)"').Groups[1].Value
$versionCode = [int][regex]::Match($presetText, '(?m)^version/code=(\d+)').Groups[1].Value
$package = [regex]::Match($presetText, '(?m)^package/unique_name="([^"\r\n]+)"').Groups[1].Value
$networkContract = [regex]::Match([IO.File]::ReadAllText((Join-Path $projectRoot 'scripts/network_manager.gd')), 'const BUILD_COMPATIBILITY := "([^"]+)"').Groups[1].Value
foreach ($required in @($GodotPath, "$JavaSdk\bin\java.exe", $keystore, $passwordPath)) {
    if (-not (Test-Path -LiteralPath $required)) { throw "Required build component is missing: $required" }
}
if ($package -ne 'com.marcus.mortalblade') { throw 'Unexpected production package.' }
$buildTools = Get-ChildItem -LiteralPath (Join-Path $AndroidSdk 'build-tools') -Directory | Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } | Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (-not $buildTools) { throw 'Install Android SDK Build Tools first.' }
$signer = Join-Path $buildTools.FullName 'apksigner.bat'
$aapt = Join-Path $buildTools.FullName 'aapt.exe'
$align = Join-Path $buildTools.FullName 'zipalign.exe'
New-Item -ItemType Directory -Force -Path $outputDirectory | Out-Null
$savedEnvironment = @{}
foreach ($name in @('JAVA_HOME','GODOT_ANDROID_KEYSTORE_RELEASE_PATH','GODOT_ANDROID_KEYSTORE_RELEASE_USER','GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD')) { $savedEnvironment[$name] = [Environment]::GetEnvironmentVariable($name,'Process') }
try {
    $password = [IO.File]::ReadAllText($passwordPath).Trim()
    $env:JAVA_HOME = $JavaSdk
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $keystore
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $keyAlias
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $password
    if ($SignExistingUnsignedExport) {
        if (-not (Test-Path -LiteralPath $pendingApk)) { throw 'Unsigned export missing' }
        & $signer sign --ks $keystore --ks-key-alias $keyAlias --ks-pass env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD --key-pass env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD $pendingApk
        if ($LASTEXITCODE -ne 0) { throw 'Signing retry failed' }
    } else {
    $privateLog = Join-Path $SigningDirectory 'last-apk-export.log'
    $ErrorActionPreference = 'Continue'
    & $GodotPath --headless --path $projectRoot --export-release Android $pendingApk --quit *> $privateLog
    $exportExit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $publicLog = [IO.File]::ReadAllText($privateLog).Replace($password,'[REDACTED]')
    [IO.File]::WriteAllText((Join-Path $outputDirectory 'export.log'),$publicLog,(New-Object Text.UTF8Encoding($false)))
    if ($exportExit -ne 0 -or -not (Test-Path -LiteralPath $pendingApk) -or $publicLog -match 'SCRIPT ERROR:|ERROR: Project export|Cannot export project') {
        Get-Content -LiteralPath (Join-Path $outputDirectory 'export.log') -Tail 30
        throw 'Android export failed; previous APK retained.'
    }
    $ErrorActionPreference = 'Continue'
    }
    & $signer verify --verbose --print-certs $pendingApk *> (Join-Path $outputDirectory 'signature-verification.txt')
    $signatureExit = $LASTEXITCODE
    & $aapt dump badging $pendingApk *> (Join-Path $outputDirectory 'package-verification.txt')
    $manifestExit = $LASTEXITCODE
    & $align -c -P 16 -v 4 $pendingApk *> (Join-Path $outputDirectory 'apk-alignment.txt')
    $alignmentExit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($signatureExit -ne 0 -or $manifestExit -ne 0 -or $alignmentExit -ne 0) { throw 'APK signature, manifest or alignment verification failed; previous APK retained.' }
    if (Test-Path -LiteralPath $apkPath) {
        $backup = Join-Path $outputDirectory ('MortalBlade-before-'+$versionName+'.apk')
        if (Test-Path -LiteralPath $backup) { throw "Previous APK backup already exists: $backup. New verified APK remains at $pendingApk" }
        Move-Item -LiteralPath $apkPath -Destination $backup
        if (Test-Path -LiteralPath ($apkPath+'.idsig')) { Move-Item -LiteralPath ($apkPath+'.idsig') -Destination ($backup+'.idsig') }
    }
    Move-Item -LiteralPath $pendingApk -Destination $apkPath
    if (Test-Path -LiteralPath ($pendingApk+'.idsig')) { Move-Item -LiteralPath ($pendingApk+'.idsig') -Destination ($apkPath+'.idsig') }
    $hash = (Get-FileHash -LiteralPath $apkPath -Algorithm SHA256).Hash.ToLowerInvariant()
    Set-Content -LiteralPath (Join-Path $outputDirectory 'MortalBlade.apk.sha256') -Value "$hash  MortalBlade.apk" -Encoding ascii
    [ordered]@{file='MortalBlade.apk';package=$package;version=$versionName;version_code=$versionCode;godot=(& $GodotPath --version | Out-String).Trim();bytes=(Get-Item -LiteralPath $apkPath).Length;sha256=$hash;built_utc=[DateTime]::UtcNow.ToString('o');signing='Existing dedicated upload certificate; release engine';architectures=@('arm64-v8a','armeabi-v7a','x86_64');network_contract=$networkContract;dev_mode='Disabled';android_device_boot='Not tested'} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $outputDirectory 'build-info.json') -Encoding utf8
    Write-Output "APK ready: $apkPath"
    Write-Output "Package: $package / $versionName ($versionCode)"
    Write-Output "Size: $([math]::Round((Get-Item -LiteralPath $apkPath).Length / 1MB,1)) MiB"
    Write-Output "SHA-256: $hash"
} finally {
    foreach ($name in $savedEnvironment.Keys) { [Environment]::SetEnvironmentVariable($name,$savedEnvironment[$name],'Process') }
    $password = $null
}
