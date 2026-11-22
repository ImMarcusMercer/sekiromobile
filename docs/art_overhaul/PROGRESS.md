# Iron Reed character outfit — continuation checkpoint

The playable-character outfit now has original Blender geometry, shared-rig
integration and actual Godot renders. **It remains an opt-in art candidate.**
This does not complete the commercial-quality character or the comprehensive
art/animation overhaul. No combat simulation timings were changed.

## Changes delivered

- Modeled a travel coat, independent inner vest, folded front facings, individual
  saddle stitches, gathered sleeves, turned cuffs, four shaped skirt panels,
  bound curved hems, gathered trousers, and last-shaped leather boots with sole
  welts. These are separate editable Blender objects, not copied body surfaces.
- Built both male and female variants around the supplied CC0 body reference.
  Clothing weights interpolate the nearest reference triangle's skin weights;
  waist panels instead use controlled pelvis/thigh weighting so their top corners
  stay attached to the belt. Keep reviewing weights; transfer is not art approval.
- Exported three independent clothing modules: `IronReedTravelCoat`,
  `IronReedTrousers`, and `IronReedFootwear`. They use the existing named 65-bone
  skeleton at runtime; the duplicate export skeleton is discarded after loading.
  Binding is rebuilt against the target rest rig, preserving existing combat
  animations and equipment sockets.
- Baked original woven indigo textile albedo, roughness and tangent normal maps
  at 512×512 in Blender. No runtime procedural cloth shader is required by the
  new garments. Plain leather, binding and trouser materials still need their own
  final texture work. This is not a finished full-character PBR texture set.
- Increased shoulder armor clearance from a 117mm root radius to 170mm around
  the existing 137mm sleeve. Added a presentation-only skeleton modifier that
  follows humerus swing while stabilizing axial twist using the torso up axis.
  This addresses the armor disappearing into the raised-guard shoulders in the
  reviewed views. It does not change bones, IK targets or combat state.
- Removed replaced clothing surfaces, the old scarf, old calf wraps and old
  underrobe only from the candidate path. Candidate-only per-instance body
  occlusion masks stop enclosed legs and torso poking through; source meshes
  and default outfits are retained. Custom vertex channel formats are preserved
  for the female body's masked mesh.
- Added actual Main scene baseline/candidate captures in rooftop, reed field and
  celestial court. Normal game/menu loading continues to use the original outfit.

## Editable assets and pipeline

| Path | Purpose |
| --- | --- |
| `art_source/iron_reed/travel_coat_male.blend` | Male reference rig and 24 editable garment pieces; packed textures |
| `art_source/iron_reed/travel_coat_female.blend` | Female fitted source, same module/skeleton contract; packed textures |
| `art_source/iron_reed/shoulder_armor.blend` | Original lamellar plates, rims, lacing and rivets |
| `assets/characters/clothing/iron_reed/travel_coat_{male,female}.glb` | Skinned runtime modules |
| `assets/characters/clothing/iron_reed/textile_{albedo,roughness,normal}.png` | Original baked textile maps |
| `assets/characters/clothing/iron_reed/source_manifest.json` | Source/license provenance and geometry counts |
| `assets/characters/equipment/iron_reed/shoulder_armor.glb` | Revised rigid shoulder module |
| `tools/build_player_coat.py` | Reproducible Blender geometry, UV, weighting, texture bake and export builder |
| `scripts/iron_reed_outfit.gd` | Preview module binding, old surface selection and body occlusion mask |
| `scripts/shoulder_armor_fit.gd` | Shoulder swing fitting modifier, evaluated after existing combat pose |
| `tools/armor_review.gd` | Both variants, skin assertions, nine front poses and three rear poses |
| `tools/outfit_gameplay_review.gd` | Actual Main scene comparisons and desktop static frame sample |

The garment set is **11,484 triangles and seven material surfaces** per variant.
Each shoulder is 2,816 triangles/four surfaces. These counts do not represent the
complete actor's cost. New modules replace parts of the previous outfit and the
occluded base body rather than simply stacking all geometry on top. Godot import
metadata enables automatic mesh LOD generation; distance transitions have not
been visually approved on a device. No artist-authored reduced LODs were made.

The new art has no external artwork inputs beyond the supplied CC0 body used as
a fitting/weight reference. The license remains at
`assets/characters/universal_base/License_Standard.txt`. No paid tools or downloaded
asset dependencies were introduced. Blender sources are excluded from Godot
imports by `art_source/.gdignore`; evidence PNGs are excluded by their `.gdignore`.

Rebuilding replaces generated source and exports. Preserve manual art changes
under a separate source filename before running builders again. The source
retains editable pieces and thickness modifiers; export consolidation happens
only after source saving. Export GLBs contain explicit thickness geometry.

```powershell
& 'C:\Program Files\Blender Foundation\Blender 4.2\blender.exe' --background --python tools/build_player_coat.py
& 'C:\Program Files\Blender Foundation\Blender 4.2\blender.exe' --background --python tools/build_shoulder_armor.py
godot --headless --path . --editor --import --quit
godot --path . --script tools/armor_review.gd
godot --path . --script tools/armor_review.gd -- --female
godot --path . --script tools/outfit_gameplay_review.gd
python tools/audit_art_assets.py
```

For code-driven previews, set `preview_iron_reed_coat` and
`preview_iron_reed_armor` metadata to `true` on a Fighter **before adding it to the
scene tree**. No persistent preference or save field is added. The tools above
already do this. Keep this disabled for release until the remaining review gates
are satisfied.

## Verified results

- Both rendered variant reviews pass: three garment modules resolve to the
  shared rig, 65 named binds each, normalized vertex weights, two shoulder mounts,
  finite attachment transforms. Captures cover idle, guard, light, heavy, stagger,
  walking, dash, jump and deathblow; rear views cover idle, guard and heavy.
- Visually inspected actual standalone armor, front guard/idle/heavy/dash, rear
  guard, female rear guard and actual rooftop gameplay captures. The revised
  armor is visible outside the sleeves and exposed legs/toes no longer show
  through the candidate clothing in the inspected views. This is not exhaustive
  frame-by-frame animation approval.
- Rendered `tests/base_character_smoke.gd`: **PASS**. Its previous fixed wait
  assumed enough skeleton evaluations during 150ms even on slow rendered frames.
  The test now gives the renderer eight additional frame evaluations and waits
  up to 30 evaluations for guard blending; all original pose assertions remain.
- Headless `tests/base_character_smoke.gd`: **PASS**.
- Headless `tests/combat_smoke.gd`: **PASS**.
- Headless `tests/animation_continuity_smoke.gd`: **PASS**, including unchanged
  attack timers and combo presentation continuity.
- Actual Main scene preview: **PASS**, baseline/candidate outfit selection and
  six arena captures. A first run printed four 21,844-byte GL texture leak
  diagnostics on engine shutdown after scene teardown. The tool now waits for a
  render frame after scene freeing. A repeat still printed the four texture leak
  diagnostics despite exiting with code 0. This teardown issue remains unresolved;
  screenshot/assertion success is not a clean memory-profile result.
- Imported asset audit: **14 GLB/glTF files**, no missing external dependencies.

Key evidence:

- [Candidate in the actual rooftop game scene](evidence/candidate-arena-0.png)
- [Same scene with original outfit](evidence/baseline-arena-0.png)
- [Male guard](evidence/character-block.png)
- [Female guard](evidence/female-block.png)
- [Female rear guard](evidence/female-back-block.png)
- [Armor detail](evidence/armor-detail.png)

## Measurements and limits

`desktop_preview_measurements.json` records 60 frame intervals for each outfit in
the static Main scene with two frozen fighters, 1280×720, render scale 1.0,
60 FPS cap and VSync on, GL Compatibility, Intel Iris Xe. The initial sample was:

| Static rooftop sample | Median frame | P95 frame | Last frame draw calls | Last frame primitives |
| --- | ---: | ---: | ---: | ---: |
| Original outfit | 16.664 ms | 17.116 ms | 489 | 181,610 |
| Candidate player outfit | 16.660 ms | 17.167 ms | 461 | 175,710 |

The FPS cap dominates these numbers. Samples are short and do not establish a
speed improvement, GPU budget, sustained performance or Android capability.
Draw/primitive counts include the rest of the scene and shadows. The latest
generated JSON is authoritative if the preview is rerun. No Android device was
profiled and no 30/60 FPS target is claimed achieved.

## Remaining work before normal activation

1. Refine shoulder/sleeve junction topology and deformation, especially rear
   guard and overhead transitions. Remaining ridges and panel intersections are
   visible in close views; transfer weights and masking do not replace proper
   artist corrections. Review all animation frames and additional camera angles.
2. Refine cloth construction and fold design, finish gloves and boot fastening
   details, texture leather/linen/trousers, bake more deliberate high-resolution
   garment detail, reduce shiny armor hotspots and coarse lacing.
3. Check body-mask boundaries during arm extension and equipment changes. Current
   mask is for this outfit set, not a general equipment customization UI.
4. Review automated LODs and texture compression/mips on Android; measure animated
   combat, thermal behavior, memory and overdraw on supported devices.
5. Finish the underlying character face/hair/hand quality and author reviewed
   skeletal locomotion/combat animations. Existing animation quality is preserved,
   not newly authored or certified as professional by this outfit work.
6. Continue the enemy/boss benchmark and environment phases only after the player
   meets the agreed visual standard. Those phases have not been completed here.

## Modified existing files

`scripts/base_character_visual.gd`: candidate outfit hook, original-underrobe
visibility, and optional shoulder-fitting modifier after the existing pose driver.
`assets/characters/clothing/shinobi/layered_details.gd`: candidate-specific lapel,
wrap, sash color and armor selection while preserving default construction.
`tests/base_character_smoke.gd`: renderer-aware pose settling only.
All pre-existing uncommitted project work was retained.
