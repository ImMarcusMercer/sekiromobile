# Combat animation and VFX polish — 29 November 2026

Status: **implemented; owner visual review and physical Android testing pending**.
The 7–8/10 target is an art direction goal, not a verified score or production approval.

[Matched before/after review](combat_polish_evidence/index.html) · [verification](combat_polish_evidence/verification.json) · [sources and hashes](combat_polish_evidence/source-manifest.json) · [downloadable review ZIP](../builds/reviews/MortalBlade-Combat-Polish-Review.zip).

## What changed

The pass replaces arm-dominated signature presentations with original authored controls for pelvis translation/rotation, distributed chest rotation, staggered feet, grip/blade direction, support hand and recovery. Thirteen control Actions and thirteen baked 65-bone review Actions are editable in `art_sources/combat_polish/combat_choreography.blend`. The staged animated GLB is `asset_staging/combat_polish/combat_choreography_preview.glb`. Existing character geometry, textures, native skeletons and role assignments remain in use.

Blender 4.2.3 LTS was connected through the actual Blender MCP tools on loopback port 9876 in a task-owned factory workspace. The existing CC0 Universal Base rig was inspected: **65 bones, no supplied animation clips**. No Tripo operation, cloud processing, source animation extraction or third-party upload was performed. Existing license evidence is in `assets/characters/universal_base/License_Standard.txt`, its README and `source_manifest.json`. The new motion and shaders are original project work; no Sekiro model, animation or audio files were imported.

| Move | Integrated presentation | Preserved gameplay / qualification |
|---|---|---|
| One Mind hold | Lower pelvis, staggered stance, sheathing grip, restrained movement | Existing 30% movement multiplier and hold/release inputs |
| One Mind release | Compressed anticipation, upward draw, hip/chest transfer, held tension, six keyed changes of cut direction, grounded recovery | Existing dash, `.35` contact, 1.3-second pause, six contacts at `1.65…2.15`, optional finisher window |
| One Mind finisher | Separate loaded stance, transverse torso/hip drive, staggered feet and recovery | Existing `.24` startup, `.52` recovery and `.95 m` dash |
| Mortal Draw | Two distinct loaded/cut/follow-through poses, opposite torso turns, asymmetric feet and resettling | 50 focus once, two existing 140–180 HP contacts, `.62` / `1.25`, 6.5 m reach; existing approved original weapon |
| Dusk Father Dragon Flash | Two-hand preparation, coiled pelvis/chest, diagonal downstroke and held release posture | `.96` slash and existing second-step two-wave scheduling; no extra damage source |
| Ordinary sword attacks | Authored body/feet for light, reverse light and heavy; authored feet for thrust with its validated torso/hip control retained for clearance | Existing weapon/attack control paths, contact ownership, volumes and timings |
| Guard and deflection | Mirrored guard side handling, authored foot placement, restrained body compression and recovery | Existing upper-body guard/grip solver retained where larger torso changes failed clearance; no new defense window |
| Head stomp | Authored compression, tucked free leg, bounded target-relative striking foot and rebound | Explicit sweep correction below; native proportions retained |

`CombatChoreography` consumes the exported Godot AnimationLibrary through `BaseCharacterPose`. It does not own simulation, callbacks, damage or root travel. Existing rest-space adapters still drive the Samurai and assigned humanoids. Baked review bone tracks are **not** copied onto native bones. Uneven contact-key spacing initially produced cubic overshoot; runtime now uses bounded smoothstep interpolation matching the source review bake. The existing arm IK retains a safe, reachable solution instead of blindly retaining its final clearance trial. Interrupted singular orientation blends retain the current joint orientation.

Walking guard and held-Art stances add their authored offsets before the existing gait/ground-plant solve. They do not replace the final foot goals with a stationary pose. Manually clocked review fighters also derive gait cadence from actual root displacement.

## VFX and contact

- The new twelve-slot contact pool reuses spark geometry/material instances. Perfect deflection gets a sharp gold/white core, fast directional filaments and falling sparks. Normal block uses a smaller, weaker cue. Existing distinct block/deflect audio is retained; simulation never pauses for presentation.
- Clash locations use closest points on visible blade segments for all melee fighters, with a defender-steel fallback when gameplay proxies authorize contact with separated blades. Projectile contacts supply their existing trajectory contact to the same receiver. The former unconditional second deflection at projectile expiry was removed.
- Weapon trails sample the actual blade throughout the six rapid cuts and both Mortal Draw cuts. Ordinary sword contact windows also produce short trails. Trails remain separate from gameplay hit volumes.
- Original lightweight mesh/shader effects provide ragged steel cuts, dark crimson projected cuts and layered translucent pressure fronts. The wind front travels with the existing authoritative projectile. Existing telegraphs and hurt-region logic are retained.
- The existing graphics preferences control detail. Low uses one 12-segment stroke layer and one pressure front per wave; higher detail uses two 28-segment stroke layers and three fronts. Contact particle counts use the existing density setting. No additional post-processing or dynamic lights were introduced.

These effects are still an authored shader/mesh approach. They are not a fluid simulation, detailed cloth simulation or a substitute for refined character materials. Readability and overdraw on physical phones still need review.

## Explicit sweep change

The owner selected **90 posture on the second jump**, rather than moving the old combined 250 to it.

1. The first airborne sweep read arms the existing follow-up window. It adds **zero posture**, does not cancel or flinch the enemy, does not pull the player toward the target and does not add an automatic bounce.
2. A deliberate second jump in the existing head-contact range consumes the armed follow-up once. It deals **90 posture**, applies the counter reaction, and rebounds at **1.20 × `JUMP_SPEED`**. The existing 15-focus counter reward is paid here instead of on the first jump; it cannot be collected twice.
3. Joystick input retains the existing directional escape speed; neutral input now goes upward vertically with the higher rebound. Landing, interruption, range and one-use gates remain enforced.

The former first-jump 160 posture is removed. Full-posture counter recovery still resets once without an extra stagger. This is the intentional gameplay exception to the otherwise visual pass.

## Verification

- **488 signature-pose samples** across both player rigs: no sampled forearm/torso proxy intersections; minimum normalized proxy clearance approximately **1.023**.
- **1,320 guard samples**: both blade diagonals, entry/release, side changes and movement pass; minimum proxy clearance approximately **1.019**, arm-length drift below **0.000002 m**. These are conservative bone/ellipsoid checks, not exhaustive mesh collision proof.
- **648 player-rig samples**: native fingers/palm attachment and charge/thrust forearm clearance pass. The first larger authored thrust torso turn failed this gate; its previously tested torso/hip control is retained while the new foot placement remains active. The existing gait suite also passes native leg-length, forward-knee and hurt-volume checks.
- 30/60 Hz follow-up suite: 50-focus Mortal Draw, both 5.6 m contacts, zero-posture first jump, one-use 90-posture directional/neutral second jump, higher rebound, protected posture recovery, Father Mikiri/backstab/roll and Dragon Flash ordering pass.
- Choreography on/off test: both rigs retain identical signature damage rolls, posture, focus, hearts, contact timestamps/counts and deterministic events. Resting physics positions are compared with a 5 mm tolerance to allow capsule settling.
- Authenticated network Art inputs, duplicate rejection, timeout cancellation, exactly-once release/finisher, Mortal Draw contacts and down/roll/weapon snapshots pass.
- The staged Blender GLB imports into Godot with 65 bones and 13 actual bone-animation clips; 117 deformation samples have finite transforms. The runtime control library contains only value tracks and no method/damage callbacks.
- Existing special-skill/store/save, reference Art, peril wind-up and Oath sequence/counterplay/parry-rhythm suites pass. Three graphics presets pass pool capacity/cleanup and cosmetic-fingerprint invariance checks.
- Android preset resource export contains the new animation library, compiled scripts and byte-verified shaders; source/staging, review docs/tests, raw sources and removed Black Wolf stay excluded. This is a resource/export check, **not** an APK installation or device benchmark. APKs/AAB were not rebuilt for this pass.

Exact logs, source hashes, GLB statistics, rules and export receipt are linked from the verification JSON.

## Network preservation

The existing RPC/input/snapshot schema and code-contract identifier **`mortal-blade-combat-recovery-20`** remain unchanged. A full before/after runtime rules comparison proves every rule outside `sweep_revision` is identical, including damage bands, Arts, boss recipes, the 180 ms deflect window, phases, hearts and movement constants.

The intentional sweep correction is included in the compatibility fingerprint:

- Before: `27f5dcaa52be08c1273945003a1f0d4d915994e5147a7b5530b11e6953d37972`
- After: `328159fdc442213d7a080ab55e2c5f7ddd77500e5967b34535a3c6a5a39c175a`

Peers running the old sweep rewards must be updated together. Faking the old fingerprint would conceal different authoritative rules.

## Evidence and limits

Matched pairs show actual GL Compatibility renders in the upgraded Ember Rooftop with identical scripted input frames, seeds **2345 / 5432**, resolution **1280×720**, 60 Hz simulation, camera paths and 1× playback. Baseline code runs in an isolated copy restored from `asset_staging/combat_polish/source-before.zip`; the working project is not temporarily reverted. Sweep trajectories/rewards intentionally differ. Blood particles are decorative engine particles and are not a deterministic physics claim.

Additional gameplay-camera clips show movement, ordinary combinations, block/deflect and **exactly two jump inputs** with on-screen posture readouts and existing combat audio. The matched Art comparisons are silent. Blender images show the CC0 review rig, not concept art or a replacement production character. Its staged GLB omits production clothing/materials; actual native-model appearance is demonstrated by Godot footage.

Additional Samurai Low and Medium GL gameplay-camera clips retain the same core contact and two-jump test, alongside the High capture. They verify the visible core cues and scripted outcomes across presets, not physical-device performance.

All MovieWriter clips are fixed-frame captures at normal playback speed. Their CPU/GPU capture logs are recorded for reproducibility; they do not establish real-time FPS, memory, temperature or sustained performance on Android. **Named physical-device frame-time, memory and thermal tests remain pending.** Existing low-resolution character clothing, skinning/armor constraints, support-hand fitting and transitions still warrant close-up owner review. Cloth-to-body and armor self-contact are not exhaustively solved by the proxy tests.

## Sources and reproduction

- Editable source: `art_sources/combat_polish/combat_choreography.blend` (packed source images; control Actions and baked review Actions).
- Staged review export: `asset_staging/combat_polish/combat_choreography_preview.glb`.
- Runtime controls: `assets/characters/animations/combat_polish.json` and `combat_polish.tres`; the `.tres` is preloaded by the runtime adapter.
- Blender authoring/review tools: `tools/asset_pipeline/author_combat_polish.py`, `review_combat_blender.py`; run in the task-owned local Blender through MCP, not over a private scene. `tools/build_combat_polish.gd` converts exported control keys into the Godot library. Authoring regenerates the original source definitions; preserve artist-edited `.blend` files separately before regeneration.
- Artist edits can be exported with `tools/asset_pipeline/export_combat_controls.py`. It reads the saved control Action key times/values, rather than overwriting them with the source definitions. Read-only round-trip verification of all 13 Actions differs from runtime key values by at most **0.000000115**. Interpolation remains bounded smoothstep; Bezier handle changes are intentionally not exported. For a new review bone bake, pass its exported `clips` to the authoring tool as `AUTHORED_CLIPS_OVERRIDE`, then rebuild the Godot library and rerun clearance/combat gates.
- Capture: `tools/review_combat_polish.gd` (`--original` / `--samurai`, `--after` for the new output folder), `tools/review_combat_polish_gameplay.gd` for the gameplay camera. Baseline setup: `tools/prepare_combat_baseline.py`.
- Regression: `tests/combat_polish_smoke.gd` plus the existing suites listed above.
- Evidence/package: `python tools/package_combat_polish.py` after successful captures/export. `--verify-only` checks tests, rules and export without encoding video.

Rollback: preserve subsequent work first. The before ZIP contains the pre-pass scripts and animation libraries, including earlier uncommitted work. Restore only the files changed by this pass when reverting; do not replace the entire dirty project with a repository checkout. `CombatChoreography.enabled` is also a presentation-only body-motion fallback for isolated comparisons; it does not disable the new VFX or revert the explicitly requested sweep rule.
