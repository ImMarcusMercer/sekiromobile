# Cinematic main-menu character pose

Implemented 4 December 2026 for owner review. This is a menu-only animation and presentation change on the existing Original Shinobi and Samurai models.

## Main-menu background revision

The owner requested a full-screen environment behind an overlay menu. The framed main preview is now a full-screen SubViewport with an ink gradient behind navigation; other screens retain their own layouts. The eyebrow, rotation caption, Reset View button and bottom motto are removed. Native Samurai synchronization now connects to the final modifier's `modification_processed` signal, preventing unmodified `skeleton_updated` events from overwriting its arms. [Current screenshots and checks](docs/menu_background_evidence/index.html) supersede the earlier framed-menu presentation below. Automatic native pose checks at 30/144 FPS, navigation, rotation and 36 graphical layout cases passed; phone testing remains pending.

## Review

- [Before/after, both characters, front/side/rear/grip views, three presets and recording](docs/menu_pose_evidence/index.html).
- [Normal-speed idle and smooth-return recording](docs/menu_pose_evidence/cinematic-idle.mp4): 803 frames at 30 FPS, 26.8 seconds. Fixed-step MovieWriter playback, **not** an Android benchmark.
- [Contact, loop and preset checks](docs/menu_pose_evidence/pose-checks.json), [regression receipt](docs/menu_pose_evidence/regression-results.json), [desktop observations](docs/menu_pose_evidence/observations.json).
- Editable sources: [65-bone pose/control source](art_sources/menu_cinematic/menu_cinematic.blend), [native Samurai review source](art_sources/menu_cinematic/samurai_menu_cinematic.blend), [skeletal review GLB](art_sources/menu_cinematic/menu_cinematic_review.glb). These task-owned sources are excluded from Git and game exports; [source ZIP](builds/MortalBlade-MenuCinematic-Sources.zip) includes them and the authoring tools/attribution.

## Pose and integration

The stance lowers the pelvis 18 cm and staggers/widens the foot targets. Pelvis and chest twist follow separate keyed channels; the head counter-rotates toward the implied opponent. Both hands use the existing wrist bases and palm contact offsets, with the support hand 17 cm behind the dominant grip. A separate Samurai hilt correction accounts for its armored proportions. Fingers close around the grip through menu-only pose channels. The existing hand attachment carries the actual equipped katana; there is no detached rendered sword pivot.

An original eight-second loop adds a few millimetres of breathing/weight and wrist motion, plus restrained chest/head rotation. The first and last control samples match. Existing supported secondary cloth/accessory motion remains available. There is no authored draw entrance: that optional sequence was omitted so the ready pose and menu are available immediately. Low and reduced-motion preferences use the same base pose as a static fallback.

`scripts/ui/menu_cinematic_pose.gd` extends the existing limb solver but is instantiated **only on menu player previews**. It replaces their modifier instance, leaving the gameplay `BaseCharacterPose` implementation intact. The existing native Samurai adapter still solves its own limb lengths, fingers, armor attachments and wrist contact. Leaving the main screen restores ordinary preview posing; hidden previews stop updating. Character equip changes recreate the correct modifier automatically. Future humanoid models can use these metre-space goals through a compatible adapter, but require their own visual/reach review before being called supported.

`menu_controller.gd` frames the humanoid body and mounted weapon instead of the Samurai's oversized bind-pose mesh bounds. The SubViewport continues to isolate the silhouette from navigation/profile text. Drag rotation remains available. **Reset View** returns smoothly in 450 ms, and a new drag cancels that return. The default orbit and torso twist are calibrated together for a visible face and complete weapon; close-up inspection views intentionally frame the grip rather than the entire blade.

The studio retains a restrained warm directional key, ambient/portrait fill and cool rim. A lightweight shader adds a blue-gray halo and drifting background mist, with sparse dust behind the character. Low uses reduced preview resolution and static mist; the existing shadow/particle preferences remain authoritative. No bloom, forced High preset or new graphics manager was added.

## Blender workflow and editable sources

Blender MCP initially could not connect. The project's disposable worker was started on loopback; subsequent status confirmed Blender **4.2.3 LTS**, matching protocol, telemetry off and all cloud generators/libraries off. Original source files were preserved. No Tripo operation or external asset upload occurred. The missing `docs/3d_automation.md` was replaced as a reference by the existing root `3d_automation.md`.

1. The existing CC0 65-bone review body and weights were inspected through MCP. Original control keys were authored, baked for deformation review and exported to `assets/characters/animations/menu/menu_cinematic.json` and a staged GLB.
2. Blender multi-angle inspection covered the source body. Actual Godot views covered both clothed characters and their real weapons.
3. The existing native Samurai was inspected: **96 bones**, seven weighted mesh objects and one unweighted supplied sword. Its native deformation was sampled from the verified Godot adapter, then baked onto the original local rig for editable review. Blender's inverse-bind rest differs from the GLTF node pose; alignment uses the imported node pose, with a measured maximum coordinate residual of **0.000152 source units**. Mismatched source bone rotations were not copied onto it.
4. `author_menu_cinematic.py` reproduces the authored controls and source bake. `bake_menu_samurai.py` creates the native review bake after `menu_cinematic_smoke.gd` exports adapter samples.

To edit: open `menu_cinematic.blend`, select `Menu_Cinematic_Controls`, and edit `menu_cinematic_idle__controls` in the Action Editor. Its named channels use the existing game's metre/Y-up frame. Keep the loop endpoints matched. Run `tools/asset_pipeline/export_menu_controls.py` through Blender's Python console (`runpy.run_path` with its absolute path) to export edited curves. Then rerun `tests/menu_cinematic_smoke.gd` and the graphical capture tool. Re-running the **author** script rebuilds the original scripted keys; use the **export** script to preserve artist edits. The Samurai bake is an inspection resource; runtime uses the existing adapter, not the baked native tracks.

Rights/provenance remain those of the existing approved models: Quaternius Universal Base CC0, and Samurai by 小玉耀, CC BY 4.0, [original source](https://sketchfab.com/3d-models/samurai-3876ba2ad649407a9fcdc30f9484c2aa). Existing attribution manifests are preserved and copied into the source archive. Animation/control keys are newly authored locally; no referenced game's animation or character geometry was extracted.

## Validation and practical limits

- **15 Godot suites passed**, covering existing combat, campaign, networking, store, menu rotation/navigation/layout and the new cinematic checks. Runtime gameplay scripts, attack timings, damage, hitboxes, economy, saves and networking contracts were not edited by this pose pass.
- 81 loop samples per model verified finite native transforms, source palm/foot goals and Samurai native palm goals. Maximum numerical target residuals were below 0.002 mm. These measure skeletal targets, **not** exhaustive finger/armor triangle contact or mesh self-collision.
- Loop endpoints, Low/Medium/High behavior, smooth Reset View, preview disabling and menu-only activation passed. Existing touch/mouse rotation and multi-finger ownership tests passed. Six requested landscape resolutions were checked again graphically.
- The graphical sweep observed roughly 75–76 MiB of Godot static allocator memory for these preview cases. This excludes GPU/driver memory, process RSS, peak texture allocation and phone thermals. Exact values are in `observations.json`.
- The original models retain their existing geometry, hand/fabric detail, textures and inherent limitations. This pass does not claim a character-art rebuild or a production-quality rating. Screenshot inspection remains the owner's visual gate; no supplied reference image was embedded in this latest attachment, so the prior guard references and written silhouette instructions guided the pose.
- Physical Android safe areas, measured frame times/memory/heat and real controller hardware remain pending. The earlier MenuReview APK predates this pose pass and was **not** rebuilt here. No production bundle was signed or uploaded.
