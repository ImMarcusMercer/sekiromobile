# Ravine Bridge — Mountain Temple Pass

Implemented 2026-11-27 from [MAPS.md](MAPS.md), for visual review and physical-device testing. Other arena styles were not upgraded. This report does not mark the production-art or Android-quality gate complete.

[Open matched before/after screenshots, preset comparison and combat video](ravine_bridge_evidence/index.html).

## What changed

The Ravine Bridge now uses a separate, original visual kit: staggered weathered planks, softened timber edges, nail heads, mortised posts, collars, braces, under-deck stringers, trusses and supports. A tiled temple gate anchors the north end and a framed monastery/watch house anchors the south. Curved roofs include overlapping round tile caps, raised ridges, upturned finials, fascia, rafters and brackets. Stone lanterns and distant outbuildings supply context.

Below and beside the bridge are textured cliff masses, rock ledges, sparse pines and a deep valley. Three mountain layers, an original overcast panorama, inexpensive depth/height haze and two restrained wind banners replace the blank block horizon. Near timber/stone use actual PBR maps. Distant objects generally do not cast shadows; no volumetric fog, bloom stack or new physics was added.

The source kit is **157,896 triangles / 23 material-batched meshes / 11 materials**. Godot adds two small banner planes. It is original procedural environment modeling, not a copied Sekiro map or an AI-rendered concept image.

## Where it runs and how to revert

All uses of arena index **3** receive the visual layer: Ravine Bridge duels, its campaign/reflection encounters and the Free Training environment option. Other arena indices 0, 1, 2 and 4 retain their original geometry/collisions, verified by regression.

- Godot scene: `scenes/environments/RavineBridgeVisual.tscn`.
- Runtime visual controls: `scripts/environments/ravine_bridge_visual.gd`.
- Builder integration: `scripts/arena_builder.gd`.
- Optimized Blender GLB: `assets/environments/ravine_bridge/ravine_bridge.glb`.
- Editable Blender source: `art_sources/blender_work/ravine_bridge/mountain_pass.blend` (individual source modules plus merged export collection; six PBR images packed).
- Generator: `tools/asset_pipeline/build_ravine_bridge.py`; original sky source: `generate_ravine_sky.py` in the same folder. Built through the local Blender MCP worker; no Tripo generation was used.
- Fallback: set `ArenaBuilder.use_ravine_upgrade = false`. The original render geometry and collision construction remain available. Pre-change builder: `builds/ravine_bridge_backup/arena_builder-before.gd.txt`.

The original module collection is hidden in the `.blend` so the merged export is visible initially. Unhide **Editable modular source** to edit individual parts. Re-running the generator reconstructs the procedural design and will replace manual edits in this disposable work file; save a separate edited copy first.

## Collision, movement and encounter preservation

`tests/ravine_bridge_environment_smoke.gd` compares the actual old/new contracts and exercises real Fighter movement:

| Contract | Result |
|---|---|
| Deck | Original 11 × 30 × 0.6 m box, centered at (0, -0.3, 0); top y=0 |
| Rails | Original two 0.3 × 1.3 × 30 m boxes at x=±5.4, y=0.65 |
| End barriers | Original two 11 × 2 × 0.4 m boxes at z=±14.5, y=1 |
| New decorative collision | None; five original collision bodies total |
| Ground/edge checks | 15 floor rays at y=0; four side/end barrier queries pass |
| Player/boss spawns and initial camera | Old/new transforms equal |
| Traversal | Movement, jump/landing, dash and AI center-lane steering pass |
| Boss attacks | Existing thrust and sweep start and run in the retained bounds |
| Navigation | Existing collision-query steering retained; no navmesh existed or was added |
| Rebuilding an arena in the same frame | New visual layer binds its own sky/light resources; repeated-build check passes |
| Other arenas | Geometry counts and collision contracts for 0/1/2/4 unchanged |
| Progress/network rules | Profile unchanged; compatibility fingerprint unchanged |

Visible rails and end crossbars indicate the retained barriers. The underlying rail/end collision remains solid even between decorative slats; this preserves the previous camera/edge behavior. Combat rules, 180 ms deflection, attack timing, boss phases, hazard ownership, saves and rewards were not changed. Network-compatibility and arsenal smoke suites pass.

Raw checks: [regression.json](ravine_bridge_evidence/regression.json). Import and final render runs have no script/import errors. A duplicate temporary sky allocation found during testing was removed; the final single-sky capture shuts down without the earlier GL texture-leak warning. Concurrent review windows produced an occasional shader-cache recompile warning; it recovered without a missing material.

## Presets and measured cost

| Preset | Visible environment meshes | Visible environment triangles | Behavior |
|---|---:|---:|---|
| Low | 13 | 57,488 | Main bridge, two end landmarks, cliffs/pines/ridges; trim/distant houses/banners hidden; existing 0.6 render scale and no shadows |
| Medium | 24 | 156,984 | Tile caps, bracing, distant buildings/trees and banners; existing 0.8 render scale / limited shadows |
| High | 25 | 157,944 | Additional roof-course trim; existing full render scale / higher shadow setting |

All material maps are capped at 1024×1024; sky is 1024×512. Six embedded maps and two AO maps remain resident across presets: hiding trim reduces geometry/render cost, not texture residency. Medium geometry is close to High; its main savings come from the existing render scale and shadow settings. This is recorded explicitly rather than calling it a separate lower-memory asset variant.

The evidence includes stationary-camera **desktop** samples on Intel Iris Xe, Godot 4.7.2 GL Compatibility at 1280×720: 120 warmup frames and 480 sampled frames, VSync/FPS cap disabled. Other desktop applications could share the GPU, so these are exploratory measurements, not controlled phone or full-combat benchmarks. The JSON files retain median/p99 frame intervals, CPU/GPU render time, whole-view draw calls and texture-memory counters. Material batching reduced observed whole-view draw calls from **454 to 383**, while visible scene geometry and texture memory increased. Whole-view texture counters are approximately **297 MiB before / 325 MiB after**, including characters and HUD; they are not map-only memory figures.

[Before desktop sample](ravine_bridge_evidence/before-desktop-render.json) · [After desktop sample](ravine_bridge_evidence/after-desktop-render.json) · [Asset inspection and SHA-256](ravine_bridge_evidence/asset-inspection.json).

**Android: not tested.** `adb devices` returned no attached device. No average/1% low, thermal, sustained phone frame-time or phone-memory claim is made. No APK/AAB was rebuilt for this iteration.

## Evidence details

The wide, gameplay, ravine, temple, timber and reverse views use the same camera positions before/after. Low/Medium/High are actual Godot captures, not publisher renders. The isolated profile uses the existing default/fallback character presentation consistently; no staged Guardian art is substituted into the comparison.

The silent video is about 21 seconds: a short static-view prelude followed by 20 seconds of active gameplay and camera orbit. MovieWriter uses fixed 60 Hz simulation and normal-speed playback; it took longer than real time to render. Training invulnerability keeps the review active without changing damage values or attack timing. The recorded run includes player heavy attacks, enemy cross-cut/retreat/rising-cut/heavy/sweep, guard inputs and approximately 13.6 m of movement. It recorded zero perfect deflections; it is not evidence of deflection-contact precision. The separate collision regression exercises thrusts as well. [Recording metrics](ravine_bridge_evidence/combat-recording.json).

## Source and license inventory

| Resource | Author/source | License and provenance | Placement / modification |
|---|---|---|---|
| Original bridge/architecture/terrain/pines | Local generator + Blender source listed above | Original project geometry; no external model dependency | Batched by material/quality bucket; no exported collision |
| Wood Planks | Amal Kumar, [Poly Haven](https://polyhaven.com/a/wood_planks) | CC0, publisher metadata and download hashes retained | 1K diffuse, OpenGL normal, roughness, AO; runtime tint/normal-strength adjustment |
| Rock Face 03 | Dario Barresi / Rico Cilliers, [Poly Haven](https://polyhaven.com/a/rock_face_03) | CC0, publisher metadata and download hashes retained | Same four 1K maps; reused for cliff/stone/near ridge with different tint |
| Overcast panorama | `generate_ravine_sky.py` | Original seeded numeric noise/gradient, no image-generation service | Original 1024×512 PNG |
| Wind banners and roof/iron/plaster/foliage shading | Local GDScript/Blender numeric materials | Original project code/material parameters | Opaque wind-deformed planes; no proprietary texture |

**Powered by Poly Haven.** [Publisher license](https://polyhaven.com/license) permits commercial use without asset attribution; credit is retained. Downloaded via official public API, with no live API dependency. [Exact files, direct download URLs and SHA-256 hashes](ravine_bridge_evidence/texture-receipts.json). [Runtime license inventory](../assets/environments/ravine_bridge/LICENSES.md). Original downloads are untouched under `asset_staging/ravine_bridge/`; no third-party geometry was uploaded to an external generation service.

## Remaining quality gate

This is a substantial first implementation, **not an assertion of 8/10 production craftsmanship**. Pine foliage and mountain/rock silhouettes are still procedural/stylized, roof ornaments are simplified, and some material repetition remains at close range. A dedicated environment artist could refine hero foliage, rock transitions, roof ornament sculpting and local wear/decals using the editable source. Live preset changes, repeated travel, combat visibility and sustained performance still need review on the target phone. Approve this map's actual screenshots and device result before propagating the style to the next arena.
