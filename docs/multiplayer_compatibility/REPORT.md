# Mortal Blade 1.6.1 ? multiplayer compatibility audit

Date: 2026-11-22. Tested with Godot 4.7.2 on Windows using real ENet loopback connections, separate server/client processes, and graphical Samurai replicas. No connected Android devices or public matchmaking server were available.

## Verdict

**Private LAN practice passes the exercised local tests after the fixes below. Internet matchmaking, Classic and Ranked are not implemented. Cross-device Android and WAN play are not certified by this audit.**

| Feature | Status and evidence |
| --- | --- |
| Player host + one guest | ENet handshake, readiness, gameplay startup, results and disconnect tests pass |
| Dedicated server + two guests | ENet transport, loading barrier, auto-start, combat/result/deathblow tests pass |
| Version/build mismatch | Rejected at handshake; fingerprint now includes current combat tuning, engine version and physics rate |
| Room-full, unreachable host, cancelled startup | Exercised; controlled rejection/timeout and return to lobby |
| Touch controls | Graphical two-process checks pass for guard/release, tap/hold attack, jump, enemy thrust kanji, item and art cooldown |
| Remapped keyboard and mixed input | Heavy remapped to B reaches authority; combined keyboard/touch guard survives a source release |
| Held guard and posture recovery | Authority now resumes held guard after an attack or hit lock; same 3-second/3x recovery contract |
| Deathblow and match result | Paired lock/impact, final state, idempotent result and input stop exercised for both topologies |
| Save/inventory isolation | Private combatant state uses temporary stock; authority/transport tests verify no persistent profile mutation |
| Samurai/katana | Graphical native model exercised; late skeleton callbacks during world teardown fixed |
| Android manifest | INTERNET and ACCESS_NETWORK_STATE enabled; release APK verified separately |
| Android-to-Android / Windows-to-Android | Hardware test still required; no phone attached to ADB |
| Classic / Ranked / public matchmaking | Menu placeholders explicitly show unavailable; no matchmaker, ranking backend or account service |
| WAN / NAT traversal / relay | No relay or NAT traversal service implemented; public routed connection and adverse-network conditions untested |
| Boss co-op / boss weapon replication | Not implemented: network practice creates two human fighters, without boss AI or boss weapon controllers |

## Fixes applied

1. `NetworkManager.compatibility_rules()` fingerprints the current guarded recovery, normal/thrust knockback, damage profiles, shared movement/action constants, engine version and physics tick rate. The explicit code contract changed from `1.6.0-lan-presentation-8` to `mortal-blade-lan-combat-9`. Old builds must be updated rather than admitted into different combat rules. Graphics presets, local character selection and touch layout do not split otherwise compatible peers.
2. `CombatAuthority` reapplies a held guard through the existing `begin_guard` action checks, matching offline held input. It does not bypass attack/heal/hit/stagger locks or create an enemy AI for a human actor. Attack ordering and damage remain server-owned.
3. `NetworkPracticeView` uses saved movement/action bindings, supports keyboard attack and guard, combines touch/mouse/key holds, clears holds on focus loss/menu opening, and updates its help/layout when preferences change. Discrete actions remain sequenced and acknowledged by the existing driver.
4. `SamuraiBase` disconnects its skeleton callback on exit and checks actor/source/target tree membership before reading world transforms. The imported humanoid and bridge adapters share the guard. This fixes actual get_global_transform errors on client world teardown.
5. Export version is now **1.6.1 (code 8)** in both presets. The production release still hides Dev Mode; Black Wolf remains excluded.

## Tests and an initial failed control scenario

Transport was exercised with real loopback sockets, not mocked RPC calls. Startup checks cover player-host and dedicated topologies, slow-loader timeout, and real world construction. Graphical tests inject touch/key events; this does not claim physical phone multi-touch validation.

The initial graphical item test failed because one peer's thrust reached the host after the host's own attack had recovered. The host was still in a real hit lock when the test tapped the flask; rejecting that input was correct. The harness now waits for both thrusts and the actor's action lock to recover, then waits for both healing confirmations before trying interrupting arts. No gameplay hit lock or healing rule was relaxed.

The startup harness accepts `--port-base` so concurrent suites can use distinct ports and keeps menu/dedicated-auto logs separate. Final logs and machine-readable results are included in this folder. `lan-thrust.png` is an actual frame captured by the graphical ENet control test; a still frame alone does not prove animation smoothness.

## Phone test procedure

1. Install **the new 1.6.1 APK on both devices**. Earlier 1.6.0 production/Boss Test builds are intentionally incompatible with this handshake.
2. Connect both devices to the same Wi-Fi/LAN. Open Multiplayer > Practice PvP.
3. On one device choose Host private room. On the other enter that host's displayed LAN IPv4 address and matching UDP port (default 7777), then Join.
4. Set loadouts and mark Ready on both devices; the host starts practice.
5. Check movement, attack/hold-thrust, guard release and recovery, perfect deflection, healing, arts, posture break/deathblow, match result, leave/rejoin and app focus loss. Confirm persistent inventory and campaign progress stay unchanged.

LAN client isolation, host firewall/router behavior, real Wi-Fi loss/jitter, thermals, battery use and sustained phone frame rate remain hardware/network test items. The protocol uses a 60 Hz host simulation, snapshots every three ticks, bounded stop-and-wait inputs, and buffered replica presentation. It has no certified high-latency rollback or lag compensation.

## Reproduce

```powershell
python tools/test_lan_transport.py --godot <godot-console.exe>
python tools/test_lan_startup.py --godot <godot-console.exe>
python tools/test_lan_startup.py --godot <godot-console.exe> --controls --port-base 17910
python tools/test_lan_startup.py --godot <godot-console.exe> --deathblow --port-base 18010
python tools/test_lan_startup.py --godot <godot-console.exe> --menu --port-base 18110
python tools/test_lan_startup.py --godot <godot-console.exe> --dedicated-start --port-base 18210
godot --headless --path . --script res://tests/network_compatibility_smoke.gd
```

Build output: `builds/android/MortalBlade.apk` (release, Dev Mode disabled), and `builds/android/MortalBlade-BossTest.apk` (explicit test flavor). Builds use the existing local Android signing key. This audit does not claim Play Store publishing readiness or a functioning internet service.
