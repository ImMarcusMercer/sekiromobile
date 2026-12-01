# Anti-spam combat and screen-blood revision

Implemented 29 November 2026. Source revision only: neither APK was rebuilt. Mechanics are implemented; the final balance gate is **partially met**, with Last Oath's spam-victory target still unmet. This is a measured combat-state/AI update, not an art-production approval or a physical-phone performance claim.

## Confirmed causes

The inspected repository uses `scripts/fighter.gd`, `enemy_brain.gd`, `combat_rules.gd`, `combat_geometry.gd`, `combat_journal.gd`, `boss_movesets.gd`, `boss_move_catalog.gd`, `boss_move_sequence.gd`, `ai/enemy_controller.gd`, `ai/combat_perception.gd`, `ai/boss_weapon_controller.gd` and `ai/weapon_definitions.gd`.

1. An ordinary landed hit cleared the NPC's action and restarted its 300 ms reaction, including a second hit during that reaction. Repetition could suppress its next eligible decision or cancel the start of another attack.
2. The existing AI computed a counter opportunity after blocks/deflections, then its later incoming-attack rule could set offense false anyway. Counter intent was neither persistent nor tied to the actual successful deflection.
3. A fast basic can contact before the configured AI reaction delay plus its 50 ms sampling cadence. Merely increasing a random deflect percentage cannot fix this fairly. The defense needs to be maintained in advance or learn a visible prior rhythm.
4. Repetition history was bounded in count but did not expire with time. Buffering was already one slot, but repeated requests could replace it and refresh its lifetime. No duplicate damage owner or demonstrated recovery-timer bypass was found; existing serial deduplication stays intact.

Progression inspection found only vitality/posture upgrades (capped at ten levels, +25 HP / +20 posture each), not a permanent basic-damage upgrade multiplier. Their values were retained; the strategy comparison deliberately uses zero upgrades.

These findings do not establish that every campaign encounter was equally exploitable. Read the actual before/after outcomes below; the baseline already punished the tested spam policy in some encounters.

## Implemented initiative and defense

`CombatInitiative` is a reusable component owned by Fighter. Its bounded 12-entry, three-second attack memory consumes the AI's **delayed, visible observations**, not button state or future inputs. It tracks basic attack chains, cadence, direction repetition, unguarded time, failed attacks, and actual defensive outcomes. Recovery, flinch, posture-break and boss-channel punish windows do not add a spam pattern. A sustained strategy change or player deflection clears/decays adaptation.

- A real NPC perfect deflection grants a counter opportunity lasting at most 1.4 seconds. The existing reaction delay and action locks must expire before a counter can start.
- At the next eligible decision, this intent precedes another routine guard decision. Range, facing, line of sight, current weapon, phase, existing move cooldowns and existing special tickets still decide whether an attack can begin.
- Weapon switches and delayed named-move starts reserve the opportunity; commitment attaches to their actual first attack. Failed or interrupted preparation does not create an instant strike.
- One deflection-earned retaliation resists **basic-hit interruption during startup/contact only**. Oath retains that earned commitment across the windups in the same authored combination; its move generation prevents carrying protection into a later unearned move. It still takes full HP/posture pressure, has its original windup, and loses this resistance on recovery or when the player deflects it. The preceding parry and a brief weapon glint announce the commitment.
- After a hit or block, an eligible sword/spear humanoid prioritizes a finite real guard reset (850 ms after a hit, 450 ms after a block), instead of letting the pressure timer force another slow windup into incoming basics. Only an earned deflection counter overrides this reset. Recovery/action locks still apply. Hammer users retain their offensive rhythm instead of inheriting this sword-style reset.
- A player deflection drops that commitment and requests a short 450 ms decision-level yield. Existing named multi-contact sequences retain their authored timings; this is not a forced turn change or a cancellation of every boss combination.
- Humanoid guard attempts require facing the observed target. Reactive deflects keep the 180 ms contract and existing reaction delay. After at least three observed regular basics, an anticipatory guard may use their prior cadence. It opens a real, expiring guard window and can whiff when the rhythm changes; it never guarantees a parry.
- New counter choices continue through the original attack chooser and special tickets. The established 10–20% special-choice rhythm and phase pools are unchanged.
- Under established basic pressure, Last Oath favors an available short-startup melee exchange instead of beginning a long ranged charge at close range. When those exchanges are cooling down, it maintains guard. Its advanced cadence memory can also recognize repeated A/B attack rhythms. Neither changes an attack's contact time or reads the next input.

## Interruption and buffering policy

| State | Ordinary basic HP hit |
|---|---|
| Initial heavy tell | Interruptible before the first 180 ms of commitment have elapsed, except a hammer user visibly bracing after two recent flinches |
| Committed heavy/pounce, before contact | Full damage and posture; basic hit does not cancel the committed attack |
| Earned counter, before contact | Full damage and posture; one protected retaliation, visibly announced |
| Actual attack recovery | Remains interruptible and punishable |
| Already flinching | Damage/posture still apply; existing reaction timer is not restarted |
| Posture cap | Normal posture break takes precedence over the new heavy/counter resistance |
| Established perilous / boss channel | Retains the previously approved armor and recovery-reset behavior |
| Player | Existing hit reactions remain; no new heavy/counter interruption immunity |

The ordinary attack buffer retains the existing 260 ms acceptance window and 300 ms expiration, but holds one request without replacement or refresh. Invalid hit/locked/healing/floor states cannot fill it. No attack startup, contact, recovery, damage, posture value, heart, phase, progression, save or economy value was increased to achieve the result. `CombatRules` matches the pre-change SHA-256; move catalogs and weapon definitions remain unchanged.

## Enemy identities

| Family | Response |
|---|---|
| Katana | Sustained guard readiness, observed-rhythm deflects, earned sword/named counters and original delayed follow-ups |
| Hammer | Existing weapon startup/contact/recovery; pressure instead of a sword-style guard reset; after two recent flinches the next heavy windup braces with a weapon glint. Full HP/posture pressure still applies and recovery remains punishable. |
| Bow | Existing retreat shots, range checks, cooldown and close-range sword transition; switching respects action locks |
| Spear | Existing reach, advancing/retreating attacks, sweep/thrust profiles and Mikiri opportunities |
| Creatures | No humanoid guard/parry imitation; after two recent flinches, a real directional escape uses the existing dodge and collision rules, plus finite committed pounce/heavy windup and recovery vulnerability |

Existing per-enemy profiles still control reaction, recognition, accuracy, evasion and phase aggression. No global perfect-defense probability or new special-attack quota replaces them. Early enemies retain their slower, less accurate profile.

## Screen blood

`ScreenBlood` is a click-through Control placed behind HUD controls in single-player and the multiplayer local view. Actual HP damage pulses the edges; entering stagger adds a pulse and holds a lighter effect during stagger. It fades after the event. Density rises modestly from 12 to at most 18 edge stains as health falls, with a small opacity increase. The center remains unobstructed.

The overlay handles local damage signals and replicated HP/stagger/heart changes without adding damage RPCs. Binding a new actor samples its current health; subsequent local or replicated changes drive feedback. It owns one per-view cached 128×128 procedural RGBA stain texture and at most 18 quads, with no screen-copy shader or post-processing dependency. Pause and scene lifecycle follow the existing UI. Actual phone frame times remain unmeasured.

## Evaluation method

The final representative comparison contains **20 seeds × seven input policies × four encounters × before/after = 1,120 duels** at fixed 60 Hz, with a 160-second limit per duel. Policies are basic spam, continuous guard, repeated dodge, seeded random input, deflection-focused, balanced and expert. Every policy receives the same 1,000 HP, 800 posture, three hearts, unupgraded katana and temporary flask access. A policy may choose not to use its equipment. The balanced/expert policies use delayed observations and real command methods; they do not force hit outcomes. Earned deathblow opportunities use the existing heart owner without playing the execution cinematic.

This is a **controlled flat-arena duel benchmark**, not an automated completion test for every campaign map. Source character control rigs and standard fixture capsules are used; Dusk Father and Oath retain their move/weapon adapters. Campaign hazards, reinforcements, objectives and complete multi-creature encounter phases are not included. A separate one-seed, 12-second matrix covers all 54 campaign configurations plus four optional boss styles (406 short trials). The live-scene regression loads all 54 actual campaign stages and checks approach, attacks and weapon damage after objective completion. Neither substitutes for human/device difficulty testing.

The same harness runs against the original scripts in ignored `asset_staging/anti_spam/baseline_project` and the updated project. Original sources are preserved in `asset_staging/anti_spam/source-before.zip`. Only the benchmark's opt-in decorative-allocation switch is mirrored into the baseline effects helper. Both harnesses retain gameplay projectiles and explicitly step those effects on the same clock as Fighter. Ordinary gameplay and recordings leave that switch disabled.

Fixed simulation steps are batched only for throughput. An earlier exploratory harness advanced projectiles on the presentation clock; its results are **excluded**. Only `before-final-*`, `after-final-*` and the merged worker data are final evidence. Six independent seed partitions are merged with uniqueness/count checks. Last Oath's final selection/cadence change and Colossus's hammer-specific correction were each retested in a separate 20-seed stratum, replacing earlier candidate rows; other representative styles do not enter those branches. The final 406-trial matrix is a fresh run of the complete final rules. Optional resume skips completed identical configurations without changing their seed.

W/L/T below means victories / defeats / timeouts out of 20. A timeout is not a victory. Victory time is calculated only for actual victories. Raw JSON also records damage, peak posture, deflections, counter attempts/outcomes, hit-stun time, eligible decision ticks, posture breaks and attack selection frequencies. Counter attempts use the same observable definition in both versions: an attack starting within 900 ms after the enemy's successful deflection. Counter outcomes cover emitted contact results. Journals are bounded rolling game journals, not entire-fight transcripts.

| Encounter / policy | Before W/L/T | After W/L/T | Mean HP received before → after | Enemy counter attempts before → after |
|---|---:|---:|---:|---:|
| Gate Swordsman / spam | 20/0/0 | 0/0/20 | 16 → 1474 | 0.0 → 34.2 |
| Gate Swordsman / guard | 0/0/20 | 0/0/20 | 0 → 0 | 0.0 → 0.0 |
| Gate Swordsman / dodge | 0/0/20 | 0/0/20 | 2371 → 2371 | 0.0 → 0.0 |
| Gate Swordsman / random | 0/0/20 | 0/0/20 | 1372 → 1171 | 4.2 → 6.9 |
| Gate Swordsman / deflect | 20/0/0 | 20/0/0 | 3 → 397 | 0.0 → 20.0 |
| Gate Swordsman / balanced | 20/0/0 | 20/0/0 | 3 → 397 | 0.0 → 20.0 |
| Gate Swordsman / expert | 20/0/0 | 20/0/0 | 2 → 404 | 0.0 → 20.2 |
| Dusk Father / spam | 0/20/0 | 1/19/0 | 3000 → 2998 | 7.8 → 26.9 |
| Dusk Father / guard | 0/20/0 | 0/20/0 | 3000 → 3000 | 0.0 → 0.0 |
| Dusk Father / dodge | 0/20/0 | 0/20/0 | 3000 → 3000 | 0.0 → 0.0 |
| Dusk Father / random | 0/20/0 | 0/20/0 | 3000 → 3000 | 5.3 → 8.9 |
| Dusk Father / deflect | 20/0/0 | 20/0/0 | 53 → 274 | 1.6 → 13.6 |
| Dusk Father / balanced | 20/0/0 | 20/0/0 | 53 → 274 | 1.6 → 13.6 |
| Dusk Father / expert | 20/0/0 | 20/0/0 | 27 → 215 | 1.3 → 14.2 |
| The Last Oath / spam | 18/2/0 | 6/13/1 | 2339 → 2828 | 4.3 → 28.3 |
| The Last Oath / guard | 0/5/15 | 0/5/15 | 2389 → 2389 | 0.0 → 0.0 |
| The Last Oath / dodge | 0/11/9 | 0/11/9 | 2839 → 2839 | 0.0 → 0.0 |
| The Last Oath / random | 0/4/16 | 0/4/16 | 2357 → 2310 | 8.1 → 11.7 |
| The Last Oath / deflect | 20/0/0 | 20/0/0 | 890 → 1164 | 1.0 → 17.9 |
| The Last Oath / balanced | 20/0/0 | 20/0/0 | 877 → 1169 | 1.1 → 17.8 |
| The Last Oath / expert | 20/0/0 | 20/0/0 | 824 → 1169 | 0.9 → 18.9 |
| Marsh Colossus / spam | 4/15/1 | 3/17/0 | 2908 → 2950 | 0.0 → 12.6 |
| Marsh Colossus / guard | 0/20/0 | 0/20/0 | 3000 → 3000 | 0.0 → 0.0 |
| Marsh Colossus / dodge | 0/20/0 | 0/20/0 | 3000 → 3000 | 0.0 → 0.0 |
| Marsh Colossus / random | 1/14/5 | 3/16/1 | 2855 → 2901 | 1.6 → 3.1 |
| Marsh Colossus / deflect | 20/0/0 | 20/0/0 | 85 → 23 | 0.0 → 7.0 |
| Marsh Colossus / balanced | 20/0/0 | 20/0/0 | 85 → 23 | 0.0 → 7.0 |
| Marsh Colossus / expert | 20/0/0 | 20/0/0 | 54 → 24 | 0.0 → 8.1 |

## Provisional benchmark

- Dusk Father: spam 1/20 victories (0 timeouts); balanced 20/20 victories (0 timeouts). Provisional numerical target met. Timeouts still limit conclusions.
- The Last Oath: spam 6/20 victories (1 timeouts); balanced 20/20 victories (0 timeouts). Provisional numerical target not met. Timeouts still limit conclusions.
- Marsh Colossus: spam 3/20 victories (0 timeouts); balanced 20/20 victories (0 timeouts). Provisional numerical target met. Timeouts still limit conclusions.

The earlier 100-second Oath experiment had no spam victories because all spam trials timed out; a longer three-seed probe then exposed two spam victories. That candidate was revised with defensive-reset priority and earned-combination commitment before this final comparison.

These are bot-policy outcomes, not a guarantee of human success or a final difficulty certification. The full raw data and interactive tables expose remaining timeouts rather than treating them as proof that spam has been solved.

Last Oath's final result is 6/20 spam victories (30%), 13 defeats and one timeout, versus 20/20 balanced victories. This is a substantial advantage for disciplined play but **misses the provisional below-20% spam target**. Further tuning is required before declaring the entire balance milestone approved. A narrowly scoped next numerical experiment would be Last Oath's deflect-accuracy profile 0.60 → 0.70, retaining its reaction delay and the 180 ms deflect contract. That proposal is not applied: the brief requests measured AI/state corrections before proposing numerical balance changes. No HP/damage/attack-speed increase is proposed.

## Evidence and remaining work

- [Interactive comparison, screenshots and both videos](docs/anti_spam_evidence/index.html)
- [Measured summary](docs/anti_spam_evidence/summary.json), [before raw trials](docs/anti_spam_evidence/before-final-representative.json), [after raw trials](docs/anti_spam_evidence/after-final-representative.json), [short coverage matrix](docs/anti_spam_evidence/after-final-all.json)
- [Unchanged shared combat values and authored timing definitions: source hashes](docs/anti_spam_evidence/source-manifest.json)
- [Before rolling journals](docs/anti_spam_evidence/before-final-representative-journals.json), [after rolling journals](docs/anti_spam_evidence/after-final-representative-journals.json)
- Normal-speed Godot GL Compatibility movies show Dusk Father with identical initial seed/equipment: 15 seconds of spam followed by 15 seconds of balanced input, in each version. The exported video replaces the diagnostic band with consistent input-policy labels. Combat pixels and audio below it are unaltered. Use JSON for statistics.
- Blood screenshots are explicitly controlled UI review cases: clear view, a hit leaving 90% HP, a hit leaving 15% HP, and stagger. They are actual in-engine HUD captures, not benchmark victories.
- Targeted 30/60/120 Hz tests cover nonrefreshing flinch, heavy tell/recovery vulnerability, posture breaks, earned retaliation, deflection yield, buffer bounds and blood fade/density. Existing AI, named boss rhythm/special-budget, network actions/compatibility, perk/save/stock, sweep counter, Father capture, Dragon Flash and 54-stage regressions remain covered by the supplied logs.

New network compatibility ID: `mortal-blade-initiative-22`; fingerprint `e5ef96b8378e15538cf065b98e68d123db01885236d17b9b1a04da521af06721`. Input/RPC ownership is retained. Updated rules require matching builds on both peers. No new NPC authority is introduced in practice PvP.

Known limitations: full campaign difficulty with hazards/adds; optional multi-creature complete fights; human reaction/readability tests; physical low-end Android frame time, memory and thermal testing; long-fight timeout and upgraded-loadout follow-up; and actual APK rebuilds remain pending. The current anti-spam policy remains tunable without increasing shared damage or attack speed. Do not describe all difficulty acceptance criteria as certified from the short style matrix or the movie capture.

Both baseline and updated movie-capture processes report the same eight ObjectDB/four-resource cleanup warnings at shutdown. Their cause remains undiagnosed; this is not evidence of leak-free Android play. The isolated baseline also reports asset UID fallbacks to valid text paths; its headless simulation continues without missing-resource or script errors. The source project and actual GL HUD captures resolve their imported resources normally.
