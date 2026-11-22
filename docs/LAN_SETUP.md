# Private LAN foundation — 1.6.0

Status as of 2026-11-13. **Private LAN practice can launch from the menu.**
Host/guest and dedicated-server paths use authoritative fighters, input delivery,
snapshots, PvP deathblows and confirmed results. The arena uses a neutral floor.
Interpolation, full combat effects, mobile layout refinement and phone acceptance
remain pending. Accounts, Classic and Ranked remain future work.

User validation, 2026-11-10: lobby initialization and connections succeeded with
both host-plus-guest and a dedicated ENet listener. Ready / Not Ready worked.
Device models, network conditions and logs were not supplied; this records the
reported lobby result, not a combat or two-phone performance acceptance test.

Each fighter receives an independent loadout and temporary item stock.
The dated implementation sections below retain the history of earlier batches.

## Host plus guest

1. Use the same current build on both computers/devices, on the same LAN.
2. Open Multiplayer > Practice PvP.
3. On the host, select a UDP port (default 7777) and choose Host private room.
4. The host lists local IPv4 addresses. Use the address of the shared Wi-Fi/LAN
   adapter; VPN and other adapter addresses can also appear in that list.
5. On the guest, enter that IPv4 address and the same port, then Join room.
6. Both players mark Ready. The host presses Start practice. A dedicated server
   starts practice automatically when both clients are ready.
7. Leave/Cancel or Back closes the connection. Backgrounding the application
   also closes it; rejoin on return. Host migration/reconnect is not implemented.

The host occupies slot 0 and the guest slot 1. Rooms are unranked/private and do
not mutate inventory, XP, credits, unlocks or offline checkpoint state.

## Dedicated LAN lobby server

From the project root, with Godot on PATH:

```powershell
godot --headless --path . -- --server --bind 0.0.0.0 --port 7777
```

This creates a real ENet listener and skips construction of the main-menu scene.
The dedicated server has no player slot: two joining clients fill slots 0 and 1.
It prints startup diagnostics and closes after 60 seconds with no admitted or
pending players. After both clients mark Ready it loads the practice simulation,
waits for their initial snapshots, then starts the countdown.
Use `--bind 127.0.0.1` for desktop loopback tests. Ports must be 1024–65535.

If Windows Firewall blocks LAN hosting, allow only the chosen Godot executable
and inbound **UDP 7777** (or the configured port), on the **Private** network
profile and **LocalSubnet** remote scope. Do not disable the firewall. No firewall
settings are changed automatically by the project. Router client isolation can
prevent peers on the same Wi-Fi from communicating.

Android INTERNET and ACCESS_NETWORK_STATE export options are enabled in source.
APK rebuilt on 2026-11-13 (Asia/Manila): version 1.6.0, version code 5, with these permissions and contract `1.6.0-lan-effects-6`. Install `builds/android/SekiroMobile.apk` on both devices.
No Android/two-phone validation is claimed by the desktop loopback checks.

## Protocol and lifecycle

- Network autoload path: `/root/Network`, identical on server and clients.
- Protocol 1 uses code contract ID `1.6.0-lan-core-7` in current source.
  The code-5 APK predates the core combat additions. Export and install a matching
  build on both endpoints before testing current source.
- Compatibility fingerprint: SHA-256 of the explicit code contract plus runtime
  combat/item/moveset/profile data. It works with binary-exported scripts and is
  not a signature, executable-file hash, anti-cheat check or proof of identity.
  Bump the code contract ID when compatible-looking data hides a code/protocol
  change. Future asset/content manifests remain to be designed.
- Menu flow follows idle -> connecting -> lobby -> loading -> countdown -> running
  -> finished. Cancellation returns to the lobby. Connection loss or backgrounding
  returns to idle and restores the menu.
- Server issues a fresh random room epoch. Client responds with protocol,
  fingerprint and that epoch. Incompatible or stale handshakes are rejected.
- Server derives ownership from the transport sender; clients do not choose
  peer IDs or slots. Only admitted members may change their own readiness.
- Readiness requests carry the epoch, are rate-limited and ignore unchanged
  values. Membership changes clear readiness; two ready players are required.
- Reliable channel 0 carries lobby, startup, final state, result and impact events.
  Input uses unreliable-ordered channel 1 and snapshots use channel 2. The server
  routes traffic and owns the roster and fighter simulation.
- Two admitted players maximum. Additional transport slots permit a readable
  room-full rejection; pending peers have a five-second handshake deadline.
- Initial join has an eight-second deadline. ENet peer timeout parameters are
  8 / 1500 ms / 5000 ms, a starting point for lobby testing, not proven mobile
  combat latency targets.
- Closing resets peers, epoch, membership, readiness and pending admissions.

This is for private LAN development. Authentication, public-service abuse
protection, bounded gameplay packets, reconnect tickets and trusted results are
still required before any public/Ranked service is enabled.

## Reproducible validation

```powershell
python tools/test_lan_transport.py --godot "C:\path\to\Godot_console.exe"
godot --headless --path . --script tests/lan_menu_smoke.gd
```

The Python runner starts separate Godot processes with actual ENet traffic on
loopback. It checks both deployment topologies, incompatible builds, full rooms,
unreachable hosts, readiness/slot ownership, guest departures, actual CLI-server
startup and abrupt host termination. It terminates only its own child processes.
Tests use ports 17777–17781; another process occupying these ports is a test
environment error, not permission to terminate that process.

Logs default to `builds/validation/task5/`. These generated outputs are ignored
by Git. The menu smoke test can also run with the graphical renderer and writes
`user://lan_lobby_review.png`. Read logs for script/assertion errors even when
Godot exits with code 0.

API references used for this implementation:

- [Godot high-level multiplayer](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html)
- [Godot ENetPacketPeer lifecycle and timeouts](https://docs.godotengine.org/en/stable/classes/class_enetpacketpeer.html)

## Internal startup barrier (source batch 4)

Network/MatchFlow now implements a server-created match ID/configuration,
participant roster, arena selection, content fingerprint, explicit scene-ready
acknowledgments, 15-second loading timeout, 60-physics-tick server countdown and
reliable start/cancellation messages. Host/guest and dedicated configurations use
the same readiness gate; the dedicated simulation must also report loaded.
Late/stale acknowledgments do not start a match. New joins during startup/running
are rejected, and participant departure cancels the match back to lobby.

This API is not connected to a playable scene or the Ready button. Test clients
simulate loader completion; successful barrier tests do not demonstrate combat,
state replication, synchronized visual countdowns or phone performance.

Run the real separate-process ENet barrier checks with:

```powershell
python tools/test_lan_startup.py --godot "C:\path\to\Godot_console.exe"
```

Tests cover both topologies, stale/duplicate readiness, countdown/start, explicit
cancellation and loading timeout. Logs: builds/validation/task5/startup/.

## Connected world integration (2026-11-11)

The internal match startup API now supports begin(0, true), creating actual
server Fighters and snapshot-only client replicas on a neutral collision floor.
A reliable first snapshot gates client readiness. World input uses bounded byte
packets on channel 1; 20 Hz replaceable snapshots use channel 2. Each input sender
retries its current frame until its processed sequence is acknowledged, then
advances. Client replicas do not simulate damage or consume local inventory.

The startup runner now also drives real movement through both LAN topologies,
checks both fighters move on the server and clients, confirms acknowledgments,
checks client simulation ticks stay zero, and verifies cancellation cleanup.
These connected movement tests passed on desktop loopback. They do not validate
playable UI, actual phone input, visual quality, latency fairness or full PvP.
Normal lobby start remains disabled until those integrations are ready.

## Graphical practice inspection (2026-11-11)

Internal worlds now attach a local camera/HUD/joystick/buttons on graphical clients
and phone hosts. WASD moves, Space jumps, Shift dashes, LMB attacks/holds thrust,
RMB deflects/holds block, 1-3 select arts, and E/Q use temporary items. The view
sends queued input frames and never advances local Fighter simulation.

Run `python tools/test_lan_startup.py --graphical --godot <Godot_console.exe>` for
an automated graphical host/guest movement inspection. It disables live controls,
sends scripted movement, captures user://network_practice_review.png, and exits.
Live device input, safe areas, mapping and full combat presentation remain pending;
normal Ready still does not open this internal practice scene.

## Controls and results checks (2026-11-11)

Use `python tools/test_lan_startup.py --controls --godot <exe>` for graphical
injected-touch testing of actual controls and the input driver through ENet.
It checks guard/release, focus loss, quick attack and jump; this is not physical
phone validation. Use `--results` instead for host/guest and dedicated result
checks. Elimination fixtures are applied only on the server. Final actor state and
result are reliable and ordered; finished matches stop simulation and reject input.
Private results grant no progression. Logs are in startup/controls and startup/results
under builds/validation/task5. Normal lobby launch remains gated.

## PvP deathblow integration

Internal practice supports F / Deathblow button requests. The authority validates
posture/window/range/visibility, stages both actors, applies 35% HP damage once,
and releases survivors after the paired sequence. Posture opportunities last three
seconds; expiry leaves 75% posture. Clients apply replicated locks and clip phases.
Run `python tools/test_lan_startup.py --deathblow --godot <exe>` for real ENet remote
request tests in both topologies. Posture/low-HP opportunities are server fixtures.
Run `tests/network_deathblow_smoke.gd` for timing, nonlethal/lethal and expiry checks.
Logs: builds/validation/task5/startup/deathblow. Full visual/phone acceptance remains.

## Client movement smoothing (2026-11-13)

Clients now buffer movement for 100 ms and interpolate position/facing without
running local combat. Packet gaps hold the newest received pose. Large corrections,
heart changes, paired execution and final results clear visual offsets. Camera and
markers follow displayed positions. Local prediction and input latency work remain
pending; the client-controlled actor also has this presentation delay for now.

Run `tests/network_motion_buffer_smoke.gd` with Godot headless for deterministic
jitter, reordering, stall, reset and angle-wrap checks. Existing `--controls` and
`--deathblow` ENet checks cover integration. The source contract stays core-7 and
the code-5 APK still needs rebuilding. Earlier gated-launch notes above describe
historical batches; normal lobby launch is now enabled.

## Android rebuild - 2026-11-13

Rebuilt `builds/android/SekiroMobile.apk`: version **1.6.0**, Android code **6**,
network contract **1.6.0-lan-core-7**, including Batch 10 combat access/warnings
and Batch 11 movement interpolation. Export completed without script/export errors.
Verified v2/v3 signing, matching code-5 certificate, package/version, network
permissions and new motion script inclusion. Previous code-5 artifacts are preserved
in `builds/android/previous-code5`. Physical-phone validation of code 6 is pending.
SHA-256: `c8ed450507e66c4424d843028eff5f82a18d5ef42c0b4a699e094e50d66bd792`.

## Current Practice controls - 2026-11-15

Practice now uses the saved single-player button mapping, safe areas, touch size
and opacity. Use the centered posture bars and top-corner vitality/hearts. Arts
show their equipped names and icons. The camera follows the duel; movement is
camera-relative. Menu/Escape opens controls help, Resume and Leave; the match
continues and held inputs are released. PvP deathblows deal damage and supplies
are temporary. Current source contract: `1.6.0-lan-presentation-8` (older clients
are incompatible). Android 1.6.0/code 7 includes this presentation pass.
