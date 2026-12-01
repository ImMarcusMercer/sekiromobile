# LAN Practice PvP ? Android match-start repair

28 November 2026. Reported symptom: room creation/join and ready states work, but Start returns the Android players to the PvP/lobby menu. No physical phone was connected for this session; the failure was reproduced with real ENet peers and a deliberate main-thread load stall.

## Reproduced cause

The ordinary desktop main-menu startup test passed. Adding a seven-second blocking model-load stall on the guest reproduced the failure: the host lost the guest and the guest reported ?Host disconnected. You can host or join another room.? ENet peers were configured with a five-second maximum disconnect timeout, even during synchronous model/texture/shader loading. The application-level startup deadline was fifteen seconds, so merely allowing longer asset loading at the scene layer could not prevent transport loss.

## Patch

- Apply a loading-only transport grace on both peers: 60-second timeout minimum / 90-second maximum. The bounded application loading deadline is now 60 seconds; the client retains its existing additional five-second allowance.
- Flush the reliable prepare message before the phone host starts synchronous model initialization. This lets the guest enter its loading grace even when the host's main thread is occupied.
- A graphical scene reports ready only after collision initialization, its first rendered frame, and (for a client) its first authoritative snapshot. This keeps first-use shader/texture warm-up inside the loading grace.
- Restore the existing normal transport timeouts when the match starts or startup returns to the lobby. Cancellation, disconnect handling and room readiness remain owned by the existing match flow.

Combat, damage, deflection, authority ownership, input packet schema, progression and saves are unchanged. Compatibility fingerprint remains `b43056751c0013a1d547a29d514c50fae9dcfa7ae039e544937fa394e24a9e45`; this transport/startup fix does not require a protocol or combat-rules change. Install the same newly patched APK on both phones: an older guest still has its old five-second loading timeout.

## Validation

| Test | Result |
|---|---|
| Real graphical menu, seven-second guest loading stall | PASS: both peers reach running and movement replicates |
| Real graphical menu, twenty-second guest loading stall | PASS: exceeds the old transport and scene deadlines |
| Real graphical menu, seven-second host loading stall | PASS: prepare flush/grace protects the guest |
| Full ENet startup matrix | PASS: peer host, dedicated host, timeout cancellation and actual practice-world movement |
| Graphical practice controls | PASS |
| Network combat compatibility | PASS; fingerprint unchanged |
| Approved maps as normal default: campaign and settings | PASS |

Clean logs and before-fix failure evidence: [evidence folder](lan_start_fix_evidence/logs/). [Scoped source diff](lan_start_fix_evidence/source-change.patch). Source backup: `builds/lan_start_fix_backup/before.zip`.

Reproduce a slow-phone case with `python tools/test_lan_startup.py --godot <Godot-console.exe> --menu --load-delay-ms 20000`; use `--host-load-delay-ms 7000` for host-side blocking. These deliberately stall a desktop loader; they are not physical Android measurements. No APK/AAB was rebuilt in this task and no remote server was deployed.

## Phone retest

Rebuild/install the same patched APK on both phones, connect to the same LAN, create/join the room, mark both Ready and start practice. Allow the first model/shader warm-up to finish. Confirm both enter countdown/duel, movement and attacks replicate, and leaving/rejoining still works. Repeat with the other phone hosting. If it still returns to the lobby, capture the exact status text and Android logcat; this fix addresses the reproduced loading-time disconnect, not an unobserved native process crash.

## Accepted maps

The owner's ?Maps are acceptable now? approval is recorded. Art Pass 2 is now the normal default and its assets are included in future Android exports; the old visuals remain available through the existing QA/rollback switch. Physical Android map-performance measurements remain separate from visual acceptance. Existing installed APKs are unchanged until rebuilt.

## APK rebuild — 28 November 2026

Production APK rebuilt as com.marcus.mortalblade version 1.8.1 (12), with accepted maps and this startup fix. Dev Mode is hidden. Release template, signing continuity with the official PlayTest APK, archive integrity and 16 KB ZIP alignment passed. Physical phone validation is pending. Install the same builds/android/MortalBlade.apk on both phones. The AAB remains unchanged.

