# Last Oath regalia candidate — Phase B asset inspection

This is an original armor/garment candidate, **not a passed hero-character milestone**.

- Editable source: `art_source/oath_regalia/travel_coat_male.blend` (71 individual mesh pieces, original project garment foundation plus newly authored armor).
- Runtime: `assets/characters/clothing/oath_regalia/travel_coat_male.glb` (23,468 triangles, 9 material surfaces, 65 named joints).
- Builder: `tools/build_oath_regalia.py`. Independent snapshot of the project's original garment construction, with original lacquer/bronze cuirass, nine individually curved overlapping chest lames and rims, asymmetrical shoulder lames, hip tassets, lacing and ceremonial disk relief.
- Original cloth albedo/roughness/tangent normal maps baked in Blender; PBR lacquer and bronze use scalar surface parameters. These are not a completed authored armor wear texture set.
- Existing licensed CC0 body is used for skin transfer/reference only; no third-party artwork added. Existing body/face/hair remain unchanged.
- `scripts/oath_regalia.gd` applies after enemy appearance setup, creates actor-local Skin bind poses against the existing rest rig, hides legacy outfit overlays and masks enclosed anatomy; no combat controls, attack timings, hitboxes or phase state are changed.

`godot --path . --script tools/oath_regalia_review.gd` captured 48 actual Fighter frames in four poses (idle, guard, Exchange heavy and Standard contact), each front/both sides/back/both three-quarter angles, before and after from the same camera and lighting. Binding assertions passed; this does not prove all animation transitions free of intersections.

## Failed quality gate / required follow-up

The new silhouette communicates layered armor, but remains below the requested stylized-realistic craftsmanship target. Sleeve/neck construction and garment weighting need artist cleanup. The initial tasset-to-garment clearance was corrected from a 254mm radius to 290mm after the broad-cut inspection; initial captures are retained under `initial_oath_candidate/`. Full transition clearance remains unapproved. Boots are bulky, face/hair retain the source's coarse geometry, cloth folds need sculpt/retopology/bake rather than more shallow procedural ripples. Lacquer lacks authored wear/normal/AO maps. Shoulder armor needs full motion fit. There is no phase-specific clothing transformation yet.

The original broad-cut contact also places the rear polearm shaft through the torso in the side view. This is visible baseline behavior and must be addressed by a coordinated grip/choreography refinement while preserving contact clocks and existing hit ownership. No combat retiming is part of this candidate.

A feasible route is Blender sculpt/retopology of fitted sleeves/armholes/collar and facial detail, manually cleaned weight painting and corrective shape keys, packed per-material PBR bake sets, artist-authored LODs, then full current clip/transition inspection and Android profiling. Do not expand large-scale environment production or certify Phase B from these captures.
