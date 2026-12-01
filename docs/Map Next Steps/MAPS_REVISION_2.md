# MAPS_REVISION_2.md — Production Art Pass 2

**Project:** Sekiro-Mobile • Godot 4 / GL Compatibility • Android

**Status:** Implementation brief, not an implemented update. The previous map revision is the technical baseline; production art approval and physical Android validation remain pending. Aim for a visibly coherent 7–8/10 art direction (subjective target, not a measured result). Read `MAPS.md`, `3d_automation.md`, and `MAPS_UPDATE_BASELINE.md`. Inspect the current repository before editing; the archived evidence is a snapshot, not necessarily the latest working tree.

## Reference material

Open `REFERENCE_GALLERY.html` for local before/after evidence and linked external visual inspiration. The packaged `references/current_project/` images are actual user-supplied Godot captures, not desired final artwork. The external photographs are replacement art-direction references selected for this package, not the exact asynchronously displayed images from the previous chat; image downloads were unavailable. They remain linked, not bundled. No web image is licensed as a runtime texture or model by this guide. Check rights before any reuse. The gallery works offline for local screenshots and requires network access for external links/images.

## Primary objectives

- Replace visibly faceted, repetitive mountain meshes with natural irregular ridges, erosion-like forms, varied rock surfaces and layered foothills.
- Replace simplistic repeated vegetation with varied pine silhouettes, Japanese maple trees, bamboo, silvergrass, moss and suitable foliage cards. Use clustered placement, controlled wind and distance LOD.
- Build complete Japanese temples, castle floors, traditional houses, monastery halls, covered walks and plausible foundations, not merely roofed gates or isolated posts.
- Establish foreground, midground and background for every camera direction. Compose clear landmarks outside the playable area. Use a coherent palette, atmospheric perspective, natural skies and readable directional lighting.
- Improve UV scale, material variation, weathering, normal maps, roughness, terrain blending and baked ambient shading. Avoid repetitive texture seams, oversaturation and expensive post effects.
- Preserve exact gameplay geometry and combat readability; do not change attack timing, collisions, spawn points, hazard placement, saves, progression, network contracts or the current GL Compatibility renderer.

## Arena-specific instructions

### Ember Rooftop (`ember_rooftop`)

Build a believable elevated castle fortress rather than an outdoor wooden platform. Add visible castle stories beneath the arena, layered curved rooftops, ridge ornaments, eaves and weathered bracket details. Replace inappropriate oversized background boulders with castle walls and neighboring buildings. Compose a distant mountain settlement below the roofline. Use warm late-afternoon highlights and cooler shadows, restrained banners and wind. Retain the existing deck collision and camera clearance.

### Windswept Reed Field (`reed_field`)

Create a natural Japanese silvergrass (susuki) battlefield. Dense clustered grasses with pale seed heads should sway in coherent wind waves. Keep the playable center short enough for feet and low sweeps to remain visible. Replace repetitive roofed posts with a few intentional landmarks. Blend earth, grass, mud and rock using terrain masks and macro variation. Add rolling foothills, distant farmhouses and a small shrine. Keep sightlines and hazard tells clear.

### Celestial Court (`celestial_court`)

Establish a sacred, supernatural location distinct from ordinary mountain courtyards. Add one enormous sacred tree as a central background landmark, flowering trees, pale stone, restrained gold accents, ceremonial buildings and layered cloud banks. Use distant floating landforms and subtle ethereal particles where appropriate. Refine square obstacles into decorative pedestals without changing their existing collision dimensions. Use inexpensive haze and cloud cards instead of desktop-only volumetrics.

### Ravine Bridge (`ravine_bridge`)

Keep the improved timber bridge and gateway as a baseline. Shape a believable deep mountain gorge with irregular cliffs, rock ledges, vegetation and connected bridge supports. Improve the river/cascade using animated normals, restrained foam and rock placement. Create a complete temple approach with houses, autumn maples and woodland layers. Check the below-deck, forward, reverse and wide cameras for voids, floating supports, repeated rock textures and disconnected scenery. Keep the existing bridge boundaries; scenery beyond the endpoints remains non-playable.

### Echo Monastery (`echo_monastery`)

Build complete monastery facades with doors, windows, deep eaves, timber verandas and covered paths. Add a large main hall beyond the combat boundary, modest bells, lanterns and stone religious-inspired ornament. Vary plaster weathering, moss, stone paving and fallen leaves. Make this feel like an inhabited or abandoned religious complex, not a collection of blank walls and isolated pillars. Preserve lantern/objective placement and all encounter hazards.

### Twin Beasts Hunt Ground (`hunt_ground`)

Distinguish the hunt-ground dressing variant from Reed Field. Use an abandoned forest-edge village with damaged timber houses, broken fences, fallen branches, muddy ground, tracks and claw marks. Surround the fight with woodland, distant mountain slopes and low mist. Use a darker, cooler palette and keep the central area clear for pounces and camera tracking. Preserve sequential beast waves; do not add new enemies or change encounter progression.

## Production workflow

1. Audit the current repository and imported modules. Record source hashes, licenses, baseline images, collision and encounter invariants.
2. Use Codex + Blender MCP for inspecting and refining the editable Blender sources, creating genuinely reusable modules and baking materials. Prefer existing licensed free assets if they achieve better results than procedural meshes. Preserve originals and stage outputs before replacing production assets. Use Tripo only if explicitly authorized, with rights and costs checked first. Do not imply cloud generation occurred if authentication is unavailable.
3. Prototype improved scenery in isolated visual scenes or a reversible visual adapter. Prioritize Reed Field and Celestial Court for the largest identity improvements; keep Ravine Bridge as the established technical benchmark.
4. Test each environment in the actual game before propagating changes. Do not replace existing collision/navigation systems with visual meshes. Reuse `ArenaBuilder`, the existing graphics preferences and `authored_map_visual.gd` where appropriate.
5. Capture matched evidence at the same camera and resolution. Re-run smoke and regression checks; update the project report with real results.

## Mobile optimization and preset correction

The baseline report lists environment triangle counts (excluding actors, chapter props and atmosphere):

| Arena | Low | Medium | High |
|---|---:|---:|---:|
| Ember Rooftop | 128,992 | 227,832 | 241,440 |
| Reed Field | 45,688 | 98,552 | 155,500 |
| Celestial Court | 80,856 | 129,196 | 141,724 |
| Ravine Bridge | 125,586 | 234,078 | 236,958 |
| Echo Monastery | 102,608 | 221,084 | 241,532 |
| Hunt Ground | 52,252 | 115,232 | 180,172 |

The supplied report records 217.5 MiB of environment kit files/textures before export compression, up to 516 draw calls in a desktop scene including characters and UI, and 502.4 MiB process-wide texture memory in High Reed Field. These are not Android FPS results. Medium geometry is nearly High on some maps. Improve rather than inflate these budgets.

| Proposed starting target | Low | Medium | High |
|---|---|---|---|
| Environment triangles | 30–70k | 70–150k | 150–250k |
| Total scene draw calls | 100–180 | 150–250 | 250–400 |
| Environment textures | 512px | 512–1024px | 1024–2048px selectively |
| Real-time frame rate goal | sustained 30 FPS | 30–60 FPS | device-dependent |

These are experimental budgets, not acceptance guarantees. Measure on named phones; avoid visual degradation solely to meet arbitrary counts. Use shared modules, atlases, spatially partitioned MultiMesh instancing, mesh LOD, impostors, selective shadows, compressed textures, mipmaps, shared resources and distance culling. Do not duplicate entire arena exports where reusable meshes and configurable detail layers are practical. Confirm actual APK footprint and peak memory. Do not assume reducing texture size reduces triangles.

Inspect `scripts/environments/authored_map_visual.gd`: the previously reviewed code maps `custom` to `high`. If still present, remove the implicit High fallback. Add/persist independent Environment Detail, Vegetation Density, Shadow Quality and Effects Quality using the existing settings system, if compatible. Apply changes at safe scene transitions, avoid changing gameplay, and validate missing-variant fallback. Keep Low visually coherent and ensure Medium provides a meaningful reduction in actual cost.

## QA and required evidence

- [ ] All six configurations load; no missing textures, shaders, meshes or parser/import errors.
- [ ] Matched baseline/current Low, Medium and High normal-camera screenshots; reverse, wide and architecture close-ups; below-deck Ravine views.
- [ ] Temples, houses and mountain silhouettes look intentional, varied, grounded and connected; no empty horizon or repeated primitive scenery dominating the camera.
- [ ] Combatants, feet, weapons, attack tells and HUD remain readable; camera orbit and lock-on do not clip scenery.
- [ ] Original collision bodies, spawns, safe bounds and encounter hazards unchanged; walk, jump, dash, thrust/sweep contacts and boss transitions pass.
- [ ] Campaign progression, rewards, practice economy, sequential Twin Beasts and networking compatibility regression pass.
- [ ] Record per-preset triangle counts, draw calls, memory, frame times and actual APK size. Use named Android phones and sustained play for performance/thermal acceptance; offline MovieWriter footage is not a real-time FPS test.
- [ ] Store source .blend files, GLB exports, material maps, attribution, versioned rollback instructions and actual test logs. Record missing tools and incomplete gates explicitly.

Update the live `MAPS_UPDATE.md` with changes, measured results, source licenses and known limitations. The art gate is not passed merely because new objects import or tests pass: visually inspect all maps in normal gameplay. Do not report production quality until the owner approves the visible improvement. Mortal Blade artwork is outside this environment pass; the supplied map archive contains no dedicated Mortal Blade review evidence.

## Instruction to Codex

Read this brief and the supporting documents, open the local reference gallery, audit the current working tree and implement the next environment art pass incrementally. Focus on natural landscapes, distinct environmental identities, complete Japanese architectural composition, material craftsmanship and mobile efficiency, not merely more geometry. Use the approved asset automation workflow, retain the working baseline and report actual changes and verified results. Do not change gameplay or claim phone performance without measured device evidence.
