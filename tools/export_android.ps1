param(
    [string]$GodotPath = "$env:LOCALAPPDATA\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe",
    [string]$JavaSdk = 'C:\Program Files\Java\jdk-23',
    [string]$AndroidSdk = "$env:LOCALAPPDATA\Android\Sdk",
    [string]$TestKeystore = "$env:USERPROFILE\.android\debug.keystore"
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$outputDirectory = Join-Path $projectRoot 'builds\android'
$apkPath = Join-Path $outputDirectory 'SekiroMobile.apk'
$exportLog = Join-Path $outputDirectory 'export.log'
$presetText = Get-Content -LiteralPath (Join-Path $projectRoot 'export_presets.cfg') -Raw
$versionName = [regex]::Match($presetText, '(?m)^version/name="([^"\r\n]+)"').Groups[1].Value
$versionCode = [int][regex]::Match($presetText, '(?m)^version/code=(\d+)').Groups[1].Value
foreach ($required in @($GodotPath, "$JavaSdk\bin\java.exe", $TestKeystore)) {
    if (-not (Test-Path -LiteralPath $required)) { throw "Required build component is missing: $required" }
}
$buildTools = Get-ChildItem -LiteralPath (Join-Path $AndroidSdk 'build-tools') -Directory |
    Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
    Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (-not $buildTools) { throw 'Install Android SDK Build Tools first.' }
$signer = Join-Path $buildTools.FullName 'apksigner.bat'
New-Item -ItemType Directory -Force -Path $outputDirectory | Out-Null
$savedEnvironment = @{}
foreach ($name in @('JAVA_HOME', 'GODOT_ANDROID_KEYSTORE_RELEASE_PATH', 'GODOT_ANDROID_KEYSTORE_RELEASE_USER', 'GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD')) {
    $savedEnvironment[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
}
try {
    # Optimized release engine, signed with this machine's local Android test key.
    $env:JAVA_HOME = $JavaSdk
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $TestKeystore
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = 'androiddebugkey'
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = 'android'
    # Windows PowerShell treats native stderr as error records, including
    # nonfatal exporter notices. Judge failure by exit status and the build log.
    $ErrorActionPreference = 'Continue'
    & $GodotPath --headless --path $projectRoot --export-release Android $apkPath *> $exportLog
    $exportExitCode = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($exportExitCode -ne 0 -or -not (Test-Path -LiteralPath $apkPath) -or
        (Select-String -LiteralPath $exportLog -Pattern 'SCRIPT ERROR:|ERROR: Project export|Cannot export project' -Quiet)) {
        Get-Content -LiteralPath $exportLog -Tail 35
        throw "Android export failed. See $exportLog"
    }
    & $signer verify --verbose $apkPath
    if ($LASTEXITCODE -ne 0) { throw 'APK signature verification failed.' }
    $hash = (Get-FileHash -LiteralPath $apkPath -Algorithm SHA256).Hash.ToLowerInvariant()
    Set-Content -LiteralPath (Join-Path $outputDirectory 'SekiroMobile.apk.sha256') -Value "$hash  SekiroMobile.apk" -Encoding ascii
    [ordered]@{
        file = 'SekiroMobile.apk'
        package = 'org.sekiromobile.game'
        version = $versionName
        version_code = $versionCode
        godot = (& $GodotPath --version | Out-String).Trim()
        bytes = (Get-Item -LiteralPath $apkPath).Length
        sha256 = $hash
        built_utc = [DateTime]::UtcNow.ToString('o')
        signing = 'Local Android test certificate; release engine'
        architectures = @('arm64-v8a', 'armeabi-v7a', 'x86_64')
    } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $outputDirectory 'build-info.json') -Encoding utf8
    Write-Output "APK ready: $apkPath"
    Write-Output "Size: $([math]::Round((Get-Item -LiteralPath $apkPath).Length / 1MB, 1)) MiB"
    Write-Output "SHA-256: $hash"
} finally {
    foreach ($name in $savedEnvironment.Keys) {
        [Environment]::SetEnvironmentVariable($name, $savedEnvironment[$name], 'Process')
    }
}
