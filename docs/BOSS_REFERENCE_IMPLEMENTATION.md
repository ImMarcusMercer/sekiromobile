# Dusk Father and Last Oath reference implementation

29 November 2026. [In-engine comparison gallery](boss_pressure_evidence/index.html) · [Reference findings](BOSS_GAMEPLAY_REFERENCE_FINDINGS.md).

## Implemented scope

Only Dusk Father and The Last Oath receive this combat update. Other bosses and normal enemies remain deferred.

- Dedicated pressure director: oblique approaches, purposeful engagement distances, bounded guarded exits after exchanges and re-entry. It uses existing delayed observations and attack history, not future commands. Moving guard grants no free perfect deflection.
- Dusk's ordinary sword attacks gain collision-owned committed steps and original full-body choreography. Existing projectile/closing, Veteran's Test, Dragon Flash and Mikiri/vault/backstab identities remain. Father-specific phase changes were not invented from the mislabeled Great Shinobi Owl clip.
- Last Oath's three existing lives now escalate **sword → sword/polearm/ranged → mixed weapons plus lightning**. Equipment/storm transitions follow actual heart loss and wait for execution locks. Lightning is eligible at full final-life health. Two weapon-pool indices remain internally; `encounter_phase()` identifies the three lives.
- Oath sequences gain authored lateral/forward steps and a retreat during volley preparation. Point-blank reserved polearm specials back into legal entry range without rolling another special decision.
- Thirteen original Blender control actions drive pelvis loading, torso rotation, hand paths, foot lift/replant and follow-through through existing adapters. Grips are re-solved after torso smoothing. Support feet retain world contacts and release for authored lifts/airborne motion.
- Short directional steel arcs originate at the visible blade at contact time. Existing effect presets retain one core layer on Low. No replacement mesh, global lighting manager or additional bloom was added.
- Final-life lightning now has a small branched corona following the animated weapon and a short strike at the existing lane contact event. The lane warning remains visible with reduced opacity. These effects add no hit or damage event.

## Balance and compatibility

Shared `CombatRules` is byte-identical to the source snapshot: damage, attack profiles, the **180 ms deflect window**, shared recovery constants and capacity remain unchanged. Existing attack IDs and startup/contact/recovery clocks are retained. There is no additional damage emitter. Hearts, progression, economy, saves and network authority remain intact.

Intentional encounter changes are phase triggers, movement/selection and passive posture recovery for **non-player father/oath actors only**. A smooth vitality curve multiplies existing recovery by **2.2 at full health**, falling to **.65 at or below 25% health**. Full-health guarding recovery becomes 118.8 posture/second; at 25% health it becomes 11.7/second. Existing delays, deflection posture rewards and the separate 30% channel remain. Capacity stays 800. Every other actor receives multiplier 1.

Compatibility build: `mortal-blade-boss-pressure-23`. The fingerprint includes new encounter policy/tuning. RPC and snapshot layouts are unchanged; peers must install the same updated build.

## Evidence

- Matched **50-second** GL Compatibility movies use the same initial positions, seeds, player equipment and input policies. Five ten-second segments: Dusk spam, Dusk balanced, Oath sword, Oath mixed and Oath final-life mixed. Later exchanges naturally diverge. The last segment does not guarantee a random lightning selection within ten seconds.
- Separate **13-second scripted demonstration** exercises actual heart-loss transitions, mixed choreography and full-health final-life lightning. It is labeled separately from autonomous AI trials.
- Targeted **30/60/120 Hz** tests pass for phase lifecycle, execution cleanup/locks, committed movement without contact-clock changes, unsupported-ground rejection, bounded exits and scope isolation. A live controller test checks point-blank special re-entry without a new budget roll.
- **92 named moves** pass lifecycle checks. Combat authority, network compatibility, anti-spam and focused One Mind defense pass. One Mind produces a dodge followed by six guarded burst contacts; its test now waits for the current delayed burst.
- Legacy rhythm/ordinary-enemy movement checks pass after isolating the test's legacy-AI preference and save paths. No ordinary-enemy behavior was changed.
- **924 deformation samples** cover 11 Dusk sword clips and 33 Oath clips, all finite. Dusk's imported palm alignment passes the 4 cm gate. A moving-root support-foot test measures approximately **3.4 cm** horizontal drift. Last Oath retains its existing source rig, so no native-retarget error is claimed for it. Numerical checks do not certify finger, clothing or mesh-intersection perfection.

## Seeded comparison

Five seeds per policy/boss/revision: **60 matched trials**, isolated flat duel, no hazards/adds, 160-second limit. Counts below are player wins / losses / timeouts. A timeout is not a loss.

| Boss / policy | Before | Updated |
| --- | --- | --- |
| Dusk / repeated basics | 0 / 5 / 0 | 0 / 5 / 0 |
| Dusk / deflection-focused | 5 / 0 / 0 | 5 / 0 / 0 |
| Dusk / balanced | 5 / 0 / 0 | 5 / 0 / 0 |
| Oath / repeated basics | 1 / 4 / 0 | 1 / 4 / 0 |
| Oath / deflection-focused | 5 / 0 / 0 | 5 / 0 / 0 |
| Oath / balanced | 5 / 0 / 0 | 4 / 0 / 1 |

The timed-out balanced seed won at **163.7 seconds** when separately extended to a 300-second limit, retaining one player heart. This does not replace the original timeout. The small cohort does not establish a universal anti-spam guarantee or improved win rate: repeated-basic outcomes are unchanged in this cohort. Full rows and medians are linked in the gallery.

## Sources and rollback

Owner-provided videos were studied locally. No third-party clips, models or textures were extracted, uploaded or newly promoted. Blender MCP was listed but could not connect to localhost:9876. Installed **Blender 4.2.3 LTS** ran locally in background mode; no Tripo operation was invoked.

Editable source: `art_sources/boss_reference/boss_reference_controls.blend` (ignored source folder). Rebuild with `tools/asset_pipeline/build_boss_reference_motion.py`, then `tools/build_boss_reference.gd`. Runtime controls are `assets/characters/animations/boss_reference_motion.json`, `.tres`, and rebuilt `oath_choreography.tres`. These drive existing rigs; they are not new character meshes. [Manifest](boss_pressure_evidence/manifest.json) records source hashes and provenance.

Dirty-tree source backup: `asset_staging/boss_reference_implementation/source-before.zip`, hashes alongside it, and an isolated baseline project. The manifest lists changes against this snapshot, excluding attribution of unrelated pre-existing work.

## Limitations

The existing `combat_revision_smoke.gd` Samurai-player grip assertion fails on **both baseline and updated builds**, after the Mikiri/fall/manual-roll checks execute. Both logs are retained. It remains unresolved and is not reported as passing. Targeted Dusk/Oath checks are separate.

Movies use Godot 4.7.2 GL Compatibility on Intel Iris Xe with fixed 60 Hz simulation and offline encoding. Normal-speed playback is not real-time capture or an Android benchmark. Named physical-device frame times, memory, thermals and human review remain pending. Finger/cloth polish and the production-art milestone are not declared complete. No APK was rebuilt by this task.
