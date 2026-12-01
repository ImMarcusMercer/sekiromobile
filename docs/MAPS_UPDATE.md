# Production Art Pass 2 — staged owner review

> **Owner visual acceptance: 28 November 2026.** The owner stated ?Maps are acceptable now.? Pass 2 is now the normal game default and is included in future Android exports. Baseline visuals remain available for rollback. Physical Android performance and a rebuilt APK remain pending. Earlier review-only/exclusion wording below describes the pre-approval evidence snapshot. The later LAN startup patch changes transport loading behavior, not map collision or combat rules.

28 November 2026. [Actual before/after gallery and six normal-speed combat recordings](maps_pass2_evidence/index.html). [Implementation, exact counts, licenses and open gates](MAPS_PASS_2_REPORT.md).

All six configurations have a reversible opt-in environment candidate: complete modular buildings, distinct village houses, new foliage and mountain layers, sacred-tree court, fortress massing, connected gorge and weathered surfaces. Twenty editable Blender sources and sixty GLBs were produced through the local Blender MCP workflow. Static architecture/chapter props are batched; independent environment controls and safe Custom migration are implemented.

Gameplay/collision, campaign, settings and network regressions pass. Existing fall protection is preserved, including open Ravine Bridge side cliffs. The normal campaign baseline remains active pending owner art approval, and preview assets are excluded from current Android exports. Launch review with `tools/Run-Art-Pass-2.ps1`.

Production visual approval, the subjective 7–8/10 target, physical Android FPS/memory/thermals and a candidate APK build remain pending. No paid Tripo operation occurred; authentication was unavailable. No commit, push or server deployment.

---

The following is the historical first-pass report. Its older timing, collision and compatibility notes should be read alongside the later player/safety and combat revisions linked below.

# Environment map update — review build

> Later revision: [player repairs, extended One Mind and arena safety](PLAYER_SAFETY_REVISION.md). Earlier collision/timing claims below describe the historical build.

Implemented 27–28 November 2026 through local Blender MCP. All **five existing arena layouts**, plus the Twin Beasts hunt-ground dressing variant, have imported visual kits. [Open the gallery](maps_revision_evidence/index.html) or [matched overview](maps_revision_evidence/before-after-overview.jpg).

Status: **integrated for owner review / integrated_unverified**. Technical checks pass. This is not production-art approval, an 8/10 rating or an Android performance claim.

## Changes

- **Ember Rooftop:** Staggered weathered decking, tiled eaves, bracketed corner architecture, a framed distant pagoda and neighboring temple roofs. Warm sunlight contrasts with cool mountain layers.
- **Windswept Reed Field:** Earth/grass PBR ground, a short clear fighting area, wind-bent reeds, a shrine gate, village houses, boundary rocks and layered foothills.
- **Celestial Court:** Pale textured paving, carved pillars and capitals, shrine rooflets, raised rock islands, sacred halls and cool mountain/cloud depth.
- **Ravine Bridge:** Deeper cliffs and village banks, a valley river and cascade mesh, mist ribbons, detailed gateway brackets/ridge ornaments, three additional small buildings and stone approach paths.
- **Echo Monastery:** Stone paving, timber-framed enclosure, roofs fitted to the existing shelter piers, altars, neighboring monastery halls, forest edge and mountain depth.
- **Twin Beasts Hunt Ground:** A field-layout variant with cooler forest light, settlement landmarks, damaged fences, claw-scar strips, fallen branches and border vegetation. Both supported beast waves remain sequential; Black Wolf is excluded.
 
Ravine's six requested areas are covered: deep river/cliff scenery, gateway joinery and tile/ridge detail, three additional village buildings, warmer sunlight/cooler shadows, varied pine placement/stature with layered ridges, and differentiated presets. High has three bounded haze ribbons below deck, Medium two and Low one, in addition to analytic fog. The below-deck image shows the river between deep walls. The cascade is a distant scenery mesh. Approach paths remain scenery beyond the original closed combat boundary; no playable exits were added.

## Sources and integration

Eight packed Blender sources are in **art_sources/blender_work/maps_revision/**, including the six kits and two chapter props. Individual editable modules and joined export meshes are retained. **assets/environments/map_kit/** contains 24 Low/Medium/High GLBs. These static environments have no skins or animation clips; wind, debris and opaque water use original shaders.

ArenaBuilder retains the original collision bodies. The separate **authored_map_visual.gd** adapter binds imported geometry, shared PBR maps and scenery through existing graphics preferences. Main passes the encounter theme for hunt-ground dressing. Chapter landmarks are replaced visually at their original positions. No collision body, navmesh, damage source or new graphics manager is added.

Geometry, earth/ceramic PBR maps, sky and shaders are original project work. Photographic CC0 Poly Haven **Wood Planks** (Amal Kumar) and **Rock Face 03** (Dario Barresi / Rico Cilliers) reuse verified cached downloads. [License/source record](../assets/environments/map_kit/LICENSES.md), [exact download URLs and hashes](../assets/environments/map_kit/original-texture-receipts.json), [resampling receipts](../assets/environments/map_kit/texture-receipts.json), [GLB audit](maps_revision_evidence/asset-audit.json), [source hashes](maps_revision_evidence/source-hashes.json).

The pinned local MCP stdio client performed real handshake, scene inspection and Blender export calls; the chat catalog had no hot-loaded Blender tools. Only the disposable factory worker and task-owned sources were opened. One large refinement call exceeded the addon's 180-second response wait while Blender continued and completed the files. Subsequent per-kit calls succeeded, and final exports were independently checked in Godot. Tripo's read-only probe reported authentication required; no generation, uploads or credits were used.

## Presets and measurements

Low loads a smaller geometry export and **512px** PBR maps; Medium/High use **1024px** maps. Essential architecture remains on Low; additional trim, distant layers and vegetation increase with quality. Shadows follow the existing 0/1/2 graphics settings; selected near-field geometry casts shadows on Medium/High. Drift debris uses 4/12/24 instances, capped by the existing particle setting.

Timber, rock/stone, earth and ceramic have actual diffuse, tangent normal, roughness and AO maps. Limited metal uses numeric metallic values; plaster, windows and foliage use simpler authored shading. Textures have mipmaps and generated desktop S3TC / Android ETC2 import variants, following [Godot 4.7 image import guidance](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_images.html). GLBs contain material identifiers; the adapter binds shared textures rather than duplicating images in every export.

| Map | Low triangles / meshes | Medium triangles / meshes | High triangles / meshes |
|---|---:|---:|---:|
| Ember Rooftop | 128,992 / 12 | 227,832 / 24 | 241,440 / 28 |
| Windswept Reed Field | 45,688 / 14 | 98,552 / 27 | 155,500 / 38 |
| Celestial Court | 80,856 / 15 | 129,196 / 27 | 141,724 / 31 |
| Ravine Bridge | 125,586 / 19 | 234,078 / 30 | 236,958 / 32 |
| Echo Monastery | 102,608 / 14 | 221,084 / 26 | 241,532 / 30 |
| Twin Beasts Hunt Ground | 52,252 / 15 | 115,232 / 28 | 180,172 / 39 |

Counts are measured base-kit geometry, excluding characters, chapter props and atmosphere. All kit files and textures total approximately **217.5 MiB** before Godot export compression. Keeping three geometry variants increases packaging footprint; this is a material Android risk.

Static render counters at 1280×720 output, Intel Iris Xe, Godot 4.7.2 GL Compatibility, with current role models and HUD:

| Scene | Low draw calls | High draw calls | Low / High texture MiB, whole process |
|---|---:|---:|---:|
| Ember Rooftop | 306 | 516 | 292.9 / 307.1 |
| Windswept Reed Field | 267 | 449 | 485.7 / 502.4 |
| Celestial Court | 264 | 426 | 414.2 / 428.4 |
| Ravine Bridge | 249 | 395 | 305.6 / 319.8 |
| Echo Monastery | 296 | 494 | 342.2 / 358.9 |
| Twin Beasts Hunt Ground | 249 | 415 | 301.7 / 318.2 |

These include characters/UI. Texture memory is process-wide, not isolated map cost. Render scale is 0.6/0.8/1.0 by preset. These counters are not FPS or phone measurements; larger native model texture totals still need device memory testing.

## Verification

- All six configurations: saved collision baseline, player/boss/camera initial transforms and encounter/hazard settings match. Floor queries, walking, jump, dash and actual thrust/sweep contacts pass. Preset geometry/texture dimensions differ, both beast waves remain sequential, and same-frame arena rebuilding binds the new environment.
- Campaign regression passes stage/objective/AI, real victory rewards, repeat protection, boss unlock, rewardless Reflection, temporary supplies and saved progress.
- Network compatibility passes. Combat fingerprint remains **158590dac16cf78516eccd4bdb9f742c5b374cce56eb038641fdee5a6525b976**, arsenal-15; no further network contract change was needed.
- Twenty-four GLBs were decoded independently and triangle totals checked against Blender. All presets were rendered; before/after, wide, architectural, reverse and below-deck images were inspected.
- Six full-speed clips use actual Godot rendering and AI. Training invulnerability keeps demonstrations active. Each shows movement/attacks and camera orbit. Twin Beasts' second wave is deliberately advanced at six seconds by the harness; it is not a claimed natural victory. The independent wave-sequence check also passes.

The silent clips use fixed 60 Hz MovieWriter capture and normal-speed playback. Recording takes longer than playback on this desktop. **Offline 60 FPS output is not a real-time performance benchmark.** Final footage was reviewed after correcting the capture harness's pause-overlay restoration. Logs and receipts are linked in the gallery.

## Limits and pending gates

No Android device was attached; adb returned an empty device list. Phone FPS, 1% lows, frame times, memory and sustained thermals are **not tested**. No APK/AAB was rebuilt. The 30 FPS low-end target remains unverified for this art pass.

Faceted mountains, repeated architectural modules, simplified plaster/foliage and opaque water remain visible. This procedural kit is not equivalent to a specialist's sculpted cliff/foliage/architecture pass if the owner's quality target requires that. Background buildings are scenery, not navigable interiors. Original flat combat collision remains authoritative despite surrounding visual terrain; decorative rails do not introduce new physics bounds. Distant details may be subtle from the normal camera. Production visual acceptance remains open.

## Reproduce and revert

Explore the five layouts in Free Training; the hunt-ground variant is available through Twin Beasts Reflection/editor Dev Mode. Production Dev Mode visibility is unchanged.

Run the Godot console with **--headless --path . --script tests/maps_revision_smoke.gd**. Capture with **tools/review_maps.gd**, passing **-- --preset=low** (or medium/high); **--before** selects the legacy layer. **tools/capture_map_movies.py** records/encodes clips. **run_maps_blender.py** rebuilds one kit per MCP call; **--finish-sources** packs the current PBR source files.

Set **ArenaBuilder.use_map_upgrade = false** to restore previous visuals, including the earlier Ravine V1 kit. Also disable **use_ravine_upgrade** for the original primitive bridge. The pre-task source/asset backup is **builds/maps_revision_backup/before.zip**; restore only relevant environment files if subsequent gameplay work exists. The review ZIP contains map sources/assets/evidence and requires the existing game project; it is not a complete standalone game.
