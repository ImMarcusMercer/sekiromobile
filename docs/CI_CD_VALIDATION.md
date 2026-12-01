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
