# Mortal Blade 1.7.0 — actual-phone internet multiplayer test

**Current release:** see [PLAY_BUNDLE.md](PLAY_BUNDLE.md) for 1.8.0/code 11, package `com.marcus.mortalblade`, matching phone-test APK and source-14 contract. The source-13 APK receipt below is historical; update server and clients together.

Built 2026-11-23 (Asia/Manila). **APK: [MortalBlade.apk](../builds/android/MortalBlade.apk)**

| Build detail | Value |
|---|---|
| Version | 1.7.0 / code 9 |
| Package | `org.sekiromobile.game` |
| Size | 398,991,919 bytes / 380.5 MiB |
| Android | 7.0+ / API 24+, ARMv7, ARM64, x86-64 |
| Renderer | GL Compatibility |
| Signing | Same local Android test certificate as code 8; optimized release engine |
| Dev Mode / Black Wolf | Disabled / excluded |
| Network contract | `mortal-blade-online-dtls-13` |
| SHA-256 | `b870aa9a47387ba7d64a3766c683f5b07ba53570e04419da99f6580d91f3823a` |

The APK includes Private Online account/room screens, authenticated server admission,
DTLS gameplay protection, the Store, new icons and rotatable menu preview.
Archive, signature continuity, release libraries and required resources were checked.
No Android device was connected during this build; phone boot, performance and WAN
acceptance remain untested. The [build receipt](../builds/android/release-verification.json)
records that distinction.

## Start here: a server is required

**No public Mortal Blade server has been deployed. There is no working default URL
to enter yet.** Installing the APK alone will not connect the two phones.

Before testing, an operator must provide all three services:

1. A persistent Nakama 3.42.0 backend with PostgreSQL and this project's current
   `backend/modules/main.js`, reached through a publicly trusted **HTTPS origin**.
2. A matching Godot 4.7.2 dedicated game process using this exact source build,
   started with `--server --online-server`, registered with that backend and
   advertising an internet-reachable **public IPv4 / UDP port**.
3. The game's DTLS private key/certificate on the server. The phone obtains the
   public certificate automatically through backend responses; install no custom
   certificate or private key on either phone.

The operator gives testers only:

| Setting | Example placeholder — replace with real values |
|---|---|
| Server address | `https://api.YOUR-DOMAIN.example` — origin only, no `/v2` path |
| Public client key | `mortal-blade-dev-client` if using the supplied config |
| Region | `local` if using the setup below; must match the game server |

These example hostnames are not deployed endpoints. Do not put the backend runtime
key, database password, session-signing keys or game private key in the app.
`127.0.0.1` on a phone refers to that phone. A `192.168.*` address only tests LAN.
This release deliberately rejects remote HTTP and has no local-development toggle.

## Install both phones

1. Transfer **MortalBlade.apk** to both phones using USB or your normal file transfer.
   Open it in the phone's file manager, allow installation from that file manager
   if Android asks, and choose **Update/Install**. `.idsig` and JSON files are not
   needed. Install over the previous official package; do not uninstall first if
   you want to retain saves. The separate Boss Test app is not this release.
2. Open Mortal Blade. Confirm campaign saves/settings still exist and **Dev Mode
   is absent**. Check the larger menu, touch scrolling and character drag rotation.
   A fresh profile starts as Original Shinobi; an existing valid equipped character
   is retained. Offline gameplay must still work without signing in.
3. Use the same APK on both phones. An older APK or server source will be rejected.

Optional USB installation from the project directory:

```powershell
$adb = "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
& $adb devices
& $adb -s PHONE_SERIAL install -r builds/android/MortalBlade.apk
```

Replace `PHONE_SERIAL` with the device's listed serial and authorize USB debugging
on the phone. `-r` updates the installed app. If Android reports a signing mismatch,
retain the existing save and resolve the APK/key mismatch before uninstalling.
See the [official Android/Godot installation guidance](https://developer.android.com/games/engines/godot/godot-export).

## Run the internet test

1. Put **Phone A on Wi-Fi** and **Phone B on mobile data with Wi-Fi off**. Phone B
   must not use Phone A's hotspot. Two unrelated Wi-Fi connections also work.
   If the server runs on your home PC, cellular on the other phone is essential
   for proving access from outside that network. A single phone plus the matching
   desktop client can be an initial check, but does not complete two-phone acceptance.
2. From each network, open `https://YOUR-REAL-API-HOST/healthcheck` in the phone
   browser. It should load without a certificate warning (a successful response
   may be blank). This only proves the HTTPS backend is reachable; it does not
   prove the UDP game port works.
3. In the game, open **Multiplayer → Private Online → Connection settings**.
   Enter the real HTTPS origin, public client key and matching region; tap
   **Save connection**. Scroll within the form if the keyboard covers a button.
4. Create **two different accounts**, one per phone, or sign in to two existing
   accounts. Password confirmation is required for account creation. The preview
   has no password recovery; tokens stay in app memory and app restart requires
   signing in again. Do not use one account on both phones.
5. On Phone A, tap **Create private room**. Copy/share its 12-character invitation
   with the other tester. On Phone B, enter it and tap **Join private room**.
   Confirm both show **Players: 2/2**. Rooms expire after about ten minutes; create
   a fresh room if necessary. No external invitation message is sent automatically.
6. On the owner phone, tap **Start private match**. After secure game-server
   admission, scroll to select three Arts/two items on each phone, then tap
   **Ready** on both. The dedicated server starts the countdown automatically.
7. Play a five-minute session: movement/turning, quick attacks, held thrust,
   guard/perfect deflection, dash/jump, Arts, item casts, posture breaks and PvP
   deathblows. Watch the opponent's phone to check hit effects, weapon alignment,
   health/posture and transitions. Check touch buttons, readable icons and menu
   scrolling. Use Original Shinobi first; repeat with Samurai if already owned.
8. Open **Menu** during combat. Verify held attack/guard releases, Resume works,
   and **Leave practice** returns both clients cleanly to online menus. Create a
   second room and play again to test server recycling. Private practice uses
   temporary supplies and gives no credits, ranked rewards or campaign progress.

## Acceptance checklist — record results, do not assume a pass

| Case | Expected result |
|---|---|
| Both phones on different networks | Sign-in, room join, secure admission and countdown work |
| Sustained controls and combat | No stuck guard/charge, duplicate damage or continuously reset animations |
| Open/close match menu | No global pause; held controls release and work again on a fresh press |
| Back/Leave during connection | Return to a usable menu; late replies do not reopen the match |
| Start another private room | Server capacity is recycled; both accounts can join again |
| Wi-Fi ↔ cellular switch, airplane mode or background app | A dropped connection cancels private practice with a usable menu; **automatic match reconnect is not implemented** |
| Restart the app after disconnect | Sign in again; leave any restored older allocation, then create a new room |
| Account/room misuse | Wrong password/code or the same account in another active room gets an error |
| Server unreachable | Connection fails/times out instead of hanging or silently using plaintext |
| Return to offline campaign | Saves, stock, credits and settings are intact except intended offline actions |

Repeat on Low and High graphics. Record phone model, Android version, graphics
preset/frame cap, connection/carrier, test duration, heating and observed latency
or hitching. Use the phone/vendor FPS overlay if available; otherwise mark FPS
**unmeasured**. A 60 FPS cap or 60 FPS screen recording is not a measured game FPS.
Capture a short normal-speed fight; note whether recording itself lowers performance.

For a failure, save the exact menu message, phone role/network, approximate time
and server logs from that time. Optional app-scoped Android logging, started while
the game is open in a second terminal:

```powershell
$adb = "$env:LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
$appProcessId = (& $adb -s PHONE_SERIAL shell pidof -s org.sekiromobile.game).Trim()
& $adb -s PHONE_SERIAL logcat --pid=$appProcessId -v threadtime > phone-A-logcat.txt
```

Stop with Ctrl+C. Restart the capture if the app restarts and gets a new PID.
Share relevant errors, not account credentials, backend tokens or private config.

## Server operator: concrete Windows pilot setup

This is a setup procedure with templates, **not a deployed or WAN-validated
service**. It uses the currently tested Windows Godot/Nakama platform. A Linux
dedicated deployment still needs separate validation. Keep the host awake, and
keep PostgreSQL, Nakama, the HTTPS proxy and the dedicated process running for
the entire test. The automated `test_online_backend.py` runner stops its own
services on completion; it is not a persistent phone-test server.

Use a Windows host with public IPv4 and a public DNS domain. Your current PC can
serve if its router/ISP permits inbound forwarding. If your connection is behind
carrier-grade NAT and cannot accept inbound traffic, use a host that can. An
HTTP-only tunnel does not carry the separate UDP game connection.

| Public port | Route to | Purpose |
|---|---|---|
| TCP 80 / 443 | HTTPS proxy on the server | Certificate provisioning / account-room API |
| UDP 7777 | Godot process, same internal port | Protected gameplay |
| Database 15432, API 17350, console 17351 | **Loopback only** | Internal services; do not forward these |

Set the API domain's A record to the public IPv4. If using a router, forward the
public ports to this Windows host and allow them through its firewall. Keep the
advertised UDP port and actual forwarded port the same. Caddy's
[HTTPS prerequisites](https://caddyserver.com/docs/quick-starts/https) and
[reverse-proxy configuration](https://caddyserver.com/docs/caddyfile/directives/reverse_proxy)
explain the proxy side.

### 1. Persistent private database and backend config

Create `C:/MortalBladeServer/private` outside this repository. Copy
[nakama.example.yml](../backend/phone-test/nakama.example.yml) there as `nakama.yml`.
Update `runtime.path` if the project lives elsewhere. Replace every `REPLACE_*`
value with independent random hex values (32 random bytes represented by 64 hex
characters is suitable). Use a separate hex database password and enter that
same password at initialization below. Keep the filled config private.

With installed PostgreSQL 17, initialize a **new** cluster; do not point this at an
existing cluster or the automated test's `builds/online/run-*` data:

```powershell
$pg = 'C:/Program Files/PostgreSQL/17/bin'
& "$pg/initdb.exe" -D C:/MortalBladeServer/postgres -U mortalblade -A scram-sha-256 --pwprompt --encoding=UTF8 --locale=C
& "$pg/pg_ctl.exe" -D C:/MortalBladeServer/postgres -l C:/MortalBladeServer/postgres.log -w start -o '-h 127.0.0.1 -p 15432'
& "$pg/createdb.exe" -h 127.0.0.1 -p 15432 -U mortalblade -W nakama
```

The first and third commands prompt for the chosen password. Initialization and
database creation are one-time steps. Port 15432 must be free; do not run the
automated local backend suite at the same time as this pilot.

From the project root, with the already downloaded pinned Nakama executable:

```powershell
& ./builds/online/tools/nakama.exe migrate up --config C:/MortalBladeServer/private/nakama.yml
& ./builds/online/tools/nakama.exe --config C:/MortalBladeServer/private/nakama.yml
```

The executable is cached by the existing local backend test runner. On another
host obtain the matching official Nakama 3.42.0 binary as described in
[backend setup](../backend/README.md). Keep Nakama running in this terminal.
Configuration fields follow the [official Nakama configuration reference](https://heroiclabs.com/docs/nakama/getting-started/configuration/).

### 2. Public HTTPS API

Copy [Caddyfile.example](../backend/phone-test/Caddyfile.example) outside the project
as `C:/MortalBladeServer/Caddyfile`, replace its hostname, install Caddy from its
official distribution, and run in another terminal:

```powershell
caddy run --config C:/MortalBladeServer/Caddyfile --adapter caddyfile
```

The proxy routes HTTPS to loopback `127.0.0.1:17350`; it does not host the game
UDP socket. Verify `/healthcheck` from mobile data before testing accounts.

### 3. Dedicated game identity and environment

From the project root:

```powershell
godot --headless --path . --script res://tools/create_dtls_identity.gd -- --name game.YOUR-DOMAIN.example --output C:/MortalBladeServer/private/game-identity
```

Use your chosen real DNS-style certificate name. This is a separate 90-day DTLS
game certificate; its public identity is delivered by the HTTPS backend. The
phone does not need DNS resolution for this name because the game advertises
its IPv4 separately. Keep `game.key` on the server. Do not rerun over an existing
identity directory; the utility refuses to overwrite it.

Copy [server.env.example](../backend/server.env.example) to
`C:/MortalBladeServer/private/server.env` and fill:

```text
MB_BACKEND_URL=https://YOUR-REAL-API-HOST
MB_BACKEND_RUNTIME_KEY=THE_RUNTIME_HTTP_KEY_FROM_YOUR_PRIVATE_NAKAMA_CONFIG
MB_LOCAL_DEVELOPMENT=0
MB_SERVER_ID=phone-test-1
MB_SERVER_REGION=local
MB_SERVER_PUBLIC_IPV4=YOUR_REAL_PUBLIC_IPV4
MB_DTLS_NAME=THE_NAME_USED_TO_GENERATE_GAME_CERTIFICATE
MB_DTLS_CERT_PATH=C:/MortalBladeServer/private/game-identity/game.crt
MB_DTLS_KEY_PATH=C:/MortalBladeServer/private/game-identity/game.key
```

The server ID must appear in Nakama's `MB_SERVER_IDS`, and the runtime key must
match `runtime.http_key`. The certificate name must match exactly. These secret
values are operator settings, not phone settings.

Load the file as environment variables in a dedicated PowerShell terminal without
evaluating it as shell code, then start the matching source with Godot 4.7.2:

```powershell
foreach ($serverSetting in Get-Content C:/MortalBladeServer/private/server.env) {
    if ($serverSetting -match '^[A-Z][A-Z0-9_]*=') {
        $serverEntry = $serverSetting -split '=', 2
        [Environment]::SetEnvironmentVariable($serverEntry[0], $serverEntry[1], 'Process')
    }
}
godot --headless --path . -- --server --online-server --bind 0.0.0.0 --port 7777
```

Run from this exact project source, not an older checkout. Successful registration
prints `ONLINE_ADMISSION_READY rules=b740c2d88e2b0b1cf567d081a0385887214ae76bc69c9154d2d6a5cf451953f5`.
If it differs, confirm Godot version, source and physics settings before testing.
One dedicated process supports one two-player room. Keep this terminal running.

After the session, Ctrl+C stops foreground services. Stop the private database
gracefully with `pg_ctl.exe -D C:/MortalBladeServer/postgres -w stop -m fast`.
Retain the private database if you want test accounts available next time. On a
later start, start the existing cluster rather than initializing a second time.

## Troubleshooting

| Symptom | Check |
|---|---|
| Save connection rejected | Use HTTPS origin only; no API path, query or embedded credentials |
| Browser health check fails on mobile data | DNS, proxy certificate, TCP 80/443 forwarding/firewall and Nakama listener |
| Sign-in fails | Public client key, credentials, backend availability and phone/server clock |
| No compatible server available | Running registered game process, backend allowlisted ID, same region and matching contract/fingerprint |
| Room works but secure game connection times out | Advertised public IPv4, UDP 7777 forwarding/firewall, backend-distributed certificate/name and expiry; HTTPS success alone does not test UDP |
| Incompatible build | Update both phones and dedicated source together; this build uses DTLS contract 13 |
| Already in an active room / previous match found | Sign in, leave the restored allocation, then create a fresh room |
| Dropped connection does not resume | Expected current limitation; no authenticated match reconnect yet |
| Certificate error | Correct domain/trust/clock/expiry; do not disable verification or downgrade to HTTP/plaintext |

Classic, Ranked, trusted online rewards, account recovery and production hosting
operations remain outside this pilot. See [online batch 4](multiplayer_compatibility/ONLINE_BATCH_4.md)
for implementation details and completed local evidence.
