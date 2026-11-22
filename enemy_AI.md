# SEKIRO-MOBILE — Advanced Enemy AI and Boss Weapon Expansion

## Objective

Upgrade the existing enemy AI into a sophisticated, Sekiro-inspired combat system.

The desired behavior is:

**Enemies should prioritize intelligent defense, but become aggressive when they detect an opportunity.**

They must feel like trained combatants capable of reading the player's actions, defending themselves, pressuring posture, punishing mistakes, and transitioning naturally between offense and defense.

This is an actual implementation task, not a documentation-only proposal.

Inspect the current Godot project, its existing AI, combat scripts, animation system, boss configurations, and gameplay documentation before making changes.

Preserve the existing combat foundation:

- Perfect deflection and normal blocking.
- HP and posture mechanics.
- Posture recovery.
- Deathblows and boss hearts.
- Existing attack damage ranges.
- Boss phases and transitions.
- Existing combat arts and usable items.
- Single-player progression.
- Multiplayer and authoritative damage contracts.
- Existing `ISSHIN.md` attack/contact specifications.
- Android compatibility and performance targets.

Do not silently alter established combat values or timings to make the AI easier to implement.

---

# 1. Implement Intelligent Defensive Combat AI

## 1.1 Core philosophy

Unlike ordinary action-game enemies that repeatedly rush the player, these enemies should behave like experienced duelists.

An enemy should generally:

1. Observe the player's movement and current combat state.
2. Maintain an appropriate fighting distance.
3. Guard against incoming attacks.
4. Attempt timed deflections against readable attacks.
5. Evade when blocking is unsuitable.
6. Counterattack after successfully defending.
7. Recognize when the player becomes vulnerable.
8. Apply aggressive pressure while that opportunity exists.
9. Return to a defensive stance when the player recovers.

**Important:** Defensive does not mean passive.

Enemies must initiate attacks even when the player is guarding. Otherwise, players could exploit the AI simply by holding the guard button.

The enemy should alternate between maintaining control, testing the player's defense, and capitalizing on mistakes.

## 1.2 New AI states

Implement an extensible state machine or utility-based combat decision system, using the architecture most appropriate for the existing project.

Required behavior states:

| State | Behavior |
|---|---|
| OBSERVE | Track player movement, distance, facing, and combat state. |
| APPROACH | Move toward the player while maintaining guard readiness. |
| CIRCLE | Strafe around the player to improve positioning. |
| GUARD | Defend against incoming standard attacks. |
| DEFLECT | Attempt a properly timed defensive deflection. |
| PRESSURE | Initiate attacks to challenge the player's guard and build posture. |
| ATTACK | Execute a selected attack or combo. |
| COUNTERATTACK | Respond after a successful defense or detected opening. |
| EVADE | Sidestep, retreat, or reposition when necessary. |
| PUNISH | Exploit significant player vulnerabilities. |
| RECOVER | Complete attack recovery or restore combat readiness. |
| POSTURE_BROKEN | Become vulnerable according to existing posture rules. |
| PHASE_TRANSITION | Execute established boss phase changes without interruption. |

Use clear transition conditions and avoid uncontrolled state switching.

Provide an explicit recovery and interruption policy for every attack.

---

# 2. Defensive and Aggressive Behavior

## 2.1 Default defensive behavior

When both combatants are healthy and ready, enemies should usually favor defensive positioning.

Suggested initial tuning:

- Approximately 60–75% defensive or positioning decisions when the player is actively threatening the enemy.
- Approximately 25–40% offensive decisions under the same conditions.

These percentages are starting points for playtesting, not fixed random probabilities or permanent rules.

Use context-sensitive decision scoring.

For example, an enemy should become more willing to attack when the player repeatedly remains stationary behind a guard.

## 2.2 Detect player openings

Implement an opening-detection system.

An opening may occur when the player:

- Finishes an attack and enters recovery.
- Misses an attack.
- Has their guard lowered.
- Attempts to heal.
- Becomes staggered.
- Has nearly full posture.
- Finishes an unsuccessful dodge.
- Repeatedly performs predictable attacks.
- Is facing away from the enemy.
- Is recovering from an interrupted combat art.

Not all openings are equally valuable.

Define opening severity:

**Minor opening**

- Briefly lowered guard.
- Predictable movement.
- Short attack recovery.

Response: quick strike, repositioning, or a short counterattack.

**Moderate opening**

- Missed heavy attack.
- Failed dodge.
- Healing animation.
- Exposed recovery.

Response: aggressive combo or stronger punish.

**Major opening**

- Posture broken.
- Significant stagger.
- Existing deathblow vulnerability.

Response: appropriately powerful punish or existing deathblow sequence.

Prioritize confirmed vulnerability over simply observing that the player is not holding guard. The player must have a fair opportunity to respond to attacks that are not guaranteed punishments.

## 2.3 Aggression escalation

When a confirmed opportunity appears, the enemy should enter an aggressive state.

Suggested behavior:

1. Detect the opening.
2. Choose an attack suitable for the distance.
3. Execute a quick punish or combo.
4. Continue pressure if the player remains vulnerable.
5. Stop extending the combo when the opening has ended.
6. Return to neutral or defensive behavior.

Bosses should generally be better at recognizing and exploiting openings than ordinary enemies.

Do not grant enemies supernatural reaction speed.

Implement configurable:

- Reaction delay.
- Opening recognition accuracy.
- Combo continuation probability.
- Counterattack frequency.
- Defensive discipline.
- Aggression.
- Prediction ability.

Enemies should act on visible player actions and remembered patterns, not privileged knowledge of future player inputs.

---

# 3. Enemies Must Guard and Deflect

Enemy defense should use the same underlying combat principles as the player's defensive mechanics.

## Normal guard

Against a suitable incoming attack:

- Raise or maintain guard.
- Reduce or prevent HP damage according to existing rules.
- Receive posture pressure.
- Play an appropriate blocking animation.
- Generate matching audiovisual feedback.

## Perfect deflection

Enemies should be able to deflect appropriately timed player attacks.

Successful enemy deflection should:

- Produce a distinct metal-contact effect.
- Play a convincing defensive animation.
- Apply the established posture interaction.
- Create an opportunity for a counterattack.
- Preserve the actual contact timing.

Deflection success must depend on timing and difficulty settings.

Do not make every boss automatically deflect the player's attacks.

An attack should also remain capable of connecting if the enemy is caught during an incompatible animation or genuine recovery window.

---

# 4. Make Enemies Adapt to the Player

Implement lightweight, bounded combat memory.

Examples:

**Player attacks repeatedly**

The enemy may defend more carefully, attempt a counter-deflection, or reposition.

**Player holds guard constantly**

The enemy may use delayed strikes, guarded pressure strings, grabs if already supported, or appropriate unblockable attacks.

**Player repeatedly dodges backward**

The enemy may choose attacks that close distance.

**Player attacks immediately after blocking**

The enemy may begin anticipating the common counterattack timing.

**Player repeatedly heals at long range**

The enemy may attempt a gap-closing punish, provided the distance and attack startup allow a fair response.

Do not build an AI that perfectly counters everything the player does.

Avoid excessive prediction, repetitive punishment, and input-reading that makes the game feel unfair.

Use limited memory, cooldowns on behavioral adaptations, and imperfect decision-making.

---

# 5. Add Three New Boss Weapon Types

Implement three reusable weapon archetypes:

1. Giant Hammer
2. Great Bow
3. Spear

These must be complete combat weapons, not simply visual objects attached to a character.

Each weapon should have its own:

- Attack definitions.
- Range and positioning logic.
- Startup, contact, and recovery windows.
- Animation requirements.
- Damage and posture modifiers.
- Blocking and deflection interactions.
- Hitboxes and collision rules.
- Visual effects.
- Audio event hooks.
- Interruption and recovery behavior.
- Boss AI decision preferences.

Use existing combat damage ranges as the baseline and expose weapon-specific values for tuning.

Do not invent permanent balance values without documenting and testing them.

## 5.1 Giant Hammer — Heavy posture pressure

**Combat identity:** Slow, intimidating, extremely punishing if the player mistimes their defense.

Suggested attacks:

| Attack | Behavior | Counterplay |
|---|---|---|
| Heavy Overhead Slam | Raise hammer, pause, strike downward | Timed deflect or evade |
| Horizontal Crushing Swing | Sweep hammer across a wide arc | Deflect or move outside the arc |
| Double Hammer Slam | Two consecutive overhead strikes | Two correctly timed defensive responses |
| Ground Impact | Strike the ground with a strong impact | Evade or use the explicitly defined counter |
| Delayed Hammer Strike | Hold the windup longer than usual | Avoid premature deflection |
| Running Hammer Smash | Close distance before striking | Recognize the approach and defend |

Design requirements:

- Heavy attacks should cause significant posture pressure within established balance limits.
- Strong recovery windows should follow missed attacks.
- The hammer should feel heavy through animation timing and follow-through.
- Its contact hitbox should follow the actual hammer head and shaft where appropriate.
- A ground impact should not automatically damage a wide area merely because a visual shockwave exists.
- Do not give the boss instant recovery after a committed heavy swing.

Potential boss assignment: **March Colossus**, subject to its current design and rig compatibility.

## 5.2 Great Bow — Genichiro-inspired ranged pressure

**Combat identity:** A dangerous ranged fighter who can chain bow attacks with melee combat.

Suggested attacks:

| Attack | Behavior | Counterplay |
|---|---|---|
| Quick Arrow | Fast single projectile | Deflect or evade |
| Triple Arrow Volley | Three sequential shots | Time repeated deflections |
| Charged Arrow | Longer draw, stronger projectile | Recognize charge and respond |
| Jumping Arrow Volley | Leap and fire multiple arrows | Track trajectory and defend |
| Retreating Shot | Fire while creating distance | Advance cautiously or deflect |
| Bow-to-Katana Transition | Switch from ranged pressure to melee | Respond to the new combat range |

Requirements:

- Arrows must be real simulated combat projectiles with synchronized visuals and collision.
- Each arrow must have a defined launch and impact event.
- Projectile behavior must remain compatible with the existing deflection system.
- Arrow damage must be resolved exactly once.
- The bow must not clip excessively through the character's body.
- Draw, hold, release, and recovery animations must be distinguishable.
- Enemies should avoid repeatedly firing from distances where the bow is inappropriate.
- A bow user should intelligently reposition rather than backpedal forever.

Potential boss assignment: **Storm Heir**, if compatible with its established moveset.

Do not copy proprietary animation or model data. Use original implementations of comparable combat behavior.

## 5.3 Spear — Thrust-heavy combat

**Combat identity:** Excellent reach, controlled spacing, dangerous thrusts, and rapid follow-up attacks.

Suggested attacks:

| Attack | Behavior | Counterplay |
|---|---|---|
| Straight Thrust | Direct forward spear attack | Appropriate thrust response |
| Double Thrust | Two consecutive thrusts | Correctly timed responses |
| Delayed Thrust | Hold spear before committing | Read the delayed contact |
| Wide Spear Sweep | Horizontal sweeping attack | Appropriate sweep response |
| Advancing Thrust | Close distance while attacking | Read the advancing motion |
| Spear Combo | Sweep, thrust, follow-up strike | Recognize changing attack types |
| Retreating Spear Strike | Create space while attacking | Manage distance and counterattack |

Requirements:

- Use separate attack classifications for standard thrusts, perilous thrusts, and sweeps.
- Preserve existing rules regarding which attack types can be guarded, deflected, evaded, or countered.
- If a Mikiri-like counter system already exists, connect eligible thrusts to it.
- If no such mechanic exists, document the required integration instead of silently adding a new player ability.
- Spear reach must correspond to the animated weapon.
- Avoid invisible hits beyond the spear tip.
- Ensure a spear cannot damage the player repeatedly during one contact event unless explicitly designed as a multi-hit attack.

**Special priority: The Last Oath**

Inspect `ISSHIN.md` and the existing Last Oath implementation.

Preserve its established sword and polearm phases, contact timestamps, and phase progression.

Improve spear behavior without changing the intended moveset.

If the Last Oath model is not yet properly rigged and skinned, implement and test the spear logic using a clearly identified temporary rig or proxy. Do not mark final animation integration complete until the model can execute the moves convincingly.

---

# 6. Weapon Switching

Support bosses that use multiple weapons.

Examples:

- Katana + Great Bow.
- Katana + Spear.
- Katana + Giant Hammer, if explicitly assigned.

Weapon switching must support:

- Dedicated transition animations.
- Correct weapon visibility.
- Proper weapon attachment points.
- Weapon-specific attack selection.
- Hitbox activation/deactivation.
- Animation interruption rules.
- Clear phase and gameplay transitions.

Do not let attacks from an unequipped weapon remain active.

Do not reassign existing boss weapons without checking their approved movesets.

---

# 7. Animation and Motion Quality

This is a critical part of the task.

**Do not consider the AI upgrade successful if its behavior is advanced but its animations remain stiff, disconnected, or visually misleading.**

Implement convincing:

- Guard preparation.
- Defensive stance shifts.
- Directional deflections.
- Sword and weapon recovery.
- Footwork and circling.
- Forward and backward steps.
- Attack anticipation.
- Weapon-specific follow-through.
- Heavy-attack body momentum.
- Bow drawing and release.
- Spear thrust extension and retraction.
- Reaction to successful blocks.
- Reactions to interrupted attacks.
- Posture-break and stagger sequences.

Use the current Godot animation system and compatible imported assets.

Correct obvious:

- Foot sliding.
- Weapon-hand separation.
- Incorrect grip alignment.
- Missing recovery animations.
- Abrupt animation snapping.
- Weapons passing excessively through the wielder.
- Hitboxes activating before visible contact.
- Unnatural instant directional changes.

Coordinate animation transitions with actual combat states.

Gameplay contact timing remains authoritative; do not adjust damage ownership or deflect windows merely to accommodate an inaccurate animation.

If required animations are unavailable, clearly identify missing assets and use temporary prototype animations while documenting the limitation.

---

# 8. Different AI Personalities

Implement editable AI profiles.

### Ordinary Swordsman

- Basic guarding.
- Occasional deflections.
- Simple two- or three-attack combinations.
- Limited prediction.
- Moderate aggression toward openings.

### Advanced Swordsman

- More reliable defense.
- Better spacing.
- Stronger counterattacks.
- More sophisticated combinations.
- Increased ability to punish reckless attacks.

### Elite Ninja

- Fast repositioning.
- Greater evasiveness.
- Rapid counterattacks.
- More deceptive attack timing.
- Frequent pressure changes.

### Heavy Enemy

- Lower mobility.
- Stronger posture pressure.
- Greater attack commitment.
- Longer punishable recovery.
- Limited but powerful combinations.

### Boss

- Distinct combat personality.
- Multiple viable attack patterns.
- Stronger defensive decision-making.
- Phase-specific aggression.
- Weapon-specific combat strategy.
- Fair but demanding punish sequences.

Each boss must be configurable independently.

Avoid making every boss share the same defensive timing, aggression, and favorite attacks.

---

# 9. Difficulty Progression

Enemies should become more skilled as the campaign advances.

Early enemies:

- Longer, readable attack anticipation.
- Simple responses.
- Noticeable openings.
- Less reliable defensive reactions.

Later enemies:

- More varied attacks.
- Better positioning.
- Greater defensive discipline.
- More frequent counters.
- Better use of range.
- More sophisticated punish behavior.

Difficulty should not depend solely on increasing HP, damage, or movement speed.

Prioritize improved combat behavior and moveset complexity.

Bosses should remain learnable: difficult patterns must have recognizable cues and consistent timing.

---

# 10. Prevent Common AI Problems

Explicitly test and correct:

- Enemies standing still while the player heals.
- Enemies endlessly circling without attacking.
- Enemies permanently holding guard.
- Enemies reacting instantly to every player input.
- Enemies attacking through their own stagger animations.
- Enemies performing attacks outside valid range.
- Bosses repeatedly selecting the same attack.
- Long-range enemies retreating indefinitely.
- Spear hitboxes extending beyond their weapons.
- Hammer attacks causing invisible impacts.
- Projectiles dealing duplicate damage.
- Weapon switching activating incorrect hitboxes.
- Enemies canceling recovery without a defined ability.
- Bosses becoming passive when the player holds guard.
- AI decisions causing unnatural animation snapping.
- AI behavior changing unpredictably with frame rate.

AI should run deterministically enough for reliable gameplay testing.

Preserve a single authoritative source of damage and combat results.

---

# 11. Implementation Architecture

Use Godot 4 and GDScript, consistent with the existing project.

Prefer data-driven definitions over large hard-coded conditional chains.

Suggested components, adapted to the actual architecture:

- `EnemyAIController`
- `CombatPerception`
- `OpeningDetector`
- `CombatDecisionSystem`
- `AICombatProfile`
- `WeaponDefinition`
- `AttackDefinition`
- `WeaponController`
- `BossPhaseController`

These are conceptual responsibilities, not mandatory filenames.

Reuse compatible existing systems.

AI profiles and attack definitions should expose tuning parameters through Godot Resources or another established project data format.

Keep gameplay logic separate from animation presentation.

For future networking compatibility, authoritative combat decisions and damage resolution must not depend on client-only visual effects.

---

# 12. Development and Testing Order

Implement incrementally.

### Phase 1 — Core enemy intelligence

- Inspect current AI.
- Implement intelligent guard/deflect decisions.
- Implement opening detection and punishment.
- Implement context-sensitive offense and defense.
- Improve basic movement and recovery.

Test with an existing ordinary swordsman.

### Phase 2 — Boss AI framework

- Create reusable boss behavior profiles.
- Implement phase-aware decision-making.
- Support weapon-specific attack choices.
- Verify attacks preserve existing gameplay values.

Use a temporary test boss or the existing Bridge Guardian as the initial integration candidate.

### Phase 3 — New weapons

Implement:

1. Giant Hammer.
2. Great Bow.
3. Spear.

Test each independently before assigning it to existing bosses.

### Phase 4 — Boss integration

Connect approved weapon archetypes to appropriate bosses.

Respect existing boss moveset documentation.

Do not expand the boss roster.

### Phase 5 — Animation refinement

Integrate animation transitions, timing markers, grips, hitboxes, and hit reactions.

### Phase 6 — Combat QA

Record actual encounters and review:

- Defensive behavior.
- Opening recognition.
- Punishment timing.
- Combo variety.
- Deflection fairness.
- Weapon readability.
- Motion quality.
- Android performance.

Do not propagate unfinished changes across all bosses until the pilot integration is stable.

---

# 13. Required Deliverables

Create or update:

- `ENEMY_AI.md` — AI architecture, behaviors, states, and decision rules.
- `AI_BALANCING.md` — Editable AI profiles and initial tuning ranges.
- `BOSS_WEAPONS.md` — Giant Hammer, Great Bow, and Spear specifications.
- `ANIMATION_INTEGRATION.md` — Animation requirements and integration status.
- `AI_TEST_RESULTS.md` — Test scenarios, results, limitations, and unresolved defects.

Provide actual implemented GDScript and scene/resource changes.

Include a testing mode that displays:

- Current AI state.
- Current target distance.
- Detected player opening.
- Selected attack.
- Current aggression score.
- Current defensive priority.
- Current weapon.
- Active hitbox.
- Current attack phase.

The debug display must be optional and disabled in normal gameplay.

## Acceptance criteria

The task is successful when:

1. Enemies demonstrably defend against attacks rather than blindly exchanging hits.
2. Enemies can sometimes perfectly deflect player attacks.
3. Enemies recognize and punish genuine player openings.
4. Holding guard permanently does not disable enemy offense.
5. Every enemy remains punishable after appropriate mistakes or committed attacks.
6. Giant Hammer, Great Bow, and Spear each have functioning combat behaviors.
7. Weapon hitboxes match visible attacks.
8. Boss weapon usage respects existing phase and moveset specifications.
9. Movement and attack animations are synchronized with gameplay.
10. Combat remains fair, responsive, and playable on mobile.

Provide combat recordings showing both successful defensive behavior and failed defenses.

Document any missing rigs, animations, textures, or models that prevent full visual completion.

**Do not claim production-quality animation, finished boss integration, or Android performance validation without corresponding evidence.**

## Final directive

Make enemies feel like intelligent warriors who understand defense, distance, timing, and pressure.

They should be disciplined enough to deflect a reckless assault, aggressive enough to punish exposed opponents, and vulnerable enough that skilled players can master their patterns.

**The desired result is a demanding, readable, Sekiro-inspired combat experience—not an enemy that simply attacks more often or reacts faster.**

---

## Implemented architecture ? 2026-11-20

Mortal Blade now uses `EnemyAIController` through `Fighter.think`. The existing `EnemyBrain` remains the phase-aware attack-budget/footwork helper and explicit legacy fallback. No new combat damage authority was introduced.

Responsibilities:

- `scripts/ai/combat_profile.gd` and `assets/ai/profiles/*.tres`: editable independent personalities, reaction, recognition, discipline, prediction, aggression, counters and bounded discretionary chains.
- `scripts/ai/combat_perception.gd`: sampled visible actions with reaction latency, front/peripheral and wall visibility, eight-action history, sixteen-snapshot cap, decaying dodge/heal/counter memory, and severity classification.
- `scripts/ai/enemy_controller.gd`: contextual decisions and the thirteen requested states.
- `scripts/ai/weapon_definitions.gd`: editable attack ranges, classification, prototype startup/recovery, followups and baseline profile mapping.
- `scripts/ai/boss_weapon_controller.gd`: original mesh/clip generation, locked equipment transitions, contact transforms, arrows and cancellation; simulation advances from Fighter, not rendering.
- Existing `BossMoveCatalog`, `BossMoveSequence`, `OathTimeline`, `Fighter`, `CombatGeometry`, and `receive_attack` retain named move scheduling, physical locks, Last Oath phases and damage rules.
- `scripts/ai/debug_overlay.gd`: optional debug-build overlay, F8 or Options > Accessibility > Show AI testing overlay. Disabled by default. It shows state, distance, opening/severity, selected move, offense/defense scores, weapon, contact/projectile state and attack phase.

### State/transition policy

| State | Entry and exit |
|---|---|
| OBSERVE | No delayed sample yet; track and cautiously approach until a reacted-to observation exists. |
| APPROACH | Target outside chosen reach; collision-aware movement until range is valid. |
| CIRCLE | Defensive utility wins without an immediate threat; use existing boss/style spacing and obstacle steering. Pressure deadline prevents endless circling. |
| GUARD | Compatible observed attack or defensive positioning; normal guard, no free parry on raise. |
| DEFLECT | One imperfect timed read per observed attack serial, after reaction delay and before contact; failure remains a block/hit. |
| PRESSURE | Pressure deadline, sustained player guard, or offense wins; choose from existing phase pools and special-choice budget. |
| ATTACK | Existing actor/sequence owns startup/contact. Cannot defend or choose a new attack through commitment. |
| COUNTERATTACK | Recent actual block/deflect plus profile frequency and cooldown, using normal startup. |
| EVADE | Unsuitable sweep/grab/shock, profile roll, cooldown and safe ground path; use existing dash command. |
| PUNISH | Recognized moderate/major visible vulnerability; choose an in-range attack without shortening startup. |
| RECOVER | Full actor/sequence recovery, hit reaction, special hit lock or equipment transition; no recovery cancellation to guard. |
| POSTURE_BROKEN | Existing stagger lock; no AI attack or added automatic execution. Existing heart/deathblow rules remain authoritative. |
| PHASE_TRANSITION | Existing phase lock; clear weapon hazards and defer decisions until established transition finishes. |

Decision cadence is profile-driven; ordinary state changes have a .10 s minimum dwell. Physical locks, attack commitment and deflect attempts override that dwell. New action selection is prohibited during an existing animation/combat recovery. The detector distinguishes minor exposed guard/recovery/patterns, moderate healing/missed-heavy/dodge/interrupted-art recovery, and major posture break. Recognition is imperfect and delayed. Discretionary extensions stop when the significant opening ends; existing authored fixed combos retain their separate contracts.

Persistent guard increases pressure and never disables offense. Enemy guard uses existing posture damage and block effects; actual deflections use the same 180 ms window, metal feedback and posture interactions. The ordinary attack damage ranges, usable items, combat arts, progression and authoritative damage methods were retained. Last Oath still has its existing two profile/final-heart arrangement and eight named identities; its contact data was not rewritten.

See [AI_BALANCING.md](AI_BALANCING.md), [BOSS_WEAPONS.md](BOSS_WEAPONS.md), [AI_TEST_RESULTS.md](AI_TEST_RESULTS.md), and [in-engine evidence](docs/ai_evidence/index.html). Weapon models, imported hand/shoulder deformation and motion remain prototypes; Android performance and production animation approval remain open.
