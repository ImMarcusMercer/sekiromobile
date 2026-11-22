"""Current experimental integration report; sources and checkpoint stay intact."""
from pathlib import Path
import json,struct
ROOT=Path(__file__).resolve().parents[1]
sources=json.loads((ROOT/'art_source/boss_integration_runtime/sources.json').read_text(encoding='utf-8'))
checks=json.loads((ROOT/'docs/boss_integration_runtime/checks.json').read_text(encoding='utf-8'))
roles={'warden_orc':'Gate Warden - Orc','warden_giant':'Gate Warden - Giant','storm':'Storm Heir','illusion':'Hall of Echoes','colossus':'Marsh Colossus','mist':'Mist Sentinel','father':'Dusk Father','guardian':'Bridge Guardian','dragon':'Sky Dragon','veil':'Veil Dancer','wolf_one':'Twin Beasts - first','wolf_two':'Twin Beasts - second','demon':'Ash Demon'}
rows=[]
for role,source in sources.items():
 raw=(ROOT/'assets/characters/boss_models'/role/'model.glb').read_bytes();size=struct.unpack_from('<I',raw,12)[0];data=json.loads(raw[20:20+size])
 tris=sum(data['accessors'][p['indices']]['count']//3 for m in data['meshes'] for p in m['primitives'])
 rows.append((role,source,data,tris))
manifest=['# Boss model integration manifest','','Updated 20 November 2026. **Experimental models are now enabled by default for the assigned campaign/reflection/seasonal encounters.** The user explicitly authorized live integration without triangle-count gating. This supersedes the earlier isolated-pilot status. It is not production-art or Android performance approval.','','Checkpoint: `8fde10f`, tag `pre-boss-model-integration-20261120`. Integration branch: `work/boss-model-integration-20261120`. Source downloads remain unchanged.','','| Boss / appearance | Source file | Runtime triangles | Native skin bones | Integration |','|---|---|---:|---:|---|']
credits=['# Asset credits and restrictions','','The following publisher credits apply to the experimental runtime copies. Original GLB metadata and public API snapshots remain under `art_source/boss_integration_v2/`; source hashes and conversion notices are under `art_source/boss_integration_runtime/`. CC BY labels are publisher claims, not independent ownership adjudication.','','| Role | Creator | Source | License |','|---|---|---|---|']
for role,source,data,tris in rows:
 result=next(r for r in checks['results'] if r['model']==role)
 manifest.append(f'| {roles[role]} | `{source["source_file"]}` | {tris:,} | {result["native_bones"]} | Enabled; experimental |')
 a=source['attribution'];credits.append(f'| {roles[role]} | {a.get("author", "Unknown")} | [{a.get("title", "Source")}]({a.get("source", "")}) | {a.get("license", "Unverified")} |')
manifest += ['','All appearances were loaded in their actual assigned encounter with 30 finite pose samples each, real player melee and a normal AI attack check. This is functional evidence, not a complete visual-quality verdict.','','## Status table','','| Boss | Import | Rig | Movement | Combat | Low | High | QA |','|---|---|---|---|---|---|---|---|']
for role in roles:
 manifest.append(f'| {roles[role]} | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |')
manifest += ['| The Last Oath supplied Shogun | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED |','| Memory of the Father new assignment | BLOCKED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | BLOCKED |','','Rig PARTIAL means a functioning weighted skin exists, with automatic weights or remaining deformation/grip/cloth limitations. Movement/Combat PARTIAL distinguish successful automated mechanics checks from complete manual visual acceptance. Low/High PARTIAL mean the existing rendering presets work with the same full-geometry runtime model; no new reduced mesh is claimed.','','## Source and geometry policy','','- All available low texture versions are used across rendering presets. They retain the supplied full base geometry. No decimation or polygon budget was applied.','- RONIN contains two side-by-side alternative figures. One complete figure is selected and rigged for Dusk Father; the supplied pair is preserved in `father_supplied_pair.blend` and the original download. The lower runtime triangle count is alternate-figure selection, not retopology.','- Monk, TROLL, RONIN and the second wolf have new experimental weighted rigs and editable `.blend` files.','- Orc native left-hand parenting was repaired while preserving global rest placement. Its original source is untouched.','- The first wolf retains its mesh/skin, but all 98 supplied animations, unused animation accessors and their binary views are removed. New original motion clips are used. Its separate mesh ownership still needs release provenance review.','- Last Oath remains on the existing working costume/rig: uploader explicitly identifies the selected Shogun as a Fortnite model posed for printing. Mortal Blade remains excluded as CC BY-NC. Memory of the Father remains unchanged because no separate replacement was assigned.','','[Full original-file inventory](docs/asset_selection_v2/new_assets_scan.json), [checks](docs/boss_integration_runtime/checks.json), [evidence gallery](docs/boss_integration_runtime/index.html).']
credits += ['','## Changes and restrictions','','- Native humanoid skins are driven by the existing game animation controls; source clip timing never owns damage. Existing live weapons replace incompatible attached display weapons. The Samurai player continues using its included katana.','- Monk, TROLL, RONIN and black wolf use new smooth four-influence capsule weights and fitted armatures. These are automatic prototype weights, not professional manual weight refinement. Editable source is retained.','- RONIN: one of two figures selected; solid cloth/skin materials corrected from omitted glTF metallicFactor (default 1) to dielectric behavior. A normal/base-color UV-set warning remains.','- Dragon: supplied publisher animation retained; emission reduced for readability. No new damage logic or resized collision added.','- First wolf: all supplied animation objects, accessors and curve binary views stripped. Only newly authored skeletal clips and paw IK run. Publisher model license is CC BY; independent mesh provenance remains unresolved for release.','- Mortal Blade high/low: the entire standalone weapon, every material and embedded map remains restricted by the noncommercial notice. It is not in production resources or the phone-test APK.','- Last Oath Shogun high/low: complete affected Fortnite-derived model remains excluded. Recoloring, renaming or rigging would not clear it.','- Existing Samurai source/katana credits remain under `ASSET_LICENSES.md` and Options > Asset Credits.','- All new runtime creator/source/license/modification records are displayed under Options > Asset Credits. This test integration is not release rights clearance or creator endorsement.']
animation='''# Live boss animation integration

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
& 'C:\\Program Files\\Blender Foundation\\Blender 4.2\\blender.exe' --background --python tools/rig_boss_models.py
python tools/calibrate_boss_glbs.py
godot --headless --path . --editor --import --quit
godot --headless --path . --script tests/imported_bosses_smoke.gd
godot --path . --script tools/review_runtime_boss_models.gd
powershell -NoProfile -ExecutionPolicy Bypass -File tools/test_oath.ps1
godot --headless --path . --export-debug "Android Boss Test" builds/android/SekiroMobile-BossTest.apk
```

The calibrator reads actual glTF world-joint/inverse-bind transforms, not Blender helper bone-shape meshes. Always inspect engine errors in logs as well as exit codes.
'''
qa='''# Boss visual QA — experimental phone build

The assigned models are integrated for user testing. They are **not certified production-quality art**. Functional smoke checks are passing; detailed deformation, material and physical-device acceptance remain PARTIAL/UNTESTED.

[Actual engine gallery](docs/boss_integration_runtime/index.html) and [raw checks](docs/boss_integration_runtime/checks.json).

## Known limitations

- Automatically weighted robes, armor, fingers, shoulders, hips and knees can pinch or intersect in extreme poses. No manual professional weight painting is claimed. RONIN material detail is inconsistent in the supplied scene; some pieces are solid colors. Its alternate figure is preserved separately.
- Native rigs have different finger counts and twists. Palm targets and finite matrices are not perfect fingertip wrapping or contact-quality proof. Some source attachments are hidden in favor of existing live game weapons.
- Colossus/Demon fist choreography and quadruped gait are experimental authored skeletal motion/IK. Some pose transitions and foot/paw plants can still slide or snap under rapid turns and interruptions.
- The dragon retains its prior logical encounter/collision proxy. The long visible body does not have newly authored per-segment hurtboxes. Its swimming clip and attack layering are a first integration, not a finished creature encounter redesign.
- Mist and Orc emit approximate specular/glossiness conversion warnings. The prepared RONIN emits a normal/base-color UV-set warning; exact source-shader parity is not established.
- The full second-wolf base mesh remains 1.91M triangles and the demon 388k. GPU memory, frame pacing, thermals and crashes on low-end devices are deliberately unresolved until hardware testing.
- New-model gameplay samples are short per-boss snippets, not complete winning fights or exhaustive combo/recovery certification. Existing Bridge full-encounter evidence remains historical evidence for that adapter.
- Wolf source animation provenance is unresolved, so supplied curves were completely removed. Separate mesh provenance and RONIN's source-component provenance remain release review concerns. Last Oath's explicitly Fortnite-derived replacement and Mortal Blade remain blocked.

## Results

Actual assigned encounter loads, 390 sampled poses, unchanged weapon roots, player melee and normal boss AI attacks passed. Seven existing strict suites and the Samurai regression passed. These do not turn every visual row into PASS. Original source files and a Git checkpoint are retained.

Android acceptance must come from the real phone. The dedicated Boss Test build displays measured FPS, recent frame p95 and Godot CPU allocations, and writes `user://boss_device_metrics.jsonl`. Allocations exclude GPU memory and are not total Android process RAM. No device FPS or performance score is claimed here.
'''
graphics='''# Graphics quality — integrated phone-test models

All rendering presets now use the prepared full-geometry models. The supplied low texture versions are used where available; the high/low source pairs have identical triangle counts. No decimation was applied. RONIN's smaller runtime mesh is one selected figure from a two-figure scene, not a reduced-detail LOD.

| Preset | Render scale | Shadow atlas | Particles | Frame cap |
|---|---:|---|---:|---:|
| Low | 0.6 | Off | 0.35 | 30 |
| Medium | 0.8 | 1024 | 0.65 | 60 |
| High | 1.0 | 2048 | 1.0 | 60 |

These existing settings change rendering cost, not physics, AI, reach or combat timing. Bridge uses its approved low texture model across every preset. Godot-generated distance LOD may still exist on imports; no validated reduced base mesh is claimed.

Options > Graphics includes Downloaded boss models and the Gate Warden appearance selector. Changes apply next match. Turning imported models off restores the prior presentation for comparisons.

## Android Boss Test

`builds/android/SekiroMobile-BossTest.apk` is a separately signed debug test flavor with package `org.sekiromobile.bosstest`. It installs beside the normal app and uses separate Android app data. The debug-only `boss_asset_testing` feature exposes Dev Mode for direct boss selection. Normal Android exports keep Dev Mode hidden.

The test flavor supports ARMv7 and ARM64. Version remains 1.6.0/code 7. GL Compatibility remains selected. The normal export preset retains its prior architectures and package ID. Runtime profiles/calibration/credits JSON are explicitly included; Downloads, lab sources and blocked source models are excluded.

The on-screen performance label and `user://boss_device_metrics.jsonl` report actual engine FPS, frame p95 over up to 300 samples, engine CPU allocation, process/physics time and draw calls. CPU allocation is not GPU memory or total Android RSS. ADB can retrieve the debug file through run-as when a device is attached. Hardware measurement has not been performed by the agent.

Shader caveats: specular/glossiness conversion is approximate for Orc/Mist; RONIN normal/albedo UV-set mismatch remains. Dielectric cloth/skin defaults were corrected on RONIN and excessive dragon emission reduced, without expensive screen effects.
'''
for name,content in [('BOSS_ASSET_MANIFEST.md','\n'.join(manifest)+'\n'),('ASSET_CREDITS.md','\n'.join(credits)+'\n'),('ANIMATION_INTEGRATION.md',animation),('BOSS_VISUAL_QA.md',qa),('GRAPHICS_QUALITY.md',graphics)]:
 (ROOT/name).write_text(content,encoding='utf-8')
print('Updated all five reports for live experimental integration.')
