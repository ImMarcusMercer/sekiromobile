# Mortal Blade — weapon prototypes

Gameplay implemented; original procedural meshes and clips are prototypes. No proprietary models or animations were added. Existing imported-character licensing holds remain unchanged.

## Pilot assignments

| Encounter | Expansion | Existing content retained |
|---|---|---|
| Marsh Colossus | Giant Hammer ordinary attacks | Original grab/special/named repertoire; hammer stows for legacy attacks |
| Storm Heir | Great Bow at 4–12 m, then katana | Original katana and named moves; no indefinite backpedaling |
| Bridge Guardian | Spear ordinary/perilous attacks | Existing named repertoire and polearm adapter |
| The Last Oath | Existing sword/polearm controller | Entire ISSHIN timing catalog, final-heart equip, five projectiles, low-HP tier and named moves |

No new bosses. Pilot selection requires actual boss-role metadata, so ordinary enemies with similar AI styles do not acquire these weapons. `expanded_boss_weapons` can disable the pilot module for comparison; `advanced_enemy_ai` selects the new decision controller. Both default enabled. Legacy regression fixtures explicitly disable both; dedicated new suites enable them.

## Definitions and initial authoring values

`scripts/ai/weapon_definitions.gd` is the editable source of truth. Durations below are seconds, one row per authored strike; followups retain their own full startup/recovery. Baseline damage and posture ranges are inherited unchanged through `CombatRules.attack_profile(base)`.

| ID | Base/classification | Startup | Recovery | Followups |
|---|---|---:|---:|---|
| hammer_slam | heavy / standard | .95 | .85 | — |
| hammer_swing | cross_cut / standard | .80 | .80 | — |
| hammer_double | heavy / standard | .90 | .65 | hammer_slam |
| hammer_ground | heavy / standard | 1.10 | 1.00 | — |
| hammer_delayed | heavy / standard | 1.45 | .90 | — |
| hammer_running | advancing / standard | .85 | .80 | — |
| bow_quick | light / projectile | .55 | .50 | — |
| bow_triple | light / projectile | .65 | .20 | bow_follow ×2 |
| bow_follow | light / projectile | .35 | .30 | — |
| bow_charged | heavy / projectile | 1.35 | .70 | — |
| bow_jumping | light / projectile | .70 | .30 | bow_follow |
| bow_retreat | light_reverse / projectile | .65 | .55 | — |
| spear_straight | light / guardable thrust pose | .50 | .45 | — |
| spear_double | light / guardable thrust pose | .60 | .30 | spear_straight |
| spear_delayed | thrust / perilous, Mikiri eligible | 1.25 | .70 | — |
| spear_sweep | sweep / jump response | 1.10 | .65 | — |
| spear_advancing | thrust / perilous, Mikiri eligible | 1.00 | .65 | — |
| spear_combo | cross_cut / standard | .65 | .35 | spear_straight, spear_retreat |
| spear_retreat | light_reverse / guardable thrust pose | .60 | .60 | — |

No attack is shortened to provide an unfair punish. Original profiles and Last Oath contact timestamps are not edited. Special selection still uses the existing ten-choice budget: at most two special selections, separated by ordinary choices. Spear special variants are only selected for an already allocated special choice.

## Contact and ownership

`Fighter` remains the timer and melee damage owner. It rolls the existing profile and calls `receive_attack`; `apply_strike_result` shares the usual attacker posture/focus response between melee and arrows. Weapon animation tracks never invoke damage.

The weapon clip builder stores the same authored contact transform for the simulation. Hammer contact is a capsule around the visible head, spear contact around the tip/blade, checked against the real scaled hurt capsule and a wall ray. Debug `AttackVolume` reflects that small volume. Neither a ground impact nor its presentation grants a radial hit. Weapon mesh dimensions and contact endpoints are authored together. Collision does not rely on a rendered skeleton or frame rate. Long-shaft incidental contact is intentionally disabled rather than granting invisible full-shaft hits.

Bow arrows are visible meshes advanced at 18 m/s with a 1.2 s lifetime. Swept segment/capsule tests avoid tunneling; world rays stop them at walls. Each launch is journaled with the attack serial. Each arrow is removed before its single `receive_attack` call, so synchronous counters cannot double-hit. Arrows use the existing guard/deflect/evasion resolver (`wind_bolt`, not a perilous thrust). Repeated shots have independent startup and launch events. Holding guard does not negate posture pressure indefinitely.

## Interruption and recovery policy

All 19 definitions use these explicit rules:

- Full attack recovery must finish before another strike or switch begins. A followup starts only after that recovery, and cancels if the target escapes range.
- Stagger, ordinary hit reaction, special hit lock, phase transition, death, deathblow lock and `clear_actions` cancel queued followups and unlaunched contacts.
- Cancellation/switching also removes owned arrows, deliberately preventing unequipped-weapon damage. This is a conservative prototype policy, not persistent ballistic arrows after the shooter's interruption.
- Equipping is a .40 s locked transition. Visibility changes at .20 s. No hitbox is armed by a switch; pending attacks start after the transition completes.
- Bow attacks are not chosen under 4 m or beyond 12 m. A four-second bow-use cooldown and katana return prevent endless ranged retreat. Retreat motion is only part of a committed shot/strike.
- Original perilous armor rules remain in `Fighter`; the controller does not add new armor or cancel recovery to defend.

Sound hooks reuse licensed slash/thrust/block/deflect impacts, with a lower pitched hammer swing. Bespoke hammer, bowstring and spear Foley is still missing. Weapon glints use the visible prototype rather than a hidden katana.

## Visual limits

Current weapon meshes are simple authored primitives with basic materials, not production weapon art. Clips provide anticipation, hold, contact, follow-through, draw/release, and recovery; hands use the existing source-skeleton IK and imported-rig adapters. Native cloth/hand weights, Colossus shoulder reach, finger grips, transitions and foot planting still need animation/art cleanup. Last Oath continues to use its existing compatible proxy; no blocked Shogun asset was promoted. Android performance remains unmeasured.


Editable weapon clips are saved in `assets/characters/animations/boss_weapons.tres` and loaded by runtime without overwriting artist edits. `tools/review_mortal_blade.gd` is an explicit regeneration tool. The runtime reads each clip's authored contact control keys at its definition's startup timestamp into the simulation contact transform; it does not wait for a rendered skeleton or execute animation damage callbacks. Preserve those key timestamps when editing. `weapons/switch` is included in the same library.
