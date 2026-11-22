# Visual rebuild — Phase A / character gate

The new request supersedes the earlier incremental-art scope. The acceptance bar
is a substantial playable visual transformation. Existing Oath combat timelines
are a mechanical foundation, not finished animation or character artwork.

## Supplied baseline

All **39 images** in `docs/isshin/evidence/sample_output.zip` were extracted and
visually inspected in seven labeled [contact sheets](audit/sample-sheet-1.jpg).
[The manifest](audit/sample_manifest.json) records each filename, dimensions and
SHA-256. The screenshots comprise animation-preview poses and actual rooftop
combat. Their `30fps` / `60fps` filenames describe the earlier fixed-step review;
they establish neither measured frame rate nor animation smoothness.

Observed defects:

- Player: broad unbroken garment surfaces, coarse split hems, weak back silhouette,
  little visible material differentiation at combat distance. Existing Iron Reed
  candidate is separate from the default player and still has construction defects.
- Last Oath: rectangular floating-looking sleeve/coat silhouettes in side views,
  simple flat facings, little bespoke armor construction, no finished facial/hair
  treatment. Current phase identity depends too heavily on weapon/VFX changes.
- Rooftop: repeated flat pink timber, boxlike posts/ridge, empty uniform horizon,
  inadequate distance layers, little believable weathering or roof construction.
- VFX: broad white ribbons and vertical light columns flatten depth and compete
  with blades. Need fine directional contact bursts and controlled layered arcs.
- UI: readable controls occupy much of the image. Preserve touch targets; visual
  hierarchy and opacity should be reviewed under movement and bright effects.
- Poses: actual hand/blade alignment is inspectable in screenshots; smoothness,
  foot sliding, transitions and interruptions require temporal engine playback.

## Replacement order and art direction

1. Player garment construction, boot/binding detail, skin/head/hair and hands;
   preserve named shared rig and weapon attachment contracts.
2. Independent Last Oath regalia: overlapping lacquered armor, layered weighted
   cloth, articulated shoulder/hip protection and restrained ceremonial hardware.
   Keep original identity and sword/polearm; no copied reference costume.
3. After character inspection: reconstruct Ember Rooftop architecture and skyline,
   with dark aged timber, muted slate, warm worn edges, cool distant mountains and
   warm directional light. Combat floor and collision dimensions remain fixed.
4. Motion/contact/VFX: refine visual arcs and foot support against unchanged
   authoritative contact markers. Revalidate interruptions and counters.
5. Extend an approved material/architecture kit to the four remaining arenas.

Palette: indigo and charcoal textiles, brown-black lacquer, restrained aged brass,
weathered wood and stone; warmth at focal planes and cool atmospheric distance.
Detail should read first through silhouette, construction and roughness, then
through microtexture. More polygons alone do not establish the quality target.

## Production pipeline and gates

Retain editable Blender sources, applied export transforms, UVs and original baked
PBR maps. Export glTF with the existing named 65-bone rig; runtime modules bind to
the actual rig rest transforms. Avoid changing gameplay bodies or weapon origins.
Keep candidates opt-in until visually inspected; promotion requires convincing
front/back/both-side/three-quarter and combat-camera views plus moving deformation.
Use identical cameras and lighting for geometry/material comparisons. Capture
lighting changes separately so they cannot disguise an unchanged asset.

Hero finish still needs sculpt/retopology and skilled character-art review for
faces, hair, cloth pattern construction and corrective weights. If the generated
candidate cannot meet that bar, use a commissioned original hero asset or a
compatible, explicitly licensed production asset with recorded attribution;
do not rename an intermediate mesh as finished production art.

## Performance and compatibility

Retain GL Compatibility and existing Low/Medium/High presets. Current presets
scale resolution, directional shadows, particle count and FPS cap. They do not
yet provide a complete content/texture/vegetation scalability strategy.
Measure full actors, materials/draw calls, skinning, overdraw, texture residency
and scene memory, not only one mesh's triangle count. Add authored LODs and reduce
material surfaces only after the base silhouette is approved. Transparent hair,
layered particles and dense vegetation are particular mobile overdraw risks.

No attached Android target was found during the audit. Sustained phone frame
time, thermal behavior and memory remain unverified. Desktop Intel Iris Xe
captures and simulation tick tests are not Android benchmarks.

## Current gate

Phase A audit is recorded. Phase B character candidates are in progress. Large
environment production has **not** passed the character gate. No production
quality, 8/10 score, whole-game completion or Android performance is certified.
