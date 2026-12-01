# Reference-driven combat update ? 29 November 2026

Implemented on the existing live models and Godot animation adapters. [Open the evidence gallery](reference_combat_evidence/index.html). This is a functional animation/effects revision, not a declaration of production-art approval or measured mobile performance. No APK/AAB was rebuilt in this task.

## Reference inspection

Four actual local gameplay videos were found in `docs/Video References`, decoded and inspected with timestamped frames. Original videos remain untouched. Hashes, durations, frame rates and formats are recorded in [references.json](reference_combat_evidence/references.json). Reference footage and extracted study frames were not imported as game assets.

| Local reference | Observed choreography | Implementation |
|---|---|---|
| block_defense_stance.mp4, 25.60s | Raised grip, blade crossing above the face, bent knees; repeated guard entry/release, especially 4?8s and 12?23s | Two mirrored guard variants, wider/front grip, torso turn and elbow clearance during transitions. Hands on right point blade up-left; left variant reverses it. |
| ashina_cross.mp4, 21.45s | Compact draw preparation, fast rising/diagonal draw and return, particularly 4?7s and 13?19s | Original authored One Mind ready/draw poses, stable torso turn, saya-guiding support hand and improved recovery. This reference supplies draw choreography; it does not replace One Mind with Ashina Cross. |
| mortal_draw.mp4, 26.72s | Back-blade draw, broad crimson cuts, dark trailing edges, 3?7s and repeated later | New purchasable Mortal Draw, original held crimson blade, two controlled cuts and tapered red/black geometry. |
| dragon_flash.mp4, 24.85s | Overhead charge, downward cut, thin traveling white wind wake with delayed follow-through, 1?7s and repeated later | Dusk Father's new named Dragon Flash, overhead animation and two traveling wind wakes, using the existing projectile authority. |

These timestamps describe observations, not a claim of frame-exact motion capture. The choreography was authored in project code for the current proportions; no proprietary animations, meshes, sound or effects textures were extracted.

## Behavior and integration

**Defense:** Both player rigs use the same guard selector and attack-side latching. The transition routes hands in front of the ribs. Existing block rules and the 180ms perfect-deflect window are unchanged.

**One Mind:** Hold still permits movement at 30% speed. Release retains the opening dash and upward contact at 0.35s, the 1.30s pause, six rapid cuts from 1.65?2.15s, and the existing 1.50s attack-input follow-up window. The sideways finisher and dash are retained. The ready stance is partially drawn to fit the existing short-reach rigs. The supporting hand guides the saya rather than crossing the torso to follow the spinning hilt. The Samurai receives a weapon-side grip fit appropriate to its armored proportions.

**Mortal Draw:** Store > Arts, **200 earned credits**. Equip in a Combat Art slot and tap it. Costs **50 focus**, cooldown **11s**. Two contacts at **0.62s and 1.25s**, total action length **2.12s**. Each cut has 70?90 base vitality and 100?125 base posture damage before existing modifiers and defense rules. Reach 3.7m; width 4.4m. These are new provisional balance values, not changes to old attacks. Guard/deflect/dodge and damage interruption use existing Fighter rules. The original project-authored crimson back blade is hidden on the back while drawn, then restored; normal katana visibility is restored afterward. Store ownership, save validation and loadout selection use the existing catalog. Distinct original SVG icon included.

**Dusk Father / Dragon Flash:** No existing Father catalog entry was called Dragon Flash. Added `father_dragon_flash` as an ordinary named move, available from phase one at 2.5?10m, cooldown 12s. Its two standard wind projectiles launch at 1.20s and 1.52s, speed 9m/s, lifetime 1.40s. Existing projectile damage remains 35 vitality / 45 posture each, subject to ordinary defense. Visible charge/lane cues remain. Decorative wind arcs create no extra contacts. Existing special-selection budget, Mikiri capture, backstab and prone/roll recovery remain intact.

**Multiplayer:** The new Art is activated through authenticated slot input and authority-owned Fighter state. Snapshot-only clients display its carried weapon and cuts without resolving damage. Compatibility contract is now `mortal-blade-reference-arts-18`; fingerprint `451dfbfb41a080782ab852c75fb96875fe0dff955f3b7f9b62818c4dae6d0449`. Both clients and any dedicated server must be rebuilt together. Historical APKs on disk remain the old build.

## Validation and evidence

- **1,320 guard samples** on Original and Samurai: pass, including movement, turning, side changes and guard entry/release. Minimum normalized forearm/torso proxy clearance 1.0674; maximum arm-segment drift approximately 0.0000011m.
- **488 reference-pose samples** on both player rigs: pass. [Pose metrics](reference_combat_evidence/pose-checks.json). This uses a conservative torso ellipsoid and finite bone/constant-length checks; it is not exhaustive triangle-level collision detection.
- Mortal Draw: purchase, duplicate rejection, persisted ownership, icon lookup, focus/cooldown, two contacts, interruption and weapon-carry restoration pass.
- Authenticated Art input and duplicate packet rejection, two authority-owned Mortal Draw contacts, drawn-weapon snapshot, One Mind release/finisher, timeout cancellation and directional-roll snapshot checks pass.
- Existing arsenal/Mikiri/One Mind/Oath defense, named boss sequences and special selection, store migration/rollback and network-rule compatibility suites pass.
- Two **17.52s, 1280?720, 60fps** in-engine videos show both guards, held/moving draw, One Mind and its finisher, Mortal Draw, and the **actual live imported Dusk Father** using Dragon Flash. Captures ran in Godot 4.7.2 GL Compatibility on Intel Iris Xe. They use fixed 60Hz simulation and offline MovieWriter rendering; normal-speed playback does not establish real-time throughput. Capture logs and [video metadata](reference_combat_evidence/videos.json) record this distinction.
- The gallery also contains actual Arts-store UI and close-up animation screenshots. These are engine captures, not concept art.

## Sources, rights and performance limits

- Existing models, skeletons and weapon resources were retained. Editable sources are `scripts/reference_combat_motion.gd`, the existing pose/retargeting adapters, `scripts/player_arsenal.gd`, `scripts/combat_effects.gd`, the boss move catalog/effects and `assets/ui/icons/mortal_draw.svg`. Source hashes are in the evidence folder. Existing original `assets/weapons/player/ashen_oath_blade.tscn` is reused. The quarantined CC-BY-NC weapon and removed Black Wolf remain unused.
- Local video references were supplied by the owner; their external recording provenance and redistribution rights were not supplied or independently verified. They were used solely for observation. New poses, ribbon geometry and SVG were authored here; no new third-party asset was downloaded or uploaded.
- `docs/3d_automation.md` was missing, so the existing root `3d_automation.md` was read alongside AGENTS.md. Blender MCP tools are exposed, but the actual localhost:9876 addon status request failed to connect. No Blender editing/source export, Tripo call, charge or third-party upload occurred. Runtime animation authoring used existing Godot controls; no new production mesh was promoted.
- Effects use unshaded alpha geometry and existing rendering preferences, with no bloom dependency. Per Mortal Draw effect: High 224 triangles / four meshes, Low 56 triangles / two meshes. Per wind wake: High 192 triangles / four meshes, Low 48 triangles / two meshes. Both projectiles can overlap briefly. These are generated geometry counts, not measured draw-call or memory budgets.
- Clearance fitting is limited to these reference actions. Shoulder joints are rotated; bones are not translated or stretched. Finer finger, cloth, scabbard continuity and skin contacts still require visual review. The partially drawn ready pose and different grip placement on the Samurai are deliberate adaptations to the existing rigs, not exact reproductions of the reference character.
- **Physical Android frame times, memory and thermals are pending.** Phone acceptance and visual polish approval remain separate. No quality score is claimed.
- Reversible pre-change source backup: `builds/combat-video-revision-backup/before.zip`. Existing source assets and original reference files were preserved.
