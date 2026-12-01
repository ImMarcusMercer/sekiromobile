# Player model and gait repair

2026-11-27. Applied to the existing Original Shinobi and Samurai player presentations. This is a rig/locomotion repair, not a new sculpt or a completed production-art milestone.

[Open the before-and-after review](player_model_update/index.html).

## Changes

- Samurai: removed the asymmetric, wide bind-pose foot placement from runtime retargeting. Feet follow the shared gameplay stance, preserve native boot height, and face approximately forward. A stable knee pole prevents the source pose from pulling the knees sideways. Native leg lengths and the supplied katana/grip remain intact.
- Both players: one distance-driven phase now coordinates feet, hips, torso and the free arm. Slow walking uses shorter steps; running lowers the hips slightly and uses a shorter ground-contact interval. Corrected forward lean, reduced exaggerated toe lift and lateral sway, and reapplied leg IK after pose smoothing to reduce foot dragging.
- These locomotion changes apply to player walk/guard-walk presentation. Boss skin subclasses retain their existing foot-retargeting path. Source GLBs, animation contact timings, movement speed, collision geometry and gameplay authority were preserved.

Editable implementation: `scripts/base_character_pose.gd`, `scripts/samurai_base.gd`. Reversible pre-edit sources: `builds/player_repair_backup/20261127-165112/source-before.zip`.

## Verified

Godot 4.7.2 GL Compatibility screenshots and 14-second recordings show idle, slow forward movement, running, stopping, backing away, strafing, guard walking and free turning. Original is on the left in rear views; Samurai is on the left in front views. Videos use Godot MovieWriter at fixed 60 FPS and play at normal simulation speed; they are not real-time phone performance measurements.

- `tests/player_gait_smoke.gd`: both skins, real physics ticks. Maximum leg-segment length drift approximately 0.000001 m; forward knee bending retained. Samurai settled ankle width 0.302 m and fore/aft stagger below 0.001 m. See [measurements](player_model_update/gait-checks.json).
- `tests/samurai_base_smoke.gd`: 207 pose samples; maximum palm error below 0.000001 m; purchased Samurai selection and Original default migration pass.
- Base-character, network-compatibility and arsenal smoke suites pass, including One Mind hold/release, Father counter and Oath defense.
- Isolated Guardian pilot regression passes: 60 pose samples, six move sequences, Low-only fallback and unchanged hurt geometry.
- Fighter, combat rules, boss move catalog and combat authority SHA-256 hashes match the pre-repair snapshot. Network fingerprint remains `6541a920140d0bee41a7246ae7aabfff2e18f4b620c32555fb7a8d8dd7cc6bd5`.

## Limits

Existing mesh topology, clothing, textures and armor construction are unchanged. These fixes address malformed runtime stance and disconnected walking; they do not claim a professionally resculpted character. Rigid armor/skirt pieces can still intersect at extreme poses. Ground-contact checks cover a flat test surface; stairs, steep slopes and abrupt combat transitions still need device playtesting. No new Android performance measurement or APK build was made for this repair.

The review and measurement tools isolate their profiles instead of writing the player's normal save. Before/after images, recordings and JSON are under `docs/player_model_update/`, excluded from production exports. Raw review AVIs are local working captures; MP4s are the smaller review copies.
