# MAPS.md — Japanese-Inspired Environment Art Upgrade

**Project:** Sekiro-Mobile  
**Purpose:** Environment-art specification and AI-agent implementation brief  
**Engine / target:** Godot 4, GDScript, GL Compatibility renderer, low-to-mid-range Android devices  
**Status:** Proposed visual improvements; **not implemented or device-validated** by this document  
**Primary references:** Supplied Ravine Bridge, Windswept Reed Field, Twin Beasts and Bridge Guardian gameplay screenshots

> **Art direction:** Build original, atmospheric Japanese historical-fantasy arenas with the drama and environmental layering associated with Sekiro-like sword combat. **Do not recreate or extract Sekiro environments, models, textures, audio, or other proprietary assets.** Use original or properly licensed resources.
>
> **Core constraint:** Rebuild *visual presentation* around the existing gameplay. Preserve combat mechanics, navigation, camera usability, encounter scripting, and authoritative collision behavior.

---

## 1. Current visual assessment

The reference screenshots show functional combat encounters and HUD elements, but the environments still read as early prototypes:

- **Ravine Bridge:** A large flat timber deck, simplified posts and railings, shallow background composition, and little visible ravine or Japanese architectural context.
- **Windswept Reed Field:** Flat green ground, sparse primitive vegetation, bright placeholder-like ground panels, simple trees, and no layered mountain or village horizon.
- **Twin Beasts encounter:** The same minimal field presentation; the creature combat area does not yet suggest a distinct wilderness, hunting ground, or abandoned settlement.
- **General:** Flat material color, geometric repetition, weak foreground/midground/background hierarchy, limited atmosphere, and insufficient environmental storytelling.

These observations concern **visual presentation in still images**; they do not establish frame rate, animation quality, gameplay stability, or actual Android performance.

## 2. Desired visual identity

Aim for a cohesive, grounded Japanese historical-fantasy world, using:

- **Architecture:** Timber temples and monastery halls, torii-style gates where culturally appropriate, village homes, sloped tiled roofs, deep eaves, pagoda silhouettes, bridges, carved brackets, railings, stone steps and lanterns.
- **Terrain and nature:** Pine trees, sparse forest lines, weathered cliffs, rock outcrops, mountain ridges, reeds, tall grass, dirt paths and distant foliage.
- **Atmosphere:** Layered clouds, valley mist, wind-driven grass and leaves, subtle dust, atmospheric perspective and carefully controlled haze.
- **Materials:** Weathered timber grain, aged roof tile, worn stone, rough earth, grass, rope and muted metal details with appropriate roughness/normal variation.
- **Palette:** Muted earth browns, charcoal roof blues, moss greens, pale reed gold, stone grays, cool distant mountain blues and subtle atmospheric warmth.

The objective is **convincing composition and craftsmanship**, not maximum polygon count or indiscriminate decoration.

### Environment depth hierarchy

| Layer | Purpose | Typical contents |
| --- | --- | --- |
| Foreground / play space | Clear readable combat and accurate traversal | Floor surface, necessary rails, limited close props, character shadows |
| Midground | Establish location and scale | Houses, shrine structures, trees, rocks, fences, secondary walkways |
| Background | Establish atmosphere and world continuity | Layered mountains, temple rooftops, distant forests, cliffs, skyline and haze |

The current blank horizons should be replaced with coherent background depth, without filling the combat area with obstructive props.

---

## 3. Non-negotiable gameplay preservation

Before editing a map, record the current encounter dimensions and collision/navigation contracts. Preserve unless a separately validated change is approved:

1. Playable combat footprint and safe bounds.
2. Player and boss spawn transforms and initial spacing.
3. Arena collision surfaces and movement/jump/dash clearance.
4. Enemy approach routes, navmesh behavior and edge-avoidance rules.
5. Camera, lock-on, line of sight, hitbox readability and deathblow approach space.
6. Boss hazard placement and clearly reachable safe lanes.
7. Existing campaign, Reflection, Trials and Twin Beasts encounter progression.
8. Mobile HUD/touch-control readability and sufficient contrast against the new scenery.

Treat architectural detail outside the combat footprint as **decorative background collision** or non-colliding scenery unless gameplay calls for interaction. Do not allow grass, fog, banners, roof beams, or trees to hide boss attack cues.

---

## 4. Arena A — Ravine Bridge: Mountain Temple Pass

### Present issue

The bridge reads as an elevated rectangular platform rather than a believable route across a mountain ravine. Posts and deck boards are visibly repetitive, and the distant environment is sparse.

### Target

A dramatic **mountain bridge between temple precincts**, with a deep ravine, layered mountain silhouettes, and Japanese-inspired buildings anchoring each end.

### Required art work

- **Bridge structure:** Weathered plank variation, interlocking support beams, appropriate timber joints, cross-braces, rope or iron connectors, handrails, carved end pieces, bridge supports and visible wear.
- **Entry/exit landmarks:** A restrained temple or shrine gate at one end and a monastery outbuilding, watch house, or village-style building at the other.
- **Ravine:** Cliff geometry below and beside the deck, uneven rock ledges, sparse pines, exposed stone and distant valley fog.
- **Architecture:** Sloped roof silhouettes, eaves, decorative brackets, small stone lanterns or path markers, distant temple rooftops.
- **Atmosphere:** Cool mountain air, drifting haze below deck, restrained wind-driven leaves or banners and layered overcast clouds.
- **Materials:** Aged timber with subtle plank-to-plank variation, rough rock, dull metals and carefully limited color saturation.

### Composition and camera

Keep the central fighting lane open. Place the strongest architectural silhouettes beyond the bridge ends and near the horizon, rather than directly behind character attack silhouettes. Ensure railings are low enough or camera-aware enough not to block lock-on and evasive movement.

### Acceptance tests

- [ ] Readable ravine and bridge depth from the normal gameplay camera.
- [ ] At least one convincing Japanese-inspired building or gate at a bridge end.
- [ ] Distant mountain/temple layers visible without a blank horizon.
- [ ] Existing boss thrusts, sweeps, repositioning and dash paths remain unobstructed.
- [ ] Bridge floor collisions and fall/edge behavior match the existing design.

---

## 5. Arena B — Windswept Reed Field: Mountain Battlefield Meadow

### Present issue

The scene resembles a flat testing lawn. Sparse plant sticks, simple tree shapes and featureless sky do not communicate wind, scale, or location.

### Target

A **windswept mountain plain or forgotten battlefield** with tall reeds, earth trails, shrine remnants, distant rural buildings, and a broad dramatic landscape.

### Required art work

- **Ground breakup:** Dirt, flattened fighting patches, worn stone path fragments, subtle terrain relief, rock clusters and material variation.
- **Reeds and grass:** Density changes, clustered tufts, multiple blade shapes and gentle wind sway; preserve low vegetation within the immediate strike-reading area.
- **Landmarks:** Weathered shrine stones, a small roadside shrine or ruined pavilion, remote farmhouses or wooden houses, broken fence sections and old battlefield markers.
- **Background:** Foothills, mountain ridge layers, sparse forests, distant temple roofline, a small settlement and soft atmospheric haze.
- **Sky and mood:** Cloud variation, subdued color grading, long scenic sightlines, drifting dust/pollen and restrained atmospheric movement.

### Combat readability

Create a **short-grass inner combat zone** and taller reed bands at the edges. Avoid grass occluding the player's hands, enemy weapon tips, thrust warnings, and deathblow indicators. Terrain should remain smooth enough for foot placement and collision even if visually varied.

### Acceptance tests

- [ ] The field reads as a real outdoor location rather than a plane with scattered primitives.
- [ ] Wind visibly influences some vegetation without high shader/CPU cost.
- [ ] Mountain, house and/or temple silhouettes establish background scale.
- [ ] Boss attacks remain readable from gameplay distance in Low graphics mode.
- [ ] Ground collisions, hazard markers and movement remain reliable.

---

## 6. Arena C — Twin Beasts: Rural Foothill Hunt Ground

### Present issue

The boss encounter shares an abstract field appearance; the scene does not convey wildlife, abandoned human occupation or a distinctive hunt-ground identity.

### Target

A remote **foothill hunting ground adjoining abandoned village/shrine land**, with signs of beast activity but an open center for leaps and pounces.

### Required art work

- **Terrain:** Dirt tracks, trampled grass, uneven color patches, paw-worn ground, scattered stones and modest mossy boulders.
- **Settlement elements:** Small abandoned wooden hut, ruined fence sections, distant farmhouse, shrine markers or a weathered torii-inspired gate where appropriate.
- **Nature:** Sparse pines, shrubs, dead branches, forest edge, layered hills and ridge silhouettes.
- **Atmosphere:** Low ground mist, cooler forest-side light, subdued sky, moving leaves and subtle debris.
- **Narrative detail:** Claw marks, disturbed earth and broken fence pieces as low-cost, non-interactive props.

### Encounter-specific constraints

The two beasts are currently **sequential**, not simultaneous. Preserve both spawn locations, their entry transitions, leap/pounce clearances, camera visibility, navigation, and deathblow approach. Do not introduce props that trap quadrupeds or force unavoidable hits.

### Acceptance tests

- [ ] A distinctive foothill hunt-ground identity is visible immediately on entry.
- [ ] Hut/village or shrine landmark and mountain/forest backdrop are present.
- [ ] First and second beast encounters retain correct sequence.
- [ ] Pounce, charge, evasion and lock-on paths remain clear.
- [ ] Ground detail does not conceal low-bodied attack tells.

---

## 7. Extension to the rest of the arena roster

Once the three screenshot-referenced environments pass visual and gameplay review, extend the same production standards to other existing arena layouts **without changing their combat contracts**.

| Arena | Suggested original Japanese historical-fantasy direction |
| --- | --- |
| **Ember Rooftop** | Detailed castle or fortified temple rooftop: sculpted rooflines, aged tiles, timber framing, banners, neighboring roofs, mountains and dramatic sky |
| **Celestial Court** | Ethereal sacred mountaintop court: refined shrine architecture, pale stone, ancient trees, layered clouds, celestial atmosphere and distant peaks |
| **Echo Monastery** | Weathered monastery complex: timber halls, gates, stone paths, courtyards, lanterns, moss, mountain slopes and drifting mist |
| **Ravine Bridge** | Mountain temple pass as specified in §4 |
| **Windswept Reed Field** | Mountain battlefield meadow as specified in §5; adapt its dressing for beast encounters where appropriate |

Boss-specific identity should be expressed through environment dressing and lighting, not through breaking shared combat collision layouts. Examples: a sword duelist at a temple courtyard, a monk on a shrine path, a colossus near marsh ruins, a dragon at a sacred summit, and an ash creature at scorched shrine grounds.

---

## 8. Asset sourcing and Blender automation

Use the existing **Codex + Blender MCP + optional Tripo** workflow described in `3d_automation.md` when available:

1. **Audit existing art and scene builders.** Identify which geometry is generated from GDScript and which assets are imported. Preserve collision contracts and existing authored logic.
2. **Search reusable, legally compatible modular assets first:** temple architecture, wooden houses, roof sections, pines, rocks, reeds, cliff kits, mountain backdrops and surface textures.
3. **Stage assets outside production scenes.** Record source URL, creator, license, attribution, file format, texture size, triangle count and intended placement.
4. **Use Blender MCP** for scale/origin normalization, material corrections, mesh optimization, UV/atlas preparation, modular assembly and `.glb` export. Verify screenshots from actual scenes, not generated concept art.
5. **Use Tripo only for missing original props where appropriate**, and only with explicit approval for uploads, API credits, license restrictions and any charge. Do not assume AI-generated output is automatically commercial-use safe or ready to ship.
6. **Integrate through separate visual layers** attached to existing arenas where feasible; retain the original combat surface, spawns, navmesh and hazard markers.
7. **Generate Low/Medium/High-compatible resource variants** and test actual scene complexity.

Prioritize visual consistency over importing many unrelated architectural kits.

### Asset source inventory (to be completed by implementing agent)

| Resource family | Source / license | Scene use | Geometry and texture budget | Verification |
| --- | --- | --- | --- | --- |
| Temple/house kit | Pending | Midground/background | Profile after selection | Not downloaded |
| Bridge/roof detail | Pending | Foreground/midground | Profile after selection | Not downloaded |
| Mountains/cliffs | Pending | Background | Prefer low-cost meshes/cards | Not downloaded |
| Reeds/trees | Pending | Foreground/edges | Instanced/LOD where possible | Not downloaded |
| Wood/stone/earth PBR | Pending | Multiple arenas | Atlas/compress | Not downloaded |

---

## 9. Mobile-friendly rendering standards

Maintain a consistent art direction across quality presets while scaling rendering expense.

| Feature | Low | Medium | High |
| --- | --- | --- | --- |
| Architecture | Main silhouettes and essential close detail | More modular trim | Full optimized trim and richer distance layers |
| Mountains | Simple low-poly ridges / panoramic cards | Multiple low-cost layers | Additional layered silhouettes and haze |
| Vegetation | Sparse instanced grass/tree silhouettes | Moderate clustered density | Denser optimized vegetation and gentle motion |
| Materials | Small compressed textures, shared materials | Balanced textures and roughness detail | Higher-quality material detail within measured budget |
| Shadows | Limited necessary casters | Selected near-field casters | Enhanced near-field shadows; distant props mostly baked/unshadowed |
| Atmospheric effects | Minimal haze and particles | Moderate haze/wind | Enhanced but restrained mist, clouds and leaf/dust effects |

- Prefer **shared mesh/material assets, instancing, atlases, compressed textures, distance-based LODs and cheap background silhouettes**.
- Prefer baked or simplified lighting where appropriate for Godot's Compatibility renderer; avoid assuming Forward+ volumetric effects are available.
- Limit transparencies, overdraw-heavy grass, full-screen fog, dynamic shadow casters and animated props.
- Keep mountain and building silhouettes convincing at game-camera distance rather than modeling high-poly detail that cannot be seen.
- Aim for **stable 30 FPS on supported low-end phones**, with higher frame rates on more capable phones when measured. This is a target, **not a benchmark claim**.

No map is accepted on desktop appearance alone. Record actual Android hardware, average FPS, 1% low or frame-time distribution, memory use, and sustained thermal behavior when devices are available.

---

## 10. Implementation order and quality gates

### Phase 0 — Baseline and safeguards

- [ ] Capture matched screenshots from current arenas and save a reversible baseline.
- [ ] Export or record collision dimensions, spawn transforms, navmesh, boss hazard areas and camera constraints.
- [ ] Profile initial rendered scene on available desktop/Android devices.
- [ ] Inventory existing assets, licenses and scene-building scripts.

### Phase 1 — Ravine Bridge (first visual quality benchmark)

- [ ] Replace repeating placeholder presentation with an authored bridge kit.
- [ ] Add temple/shrine and house landmarks at appropriate distances.
- [ ] Add cliffs, mountain layers and valley haze.
- [ ] Improve wood/stone materials and environmental lighting.
- [ ] Verify bridge movement, collision, boss thrusts/sweeps and camera.
- [ ] Capture same-camera before/after images.

### Phase 2 — Windswept Reed Field

- [ ] Add ground-material breakup and controlled height variation.
- [ ] Add wind-animated reed clusters, trails, rocks and sparse trees.
- [ ] Add distant village/shrine structures and mountain silhouettes.
- [ ] Preserve visibility of weapon telegraphs and hazard markers.
- [ ] Capture same-camera before/after images and profile performance.

### Phase 3 — Twin Beasts encounter dressing

- [ ] Add rural foothill terrain, hut/fence details and shrine landmarks.
- [ ] Add forest edge, mountains and controlled ground haze.
- [ ] Test both sequential beast encounters, pounces, spawns and camera.
- [ ] Capture encounter footage and verify low-graphics readability.

### Phase 4 — Remaining arena style pass

- [ ] Apply the same architectural, material, sky and atmospheric standard to Ember Rooftop, Celestial Court and Echo Monastery.
- [ ] Reuse validated modular assets and optimize per arena.
- [ ] Test their unique boss mechanics and stage objectives.

### Phase 5 — Android validation and refinement

- [ ] Verify all graphics presets and safe fallbacks.
- [ ] Compare quality and frame pacing on named phones.
- [ ] Fix clipping, visual obstruction, excessive overdraw and collision regressions.
- [ ] Review environmental coherence in full-speed combat footage.

**Do not declare a phase complete based on adding props alone.** The result must look like a coherent place from the normal third-person camera and remain fully playable.

---

## 11. Acceptance checklist (all arenas)

- [ ] Clear Japanese historical-fantasy design identity using original/appropriately licensed art.
- [ ] Appropriate temple, house, shrine or related architectural landmarks.
- [ ] Mountains, cliffs, forest lines or layered distant terrain; no unintentional blank horizon.
- [ ] Coherent foreground, midground and background.
- [ ] Materials look intentional and appropriately weathered, not flat test colors.
- [ ] Lighting establishes depth while preserving player/boss visibility.
- [ ] Fog, wind and particles support atmosphere but do not obscure telegraphs.
- [ ] Playable combat dimensions and boss/player spawns preserved.
- [ ] Navigation, camera, dash/jump clearance, lock-on and hitboxes behave correctly.
- [ ] Edge safety and marked hazards remain fair and readable.
- [ ] Low/Medium/High presets render safely with no missing objects/materials.
- [ ] Godot scene loads without import/script errors.
- [ ] Real Android performance checked, or explicitly marked **not yet tested**.
- [ ] Before/after evidence uses real in-engine captures, not concept illustrations.
- [ ] Asset provenance and licenses are documented.

---

## 12. Required agent deliverables

For each upgraded environment, provide:

1. Updated Godot scene and resource files, plus any necessary GDScript integration.
2. Editable source assets and optimized `.glb` exports where applicable.
3. Asset/source/license inventory with attribution requirements.
4. Matched before/after wide shots and a close material/architecture view from the **actual game**.
5. A short full-speed gameplay recording showing active combat and camera movement.
6. Collision and navigation regression results.
7. Graphics-preset behavior and measured device performance, if available.
8. Known limitations and the next highest-impact improvements.

Suggested per-map report:

| Arena | Temple/shrine | Houses | Mountains / depth | Combat regression | Android benchmark | Status |
| --- | --- | --- | --- | --- | --- | --- |
| Ravine Bridge | Pending | Pending | Pending | Pending | Pending | Not started |
| Windswept Reed Field | Pending | Pending | Pending | Pending | Pending | Not started |
| Twin Beasts encounter | Pending | Pending | Pending | Pending | Pending | Not started |
| Ember Rooftop | Pending | Pending | Pending | Pending | Pending | Not started |
| Celestial Court | Pending | Pending | Pending | Pending | Pending | Not started |
| Echo Monastery | Pending | Pending | Pending | Pending | Pending | Not started |

---

## 13. Copy-ready instruction for Codex

> Read `MAPS.md` and inspect the current Godot project, gameplay screenshots, arena builder scripts, and available asset inventory. Your task is an **environment-art integration**: transform Ravine Bridge, Windswept Reed Field, and the Twin Beasts encounter into original Japanese historical-fantasy locations with convincing temples/shrines, village houses, mountain scenery, atmospheric layering, weathered materials and restrained wind/fog effects. Preserve the playable combat footprint, collision, spawn points, camera, lock-on, boss hazard lanes and encounter progression. Start with Ravine Bridge and treat it as the visual benchmark. Reuse properly licensed modular assets; use Blender MCP for asset preparation and Tripo only for approved missing props. Produce actual in-engine before/after captures, validate combat and navigation, and measure Android performance when hardware is available. Do not claim visual completion based on a few decorative primitives or a generated concept image. After the first three arenas pass review, propagate the validated style to Ember Rooftop, Celestial Court and Echo Monastery.

---

## 14. Scope and change control

- This file is a **planning and implementation specification only**. No arena or combat scripts were altered by creating it.
- Follow existing project documentation for combat rules, character assets and networking; do not duplicate or replace their gameplay authority.
- Record any proposed layout, collision, lighting-renderer, performance-target, or phase-rule changes for approval before adopting them.
- Preserve the ability to revert new visual layers to the current working arenas if an asset import, licensing check or device benchmark fails.
