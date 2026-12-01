# Player guard body clearance

## Directional reference update

Both player skins now have right-side and left-side guard variants inspired by the supplied stance references. Directions are the character's own: hands on the right point the blade up-left; hands on the left point it up-right. The grip is raised beside the face, the shoulders turn toward the guard, and the opposite arm reaches in front of the chest. The hands retain their normal right/left assignments; the mesh is not mirrored.

Selection uses the visible opponent's lateral position or the incoming weapon's side, latched once per attack. If the opponent is centered, the previous side is retained (default right). This is cosmetic: there is no new directional-block requirement, and guard success, contact timing, deflection and damage remain unchanged. The reviewer can force either pose through `guard_side_override`; gameplay leaves it at zero for automatic selection.

[Open the directional comparison](index.html) or [play the new recording](directional-guard.mp4). The original `guard.mp4` below is the earlier centered repair, retained as history. Current PNGs show the directional update.

Expanded regression covers both forearms, both variants, guard-side crossings, entry/release and automatic selection/latching: 1,320 poses. Both blade tips point up and across as required; maximum arm length drift below 0.000001 m. Minimum inflated torso-proxy distance is approximately 1.009 (outside the 1.0 threshold); that narrowest clearance still needs actual-phone visual review. The proxy is not a triangle-level cloth/armor collision simulation. Pre-update backup: `builds/directional_guard_backup/source-before.zip`.

## Earlier centered-guard repair

2026-11-27. Fix applied to both existing player skins in `scripts/base_character_pose.gd`; enemy guard poses and gameplay collision/timing remain unchanged.

The supporting hand previously followed the right-hand weapon rotation during guard entry, carrying it across the abdomen. The high, rightward grip and inward elbow bend also made the held forearm intersect the upper torso. Independent per-bone smoothing could reintroduce penetration even after IK.

Changes: moved the player guard forward and toward center, corrected the handle roll so the support grip stays on the left, directed the elbow out from the ribs, routed the hand from the outside of the left hip to the front grip, and resolved the support arm after blending. Arm segment lengths are preserved; no collision capsule, damage, startup/contact/recovery time or deflect window was changed.

[Normal-speed Godot recording](guard.mp4) covers entry, held block, guard walking and release from front/rear views. Samurai is left in front views, Original is left in rear views. This is 60 FPS fixed-frame MovieWriter playback, not measured Android performance.

Validation: `tests/player_guard_clearance_smoke.gd` samples 1,320 poses across both models, including standing, guard walking, turning and repeated entry/release. Forearm samples remain outside an inflated torso ellipsoid (minimum normalized distance 1.205; collision threshold 1.0); maximum arm-segment length drift below 0.000001 m. [Machine-readable result](checks.json). Samurai compatibility (207 poses), arsenal and player gait smoke suites pass.

This proxy and visual review check the reported guard clipping. They do not prove every mesh triangle remains separate in every combat pose: cloth, rigid armor, fingers and extreme finisher poses may still intersect and require individual review. Physical-phone verification remains pending. Reversible pre-edit scripts are in `builds/player_guard_backup/source-before.zip`.
