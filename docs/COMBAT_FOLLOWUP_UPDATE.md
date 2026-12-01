# Combat follow-up ? 29 November 2026

[Open screenshots and normal-speed engine recordings](combat_followup_evidence/index.html).

Implemented on the existing Original, Samurai and live Dusk Father rigs. Existing model/source files, stage layouts, saves, hearts and store prices remain intact. This is a runtime combat/animation/effects revision; APK/AAB and physical-phone acceptance are pending.

## Dragon Flash: diagonal slash, then shockwaves

Dusk Father's named `father_dragon_flash` is now a two-step sequence:

1. One large diagonal downward slash. Its authoritative contact is at **0.96s**, with recovery through **1.20s**. Base damage **90?110 HP / 100?120 posture**, reach **3.3m**. It uses the existing Fighter resolver and wall checks, with one hit per attack serial.
2. The shockwave phase begins after that recovery. It launches the first wave after **0.01s**, then a second **0.32s** later (subject to physics-step quantization). Each retains **35 HP / 45 posture**, speed **9m/s** and **1.4s** lifetime. The slash therefore precedes the traveling flash, rather than appearing simultaneously with each wave.

The slash has a dedicated 1.2-second animation copy so the diagonal pose matches its 0.96-second contact. The release continues the existing recovery pose. New effects add the large diagonal crescent, soft animated wind fibers, release flash, low ground gusts and dust. Effects use original procedural geometry, a small GL Compatibility shader and existing project textures. They add no independent damage loop. Cooldown remains **12s**; the complete named move can be selected at **1?10m**.

## Mortal Draw

- Store price remains **200 credits**, focus cost **50 once per activation**, cooldown **11s**.
- Each of its two cuts now deals **140?180 base HP**, up from 70?90; the full combo can deal **280?360 HP** before defense/modifiers.
- Projected reach increases from **3.7m to 6.5m**, width 4.8m. Existing posture damage stays **100?125 per cut**.
- Contacts remain at **0.62s** and **1.25s**, with the action ending at **2.12s**. Each resolves once through Fighter's existing wall-checked volume; the crimson trail advances outward as its presentation effect. There is no additional projectile damage source or doubled close-range hit.
- Focus/cooldown/ownership gates and interruption remain enforced. The store description now explains the cost and projected reach. The original project-authored crimson weapon is reused; the quarantined noncommercial source remains unused.

## Full posture and protected recovery

Full posture is now tracked as pending recovery during committed enemy perilous attacks and Dusk Father's Mikiri/vault/backstab sequence. It clears when the protected recovery completes instead of adding a second stagger.

- A committed perilous attacker finishes the attack/recovery and then resets posture to zero.
- A victim whose perilous hit already caused a posture stagger gets that single stagger, then zero posture on recovery.
- The countered player stays captured through Father's backstab. A full-posture Mikiri does not leave a stale stagger timer beneath the backstab/prone animation. Full posture clears after the player finishes the directional get-up roll. The existing prone wait still requires dash movement to recover.
- Father's own full posture clears after his counter recovery. A sweep counter/head-stomp posture break likewise recovers once, then clears posture.
- Health damage, heart loss and valid counters still resolve normally; full posture itself does not spend a heart. Ordinary posture breaks retain their existing behavior.

## Readable sweeps and jump follow-up

All NPC sweep-category melee attacks, including expanded-weapon and scripted boss sweeps, use a **3.8m low circular radius** (or larger existing reach), with contact height 0.18m and thickness 0.25m. A low circular cue, low weapon/body preparation and brighter strike arc distinguish them from thrusts and overheads. Both the warning and collision area are jumpable.

Standard sweeps have a **0.4s held preparation**, replacing the former 0.55s hold. Their existing 0.72s strike startup remains, so the standard total time to contact is **1.12s**, plus 0.4s recovery. Longer authored boss/weapon tells are retained, including Last Oath's existing 0.64s scripted sweep. The runtime copy of the stored animation library is retimed to match; editable source libraries are preserved.

**Controls:** Press Jump during a sweep. A 0.4-second input buffer can perform the first counter once airborne and within **4m**; it retains **160 posture damage / 15 focus gain**. The initial counter has a stronger upward bounce and a brief, collision-aware approach toward the enemy when the stick is neutral or points toward them. Dash/hit cancellation and walls still apply.

After success, press Jump again within **1.25s**, near the enemy's upper body/head (**1.1m horizontal reach**, appropriate vertical proximity). The additional stomp deals **90 posture**, once per successful initial counter:

- **Joystick held:** jump away in that world-space direction, with a short upward bounce and 5m/s horizontal escape for 0.35s.
- **Neutral joystick:** drop vertically with zero commanded horizontal escape.

The follow-up is consumed on use, expiry, landing or interruption. Repeated packets/extra presses do not replay its posture damage. Jump animation receives a downward foot/stomp pose. The existing sweep HUD hint describes the new input sequence.

## Validation

Passed:

- **30/60Hz mechanics:** focus rejection below 50, one focus payment, two projected Mortal Draw contacts at 5.6m, updated damage range, protected perilous recovery, single posture stagger, directional and neutral head stomp, and repeat-use rejection.
- A grounded one-press buffered sweep counter; all boss profile sweep volumes; grounded side targets hit by the wider circle and airborne targets clearing it.
- Full-posture Father Mikiri/vault/backstab/fall/directional-roll recovery, with both actors resetting posture and no additional posture-break event.
- Single diagonal Dragon Flash strike before exactly two shockwave spawns.
- Existing **30/60Hz boss sequences**, Oath contact clocks, Mikiri/jump counterplay, parry rhythms, cooldowns, phase gates and special-selection budget.
- Authenticated Art/jump inputs, duplicate-packet rejection, two authority-owned Mortal Draw contacts, weapon and directional-roll snapshots; One Mind finisher and timeout cancellation.
- Stored perilous clip alignment, committed facing, non-interruptible preparation and health/heart handling.
- Existing **488 reference-pose samples** across both player rigs remain finite, constant-length and clear of the conservative forearm/torso proxy. This is not exhaustive triangle-level self-collision testing for every boss mesh.

[Curated logs](combat_followup_evidence/logs/) contain the executed results. Code contract is now **`mortal-blade-combat-recovery-20`**, fingerprint **`27f5dcaa52be08c1273945003a1f0d4d915994e5147a7b5530b11e6953d37972`**. Both phones and any dedicated server need matching rebuilt versions. The existing APK/AAB artifacts retain their older code.

## Evidence and limits

Two **21.52s / 1280?720 / 60fps** recordings show the existing player models and actual imported Dusk Father in Godot 4.7.2 GL Compatibility. They include projected Mortal Draw hitting the distant opponent, slash-before-shockwave, sweep preparation, the first counter and directional/neutral stomp. These use scripted input in an isolated review courtyard and fixed 60Hz simulation; playback is normal speed. Offline MovieWriter render/encoding time is not a physical Android benchmark. No production-art score or physical-device performance approval is claimed.

Low graphics retain the cue and main effects with fewer ribbon segments/layers. No bloom or additional shadowed lights are required. Phone frame times, memory, thermals and final subjective effect/skin-contact polish remain pending. Close head/shoulder contacts use reach checks and existing procedural foot poses, rather than newly captured or imported animation clips.

Editable sources remain the Godot scripts and new `assets/shaders/wind_wave.gdshader`; existing rigs and weapon source assets were retained. No Blender/Tripo operation, third-party upload, paid generation or new character promotion occurred in this update. Reversible source backup: `builds/combat-followup-backup/before.zip`. Historical reference videos and earlier evidence were preserved.

## APK delivery — 29 November 2026

Both normal and Test APKs were rebuilt as **1.8.2 (13)** with this update. Files: `builds/android/MortalBlade.apk` and `builds/android/MortalBlade-BossTest.apk` (launcher name Mortal Blade Test). Normal release has Dev/Free Mode hidden; the debug Test flavor enables them. Both retain their previous package/signing identities. Current compiled combat code, engine/feature gates, source exclusions, 60 map imports, model imports, signatures and ZIP/ELF 16 KB alignment passed artifact checks; receipts are `builds/android/release-verification.json` and `boss-test-verification.json`. Physical Android installation, LAN and performance acceptance remain pending. The AAB is unchanged.
