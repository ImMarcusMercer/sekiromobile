# Last Oath: airborne lightning return and sidearm

> **Subsequent enemy-guard adjustment:** NPC enemies now block 98% of incoming blockable HP damage and receive the remaining 2% as chip (100 HP → 2 HP). Previously these blocks prevented all HP damage. Player guard, perfect deflections, posture damage and unblockable behavior are unchanged. Lethal chip follows the normal single-heart-loss path. Verified at 30/60/120 Hz by `tests/enemy_block_protection_smoke.gd`. Current compatibility build is `mortal-blade-enemy-block-25`, fingerprint `93fec2fe70b82e6352f0fa15e8293050c79fb84396741800ddc22e07fa89dfb0`; the storm evidence below records its earlier build.

Implemented 29 November 2026. [Actual Godot evidence](oath_storm_gun_evidence/index.html). This is the next Last Oath revision after [the two-boss pressure pass](BOSS_REFERENCE_IMPLEMENTATION.md). Other encounters retain their existing attacks and damage.

## Player controls

1. Watch Last Oath jump, suspend in the air and channel lightning, then slash to release it.
2. Time **Jump** so the lightning hits while airborne. A successful catch holds the damage and displays **ATTACK BEFORE LANDING**.
3. Press **Attack after the catch, before landing** to send it back to the caster. Holding Attack before the hit does not automatically return it. Both the usual attack press and direct attack requests use the same authoritative state.

Landing without returning applies the stored strike and shocks the player for **three seconds**. A grounded strike applies damage and the same stun immediately; guard or dash invulnerability does not cancel this lightning contact. Moving out of the marked lane still avoids contact. An attack after landing is too late.

## Current tuning

| Rule | Value |
| --- | --- |
| Last Oath lightning HP damage | 550–650 |
| Incoming lightning posture | 120 |
| Player shock | 3 seconds |
| Successful return | 650 HP / 300 posture to caster |
| Caster shock after return | 2 seconds, then a normal posture-break opportunity if full |
| Lightning cooldown | 7.5 seconds, formerly 12 |
| Eligibility | Final existing life, including full vitality |
| Selection | First preference on an available special-choice ticket |
| Special budget | Existing two tickets per ten decisions retained |
| Bullet volley | Five shots, .17 seconds apart, 26 units/second |
| Bullet damage | Existing projectile 35 HP / 45 posture; normal block/deflection rules |

The lightning damage increase, airborne catch/return, stun, projectile speed and cadence preference are explicit requested gameplay changes. The 180 ms deflect window, unrelated attack damage, heart count, campaign/save/economy logic and network authority are retained. Build compatibility is `mortal-blade-storm-return-24`; fingerprint `b3b4540bd50a5519b5532d2a89f5e0e7e9880690066e88cdb1d1fbb0465c98eb`. RPC/input verbs and snapshot layout are unchanged. Online practice currently has no Last Oath NPC; no online boss mode is introduced by this revision.

## Implementation

- `LightningState` owns capture, a single pending strike, return and stun. It uses actual airborne/floor state, accepts returns through descent until landing, and does not let an uninitialized floor result count as a jump. Return damage requires a living caster, range and a clear collision-world line of sight. Repeated input cannot return the same strike twice.
- Landing, death/heart loss and combat locks clear the appropriate state and visual aura. Stun uses simulation time, so pausing does not spend it. Full player posture resets after shock recovery, avoiding a second stagger. A returned strike can interrupt the caster's charged attack as the earned counter.
- Existing Fighter collision remains authoritative. The cast jumps at .18s, settles into suspension near .50s and holds until 1.95s; the existing final-life release remains at 1.85s. Ceiling collisions are respected; cancellation releases hover. Original torso/hand controls and tucked legs support the suspended channel and slash.
- Phase two and three use the new sidearm for their five-shot volleys, with a muzzle flash, small swept bullet tracers, original synthesized shot and recoil. A mixed sequence switches back to its spear thrust. Katana/spear identities remain. The pistol stows at the right hip when not firing. Gun grip, sight orientation and palm offset were inspected in Godot.
- Lightning charge, release, return and shock effects are presentation only; they do not add a damage source. The lane warning is retained. Other actors do not receive unused lightning animation libraries; players/Last Oath install them as needed.

## Validation and evidence

The dedicated suite passes at **30, 60 and 120 simulation Hz**: grounded damage through guard/dash, real airborne capture, single return, held-input behavior, exact stun duration, landing punishment, posture reset, heart cleanup, elevated channel/release/landing, gun/spear visibility and five bullet spawns with no melee emitter. A real wall blocks returned damage. An autonomous final-life AI run selected **four lightning casts in 60 simulated seconds**, all on existing legal special tickets. This is one seeded stationary-target scenario, not a universal cast-rate guarantee.

Existing 92-move lifecycle, anti-spam, One Mind defense, network compatibility and combat-authority suites pass. Deformation sampling remains finite across 924 Dusk/Oath poses. Existing Samurai-player grip limitations from the prior report remain separate; this task does not certify finger/cloth perfection.

The **26-second scripted GL Compatibility movie** demonstrates: five-shot gun volley; jump/catch/return; catch followed by missed return; grounded strike through guard. Its assertions verify actual state and health changes. It is a scripted demonstration, not an AI-balance trial. Source images and event logs are included. Offline fixed 60 Hz movie playback and desktop render timings are not Android frame-time, memory or thermal benchmarks. Actual-phone validation remains pending. No APK was rebuilt.

## Original sidearm source and rollback

The Stormlock sidearm and shot are original local creations; no third-party model, audio sample or source animation was extracted/uploaded. The Isshin reference was reviewed again for weapon sequencing. Blender MCP was exposed but could not connect to localhost:9876; installed Blender **4.2.3 LTS** ran locally. No Tripo operation was invoked.

- Editable source: `art_sources/oath_sidearm/stormlock_sidearm.blend` (ignored source folder).
- Runtime export: `assets/weapons/oath/stormlock_sidearm.glb` — **4,916 triangles, one mesh, four material surfaces, 344,804 bytes**. Unrigged rigid prop attached to the existing hand/hip sockets. No embedded animations or image textures. Materials use original albedo/metallic/roughness parameters; these are not baked PBR texture maps.
- Rebuild: `tools/asset_pipeline/build_oath_sidearm.py`. It also creates `assets/sounds/sfx/oath_sidearm.wav`: original deterministic synthesized transient, .22s, mono, 22,050 Hz, PCM16.
- Suspended-pose editable controls remain in `art_sources/boss_reference/boss_reference_controls.blend`, rebuilt with `build_boss_reference_motion.py` and `tools/build_boss_reference.gd`.
- Reversible source/animation backup: `asset_staging/oath_storm_gun/source-before.zip`, with hashes alongside it. Evidence manifest records current sources, export statistics and hashes.

No character mesh was promoted and no production-art milestone is declared complete.
