# Asset discovery V2 — inspected files, no integration

Reviewed 20 November 2026. **No asset is production-approved.** No campaign,
gameplay, character scene, arena, renderer or dependency was modified.

**Shortfall:** this research has not established five viable new players, five
viable Last Oath characters or five validated environment combinations. There
are two downloaded character leads and two downloaded environment controls,
plus documented untested leads and rejects. Those counts are not inflated with
paid, noncommercial, unrigged or stylistically unsuitable assets. The two
environment controls do **not** satisfy the detailed-rooftop requirement.

## Evidence labels

- **Verified file:** inspected downloaded bytes and isolated Godot import.
- **Publisher claim:** source page or metadata, not independently established.
- **Estimate:** integration effort or visual assessment; not benchmark data.
- **Untested:** missing files, account access, retargeting, extreme deformation,
  mobile profiling or third-party provenance not settled by inspection.

[Actual Godot comparison gallery](docs/asset_selection_v2/gallery.html) ·
[Technical report](ASSET_TECHNICAL_REPORT.md) · [License records](ASSET_LICENSES.md).
Sources, original bytes and hashes: `art_source/asset_selection_v2/`.

## Inspected character leads

These are original **AI-assisted publisher assets**, not hand-sculpted work or
proof of professional topology. Their bundled provenance explicitly identifies
Meshy generation/auto-rigging and Blender cleanup. CC0 covers the publisher's
rights; it cannot independently guarantee absence of third-party similarities.
No extracted Sekiro model was used. Screenshots show the actual downloaded GLBs
in an independent GL Compatibility project, not the publisher's render.

| Evidence | Ninja — Grab3D | Samurai — Grab3D |
| --- | --- | --- |
| Role / status | Player lead; held for hand rig and equipment work | Last Oath or armored-player lead; strongest tested detail, still held |
| Official source | [Ninja](https://grab3d.com/models/characters/ninja/) | [Samurai](https://grab3d.com/models/characters/samurai/) |
| Direct original download | [Rigged GLB](https://grab3d.com/dl/ninja-rigged/ninja-rigged.glb) | [Rigged GLB](https://grab3d.com/dl/samurai-rigged/samurai-rigged.glb) |
| Editable source obtained | [Publisher .blend](https://grab3d.com/dl/ninja-rigged/ninja-rigged.blend) | [Publisher .blend](https://grab3d.com/dl/samurai-rigged/samurai-rigged.blend) |
| License / attribution | Bundled CC0-1.0; optional credit; AI origin disclosed | Bundled CC0-1.0; optional credit; AI origin disclosed |
| Verified original triangles / materials | **300,000 / 1** | **295,015 / 1** |
| Verified maps | 3 embedded 2048² images: base color, GL normal, packed metallic/roughness; no AO assignment | Same map arrangement; no AO assignment |
| Verified rig / clips | **24 joints**, all used by vertex weights; walk/run | **54 joints**, 52 used above 0.001 weight; walk/run; finger weights exist |
| Godot observations | Imports and deforms in supplied clips; stronger cloth/boot silhouette; face mostly masked | Imports and deforms; visible armor/face/cord/boot detail; fine details soften at close range |
| Grip / customization | No finger bones; cannot reproduce individually articulated sword grip without rig/weight work | Weighted finger bones support a plausible grip workflow, but no sword-grip stress test completed |
| Equipment | One body mesh; detachable weapon/scabbard objects not supplied in this GLB | Same limitation; removing/replacing integrated equipment may need mesh editing |
| Effort estimate | Moderate conversion, potentially substantial hand/equipment work — conflicts with minimal-specialist-work constraint | Moderate retarget/attachment work, unknown corrective weighting and extreme combat clipping |
| Godot difficulty | Mesh-unit/static-AABB trap fixed in lab framing; not a direct 65-bone match | Same unit issue; differing rest/bone names require mapping |
| Android risk | Unreduced 300k skin; 2K map residency; no phone benchmark | Unreduced 295k skin; 2K maps; no phone benchmark |

### Reduction study — research derivative only

Blender's decimation was tested **only in the isolated lab**, preserving original
downloads. The study copies are 44,999 and 44,251 triangles respectively. UVs,
material, skeleton and both clips remain present and replay in Godot. Full views
and pose samples are in the gallery. This suggests an automated reduction route
worth testing, not acceptance of topology, weight quality or mobile performance.
Exporter warnings report sampler consolidation and truncation to four normalized
joint influences; see `reduction.log`. Close combat deformation remains untested.

## Five new player leads evaluated

These are **five evaluated leads, not five certified viable selections**.

| Lead | Evidence / decision |
| --- | --- |
| Grab3D Ninja | Downloaded, inspected and tested above; finger/grip hold |
| Grab3D Samurai | Downloaded, inspected and tested above; equipment/combat hold |
| [Japanese Samurai Warrior w2 — Dr toxic](https://www.blendkit.com/asset-gallery-detail/f4d4ba28-c542-4be7-b346-5d7e033ef168/) | Page identifies Free and Royalty Free; publisher polygon count 65,663 (not verified triangles), 113.4MiB. AutoRigPro tags are a claim, not an inspected rig. Material count, maps/resolutions, animations and source-file internals Unknown. Provider Get-model flow, no standalone download obtained. Potentially closer to the intended costume; high-priority file-inspection lead, not cleared |
| [LOWPO Samurai free male — Standout 7](https://standout7.itch.io/lowpo-samurai) | CC0 page; free archive `Samurai_Free.zip`, FBX, shared 512² texture, rigged claim, no free animations. Triangle/material/bone counts Unknown. **Reject for current art goal**: simplified stylization; animation pack and .blend are paid, not free deliverables |
| [Low-Poly Samurai Trial Pack — Oedo TIME!](https://oedo-time.itch.io/free-3d-model-low-poly-samurai-trial-pack-with-run-animation) | [Official Fab listing](https://www.fab.com/listings/714dcf1f-12ca-4bb2-8f99-0c221b960f83) describes GLB/FBX, 3,712-character +294-equipment triangles, 1 material, 1024² color/normal, 56 bones, Run/Draw Sword. Claims only; not downloaded. **Reject for current proportions**: deliberately three-heads-tall design; does not meet grounded hero target |

## Five new Last Oath leads evaluated

| Lead | Evidence / decision |
| --- | --- |
| Grab3D Samurai | Best tested armor/face detail; conditional research lead, no combat approval |
| Japanese Samurai Warrior w2 — Dr toxic | Best additional cloth-led discovery; file inspection pending, not an assumed compatible rig |
| Grab3D Ninja | Tested, but masked face and lack of fingers are poor final-boss fit; **not recommended for Last Oath** |
| LOWPO Samurai free male — Standout 7 | License/free rig claim checked; **reject for craftsmanship target** |
| [Samurai-Anime-Rigged with Katana — Remon Gabriel](https://www.blendkit.com/asset-gallery-detail/8857456d-d91b-4002-879e-2333728a3d72/) | Free/Royalty Free page; 83,098 publisher polygons, IK, three sword actions, facial shapes, EEVEE-only toon outline. File materials/textures/rig not inspected. Tags explicitly reference Sasuke/Naruto; **reject pending original-character provenance**, also wrong rendering/style fit |

Related rejects: styloo's Ninja now costs $2 despite stale free search results;
Abderrahim-brs' samurai is noncommercial-only. Blendkit Ronin Animated Rigged,
SamuraiRED and the other Japanese Samurai Warrior page show Full Plan; do not
confuse the site's general Free Plan banner with asset-specific availability.
V1's high-poly unrigged/unknown rigs are not relabeled as new V2 candidates.

## Five environment combinations investigated

These are proposed **research combinations**, not five viable battlefield kits.
None yet supplies verified modular deck, beams, ridge/eave ornaments, aged PBR,
castle skyline and sky together with low manual effort.

| Combination | Sources / licensing / file evidence | Decision and effort estimate |
| --- | --- | --- |
| E1: Modular temple + aged materials + sky | [Raytracing Temple — motimoti3d](https://booth.pm/en/items/5105947), CC0; [official download](https://booth.pm/downloadables/3727206?variation_id=8596530) redirects to sign-in. Publisher lists .blend/glTF/GLB/OBJ, 426,370 polygons, 12 materials, color/metal/rough/normal/height maps; texture sizes Unknown. [Poly Haven Rough Wood](https://polyhaven.com/a/rough_wood) and [Roof Tiles 14](https://polyhaven.com/a/roof_tiles_14), CC0, supporting maps only | Strongest additional detailed temple lead; not downloaded or Godot-tested. Not proven modular, low-poly or suitable for Android. Transmission/IOR/emission extensions and large download need inspection. Sky remains separately unselected |
| E2: Low-count Japanese house + gate + stone | [Japanese house — ali alipour](https://www.blendkit.com/asset-gallery-detail/cc49adb8-f86d-4f19-808c-f50538c818c6/), Free/Royalty Free, publisher 6,277 polygons; [Japanese House Gate — Sun CG](https://www.blendkit.com/asset-gallery-detail/bc9e05b6-7471-4a1f-bf9a-95138eb3e263/), Free/Royalty Free, 229,674 polygons, 349.9MiB; [Japanese Stone Wall](https://polyhaven.com/a/japanese_stone_wall), CC0 | House is a promising low-cost lead. Gate is heavy. Source material counts/maps/actual triangles Unknown; no archive or direct file URL obtained. Cannot call this a validated modular kit |
| E3: CC0 house + rail/deck donor | Grab3D [Japanese House](https://grab3d.com/models/buildings/japanese-house/) + [Japanese Bridge](https://grab3d.com/models/buildings/japanese-bridge/); direct GLBs and licenses inspected below | Both tested controls. **Reject as close-up Ember Rooftop foundation**: stylized surfaces, no convincing aged PBR on most house materials; deck/eave reuse would require editing. Do not mistake successful import for craft approval |
| E4: Japanese Town kit + material restyling | [Shuriken Studio Japanese Town](https://shuriken.studio/kits/japanese-town), GLB kit, [download](https://shuriken.studio/kits/japanese-town/download), [custom license](https://shuriken.studio/legal/models) | Low-poly, AI-made; commercial projects and modifications allowed, standalone redistribution prohibited. **Not selected**: style insufficient, licensed files cannot be put into a standalone research asset ZIP. No download or engine test |
| E5: Roof component + distant architecture + material set | V1 [Japanese Temple Roof — Tokuwa](https://sketchfab.com/3d-models/japanese-temple-roof-930bd96d9a674e2fb1c8f8d9db2746d2), CC BY4.0, plus CC0 wood/stone/tile maps; a distant castle/sky still needs selection | V1 roof geometry promising; original files still not downloaded through account flow. Not new verified kit, no Godot test; no claim it includes a deck or beams |

### Inspected environment controls (E3)

| Field | Japanese House — Grab3D | Japanese Bridge — Grab3D |
| --- | --- | --- |
| Direct file | [GLB](https://grab3d.com/dl/japanese-house/japanese-house.glb) | [GLB](https://grab3d.com/dl/japanese-bridge/japanese-bridge.glb) |
| License / provenance | Bundled CC0; procedural Blender-script origin disclosed | Same |
| File geometry | 28,552 unique mesh triangles; 12 materials; 5 unique meshes (instances add cost) | 18,264 triangles; 1 material; 1 mesh |
| Textures | 3 embedded 2048² images; **only 1 of 12 materials assigns those PBR textures**, 11 use scalar colors | 3 embedded 2048² images, assigned color/normal/metal-roughness; no AO assignment |
| Rig / animation | None / none | None / none |
| Test | Six-angle actual Godot captures; no missing external files | Same |
| Integration estimate | Moderate kit extraction/retexturing; current finish rejected | Moderate extraction/retexturing; not a rooftop replacement |
| Android risks | Surface count, source dimensions, many objects; shadows/LOD unprofiled | Low triangle count relative to characters, but no phone benchmark; 2K texture cost |

## Recommendation and open requirements

Continue file inspection of **Japanese Samurai Warrior w2** and **Raytracing
Temple** through their normal provider download routes. The downloaded Samurai
reduction study is the most useful *tested* reference for evaluating whether
automatic reduction and a mapped hand rig could work. The Ninja's missing
finger rig and both models' integrated equipment remain meaningful obstacles.
None is an approved player/boss pair.

The requirement for five viable candidates per character role remains unmet;
several leads fail the no-specialist-art constraint. The environment validation
is also incomplete: two accessible controls were tested, while the more promising
detailed temple/house archives remain unavailable in this session. No account
creation, paid acquisition, restricted-download bypass, plugin install or game
integration was performed. Public download failures are recorded in the manifest.

Approval still requires a convincing, technically viable player, Last Oath and
Ember Rooftop together. Do not promote an inspected asset merely because it loads.
