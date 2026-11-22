# Mortal Blade — AI tuning

Implemented on 2026-11-20. Initial playtest values, not final balance approval.

`assets/ai/profiles/*.tres` are editable Godot Resources (`AICombatProfile`). Every existing boss has its own file, with ordinary, advanced, ninja, heavy and boss fallbacks. Training remains scripted. Creature styles do not acquire humanoid guards.

| Fallback | Reaction delay | Recognition | Deflection accuracy | Pressure deadline | Max discretionary chain |
|---|---:|---:|---:|---:|---:|
| Ordinary | .24 s | .55 | .30 | 2.6 s | 2 |
| Advanced | .19 s | .70 | .48 | 2.25 s | 3 |
| Ninja | .16 s | .75 | .52 | 2.0 s | 3 |
| Heavy | .28 s | .65 | .30 | 2.8 s | 2 |
| Boss | .17 s | .80 | .60 | 2.1 s | 3 |

The accuracy value is an imperfect decision after a delayed observation, a compatible guard, range check, and positive time remaining before contact. It is not a guaranteed percentage of all attacks deflected. Deflect attempts cap at .85 even after prediction. Raising an enemy guard explicitly clears its free initial deflect window. The shared 180 ms window is unchanged.

Other exposed fields: decision interval, combo continuation, counter frequency, defensive discipline, aggression, prediction, evasion and preferred spacing. Existing boss-specific footwork and obstacle steering remain in `EnemyBrain`.

Utility starts with aggression vs discipline. Recognized severity adds .25 per level to offense. Active incoming threats add .45 to defense; own posture adds up to .30. Sustained target guard adds up to .65 offense. A pressure deadline prevents indefinite circling/guarding. These are context scores, not fixed defense/offense quotas. The desired 60–75% threatened defensive-decision range is a playtest target, not a measured guarantee.

Campaign stage 1→54 changes reaction multiplier 1.15→.95, recognition offset −.08→+.03, prediction −.06→+.05. Final-heart profiles add .10 aggression (cap .90) and multiply pressure interval by .85. These modifiers affect decisions, not damage, animation startup, movement speed or deflection windows.

Memory is bounded to eight attack kinds, sixteen perception snapshots, and four observations of each dodge/heal/counter pattern. Adaptation refreshes at most every three seconds and decays counts. Prediction only biases an existing advancing choice and raises parry-read confidence slightly; it cannot inspect input queues.

Counters have a 1.2 s cooldown and require a recent real block/deflect. Evades have a 1.4 s cooldown and must pass existing ground/wall steering. Discretionary combo extensions are capped, require recognized significant vulnerability, and stop when that vulnerability ends. Fixed named combos retain authored interruption and recovery contracts.

Weapon tuning is separate: `BossWeaponDefinitions.ATTACKS/TUNING`. Damage/posture multipliers are 1.0 by default. Weapon variants use existing damage rolls; their explicitly longer prototype startup/recovery values are listed in `BOSS_WEAPONS.md`.

Validation: seeded eight-second guard-pressure trials at 30/60/120 Hz produced 5/4/4 attacks. This shows bounded cadence drift in that scenario, not frame-perfect determinism or multiplayer lockstep certification.
