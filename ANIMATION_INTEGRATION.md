# Live boss animation integration

## Current combat polish — 29 November 2026

[Combat polish report](docs/COMBAT_POLISH_UPDATE.md) and [matched Godot review](docs/combat_polish_evidence/index.html) describe the current pass. Thirteen original full-body Blender control Actions feed the existing 65-bone pose layer and native adapters; the staged bone-bake GLB is review-only. The live player/boss model assignments remain unchanged. New pooled steel-contact sparks, sampled blade trails and layered Art fronts are presentation-only.

The owner explicitly revised the sweep counter: first jump evades for zero posture; only the second head stomp deals 90 posture and rebounds higher. The unchanged RPC/schema contract now fingerprints that rule difference, so old peers must update together. Other combat data, 180 ms deflect window, Arts, damage, phases, progression and saves are preserved. Both-rig clearance, authority/snapshot, combat-timing and Android resource-export checks pass; owner visual approval and named physical-device performance checks remain pending. The historical integration notes below are not the current production-quality approval state.

The new models are now active in their assigned encounters for testing. The earlier Bridge-only promotion gate was superseded by the user's explicit full-integration request. The production art milestone remains incomplete.

## Implementation

`scripts/boss_models/registry.gd` selects by explicit boss identity, not generic enemy style, so normal campaign minions retain their prior visuals. Both Gate Warden appearances are available under Options > Graphics > Gate Warden appearance. The two wolves follow the existing sequential wave transition. Last Oath and Memory of the Father retain their previous models for the documented source/assignment reasons.

Native humanoid rigs follow the existing 65-bone control skeleton through rest-space mapping, IK and the game's existing authored clips. Native bone scale is preserved, fixing unit-conversion stretching. Orc's supplied left hand was parented to the right hand; runtime reparenting preserves its global bind placement. Bridge retains the previously tested two-hand polearm adapter. Unarmed Colossus/Demon fists use separate anticipation/contact/recovery and sweep arcs synchronized to existing attack clocks.

Unrigged Monk, TROLL, one RONIN figure and black wolf have fitted armatures, up to four smooth capsule influences per vertex, Armature modifiers and Godot GLB exports. Original UVs and geometry are retained. Sources and rig reports are in `art_source/boss_integration_runtime/`. TROLL's arm landmarks were adjusted after rendered checks. The selected RONIN figure is centered independently from the second supplied figure.

Quadrupeds use newly authored native-bone idle/walk/attack/hit/death libraries plus planted paw targets and limb IK. Editable `original_motion.tres` resources are used at runtime; the review tool can regenerate them from the source definitions. NONE of the supplied 98 wolf tracks is used or retained in the prepared GLB. The dragon uses its publisher-supplied swimming clip with root-travel suppression and existing attack-clock reaction layering. Collision remains the existing gameplay proxy; precise dragon body/contact correspondence remains rough.

No HP, posture, perfect-deflect window, AI pools, attack contact ownership, phase condition, progression or multiplayer protocol was altered. Dedicated authoritative servers skip the added presentation. The 180ms deflect window remains unchanged.

## Checks

- Thirteen actual assigned appearances loaded; 390 finite pose samples; real player melee and normal AI attack for every appearance. Final native-rig count and observations: `docs/boss_integration_runtime/checks.json`.
- Separate Samurai compatibility check passed 111 samples, real movement, melee, guard and deflect.
- The seven existing strict catalog/sequence/effect/all-stage/preview/continuity/combat suites passed.
- Actual GL screenshots include idle, guard, heavy attack, stagger and deathblow victim for each model. The 52-second silent overview is actual practice snippets at fixed 30Hz MovieWriter playback, not a real-time FPS measurement or complete fights. Hall's puzzle remains locked in its snippet; the second wolf is selected through the wave-transition harness.
- Android hardware performance is untested; the user will perform that test.

## Controls and rollback

Options > Graphics > Downloaded boss models switches all imported appearances on/off for the next match. Gate Warden has an independent Orc/Giant selector. Normal campaign saves are not rewritten to select models.

Checkpoint: `8fde10f`, tag `pre-boss-model-integration-20261120`. Work is on `work/boss-model-integration-20261120`. After preserving any later edits, checking out the checkpoint restores the pre-integration project. The separate Boss Test Android package also isolates phone data from the normal app.

## Reproduce

```powershell
python tools/prepare_boss_integration.py
python tools/build_boss_profiles.py
& 'C:\Program Files\Blender Foundation\Blender 4.2\blender.exe' --background --python tools/rig_boss_models.py
python tools/calibrate_boss_glbs.py
godot --headless --path . --editor --import --quit
godot --headless --path . --script tests/imported_bosses_smoke.gd
godot --path . --script tools/review_runtime_boss_models.gd
powershell -NoProfile -ExecutionPolicy Bypass -File tools/test_oath.ps1
godot --headless --path . --export-debug "Android Boss Test" builds/android/SekiroMobile-BossTest.apk
```

The calibrator reads actual glTF world-joint/inverse-bind transforms, not Blender helper bone-shape meshes. Always inspect engine errors in logs as well as exit codes.


## Mortal Blade AI/weapon experiment ? 2026-11-20

`BossWeaponController.install_clips` creates an editable Godot AnimationLibrary (`weapons/*`) from original control tracks: bow draw/hold/release/recovery, hammer lift/delay/contact/follow-through, spear extension/retraction/sweep, and a .40-second equipment transition. Character source-skeleton IK and native imported adapters use the same weapon grip control. The authoritative melee contact transform is stored by that builder and sampled by Fighter; arrows launch from Fighter contact, never an animation method track. Clips can be extracted/edited in Godot, with matching contact data kept in sync.

Marsh Colossus, Storm Heir and Bridge Guardian are the pilot assignments. Last Oath retains its existing oath animation library, sword/polearm equipment and precise timeline. No copyrighted Shogun source or wolf animation holds were promoted.

Actual screenshots and normal-speed captures: [AI evidence](docs/ai_evidence/index.html). These are prototype animations, not production motion approval. Native Colossus shoulder/hand weights, grouped-finger grips, weapon stowing, foot sliding, full-body heavy momentum, bow-to-katana transitions and bespoke Foley need further professional cleanup. Automatic existing rigs were reused; no new claim of manual professional rigging is made. Refinement should occur in the existing Blender sources and Godot control clips while preserving contact timestamps and the 180 ms deflect window.


Editable weapon clips are saved in `assets/characters/animations/boss_weapons.tres` and loaded by runtime without overwriting artist edits. `tools/review_mortal_blade.gd` is an explicit regeneration tool. The runtime reads each clip's authored contact control keys at its definition's startup timestamp into the simulation contact transform; it does not wait for a rendered skeleton or execute animation damage callbacks. Preserve those key timestamps when editing. `weapons/switch` is included in the same library.
