# Environment map kit ? provenance and license record

Original Japanese historical-fantasy architecture, bridge refinements, village foundations, cliffs, ridge geometry, foliage, reeds, river/cascade, earth/ceramic PBR textures and skies were authored locally for Mortal Blade using project Python/Blender/Godot code. These are project assets; no external game geometry, animation or extracted imagery is included. No Tripo generation, third-party upload or credit-consuming service was used.

Reused photographic materials: Powered by Poly Haven.

| Material | Creator | Exact source | Applicable license |
|---|---|---|---|
| Wood Planks | Amal Kumar | https://polyhaven.com/a/wood_planks | CC0 1.0 |
| Rock Face 03 | Dario Barresi (photography), Rico Cilliers (processing) | https://polyhaven.com/a/rock_face_03 | CC0 1.0 |

License evidence: https://polyhaven.com/license and https://creativecommons.org/publicdomain/zero/1.0/ . The publisher's cached metadata and previously verified original downloads are retained under `asset_staging/ravine_bridge/`. CC0 permits commercial use and does not require attribution; attribution is retained here.

`original-texture-receipts.json` contains exact public download URLs, original SHA-256 values and sizes for all eight 1024px source maps. `texture-receipts.json` records 512/1024px local resampling derivatives and their source hashes. Maps provide diffuse, OpenGL tangent normal, roughness and AO. Metallic values are authored numeric parameters for the limited forged-metal details. No metallic map is needed for stone, timber, earth or ceramic.

Original procedural maps (`earth`, `ceramic`) and sky panoramas are reproducible with `tools/asset_pipeline/prepare_map_textures.py`. Wind, opaque water/cascade and bounded valley haze use original Godot shaders. New GLBs contain geometry and numeric material identifiers; the Godot adapter binds the shared texture maps. Importing a GLB alone outside this adapter will show numeric fallback materials rather than the complete in-game PBR pipeline.

Editable packed Blender files: `art_sources/blender_work/maps_revision/`. Reproducible generators: `tools/asset_pipeline/build_all_maps.py` plus the original `build_ravine_bridge.py` module library. Separate Low/Medium/High runtime GLBs retain actual geometry differences. Sources, staged downloads and evidence are excluded from Android exports. These are visual-only assets without rigs or animation clips; wind/water are shader motion.

Status: integrated for owner review; production visual acceptance and named Android-device measurements remain pending. Native character licenses and quarantined files are unchanged by this map work.

Boundary revision (28 November 2026): locally authored boundary_rocks and boundary_wall geometry and packed Blender sources reuse CC0 Rock Face 03. No additional third-party source was introduced. Runtime instances accompany the requested safety colliders; see docs/PLAYER_SAFETY_REVISION.md.
