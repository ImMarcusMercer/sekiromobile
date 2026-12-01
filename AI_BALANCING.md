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

## Enemy perilous health damage — 29 November 2026

Successful enemy kanji/perilous contacts now use these base vitality ranges. Posture values, startup/contact/recovery clocks, the 180ms deflect window, guard rules, Mikiri, jump/dodge counters, hearts and progression retain their existing behavior.

| Category | Health damage per landed contact |
|---|---:|
| Thrust / charged thrust / perilous spear or gale thrust | 100–160 |
| Sweep / perilous low spear or hammer quake | 130–190 |
| Perilous spin / scripted ring burst | 140–210 |
| Grab | 180–250 |
| Lightning | 200–250 |

Damage is selected by the enemy attack's warning category at the authoritative roll. This covers standard and named melee, expanded weapon contacts, warning-tagged boss hazards and encounter lightning. Scripted ring hits retain their unblockable hit kind. Each contact in a multi-contact move rolls separately. Existing defense and buff rules still apply after the base roll; avoiding or countering a hit prevents health damage as before. Player-controlled attacks (including PvP), ordinary wind waves such as Dragon Flash, and the separate non-kanji Father backstab retain their existing base damage.

`CombatRules.ENEMY_PERIL_HP` is included in the network fingerprint. Current contract: `mortal-blade-peril-damage-19`; fingerprint `1f374e66b91e7b8c10e24de9a3825058587753a438fee2b8cf144ec35e016362`. This supersedes the earlier reference-animation update's contract. Both phones and any server need matching rebuilt versions; existing APK/AAB files were not rebuilt in this task.

Validation: 1,500 seeded damage cases, unchanged player/ordinary/backstab rolls and posture, actual thrust/sweep/spin/grab contacts and hit deduplication, actual scripted ring damage, zero-damage deflect/Mikiri outcomes, 30/60Hz named boss sequences and network compatibility passed. Logs: `builds/validation/peril-damage-final.log`, `peril-boss-moves.log`, `peril-network.log`. Reversible source backup: `builds/peril-damage-backup/before.zip`. Physical-phone balance acceptance remains pending.

## Combat follow-up — 29 November 2026

See [the implementation report](docs/COMBAT_FOLLOWUP_UPDATE.md) and [actual engine evidence](docs/combat_followup_evidence/index.html). This supersedes the earlier Mortal Draw / Dragon Flash values and network contract while retaining the enemy perilous HP tiers above.

- Mortal Draw: 50 focus once per activation, two 140–180 HP contacts, projected reach 6.5m; existing 100–125 posture per cut, 11s cooldown and 200-credit price retained.
- Dusk Father Dragon Flash: one diagonal downward slash at 0.96s (90–110 HP / 100–120 posture), recovery to 1.20s, then two 35 HP / 45 posture wind waves separated by 0.32s. Existing Fighter/projectile authority owns every contact.
- Full posture resets on completion of protected perilous/counter recovery, preventing an extra stagger. A posture break already triggered by a perilous hit or sweep counter/head stomp recovers once, then resets to zero. Full-posture Father capture/backstab/prone states do not leave a stale stagger timer; player posture resets after the get-up roll.
- NPC sweep category: a low circular radius of at least 3.8m; standard held preparation 0.4s plus existing strike startup. Longer authored boss tells retained. Standard sweep contact remains 1.12s after initiation.
- First sweep jump counter: 0.4s buffer, 4m reach, retains 160 posture / 15 focus gain. A grounded Jump during the tell can buffer it automatically once airborne. Stronger counter bounce and brief collision-aware approach help reach the upper body.
- One additional nearby head stomp within 1.25s: +90 posture; joystick selects escape, neutral input commands a vertical drop. Follow-up consumed once and cleared by expiry, landing or interruption.

Current contract: `mortal-blade-combat-recovery-20`; fingerprint `27f5dcaa52be08c1273945003a1f0d4d915994e5147a7b5530b11e6953d37972`. Matching rebuilt phones/server required. APK/AAB rebuild and physical-device acceptance are pending. Mechanics, boss sequences and network tests passed; evidence recordings are fixed-simulation playback, not phone benchmarks.
