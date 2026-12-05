param(
    [string]$GodotPath = "$env:LOCALAPPDATA\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe",
    [string]$JavaSdk = 'C:\Program Files\Java\jdk-23',
    [string]$AndroidSdk = "$env:LOCALAPPDATA\Android\Sdk",
    [string]$SigningDirectory = "$env:USERPROFILE\.android\mortal-blade-upload"
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$outputDirectory = Join-Path $projectRoot 'builds\android'
$presetText = @([regex]::Split((Get-Content -LiteralPath (Join-Path $projectRoot 'export_presets.cfg') -Raw),'(?m)(?=^\[preset\.\d+\]\s*$)') | Where-Object { $_ -match '(?m)^name="Android Play"\s*$' })
if ($presetText.Count -ne 1) { throw 'Exactly one Android Play export preset is required.' }
$versionName = [regex]::Match($presetText[0],'(?m)^version/name="([^"\r\n]+)"').Groups[1].Value
$versionCode = [int][regex]::Match($presetText[0],'(?m)^version/code=(\d+)').Groups[1].Value
$package = [regex]::Match($presetText[0],'(?m)^package/unique_name="([^"\r\n]+)"').Groups[1].Value
if ($package -ne 'com.marcus.mortalblade' -or $versionCode -lt 1 -or $versionName -notmatch '^\d+\.\d+\.\d+$') { throw 'Unexpected Play package/version configuration.' }
if ($presetText[0] -match 'boss_asset_testing') { throw 'Production Play preset must not enable boss_asset_testing.' }
$filePrefix = 'MortalBlade-'+$versionName
$bundlePath = Join-Path $outputDirectory ($filePrefix+'.aab')
$networkContract = [regex]::Match((Get-Content -LiteralPath (Join-Path $projectRoot 'scripts\network_manager.gd') -Raw),'BUILD_COMPATIBILITY\s*:=\s*"([^"]+)"').Groups[1].Value
$keystore = Join-Path $SigningDirectory 'mortalblade-upload.keystore'
$passwordPath = Join-Path $SigningDirectory 'upload-password.txt'
$keyAlias = 'mortalblade-upload'
foreach ($required in @($GodotPath, "$JavaSdk\bin\keytool.exe", "$JavaSdk\bin\jarsigner.exe", "$AndroidSdk\platform-tools\adb.exe")) {
    if (-not (Test-Path -LiteralPath $required)) { throw "Missing build component: $required" }
}
New-Item -ItemType Directory -Force -Path $outputDirectory | Out-Null
New-Item -ItemType Directory -Force -Path $SigningDirectory | Out-Null
# Restrict the private directory to this Windows user and SYSTEM. Children inherit.
$owner = [Security.Principal.WindowsIdentity]::GetCurrent().User
$systemSid = New-Object Security.Principal.SecurityIdentifier('S-1-5-18')
$privateAcl = New-Object Security.AccessControl.DirectorySecurity
$privateAcl.SetOwner($owner)
$privateAcl.SetAccessRuleProtection($true, $false)
foreach ($identity in @($owner, $systemSid)) {
    $rule = New-Object Security.AccessControl.FileSystemAccessRule($identity, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
    $privateAcl.AddAccessRule($rule)
}
$currentAcl = Get-Acl -LiteralPath $SigningDirectory
$unexpectedAllow = @($currentAcl.GetAccessRules($true,$true,[Security.Principal.SecurityIdentifier]) | Where-Object {
    $_.AccessControlType -eq 'Allow' -and $_.IdentityReference.Value -notin @($owner.Value,$systemSid.Value)
})
if (-not $currentAcl.AreAccessRulesProtected -or $unexpectedAllow.Count -gt 0) {
    Set-Acl -LiteralPath $SigningDirectory -AclObject $privateAcl
}
$keystoreExists = Test-Path -LiteralPath $keystore
$passwordExists = Test-Path -LiteralPath $passwordPath
if ($keystoreExists -ne $passwordExists) { throw 'Signing files are incomplete. Restore the existing key/password; nothing will be overwritten.' }
if (-not $keystoreExists) { throw 'Existing upload key is required for this update. Restore the original signing files; a new key will not be generated.' }
$savedEnvironment = @{}
foreach ($name in @('JAVA_HOME','ANDROID_HOME','ANDROID_SDK_ROOT','GRADLE_OPTS','MB_UPLOAD_SIGNING_PASSWORD','GODOT_ANDROID_KEYSTORE_RELEASE_PATH','GODOT_ANDROID_KEYSTORE_RELEASE_USER','GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD')) {
    $savedEnvironment[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
}
try {
    if (-not $keystoreExists) {
        $randomBytes = New-Object byte[] 32
        $generator = [Security.Cryptography.RandomNumberGenerator]::Create()
        $generator.GetBytes($randomBytes)
        $generator.Dispose()
        $password = -join ($randomBytes | ForEach-Object { $_.ToString('x2') })
        [IO.File]::WriteAllText($passwordPath, $password, (New-Object Text.UTF8Encoding($false)))
        $env:MB_UPLOAD_SIGNING_PASSWORD = $password
        $ErrorActionPreference = 'Continue'
        & "$JavaSdk\bin\keytool.exe" -genkeypair -noprompt -keystore $keystore -storetype PKCS12 -alias $keyAlias -keyalg RSA -keysize 4096 -validity 10000 -dname 'CN=Mortal Blade Upload,O=Mortal Blade,C=PH' -storepass:env MB_UPLOAD_SIGNING_PASSWORD -keypass:env MB_UPLOAD_SIGNING_PASSWORD *> (Join-Path $SigningDirectory 'key-creation.log')
        $keyExit = $LASTEXITCODE
        $ErrorActionPreference = 'Stop'
        if ($keyExit -ne 0) { throw 'Upload key creation failed. Inspect the private key-creation.log; do not replace an existing key.' }
        Write-Output 'Created dedicated upload key in the private signing directory.'
    } else {
        $password = [IO.File]::ReadAllText($passwordPath).Trim()
        if ($password.Length -lt 24) { throw 'Unexpected upload password format.' }
    }
    $env:MB_UPLOAD_SIGNING_PASSWORD = $password
    $env:JAVA_HOME = $JavaSdk
    $env:ANDROID_HOME = $AndroidSdk
    $env:ANDROID_SDK_ROOT = $AndroidSdk
    # Do not leave a Gradle daemon holding the Godot console wrapper's pipes open.
    $env:GRADLE_OPTS = '-Dorg.gradle.daemon=false'
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $keystore
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $keyAlias
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $password
    $privateLog = Join-Path $SigningDirectory 'last-bundle-export.log'
    $ErrorActionPreference = 'Continue'
    $templateArguments = @()
    if (-not (Test-Path -LiteralPath (Join-Path $projectRoot 'android/build/build.gradle'))) { $templateArguments = @('--install-android-build-template') }
    & $GodotPath --headless --path $projectRoot @templateArguments --export-release 'Android Play' $bundlePath --quit *> $privateLog
    $exportExit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $publicLog = (Get-Content -LiteralPath $privateLog -Raw).Replace($password,'[REDACTED]')
    [IO.File]::WriteAllText((Join-Path $outputDirectory ($filePrefix+'-export.log')), $publicLog, (New-Object Text.UTF8Encoding($false)))
    if ($exportExit -ne 0 -or -not (Test-Path -LiteralPath $bundlePath) -or $publicLog -match 'SCRIPT ERROR:|ERROR: Project export|Cannot export project') {
        Get-Content -LiteralPath (Join-Path $outputDirectory ($filePrefix+'-export.log')) -Tail 35
        throw 'App bundle export failed; see the versioned redacted export log.'
    }
    $ErrorActionPreference = 'Continue'
    & "$JavaSdk\bin\jarsigner.exe" -verify -verbose -certs $bundlePath *> (Join-Path $outputDirectory ($filePrefix+'-signature.txt'))
    $signatureExit = $LASTEXITCODE
    & "$JavaSdk\bin\keytool.exe" -exportcert -rfc -keystore $keystore -alias $keyAlias -storepass:env MB_UPLOAD_SIGNING_PASSWORD -file (Join-Path $outputDirectory 'MortalBlade-upload-certificate.pem') *> (Join-Path $outputDirectory 'upload-certificate-export.log')
    $certificateExit = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($signatureExit -ne 0 -or $certificateExit -ne 0) { throw 'Bundle signature/certificate verification failed.' }
    $hash = (Get-FileHash -LiteralPath $bundlePath -Algorithm SHA256).Hash.ToLowerInvariant()
    Set-Content -LiteralPath (Join-Path $outputDirectory ($filePrefix+'.aab.sha256')) -Value "$hash  $filePrefix.aab" -Encoding ascii
    [ordered]@{
        file=($filePrefix+'.aab'); package=$package; version=$versionName; version_code=$versionCode;
        bytes=(Get-Item -LiteralPath $bundlePath).Length; sha256=$hash;
        signing='Dedicated RSA-4096 upload key; private key outside repository'; alias=$keyAlias;
        network_contract=$networkContract; built_utc=[DateTime]::UtcNow.ToString('o');
        dev_mode='Disabled';demo_mode='Disabled';free_mode='Disabled';
        private_signing_directory=$SigningDirectory; device_test='UNTESTED'; play_upload='NOT PERFORMED'
    } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $outputDirectory ($filePrefix+'-build-info.json')) -Encoding utf8
    Write-Output "App bundle ready: $bundlePath"
    Write-Output "Size: $([math]::Round((Get-Item -LiteralPath $bundlePath).Length / 1MB, 1)) MiB"
    Write-Output "SHA-256: $hash"
    Write-Output "Back up the keystore and password from: $SigningDirectory"
} finally {
    foreach ($name in $savedEnvironment.Keys) { [Environment]::SetEnvironmentVariable($name,$savedEnvironment[$name],'Process') }
    $password = $null
}
