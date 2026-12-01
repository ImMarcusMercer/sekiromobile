# Mortal Blade CI/CD

Implemented 1 December 2026. This adapts the ITSD 85 CI/CD lab to the existing Godot game; it does not replace the game with the sample Express API.

## Pipeline

```mermaid
flowchart LR
  A[Push or pull request] --> B[Hosted runner: import and tests]
  B -->|failure| C[Stop; retain diagnostics]
  B -->|master succeeds| D[CI Test APK]
  B -->|master succeeds| E[Linux dedicated server artifact]
  E -->|deployment explicitly enabled| F[Isolated Linux staging runner]
  F --> G[Commit-tagged Docker images]
  G --> H[Backend and admission readiness; exact commit]
  H -->|failure| I[Restore previous images]
```

### Triggers and boundaries

* `.github/workflows/ci.yml`: every branch push and pull request targeting `master` runs checks. Successful `master` builds also produce the test APK and Linux server artifact. Pull requests never deploy or receive production signing secrets.
* `.github/workflows/checks.yml`: reusable checks, including combat, campaign, authoritative networking, sweep counter, boss pressure, lightning, 98% enemy block, certificate-verified DTLS, and actual separate-process ENet clients.
* `.github/workflows/release.yml`: manually launched on `master`; checks run first, then the `android-production` environment builds and verifies a signed AAB. It does **not** upload to Google Play or publish a GitHub release.
* Server deployment is **off by default**. It needs repository variable `MB_ENABLE_DEPLOY=true`, the staging environment, and a registered runner with all labels `self-hosted`, `linux`, `x64`, `mortal-blade-deploy`.
* The current local development branch can run checks. Merge reviewed changes into `master` to trigger automatic build artifacts; no branch rename is necessary.

## Local checks

```powershell
python -m unittest discover -s tools/ci -p 'test_*.py'
python tools/ci/run.py --godot 'C:/Users/USER/AppData/Local/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe'
python tools/test_lan_transport.py --godot 'C:/Users/USER/AppData/Local/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe' --output builds/ci/lan
```

The runner checks exit status, GDScript errors, explicit PASS output, and per-test timeouts. Child processes receive isolated app-data/config directories so local saves are not read or overwritten. Diagnostic logs and JSON results go under ignored `builds/ci/`. Existing test scripts can also generate their usual evidence outputs under `docs/`; inspect the working tree after running tests locally.

The import step temporarily ignores research/staging folders and removes only the `.gdignore` files it created. Existing ignore files remain untouched. It does not exclude gameplay models under `assets/`. Shader/material appearance still requires graphical and device testing.

`tools/ci/toolchain.json` pins Godot 4.7.2 editor/template downloads and their official release SHA-256 values. Action dependencies are pinned to full commit IDs. Updating the engine requires updating these hashes and validating client/server compatibility together.

## Enable GitHub CI and download a test APK

1. Commit and push the implementation. GitHub must have Actions enabled for the repository. This implementation does not change repository settings or push automatically.
2. Create a ruleset for `master`: require a pull request, block force pushes, and require the test check shown by the first successful workflow run (the reusable job appears under `checks / test`). Select the check from GitHub's list rather than guessing its internal name.
3. Keep external-contributor workflows subject to approval. PRs run only on hosted runners.
4. Merge a reviewed change into `master`. Open **Actions > Mortal Blade CI-CD > run > Artifacts**. Download `MortalBlade-CI-Test-<commit>`.

The test APK retains the existing `org.sekiromobile.bosstest` identity and Dev/Free Mode feature. It uses a fresh **ephemeral CI debug key**, not the existing local Test APK certificate. Installing over an APK signed by a different key will fail; uninstall that test app first if needed, which removes its local app data. CI test APKs are not production releases or phone-performance evidence.

## Production AAB signing

Create GitHub environment **android-production**, restrict deployment branches to `master`, and configure review protection as supported by the account's plan. Set:

| Kind | Name | Value |
| --- | --- | --- |
| Environment secret | `MB_UPLOAD_KEY_BASE64` | Base64 encoding of the **existing** upload keystore |
| Environment secret | `MB_UPLOAD_PASSWORD` | Its existing password |
| Environment variable | `MB_UPLOAD_CERT_SHA256` | Existing upload certificate SHA-256, 64 hex characters; colons also accepted |

Transfer these through GitHub's secret settings, never commits, screenshots or chat. The password and key are written only to the hosted runner's temporary signing directory and removed in `finally`. They are not uploaded as artifacts. Keep your offline backup of the existing key.

The workflow installs Android platform 36/build-tools 36.1.0 and Java 23, configures fresh editor settings, and uses the existing `tools/export_android_bundle.ps1`. The exporter installs Android Gradle sources only if absent; existing local build sources are preserved. Package/version come from the Android Play preset. Production exports retain the existing Dev/Free Mode gates.

`tools/ci/verify_bundle.py` checks the current preset version, package, non-debuggable manifest, signature, pinned upload certificate, checksum, and raw/test-asset exclusions using checksum-pinned bundletool 1.18.3. It does not require a historical AAB and does not hardcode version 1.9.0. Run **Production Play bundle** from Actions on `master`, then download the AAB artifact and review it before Play upload. Increase the Android Play version code before each new Play release.

## Prepare the staging deployment VM

Use a dedicated Ubuntu 24.04 x64 VM/server with Docker Engine, Compose v2, Python 3.11+, curl, GitHub Actions runner prerequisites, and `flock`. Python 3.12 supplied by Ubuntu 24.04 is sufficient. This machine must not contain your Android signing key or unrelated personal files. Docker access effectively grants host administration; do not reuse the personal workstation as this public repository's runner.

1. Register a repository runner using GitHub **Settings > Actions > Runners > New self-hosted runner**, add label `mortal-blade-deploy`, and install it as a service. Use GitHub's current registration commands; do not commit its one-time token.
2. Create `/opt/mortal-blade/releases` writable by the runner account, and `/opt/mortal-blade/private` accessible only to its operator/runner. Copy `backend/deploy/.env.example` to `/opt/mortal-blade/private/.env`. Replace every `REPLACE` value with real configuration and independent random hexadecimal secrets; `chmod 600` the file. Do not paste filled configuration into Actions logs.
3. Set `MB_API_DOMAIN` to a real DNS name pointing to the VM. Allow TCP 80/443 so Caddy can obtain and renew HTTPS certificates. Do not expose PostgreSQL or the Nakama console. Caddy routes only the Nakama API; its internal network alias lets the Godot container use the same validated HTTPS name.
4. Place the existing validated DTLS identity in the external directory named by `MB_DTLS_DIRECTORY`, as `game.crt` and `game.key`. The certificate must match `MB_DTLS_NAME`. Grant container UID 10001 read access through a narrowly scoped group/ACL; never make the private key world-readable. Follow `docs/multiplayer_compatibility/ONLINE_BATCH_4.md` for identity setup/rotation. No certificates are generated or uploaded automatically.
5. Set `MB_SERVER_PUBLIC_IPV4` to the reachable advertised IPv4 and allow UDP 7777 through both the host firewall and any upstream NAT/firewall. The compose file publishes that port. One game process supplies one two-player room.
6. Create environment **multiplayer-staging**, restrict it to `master`, and set repository variable `MB_ENABLE_DEPLOY=true` only when ready. The deploy job consumes the current run's server artifact; it does not check out PR code on the VM.

The deployment contains PostgreSQL 17.7, Nakama 3.42.0 with the commit's own modules, Caddy, and the Linux game export. Existing development `backend/compose.yaml` is unchanged. Public feature flags remain unchanged: this is the private-online preview, not a claim that Classic/Ranked or a public service is complete.

An outbound Actions runner connection makes deployment possible behind NAT. It does **not** make UDP multiplayer reachable outside that network. A local-only lab VM can demonstrate CI/CD; real cross-network play additionally needs public routing and valid HTTPS/DTLS. A standard HTTP tunnel does not supply the game's UDP route.

## Readiness and rollback

On the VM, `curl http://127.0.0.1:18080/health` returns the deployed commit, combat contract, and rules fingerprint. It returns 503 until Godot emits its existing `ONLINE_ADMISSION_READY` marker, and stops reporting ready if the child exits. Existing Godot lease handling exits after sustained backend-heartbeat failure; this endpoint is not an independent heartbeat authority. The endpoint is published only on host loopback.

Deployments verify the artifact commit and binary hash, serialize with `flock`, build commit-tagged game **and** Nakama images, start services, then require matching commit/admission readiness and Nakama health. Successful releases record `/opt/mortal-blade/current` and `previous`. Failed updates automatically attempt to restart the previous images. Failed first deployments have no previous version to restore. No tagged images or database volumes are automatically pruned.

Manual rollback on the VM:

```bash
previous=$(cat /opt/mortal-blade/previous)
[[ "$previous" =~ ^[a-f0-9]{40}$ ]] || exit 1
APP_VERSION="$previous" docker compose -p mortal-blade \
  --env-file /opt/mortal-blade/private/.env \
  -f "/opt/mortal-blade/releases/$previous/deploy/compose.yaml" \
  up -d --no-build --remove-orphans
curl -fsS http://127.0.0.1:18080/health
```

Confirm readiness/version and update `current` to the restored commit. Revert the bad source change through a reviewed PR so the next deployment does not restore it. Application rollback does not reverse database migrations; back up PostgreSQL before schema changes and test restore separately.

This is a single-instance **staging** deployment: restarting interrupts active matches. Schedule changes while empty; automatic drain/blue-green handoff, external two-client admission checks, database backup automation and high availability are later work. A green readiness endpoint is not proof that two phones on different networks can play.

## Lab evidence and current validation

Collect actual evidence after enabling GitHub/server setup:

* A: merge a harmless visible/version change; show green checks, deployment and matching commit in `/health`.
* B: open a PR with an intentionally failing **test-only** assertion; show failed checks, blocked merge, unchanged running commit. Close without merging.
* C: deploy a harmless staging-only defect that passes tests, then revert through a PR and demonstrate restoration. Also demonstrate image rollback if required.
* Measure merge-to-successful-readiness time for at least five deployments, including queues, build and health-check time. Do not sum selected job durations when parallel jobs overlap. Record rollback time separately.
* Preserve checkpoint screenshots, Actions run links, commit IDs, a results table, diagram, report and final submission tag. The lab requires instructor acceptance of adapting its Node.js sample and a 4-6-page IEEE paper. None of these measured results should be fabricated from local test times.

Local checks and limitations are recorded in `docs/CI_CD_VALIDATION.md`. GitHub execution, Linux/Docker deployment, certificate issuance, production CI signing and actual-phone internet testing remain pending until performed. Installing these files alone does not configure a server or publish an app.

## References

* Local lab: `lab requirements/ITSD 85 Lab Automated CI CD from Local Dev to GitHub to Deployment Server (1).pdf`.
* [Godot dedicated server exports](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html).
* [GitHub secure workflow use](https://docs.github.com/en/actions/reference/security/secure-use).
* [GitHub deployment environments](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments).
