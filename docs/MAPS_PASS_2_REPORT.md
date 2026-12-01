# Production Art Pass 2 — owner review candidate

> **Owner visual acceptance: 28 November 2026.** The owner stated ?Maps are acceptable now.? Pass 2 is now the normal game default and is included in future Android exports. Baseline visuals remain available for rollback. Physical Android performance and a rebuilt APK remain pending. Earlier review-only/exclusion wording below describes the pre-approval evidence snapshot. The later LAN startup patch changes transport loading behavior, not map collision or combat rules.

28 November 2026. [Open matched Godot evidence and six combat recordings](maps_pass2_evidence/index.html). [Source/license inventory](../assets/environments/map_pass2/LICENSES.md). [Reproduction and rollback](../tools/asset_pipeline/MAPS_PASS_2_README.md).

**Implemented as an opt-in reversible preview. Production visual acceptance remains pending.** The normal campaign still uses the established baseline, and current Android export presets exclude the preview asset directory. `AGENTS.md` requires owner approval of a concrete art comparison before promotion; this package supplies that comparison. No 7–8/10 score or production-ready claim is inferred from importing assets or passing tests.

Launch the actual preview game with `powershell -ExecutionPolicy Bypass -File tools/Run-Art-Pass-2.ps1`. This opens the existing main menu with `--map-art-pass2`; use the existing arena selection, Reflection or Free Training. Closing this session restores normal baseline behavior; preview selection is not stored in saves.

## Implemented visual work

- **Ember Rooftop:** Fortress stories and stone mass beneath the deck, raised neighboring keeps, curved eaves, framed castle walls and a lower settlement.
- **Windswept Reed Field:** Clustered feathery silvergrass, a short central fighting area, mixed earth/mud variation, layered foothills, needle-card pines, thatched farmhouses and a shrine.
- **Celestial Court:** One large flowering sacred tree, pale ceremonial halls, blossom trees with grounded floating foundations, restrained gold and carved chapter pedestals.
- **Ravine Bridge:** A continuous gorge crossing beneath the span, connected woodland banks and temple approach, autumn maples, river/cascade ripple normals, foam and bounded mist cards. Side cliffs remain open.
- **Echo Monastery:** A large main hall, side halls, verandas and covered walks, weathered plaster, autumn maple layers and existing physical walls/pillars retained.
- **Twin Beasts Hunt Ground:** Ruined thatched houses, broken fences and fallen branches, a cooler muddy forest edge and a clear pounce area. The existing two waves remain sequential.

20 locally authored reusable modules provide complete architecture, natural scenery, carved props and real Low/Medium/High mesh variants. Buildings have doors, lattice windows, verandas, stairs, connected foundations, curved roof shells, eave courses and bracket details. Villages use distinct steep thatched houses instead of duplicating the temple hall. Architecture has an offline eight-ray ambient-occlusion vertex bake; source audit records actual nonconstant baked values.

Static architecture is consolidated by shared material and spatial region. Repeated chapter props and vegetation use MultiMesh batches. Lower-detail distant buildings reuse the same source modules. Foliage uses compressed, mipmapped alpha-scissor cards and bounded shader wind. Shared PBR maps, original plaster/terrain variation, photographic needle/bark detail and a CC0 pure sky provide surface and atmospheric variation without desktop-only volumetrics or bloom.

Custom graphics no longer silently selects High scenery. Environment Detail, Vegetation Density, Shadow Quality and Environment Effects persist independently in the existing settings system. Legacy Custom profiles migrate to Medium detail; named presets migrate consistently. Scenery rebuilds while paused or on entering another arena. A missing module variant safely falls back to Low.

## Measured technical results

Environment triangles below include the visual adapter, chapter dressing and atmosphere, excluding actors, UI and sibling safety geometry. They are independently checked against exported module triangles and instantiated scene counts; they are not whole-scene or phone performance totals.

| Arena | Low | Medium | High |
|---|---:|---:|---:|
| Ember Rooftop | 48,278 | 112,136 | 179,664 |
| Windswept Reed Field | 30,278 | 90,342 | 142,636 |
| Celestial Court | 48,404 | 84,482 | 112,036 |
| Ravine Bridge | 60,820 | 119,066 | 160,832 |
| Echo Monastery | 61,558 | 128,658 | 192,770 |
| Twin Beasts Hunt Ground | 35,484 | 107,912 | 169,592 |

New candidate runtime files total **17.14 MiB** before export compression; 20 packed editable sources total **109.3 MiB**. Sixty GLBs were decoded independently and match the Blender triangle report. Existing baseline assets remain for rollback; the candidate size is not the full project/APK size or a claimed APK reduction.

Stationary scene counters from Intel Iris Xe / Godot 4.7.2 GL Compatibility, same capture cameras and resolution:

| Arena | Low draw calls: baseline / Pass 2 | High draw calls: baseline / Pass 2 | Pass 2 texture MiB: Low / High |
|---|---:|---:|---:|
| Ember Rooftop | 306 / 307 | 516 / 512 | 294.9 / 315.1 |
| Windswept Reed Field | 268 / 264 | 452 / 400 | 487.0 / 507.8 |
| Celestial Court | 265 / 270 | 428 / 421 | 415.0 / 431.8 |
| Ravine Bridge | 249 / 264 | 395 / 407 | 308.0 / 329.2 |
| Echo Monastery | 296 / 304 | 494 / 489 | 342.9 / 361.6 |
| Twin Beasts Hunt Ground | 250 / 250 | 418 / 380 | 303.2 / 324.2 |

These include characters and UI. Texture memory is process-wide, not isolated environment cost. Total draw calls still exceed the proposed 100–180 Low target; do not infer low-end phone suitability from geometry reductions. CPU/GPU render timing from offline capture is retained in `metrics.json` with its limited scope. It is not real-time frame pacing. No physical Android device was connected in the SDK device listing; sustained FPS, p95/p99 frame times, peak phone memory and thermals remain **NOT TESTED**. No APK/AAB was rebuilt, so actual candidate APK footprint is pending a future authorized preview/device build.

## Verified preservation

All six configurations passed: original collision bodies, dimensions, spawns, initial camera transforms and encounter/hazard definitions; real floor queries, walk, jump, dash and thrust/sweep contacts; two sequential supported beast waves; same-frame arena rebuilding; unchanged player progress and combat fingerprint. Existing high fall-prevention walls remain and Ravine Bridge side cliffs stay open.

Campaign stage/objective/AI selection, actual victory rewards, repeat protection, boss unlock, rewardless Reflection, temporary supplies and saved progress passed independently. Settings validation, migration, persistence and UI passed. Network compatibility passed. Gameplay source hashes (Fighter, rules, authority, network, arena builder/safety, main, progression and boss scenes) match the pre-task snapshot. The fingerprint remains `b43056751c0013a1d547a29d514c50fae9dcfa7ae039e544937fa394e24a9e45` (`mortal-blade-arsenal-17`); no network contract or server deployment changed.

Six normal-speed recordings show real Godot gameplay and camera motion. They use fixed 60 Hz MovieWriter playback and are silent; they are not measured 60 FPS phone sessions. Training invulnerability keeps fights active. The Hunt Ground harness deliberately stages its second wave at six seconds; it does not claim a natural victory. A separate gameplay regression verifies wave sequencing. Blender wire QA is labeled source inspection and is not presented as completed in-engine art.

## Sources, tools and open art gates

Blender 4.2.3 and the pinned local MCP 2.3.3 worker were actually exercised through stdio MCP. Original/source files, hashes and publisher MD5 receipts are preserved. Tripo tools initialized but reported authentication required; no generation, billable operation or third-party upload occurred. External gallery photos were composition references only; two external image endpoints refused downloads, and no gallery photo pixels entered runtime assets.

New licensed sources are [Kloofendal Pure Sky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) by Greg Zaal/Jarod Guest and [Pine Tree 01 texture maps](https://polyhaven.com/a/pine_tree_01) by Rico Cilliers/Rob Tuytel, under [Poly Haven CC0](https://polyhaven.com/license). Existing verified Wood Planks and Rock Face 03 maps remain shared. Original thatch/ripple maps and geometry are project-authored. See the inventory for exact download URLs, formats, counts, maps/resolutions and hashes. No ripped Sekiro resources or restricted Mortal Blade weapon source was used; Black Wolf remains excluded.

The subjective 7–8/10 art gate is **not passed**. Canopy cards can still look flat or alias at oblique/distant views, repeated cliff strata and ground textures remain apparent, and the architecture is a reusable procedural kit rather than a specialist-authored landmark sculpt. Village buildings are background scenery without navigable interiors. No aggressive world culling, baked directional lightmap pipeline or exhaustive camera-intersection/phone thermal certification is claimed. The highest-impact next craft step is a locally authored/scanned cliff kit with sculpted erosion and baked normals, plus dedicated hero pine/maple/sacred-tree canopies with art-directed branch silhouettes; retain the same collision-free adapter and mobile LOD/material budgets. These need visual refinement, not merely more triangles. Owner review of the actual gallery is required before campaign promotion.

Targeted rollback sources: `builds/maps_pass2_backup/before.zip`; original working map assets remain. Preview exports are excluded by `export_presets.cfg`. No commit or push was made. The disposable Blender worker was stopped after source QA.
