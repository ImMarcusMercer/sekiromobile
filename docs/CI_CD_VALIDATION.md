# CI/CD validation record

Date: 1 December 2026. Host: existing Windows development workstation, Godot 4.7.2 official console editor, Python 3.14. These are desktop automation results, not Android benchmarks or hosted deployment measurements.

| Check | Observed result |
| --- | --- |
| GitHub Actions configuration | `actionlint` passes; full-SHA action references and custom runner label recognized |
| New YAML and Python syntax | Pass |
| Deployment Bash syntax | `bash -n backend/deploy/deploy.sh` passes using Git Bash |
| CI gate and HTTP readiness unit tests | 6 passed, including intentional timeout, zero-exit script failure rejection, isolated save directories, and actual loopback HTTP 503/200 responses |
| Deployment control-flow tests | 3 skipped on Windows; configured to run on Linux CI with stub Docker/network commands. These test successful commit recording, corrupt-artifact rejection before restart, and previous-image rollback after readiness failure; they are not real container tests |
| Headless runtime import | Pass with the scoped research-folder exclusions |
| Selected Godot regressions | **9/9 pass** in one final run |
| Separate-process ENet checks | Pass: phone-host topology, dedicated two-guest topology, mismatch/full-room rejection, unreachable host and disconnect cleanup |
| Generalized production verifier | Pass against the existing signed `MortalBlade-1.9.0.aab`, package `com.marcus.mortalblade`, code 14, existing upload certificate |

The nine Godot suites are combat, campaign, combat authority, arsenal networking, sweep counter, boss pressure, final-boss lightning/sidearm, enemy block protection, and online DTLS transport. Detailed local reports are under ignored `builds/ci/checks/` and `builds/ci/lan/`.

The sweep test initially failed because it expected the superseded 0.55-second windup and first-jump posture reward. The test now verifies the current windup, first-jump evasion with zero posture/focus, deliberate second-jump 90-posture reward, higher bounce, and single-jump evasion without a head-stomp reward. No gameplay values or timing were changed to make CI pass.

The AAB verifier uses preset-derived version information and an independently supplied upload-certificate fingerprint. It validates bundletool structure, manifest identity/version/target SDK, non-debuggable status, signature, checksum and raw/test asset exclusions without needing a previous bundle. This validation reused the existing AAB; it did not rebuild, upload or publish it. Verification reports are under ignored `builds/android/MortalBlade-1.9.0-ci-*`.

## Not yet demonstrated

* A workflow run on GitHub after commit/push; branch rules and environment settings.
* Fresh hosted-runner engine/template installation and test APK export/signing.
* Linux executable export and operation inside the new game container.
* Real `docker compose config`, container build/start, automatic HTTPS issuance and authenticated registration on a VM. Docker is unavailable on this workstation.
* Real server health-failure rollback, database backup/restore and active-match drain.
* Production GitHub signing using environment secrets; no signing secrets were provisioned or transferred.
* Two physical phones connecting across separate networks, Android performance/thermal checks, and Google Play acceptance.
* Lab screenshots, five measured merge-to-live deployments, rollback timings, final report and release tag.

Repository implementation is ready for review and setup following [CI_CD.md](CI_CD.md). Deployment remains opt-in and no external service or repository setting was modified.

## 2 December 2026: first hosted run and export-path correction

GitHub run `46687628813`, merge commit `fc9ef2a7bef1d2c8d4a2b833570de0c1a961f46c`, passed `checks / test`. Both build jobs reached export after successful tool installation and import, then failed because templates were installed under capitalized `Godot/` while Linux Godot requested lowercase `godot/`. The Android settings helper had the same capitalization error in its config path.

The installer and Android configuration now share platform-aware path resolution: Linux uses lowercase `godot` and respects XDG overrides; Windows retains `Godot`. Required template presence is checked after extraction. Four new cross-platform path regressions pass locally; the full infrastructure suite has 10 passed and 3 Linux-only skips on Windows. Actions lint and diff checks pass. Export logs are retained even after a build failure. The corrected exports still need a new hosted run; the first run is not successful deployment evidence.

## 2 December 2026: corrected hosted outputs reviewed

[GitHub run 46690909158](https://github.com/ImMarcusMercer/sekiromobile/actions/runs/46690909158), commit `e896a9f4b85b3c03c0cf53d68d70b77e531e3523`, finished successfully. Three completed diagnostic ZIPs in local `github cicd/` passed ZIP CRC checks. Their contents show:

* Import and all nine selected Godot suites passed, with no timeouts. Separate-process ENet checks passed for both host topologies, incompatible/full-room rejection and disconnect cleanup.
* Android export completed creation, alignment, debug signing and APK verification, with no export/script errors.
* Linux server packaging completed, with no export/script errors.
* Each import log contains 12 warnings: 11 specular/glossiness-to-metallic/roughness conversion warnings and one unsupported differing normal/base-color UV-map warning. These are visual-review items, not build failures.
* DTLS handshake errors occur in the deliberately rejected wrong-name, wrong-trust, expired-certificate and plaintext cases; the authenticated transport suite passed. An ADB-daemon connection message appears after both exports and did not prevent completion.

GitHub reports server and test-APK artifact ZIP sizes of approximately 446.7 MiB and 471.5 MiB respectively. At inspection, their local downloads remained `.crdownload` files. The initial ZIP entry identifies the APK checksum in one transfer and the Linux executable in the other. This identifies the downloads but does **not** validate their unfinished contents. Full binary checksums, APK manifest/signature inspection and server ELF/package inspection remain pending completed downloads. No unfinished download was renamed or treated as a usable build.

The successful hosted run supersedes the earlier pending CI/export status. Actual server execution, deployment, rollback, cross-network phone testing and lab deployment measurements remain unverified.

## 2 December 2026: completed binary downloads verified

Both artifact downloads finished. Every archive entry passed CRC validation, and each build's computed SHA-256 matches both `build-info.json` and its `.sha256` sidecar. Both metadata files identify commit `e896a9f4b85b3c03c0cf53d68d70b77e531e3523`, Godot 4.7.2 and combat contract `mortal-blade-enemy-block-25`.

| Artifact | Verified result |
| --- | --- |
| Test APK | 515,286,450 bytes; SHA-256 `04c0cd18f6f3dbd90b2e84062960d8a0490c1f95dffae538ac1b5fc061e471dc` |
| APK identity | `org.sekiromobile.bosstest`, Mortal Blade Test, version 1.8.2/code 13, debuggable |
| Android compatibility | Minimum SDK 24, target SDK 36; arm64-v8a and armeabi-v7a |
| APK signature | Android `apksigner` verifies v2/v3 signatures; RSA-2048 CI test signer, certificate SHA-256 `c77e2acb3d5413c887d78096e4518081eaed4cfa8d552fb0d2ad5e5c7e191ec1` |
| APK content exclusions | No Black Wolf `wolf_two`, raw/staging/research directories or private key files found in the package |
| Linux server | 534,033,712 bytes; valid little-endian ELF64 x86-64 header and embedded Godot pack trailer |
| Server checksum | SHA-256 `1ec1b00181b557cc5573274a42133837b26496aa81ee52a1dbb894d390616498` |
| Server deployment payload | Compose, Dockerfiles, supervisor, Nakama module and example configuration present; no filled `.env` or private signing key files |

Machine-readable local results are in ignored `builds/ci/download-review/verification.json`; the inspected APK is extracted alongside it. The CI signer differs from the local/production signing identity, so this test APK may require uninstalling an existing differently signed Test app (and losing that Test app's local data) before installation. The official production app is a separate package.

These checks verify downloaded artifact integrity, packaging and identity. The Linux binary was not executed on Windows; container/server startup, real deployment/rollback and physical-phone testing remain pending.
