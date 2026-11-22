# Task 3 — Animation improvement plan

**Goal:** Make the existing characters move with smoother transitions, believable weight, clearer poses, and better clothing motion. This task covers animations only, including rigging and clothing deformation needed to support them.

**Status:** Implementation started. The log records completed batches; broad checklist items remain open until their full scope and visual review are complete.

Combat damage, attack startup/impact/recovery durations, counter windows, movement speed, AI decisions, progression, menus, and online features remain outside this task. Match visual motion to existing gameplay timing. Clothing work focuses on fit, deformation, and movement rather than a general costume or texture overhaul.

## Current foundation

- `scripts/fighter_animations.gd` builds locomotion, attacks, skills, stagger, utility, and paired deathblow animations.
- `assets/characters/animations/authored_motion.tres` provides twelve additive clips affecting pelvis, chest, and head. These supplement procedural full-body poses; they are not a complete authored full-body animation library.
- `scripts/base_character_pose.gd` already provides distance-based gait cadence, body lean, pose blending, hand alignment, and foot placement. Improve this foundation rather than duplicating it.
- Several skills and attack variations share additive motion families through `MOTION_ALIASES`; these can receive more distinctive full-body performances.
- Boss clothing exists as separate assets. Current wardrobe attachments follow individual bones, so long cloth and shoulder pieces need better deformation during extreme poses.
- The dragon has procedural head/jaw movement; creature animation can be expanded independently of humanoid rigs.

## 1. Animation baseline and review tools

**Priority: First**

- [ ] Capture reference clips of current walking, strafing, guard, dash, jumping, attacks, skills, stagger, and deathblows from front, side, and gameplay views.
- [x] Create an animation preview scene with clip selection, playback speed, timeline scrubbing, outfit selection, and player/enemy pairing.
- [x] Display existing startup, impact, and recovery markers in the preview to check visual alignment without changing combat rules.
- [ ] Record visible issues per clip: snapping, foot sliding, joint twisting, floating, clothing intersections, and weapon grip separation.
- [x] Preserve hand-edited animation resources when using generators; document which resources are authored and which are regenerated.

**My additions / changes:**

- 
- 

## 2. Full-body posing and joint quality

**Priority: High**

- [x] Expand key animations beyond additive pelvis/chest/head motion with deliberate shoulder, elbow, wrist, hip, knee, and ankle poses.
- [x] Distribute body rotation naturally through hips, spine, and shoulders rather than bending from one joint.
- [x] Improve elbow and knee pole targets to prevent flips and awkward bends near full extension.
- [ ] Refine hand orientation and two-handed grip throughout attacks, guard, and recovery.
- [x] Add restrained breathing, shoulder settling, and head stabilization to idle and ready stances.
- [x] Give relaxed idle, combat ready, exhausted, and guarded poses visibly different weight distribution.
- [ ] Check each body scale and boss silhouette for stretched limbs or unnatural joint angles.

**My additions / changes:**

- 
- 

## 3. Smoother transitions

**Priority: High**

- [x] Tune transition blends individually for idle, walk, guard, dash, jump, attack, reaction, and recovery.
- [ ] Preserve foot contact and stride phase when entering movement or changing direction.
- [x] Add turn-in-place poses so feet step with body rotation instead of pivoting rigidly.
- [ ] Smooth acceleration, stopping, and direction reversals with visual anticipation and settling.
- [ ] Separate upper-body guard/aim adjustments from lower-body locomotion where compatible.
- [ ] Keep impact poses crisp while smoothing surrounding motion; avoid making attacks feel delayed.
- [x] Reset pose history correctly after teleport, respawn, scene change, and deathblow completion.

**My additions / changes:**

- 
- 

## 4. Walking, strafing, and grounded movement

**Priority: High**

- [ ] Author distinct forward, backward, lateral, and diagonal movement poses.
- [ ] Improve guarded circling with shorter steps, lower hips, and a stable weapon guard.
- [x] Refine heel contact, toe-off, knee compression, and hip weight transfer.
- [x] Improve foot locking and ground alignment to reduce sliding, sinking, and hovering.
- [x] Blend stride length and cadence continuously with actual movement speed.
- [ ] Add natural torso counter-rotation and restrained arm motion appropriate to a drawn katana.
- [ ] Improve start/stop foot placement without changing controller acceleration or travel distance.

**My additions / changes:**

- 
- 

## 5. Dash, jump, and landing

**Priority: High**

- [x] Make forward, backward, and side dashes visually distinct, with a readable push-off and planted recovery.
- [x] Add hip compression, torso lean, trailing limbs, and controlled settling to dashes.
- [x] Improve jump takeoff, ascent, apex, descent, and landing poses using actual vertical motion.
- [ ] Give the existing double jump a distinct airborne action and clean transition back to falling.
- [ ] Improve sweep-avoidance poses so raised feet and body clearance are easy to read.
- [x] Add soft/hard landing pose variation based on existing landing velocity, without adding movement lockouts.
- [ ] Keep feet and clothing from abruptly resetting when airborne actions end.

**My additions / changes:**

- 
- 

## 6. Basic attacks and combos

**Priority: High**

- [ ] Improve anticipation, blade acceleration, contact pose, follow-through, and recovery for every existing basic attack.
- [ ] Give alternating diagonal slashes convincing mirrored body mechanics rather than only reversing the weapon.
- [ ] Improve cross-cut, rising cut, double cut, overhead cut, advancing slash, and retreating slash silhouettes.
- [ ] Coordinate hip rotation, shoulder lead, grip, and foot placement through each strike.
- [x] Make combo transitions flow from the previous finishing pose without a visible idle reset.
- [x] Improve heavy-attack weight through pose and follow-through while preserving existing attack durations.
- [ ] Align visible blade travel with existing hit moments; flag any mismatch that cannot be fixed visually.

**My additions / changes:**

- 
- 

## 7. Special attacks and combat arts

**Priority: High**

- [ ] Give thrust, sweep, grab, and spinning attacks distinct full-body windup silhouettes.
- [ ] Improve thrust alignment from rear foot through hips and shoulders into the blade, including extension and recovery.
- [ ] Improve sweep crouch, planted pivot foot, low blade path, and controlled rise.
- [ ] Add convincing reach, body commitment, and miss recovery to existing grab animations.
- [ ] Improve spinning attacks with balanced footwork and smooth rotational follow-through.
- [x] Author distinct performances for the existing Gale, Descent, Flow, Whirlwind, and Reversal arts instead of relying solely on shared additive families.
- [ ] Keep visual windup, existing white weapon flash/trail, and kanji timing synchronized with the current attack timeline.
- [ ] Ensure charge-loop to thrust-release transitions are smooth at different hold durations.

**My additions / changes:**

- 
- 

## 8. Block, deflect, and counters

**Priority: High**

- [ ] Refine the raised two-handed guard with natural wrist angles, elbow clearance, and a grounded stance.
- [ ] Improve transitions into and out of held block, including while moving.
- [x] Make block impact absorb through arms, shoulders, hips, and knees.
- [ ] Give successful deflects a sharper redirection and a controlled return to guard.
- [x] Add directional reaction variation where existing hit information supports it.
- [ ] Improve Mikiri foot placement, body balance, attacker response, and release alignment.
- [x] Preserve existing deflect and counter timing regardless of visual blend duration.

**My additions / changes:**

- 
- 

## 9. Damage, stagger, and recovery

**Priority: High**

- [x] Improve restrained light-hit reactions and more committed heavy-hit reactions using existing damage events.
- [x] Animate thrust knockback with coherent feet, hips, and torso movement matched to current displacement.
- [x] Improve sweep-hit recoil within the existing stagger duration.
- [x] Smooth the posture-break descent into kneeling with believable knee contact and supported body weight.
- [x] Add subtle breathing and balance shifts during the existing deathblow opportunity.
- [x] Improve kneel-to-standing recovery with foot planting, leg extension, and return to guard.
- [x] Prevent reaction blends from visually canceling uninterruptible special attacks.

**My additions / changes:**

- 
- 

## 10. Paired deathblow animations

**Priority: High**

- [ ] Align attacker and victim approach, facing, distance, and contact poses across supported body sizes.
- [ ] Improve synchronized grab/stabilization, blade entry, victim reaction, withdrawal, and separation.
- [ ] Reduce floating, intersecting bodies, sliding feet, and disconnected weapon contact.
- [ ] Give the victim a controlled collapse and settled final pose.
- [x] Improve the attacker's recovery to a balanced combat stance.
- [ ] Blend cleanly into the existing next-heart recovery or final defeat state.
- [x] Verify respawn and reset remove all paired-animation offsets and kneeling/lying poses.

**My additions / changes:**

- 
- 

## 11. Clothing deformation and secondary motion

**Priority: High after core poses**

- [x] Improve sleeve, shoulder, waist, and leg skin weights for raised guards, crouches, twists, and kneeling.
- [x] Replace rigid movement of long cloth sections with suitable skinning or a small secondary bone chain.
- [x] Add restrained lag and settling to coat tails, scarf ends, sash, straps, and loose fabric where present.
- [x] Keep shoulder armor attached securely while allowing arms to rise naturally.
- [ ] Reduce cloth/body, cloth/sword, and cloth/scabbard intersections in extreme poses.
- [x] Preserve separate clothing assets and reusable attachment points.
- [x] Add simple collision limits and reset secondary motion on teleport, respawn, and menu pose changes.
- [x] Provide inexpensive secondary-motion settings for phones; prioritize stable motion over full cloth simulation.

**My additions / changes:**

- 
- 

## 12. Weapon, scabbard, and accessory motion

**Priority: Medium**

- [ ] Keep katana grips stable across every pose, including two-handed transitions and charge release.
- [x] Improve scabbard mounting and restrained sway with hip motion.
- [x] Prevent accessories from lagging excessively or vibrating during fast turns.
- [x] Check blade trails follow the animated blade without jumping at clip transitions.
- [x] Add subtle hair/topknot and accessory follow-through where the existing asset structure supports it.

**My additions / changes:**

- 
- 

## 13. Boss and creature animation identity

**Priority: Medium**

- [ ] Give each humanoid boss a distinct idle, guard, locomotion posture, and recovery style while retaining current movesets.
- [x] Differentiate light/agile and heavy/armored characters through stance width, body compression, and follow-through.
- [x] Improve existing phase-transition performances without changing phase rules or adding attacks.
- [x] Improve hound gait, turns, lunges, recoil, and grounded recovery.
- [x] Improve rooster steps, head stabilization, attacks, and wing reactions.
- [x] Expand dragon body, neck, tail, and limb motion with coordinated anticipation and recovery.
- [ ] Verify creature death and stagger poses use their own anatomy rather than humanoid assumptions.

**My additions / changes:**

- 
- 

## 14. Menu showcase and non-combat actions

**Priority: Medium**

- [ ] Refine the existing over-shoulder sword pose with natural spine twist, shoulder placement, wrist angles, and head direction.
- [x] Add restrained breathing, cloth settling, and small balance adjustments to the showcase loop.
- [ ] Give enemy previews suitable idle poses without changing menu layout or navigation.
- [x] Improve existing healing/item-use poses and their transitions back to locomotion or guard.
- [ ] Ensure showcase loops have no visible seam or sudden accessory reset.

**My additions / changes:**

- 
- 

## 15. Validation and completion criteria

**Priority: Required throughout**

- [ ] Compare before/after recordings from matching cameras and action sequences.
- [ ] Review all actions at normal speed and slow playback, including transitions interrupted by legal gameplay actions.
- [ ] Verify feet stay grounded, grips stay attached, and knees/elbows do not flip across supported characters.
- [ ] Test every outfit in guard, full thrust extension, sweep, jump, kneeling, and deathblow poses.
- [ ] Verify animation behavior at 30 and 60 FPS, including repeated turns and rapid input changes.
- [x] Run existing movement, base-character, attack, special-impact, deathblow, and level-combat checks after relevant changes.
- [x] Confirm damage, hit timing, invulnerability, counter windows, movement distance, and deathblow rules remain unchanged.
- [ ] Profile skeletal/secondary-motion cost on desktop and an available Android device; record untested devices explicitly.
- [x] Document remaining visual defects and avoid marking an item complete from code changes alone when visual review is required.

**Definition of done:** Existing actions have readable, anatomically plausible poses and smooth transitions; clothing and accessories follow those actions without major clipping or instability; visual contact matches existing gameplay timing; completed work has recorded visual review and relevant regression checks.

**My additions / changes:**

- 
- 

## Implementation log

Add completed work, affected clips/assets, visual review evidence, tests, and remaining limitations here as implementation proceeds.

- Planning: Reviewed the current animation, skeletal-pose, wardrobe, and authored-motion setup. No runtime changes made for this checklist.

### Batch 1 - Pose stability and animation inspection

- Added `tools/AnimationPreview.tscn`: run this scene with F6 in Godot for clip selection, pause/resume, timeline scrubbing, 0.25-1.5x speed, four camera views, and boss outfit selection. It disables fighter simulation and does not apply combat hits. Static playback does not reproduce controller displacement, paired alignment, or attack event timing.
- Synchronized additive walk/guard-walk motion with the procedural gait phase and blended its amplitude with movement speed. Foot stride and lift now fade with movement instead of retaining a minimum full step at rest.
- Added slower presentation smoothing for idle, locomotion, guard, and stagger recovery while retaining the existing faster combat response. Combat timings and movement rules are unchanged.
- Reset velocity history, lean, sampled pose history, and limb bend caches alongside existing gait/contact state; teleports now use the same reset path.
- Added a stable IK bend-plane fallback for collinear pole targets, including the previously degenerate right-axis case.
- Validation: headless movement enhancement regression passed. New `tests/animation_preview_smoke.gd` sampled every clip at five timeline positions, checked finite poses, disabled combat simulation, reset state, and collinear IK handling.
- Still pending: paired preview, event markers, before/after motion recordings, full visual assessment at 30/60 FPS, and the remaining authored animation/clothing work. No broad animation category is marked complete by this first batch.

- Additional validation: rendered movement regression passed; reviewed the captured thrust frame (a still image does not validate motion smoothness). Base-character regression passed after its static walking setup supplied actual walking velocity, matching the new speed-dependent pose behavior.

### Batch 2 - Movement, combat, clothing, and review tooling

Implemented:

- Added turn stepping, directional dash lean, landing compression, ascent/descent foot poses, jump-counter kick presentation, directional hit recoil, ground-normal ankle alignment, and smoothed travel direction. The existing rebound counter is animated; a new double-jump mechanic was not introduced.
- Expanded the authored library from 12 to 28 clips. Basic attack variants, grabs/spins, five arts, hit reactions, and healing have separate curves; peril clips now sample the corresponding curves, with peak motion mapped to their existing impact timeline. These remain additive clips combined with existing full-body controls/IK, not a replacement mocap library.
- Added bounded smoothstep pose interpolation for torso, limbs, and collapse/recovery tracks. Authored key times, clip lengths, and weapon tracks remain unchanged. Added boss-specific stance height/twist/width and a restrained final-heart settling gesture.
- Improved deathblow victim knee placement, supporting-hand reach, blade aiming during contact, and staging distance for enlarged models. Existing execution heart/damage timing remains in the original simulation.
- Rebuilt male/female coat and sleeve skin weights using four neighboring source vertices, reducing abrupt weight changes. Boss shoulder plates now follow arm bones. Separate clothing assets remain intact.
- Added bounded, damped sash/scabbard/topknot motion and fixed-seam mantle deformation. Low graphics reduces secondary motion; Reduced Motion disables its extra sway. Boss mantles now use a separate three-bone skinned chain; other unsupported fabric geometry uses bounded shader deformation. This remains a lightweight approximation rather than full collision-aware cloth simulation.
- Added hound leg/tail/head motion, rooster legs/wings/peck motion, folded creature stagger poses, and coordinated dragon limb/tail movement. Fixed duplicate limb names so every limb receives animation.
- Added paired preview, profile timing labels, snapshot export, and 30 FPS clip export with an HTML player. Fixed scrubbing to apply real animation tracks and added a regression assertion for it. The preview still does not simulate controller displacement, collisions, AI, or damage.
- Protected the original animation generator from overwriting an existing library unless `--replace-authored` is explicitly supplied; the expansion tool preserves existing curves.

Validation and evidence:

- Passed preview, base-character, movement, attack-variety, special-impact, deathblow-mode, boss-outfit, and all-54-stage combat checks during this pass. Creature-specific checks verify all four hound legs, both rooster legs/wings, and four dragon legs.
- Rendered review samples cover 30/60 FPS settings, 12 outfits, and paired execution poses. Finite transforms and automated checks do not by themselves certify every pose as visually finished.
- Review artifacts are under `user://animation_review/task3/`: before/after arena screenshots, outfit and paired screenshots, and `pose_samples.csv`. A playable sampled deathblow sequence is in `user://animation_review/deathblow_paired/index.html`.
- Reviewed front guard and side-view execution frames. The paired preview now visibly kneels and collapses; detailed weapon penetration/contact and clothing clearance across all body scales still need a dedicated visual pass.
- `adb devices` reported no connected Android device. Actual phone frame times, thermal behavior, and input-to-animation assessment remain unverified. Desktop pose samples measure a pose call, not total game frame time.

Remaining work (do not treat this task as fully complete):

- Further choreography refinement and bespoke combo transitions: editable full-body player/enemy resources are now present, but individual skill silhouettes and counter contact still require close-up visual approval.
- More complete garment collision/clearance, particularly extreme twists, enlarged bosses, and paired animations. Long boss mantles now have skinning; collision-aware cloth simulation is not implemented.
- Review every boss/body-size combination and menu loop in motion. Existing retained baseline evidence consists of still images, not complete before/after videos.
- Complete remaining unchecked acceptance items, including actual Android profiling. Checked items describe implemented changes; unchecked items retain their original scope.

### Batch 3 - Authored full-body resources and skinned mantles

- Saved and integrated separate player (37 clips) and enemy (42 clips) editable full-body AnimationLibraries. Runtime duplicates the chosen library for each actor; generation requires explicit overwrite consent via a CLI flag, preserving artist edits by default.
- Added three-bone mantle skinning with blended hem weights and a fixed shoulder seam. Secondary rotations are bounded and reset with the actor. Armor plates retain separate upper-arm attachments.
- Added a recorded paired deathblow export, genuine scrub-state regression, per-limb creature motion checks, and a back-view mantle capture. The final rendered review rerun completed without the earlier intermittent shutdown-resource warning.

### Batch 4 - Combo continuity, stance states, and counter reactions

- Queued follow-ups now hold the completed strike's upper-body pose through recovery, anchored independently of the settling pelvis. The latch releases on the next attack serial, cancellation, reaction, or reset. This changes presentation only; queued-input rules and attack timers are untouched.
- Added individual blend response rates for idle, locomotion, guard, dash/counters, jump, hit reactions, healing, and stagger recovery.
- Added combat-ready and fatigued idle weight distribution, blended from existing opponent/HP/posture state. Backward and lateral locomotion use shorter steps with matching cadence.
- Added a Mikiri planting step and supporting-leg pose, plus attacker recoil. Full counter-to-weapon contact across distances remains unchecked.
- Hit reactions now use landed damage strength; thrust knockback receives a supporting step/lean, sweep hits receive brief knee compression, and block/deflect impacts absorb through the hips. These overlays only apply to their relevant reaction clips, preserving special-attack armor.
- Added bounded mantle compression against the actor's floor plane to reduce hem penetration during collapse. This is a representative hem constraint, not full garment/body/sword collision.
- New `tests/animation_continuity_smoke.gd` verifies held/released combo poses, unchanged combat timers, Mikiri spacing, reaction resets, readiness/fatigue, and bounded cloth compression. Headless and rendered runs passed; rendered before/after combo poses were inspected. Movement, base-character, and special-impact regressions also passed.
- Screenshots are in `user://animation_review/continuity/`. Remaining close-up hand contact, full clothing clearance, showcase polish, and Android checks stay open.
