> **Current phone-test revision:** Black Wolf is disabled and excluded from builds; both Twin Beasts waves use the first playable wolf model. Twelve active appearances remain. See [PHONE_FEEDBACK_UPDATE.md](PHONE_FEEDBACK_UPDATE.md). Earlier thirteen-model results below are historical.

# Asset discovery V2 — technical evidence

20 November 2026. Lab: `art_source/asset_selection_v2/godot_lab/`.
This is a separate Godot project with no campaign autoloads or game dependencies.
Original GLBs and .blend sources are retained under `originals/`; the lab uses
copies. Research derivatives never enter the game's `assets/` directory.

## Verified file facts

| File | Original triangles | Materials | Embedded images | Skin / animations |
| --- | ---: | ---: | --- | --- |
| ninja-rigged.glb | 300,000 | 1 | Three 2048² JPGs | 24 joints, walk/run |
| samurai-rigged.glb | 295,015 | 1 | Three 2048² JPGs | 54 joints, walk/run |
| japanese-house.glb | 28,552 unique mesh geometry | 12 | Three 2048² JPGs | No skin or clips |
| japanese-bridge.glb | 18,264 | 1 | Three 2048² JPGs | No skin or clips |

All four GLBs are self-contained: no external buffer/image dependencies and no
required glTF extension. Images decoded successfully. Material inspection
confirms assigned base-color, tangent normal and packed metallic/roughness maps
on the character and bridge materials. No AO texture is assigned. House has five
unique meshes; only its body material uses maps, the other eleven are scalar
color/roughness materials. Embedded images alone would have overstated its PBR use.

Evidence: `file_inspection.json` contains actual material definitions, image
dimensions, bone names and animation names. Original file hashes, URLs and byte
sizes are in `downloads.json`. Publisher metadata snapshots are separate from
these measurements. Static publisher triangle counts describe different variants
and must not replace counts from the downloaded rigged GLBs.

## Isolated Godot validation

Godot **4.7.2 stable**, GL Compatibility, Intel Iris Xe, 1280×900 inspection output.
All four originals imported. Final import/render logs contain no engine error or
missing-texture warning. Six views per original and per reduction study were
captured (front/back/both sides/both three-quarter views). Character face/hand
close-ups and two sample poses per walk/run clip are included. Both clips were
also played in the engine for 60 render frames each. This is not a test of
gameplay locomotion, collider synchronization, planted feet or combat transitions.

Actual joint-pose changes were sampled: Ninja 22 changed bones per clip; Samurai
23. All sampled transforms were finite. These observations also hold for the
reduction studies. Successful playback proves animation import, not artistic or
combat acceptance. `evidence/godot_report.json` records the actual imported bone
names and clip lengths (walk 1.0s, run 0.625s on original files).

Initial lab framing failed for characters because static mesh AABBs included a
centimetre-scale node transform that the skin matrices cancel. That was a lab
camera error, not missing meshes. Final screenshots preserve the imported rigged
units and show the characters correctly. Final logs replaced the initial invalid
`res://` OS log-path attempt; reproducible commands use absolute log paths.

## Weight and grip evidence

Source vertex-influence inspection used a weight threshold of 0.001. Ninja has
24 weighted joints and **no finger bones**. Samurai has 52 weighted joints out
of 54, including finger joints. Names and weighted-vertex counts are retained in
`*-weight-coverage.json`. Posed hands in a thumbnail would not have revealed this.
The supplied Samurai walk/run do not animate all its finger bones; having fingers
is not proof that its sword grip already works. Neither asset includes separate
katana/scabbard scene objects in its downloaded GLB; both have one body mesh.
Whether equipment can be extracted cleanly without skilled editing is untested.

## Automated reduction experiment

Blender **4.2.3 LTS** imported original GLBs. A 0.15 decimation study was applied
to rest geometry before the armature modifier; custom bone-display helpers were
excluded from export. Results:

| Study | Exported triangles | UV layers | Skin / clips |
| --- | ---: | ---: | --- |
| Ninja reduced | 44,999 | 1 | 24 joints; walk/run retained |
| Samurai reduced | 44,251 | 1 | 54 joints; walk/run retained |

Editable study .blend files and reduced GLBs are included separately from the
originals. These are conversion experiments, not new production assets. Blender
warned about multiple image nodes sharing a glTF sampler and more than four joint
influences; the exporter retained the highest four and normalized them. The
warnings are preserved in `reduction.log`. Extreme shoulder/elbow/finger poses,
weight loss, silhouette stability and shader differences need further inspection.

**Visual estimates:** at the captured full-body scale the reduced versions retain
much of the texture/silhouette detail. Close-up armor edges, fingers and cloth
weighting remain unapproved. No automatic-decimation result establishes good
deformation topology or guarantees that manual repair will be unnecessary.

## Compatibility workflow — achievable steps, untested result

The game's 65-bone rig uses different rest transforms and names from these
downloaded rigs. Matching limb names or bone counts alone cannot establish
compatibility. The game also drives many poses through a control-node/IK bridge,
so applying a standard animation BoneMap alone does not replace that bridge.

An AI-assisted technical route is: duplicate the isolated rig; map common hips,
spine, head, limbs and Samurai finger chains; inspect rest-pose/axis differences;
adapt a separate pose/socket adapter or bake retargeted poses; compare sword
contact, hands, feet and clothing against unchanged ISSHIN clocks. Preserve source
animations and disable undesired root displacement for game-controlled movement.
Only proceed to game integration after explicit approval and these tests.

Ninja cannot inherit individual finger deformation by renaming bones; new finger
weights would be needed. That may breach the owner's no-specialist-work constraint.
Samurai has a more plausible hand mapping, but integrated equipment and extreme
guard poses may still require skilled mesh/weight cleanup. No imported character
is currently a verified drop-in replacement.

## Environment findings and incomplete validation

The tested House and Bridge are accessible **controls**, not substitutes for the
best detailed temple candidates. They have useful silhouettes but stylized,
under-detailed surfaces; house roof/timber materials are largely untextured.
No deck/beam/eave construction kit was extracted, and no collision/nav data was
added. Their import success does not satisfy the requested battlefield quality.

Raytracing Temple's normal free download redirects to BOOTH sign-in. The more
promising Blendkit Japanese house/warrior files were not obtained through the
provider flow. A Shrine Hall public CDN request returned HTTP403; no bypass was
attempted. Thus the requirement to download/test the **best two qualifying
environment candidates** remains incomplete. Five full viable combinations are
not verified. See the V2 shortlist for exact links and missing facts.

## Performance: observations versus assumptions

No Android target was benchmarked. The lab does not simulate two fighters,
rooftop architecture, HUD, particles, collision or network load. Its last-frame
draw/primitives counters are inspection metadata, not phone performance data.
Godot automatic imported LOD can reduce displayed source geometry, so original
triangle counts and last-frame primitives must not be compared as equivalent
workloads. Shadow passes also affect counters. No 30/60 FPS claim is made.

**Estimate:** 300k skinned characters are risky for low/mid Android. The reduced
studies remove much of that geometry cost, but 2K texture residency, overdraw,
skinning/pose work, material count and total scene complexity still matter. House's
12 surfaces need attention if instanced. No sustained frame-time, memory or thermal
acceptance measurement exists for any candidate.

## Reproduction and integrity

```powershell
godot --headless --path art_source/asset_selection_v2/godot_lab --editor --import --quit
godot --path art_source/asset_selection_v2/godot_lab --script review.gd
python art_source/asset_selection_v2/inspect_files.py
& 'C:\Program Files\Blender Foundation\Blender 4.2\blender.exe' --background --python art_source/asset_selection_v2/derive_lod.py
```

The .blend downloads were preserved as source files; they were **not opened or
executed**. Reduction imported the inert GLB instead. No dependency/plugin was
installed. Final production-directory hash verification is retained separately;
research-only output lives under docs and art_source. No asset promotion occurred.
