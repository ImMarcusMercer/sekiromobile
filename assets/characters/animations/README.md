# Authored additive skeletal motion

`authored_motion.tres` contains 28 editable normalized clips. The original twelve cover locomotion, core attacks, counters, and deathblows; sixteen additions give ordinary variants, five arts, grabs/spins, reactions, and healing separate curves. Pelvis, spine, chest, and head rotations supplement the existing full-body control tracks and IK rather than replace them.

`BaseCharacterPose` synchronizes locomotion curves with gait phase and maps attack peaks to existing impact timing. FighterAnimations smooths non-weapon pose tracks without moving their authored key times or changing combat rules.

Edit the resource in Godot. `tools/expand_authored_motion.gd` adds missing clips only. `tools/build_authored_motion.gd` refuses to overwrite it unless explicitly run with `-- --replace-authored`; that option discards later edits and expanded clips.

Open `tools/AnimationPreview.tscn` and press F6 for clip/outfit/camera selection, timing labels, paired deathblow inspection, snapshots, and 30 FPS frame export with an HTML player. This is presentation playback, not a replacement for live combat testing.

## Editable full-body libraries

`full_body_player.tres` (37 clips) and `full_body_enemy.tres` (42 clips, including extended peril windups) contain the full torso, arm, weapon-control, and supporting-leg tracks. Runtime uses a private copy per fighter, so creature-specific tracks cannot modify another fighter's library. Edit these resources for full-body choreography. The additive library remains the secondary skeletal layer.

`tools/build_full_body_library.gd` creates missing libraries and refuses to overwrite existing ones without `-- --replace-authored`. After deliberate generator changes, explicitly regenerate both libraries and rerun timing/combat tests; normal game startup never regenerates them.
