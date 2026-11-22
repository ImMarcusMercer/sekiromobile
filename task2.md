# Offline / Single-player improvements

Implementation checklist from the project review. Checked items are implemented and tested as described in the implementation log; physical-device validation remains separate. Online, LAN, matchmaking, and backend work are outside this plan.

Suggested order: phone performance and safe-area controls, AI and boss phases, authored animations, then campaign variety.

## 1. Phone performance settings

**Priority: High**

- [x] Add Low / Medium / High graphics presets.
- [x] Add render scale, shadow quality, particle density, and 30 / 60 FPS options.
- [ ] Profile actual low- and mid-range phones for frame times, memory, and thermal behavior before increasing visual detail.

**My additions / changes:**

- 
- 
- 

## 2. Notch and gesture-safe UI

**Priority: High**

- [x] Keep controls and important HUD elements inside the phone's safe area, accounting for notches and system gestures.
- [x] Add adjustable touch-button sizes and opacity.
- [x] Add joystick dead-zone settings.
- [x] Verify saved layouts across different screen sizes and aspect ratios.

**My additions / changes:**

- 
- 
- 

## 3. More natural enemy decisions

**Priority: High**

- [x] Add bounded variation to the repeating attack sequence and deterministic deflect schedule.
- [x] Make decisions respond to distance, posture, and combat context.
- [x] Preserve readable rhythm, limited special attacks, and clear punishable recovery windows.

**My additions / changes:**

- create separate movesets for each boss, while adding more variations to normal enemies
- create movesets.md, list existing bosses, add space for adding movesets,
- 

## 4. Distinct boss phases

**Priority: High**

- [x] Give each boss phase-specific attack combinations and defensive habits.
- [x] Add clear phase transitions and counter opportunities.
- [x] Expand phase behavior beyond movement-pressure changes and existing timed hazards.

**My additions / changes:**

- integrate this with movesets.md, add spaces for phases where I can add phase changes
- 
- 

## 5. Authored movement and attack animations

**Priority: High**

- [x] Add authored skeletal clips for locomotion, attacks, counters, and deathblows.
- [x] Retain procedural foot placement and hand alignment where useful.
- [x] Improve weight transfer, transitions, and weapon contact without changing intended combat timing.

**My additions / changes:**

- 
- 
- 

## 6. Campaign variety

**Priority: High**

- [ ] Create chapter-specific layouts and encounters beyond the current repeated stage pattern.
- [x] Add environmental interactions and objective variations.
- [x] Improve existing stages before expanding the stage count.

**My additions / changes:**

- 
- 
- 

## 7. Suspend and resume offline runs

**Priority: Medium**

- [x] Add safe checkpoints between waves and Trial bosses.
- [x] Persist the resources and run state needed to resume after closing the app.
- [x] Verify recovery after force-close without duplicating rewards or restoring spent supplies incorrectly.

**My additions / changes:**

- 
- 
- 

## 8. Economy and difficulty tuning

**Priority: Medium**

- [x] Check whether finite first-clear rewards and persistent consumable spending leave players short of supplies after repeated losses.
- [x] Evaluate a modest refillable baseline flask allowance.
- [ ] Review random skill-point rewards, upgrade strength, and difficulty across all chapters.

**My additions / changes:**

- rewards should have ranges instead of single value
- possibly be calculated by performance
- 

## 9. Boss artwork and clothing

**Priority: Medium**

- [x] Give bosses distinct silhouettes and fitted outfits.
- [ ] Improve cloth deformation and extreme-pose fit.
- [ ] Replace remaining creature/boss proxy artwork, including the Sky Dragon.
- [ ] Prioritize silhouette and material quality over simply increasing polygon counts.

**My additions / changes:**

- 
- 
- 

## 10. Voices and sound controls

**Priority: Medium**

- [ ] Record and integrate selected dialogue from `docs/voicelines/voicelines.md`.
- [ ] Add boss introductions, exertion/pain sounds, and phase lines.
- [x] Add subtitles and repetition limits.
- [x] Add independent music volume and smooth music transitions.

**My additions / changes:**

- create the voicelines, add them to voicelines.md, add subtitles/cc triggers during gameplay but if no voice asset, should still continue

## 11. Better practice feedback

**Priority: Medium**

- [x] Allow selection of enemy moves for focused practice.
- [x] Add optional timing feedback and explanations of failed counters.
- [x] Add post-fight summaries of damage sources and successful defenses.

**My additions / changes:**

- 
- 
- 

## 12. Offline endgame

**Priority: Later**

- [x] Implement Veil Dancer, Twin Beasts, Memory of the Father, and Ash Demon as permanent offline challenges.
- [x] Add challenge modifiers to Reflections and Trials.
- [x] Add cosmetic rewards for offline challenges.

**My additions / changes:**

- 
- 
- 

## 13. Code maintenance

**Priority: Supporting work**

- [ ] Split large fighter and match scripts into focused animation, input, camera, and encounter components.
- [ ] Preserve existing behavior and verify affected systems during refactoring.

**My additions / changes:**

- 
- 
- 

## 14. Checklist cleanup

**Priority: Supporting work**

- [x] Reconcile outdated entries that still describe completed boss/export work as pending.
- [x] Distinguish implemented prototype features from remaining polish and physical-device validation.

**My additions / changes:**

- 
- 
- 

## Additional suggestions

Use this section for new tasks that do not fit the suggestions above.

- [ ] 
- [ ] 
- [ ] 

**Notes / preferred implementation order:**

- 
- 
- 

## Implementation log

### Graphics settings - implemented

- Options > Graphics: Low / Medium / High presets; saved Custom overrides for 3D render scale, shadows, particle density and 30 / 60 FPS caps.
- Verified persistence, input validation and live menu/arena changes in `tests/graphics_settings_smoke.gd`.
- Physical low/mid-range-phone performance and thermal profiling remain pending.

### Touch controls and safe areas - implemented

- Options > Touch Controls: 75-140% control size, 30-100% opacity, adjustable joystick dead zone and Android edge padding.
- Convert Android safe-area pixels to the expanded logical canvas. Clamp mapped controls and protect key vitality/posture, objective and menu/profile UI from cutout/edge intrusion.
- Mapping editor uses the configured control sizes and safe bounds. Positions remain normalized for existing save compatibility. Enlarged controls can be repositioned in Button Mapping if they overlap.
- Verified saved preferences, invalid input rejection, simulated notch/gesture margins at four aspect ratios and three sizes, joystick dead-zone behavior, and mapping bounds with `tests/touch_settings_smoke.gd`.
- Existing `front_end_smoke.gd`, `screen_fit_smoke.gd`, and graphics checks pass. Real-device notch/gesture behavior still needs validation; simulated coverage is not a physical-phone test.

### Boss moveset planning - prepared

- Created `movesets.md`: all nine existing bosses, source-verified current attacks and behaviors, editable moveset tables, Phase 1 / Phase 2 / additional-phase sections, normal-enemy variations and four optional boss placeholders.
- Runtime boss phase profiles are now implemented in `scripts/boss_movesets.gd`; editable planning sections remain in `movesets.md`.
- Preserve the user's reward-range/performance-scoring and subtitle-without-voice-asset requirements for their corresponding batches.

Updated APK: `builds/android/SekiroMobile.apk`, version 1.6.0 / code 3 (124.5 MiB), release engine with the existing local test signing key. Export and APK v2/v3 signatures verified; physical Android validation remains pending.

### Offline gameplay, presentation and recovery

- Boss-specific phase pools, contextual ordinary attack selection without replacement, shuffled 11/20 deflect reads, final-heart defensive identities and transition cues. Existing special caps and combat timing are preserved.
- Twelve editable additive skeletal animation clips in `assets/characters/animations/authored_motion.tres`; procedural base animation and IK remain underneath. This is not a full replacement motion-capture library.
- Twelve separate boss wardrobe scenes with bone-mounted shoulder layers, split mantles, hats/crowns and distinct palettes. Full cloth simulation and extreme-pose tailoring remain unfinished.
- Dedicated original procedural Sky Dragon body/head/jaw visual replaces its humanoid proxy. Hound/rooster shapes are smoother. Remaining art polish and bespoke boss rigs are still pending.
- Chapter-specific side scenery/collision arrangements and bronze bell interactions in later Hidden Blade stages. Fully authored unique layouts across all chapters are not complete.
- Durable wave/boss checkpoints, Resume saved run, carried combat resources and cumulative statistics. Owned stock remains durable; temporary usage updates the checkpoint. Separate-process forced-termination recovery passed on Windows, not Android hardware.
- Credit rewards now range from 80%-120% of the stage baseline using survival/counter performance. Skill points remain 1-3; first-clear idempotence remains intact. See `docs/offline_balance.md` for the baseline-flask evaluation and remaining balance work.
- Subtitle intro/phase/effort/pain/defeat triggers with cooldowns and optional OGG voice loading. Missing recordings do not block gameplay. No new voice recordings were produced; recording and sound-performance tasks stay unchecked.
- Independent music volume and crossfades; Focused Practice selects an enemy move and provides optional counter guidance. Results summarize time, counters, damage and the largest damage source.
- Four permanent optional challenge prototypes unlock after Stage 6 and grant Reflection access/outfit colors. Twin Beasts currently consists of two sequential hounds, not simultaneous multi-enemy combat. Fragile / Iron / No Items modifiers apply to replay/challenge modes and use separate record keys.
- Animation construction moved from Fighter into `FighterAnimations`; follow-camera code moved into `CombatCamera`. Full input/controller decomposition remains pending.

Validation includes existing AI rhythm/variety, campaign/save, offline-feature, front-end, special-impact, deathblow-mode, movement, and stage-combat checks; new gameplay/checkpoint and boss-outfit checks cover the added systems. Physical-phone timing, thermal testing, full campaign play-balance, finished animation/art authoring and recorded vocals remain separate acceptance work.
