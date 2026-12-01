# Mortal Blade 1.8.0 / Play bundle

> **Latest release:** [Mortal Blade 1.9.0 / code 14](PLAY_BUNDLE_1.9.0.md), bundle `builds/android/MortalBlade-1.9.0.aab`. The instructions and unversioned artifact below describe the preserved historical 1.8.0 build.

Built 2026-11-27. Upload **`builds/android/MortalBlade.aab`** to the Play Console App bundles field. Suggested release name: **1.8.0 — Arsenal Update**. No upload/publication has been performed.

| Field | Verified value |
|---|---|
| Package | `com.marcus.mortalblade` |
| Version | 1.8.0 / code 11 |
| Bundle size | 397,244,175 bytes / 378.8 MiB |
| Minimum / target Android SDK | 24 / 36 |
| Architectures | arm64-v8a, armeabi-v7a, x86_64 |
| Renderer | GL Compatibility |
| Network contract | `mortal-blade-arsenal-14` |
| Dev Mode | Disabled by release gate; no boss_asset_testing feature |
| Signing | Dedicated RSA-4096 upload key, SHA256withRSA |
| SHA-256 | `5e9ab753795449240ba091ae45bcbcb798cfcceeae7fe5326216eb6c83ed3414` |

Game resources use an install-time asset pack. Play generates device-specific APKs; an AAB is not directly installable. [Google bundletool](https://github.com/google/bundletool) validation and APK generation passed. The 64-bit libraries have 16 KB ELF alignment; the generated APK passed `zipalign -P 16`. Signature verification passed; the local upload certificate is self-signed. These build checks do not constitute Play acceptance or a completed asset-rights review.

Raw Downloads, the noncommercial reference sword, unused interchange exports, Black Wolf, backend files, tests, tools and research/source artwork are excluded. New icons, original weapons and counter scripts are included.

## Keep the upload key

Private files: `C:\Users\USER\.android\mortal-blade-upload\`.

Back up **mortalblade-upload.keystore** and **upload-password.txt** together to secure storage. Alias: **mortalblade-upload**. Do not commit, share publicly or paste their contents into chat. The public certificate is `builds/android/MortalBlade-upload-certificate.pem`. Reuse this upload key for future releases of this package. The script refuses to replace a partial key/password pair.

Rebuild with `powershell -NoProfile -ExecutionPolicy Bypass -File tools/export_android_bundle.ps1`. Public export logs are redacted. Private build logs may contain credentials; keep them private.

## Phone installation and testing

Install **`builds/android/MortalBlade-PlayTest.apk`**, generated from this exact bundle and signed with the same upload key. Its universal size is about 523.4 MiB. Play selects device-specific binaries. The old `MortalBlade.apk` remains source-13, package `org.sekiromobile.game`.

The new package installs separately; old-package saves are not automatically transferred.

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb devices
& $adb -s PHONE_SERIAL install -r builds/android/MortalBlade-PlayTest.apk
& $adb -s PHONE_SERIAL shell monkey -p com.marcus.mortalblade 1
```

Test both skins and sheath fit, all new purchases/equipping, spear/hammer contacts, One Mind hold/release/interruption, Father's counter and evasion, prone recovery, Last Oath dodge/guard, touch controls and low/high presets.

Online still requires a hosted backend and dedicated game server; none has been publicly deployed. Update both phones/server together to source-14, fingerprint `6541a920140d0bee41a7246ae7aabfff2e18f4b620c32555fb7a8d8dd7cc6bd5`. The real local backend, room/admission, combat and menu end-to-end tests pass. See ONLINE_PHONE_TESTING.md for server setup, using this new package/contract instead of its historical source-13 APK receipt. Android/WAN acceptance remains untested.

Evidence: `builds/android/bundle-build-info.json`, signature report, bundletool validation, manifest, content verification, APK alignment/signature reports; `builds/online/backend-result.json`; [ARSENAL_UPDATE.md](ARSENAL_UPDATE.md) and [review gallery](arsenal_evidence/index.html).
