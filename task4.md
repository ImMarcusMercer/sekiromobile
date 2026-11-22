# Task 4 ? Integrate the new moveset list

**Goal:** Turn the proposed moves below into playable, readable offline/single-player enemy movesets, including their sequences, phase behavior, counters, and encounter dependencies.

**Status:** All named combat rows now have executable first-pass patterns; full proposal completion remains pending the specific differences in Batch 2. The log and move inventory distinguish integrated patterns from proposals; no boss is marked fully complete by a partial moveset.

**Relationship to Task 3:** Task 3 improves animation quality. Task 4 integrates attack definitions, selection, sequencing, hit events, counters, and encounter mechanics. Reuse Task 3 animation work where appropriate; an animation alone does not complete a move.

## Integration rules and source reconciliation

The complete contents of `new_movesets.md` have been moved into the design section below, retaining all move tables, phase notes, timing proposals, and references. Historical statements inside that section describe the supplied proposal, not a fresh audit of the project. This integration plan takes precedence when interpreting implementation status and scope.

- [ ] Compare each proposed move and baseline pool with `scripts/boss_movesets.gd`, enemy selection, fighter attacks, combat rules, and encounter mechanics; record actual differences before replacing anything.
- [ ] Preserve existing damage/posture authority, heart/deathblow rules, inventory safeguards, and working counters, including the existing Mikiri counter. Source references to a future thrust counter must not remove that functionality.
- [ ] Reconcile source assumptions about optional bosses, lantern mechanics, and the dragon proxy against the existing implementations; extend working encounters instead of recreating them.
- [ ] Treat all proposed durations as tuning candidates; document intentional changes from existing startup, impact, recovery, and counter windows.
- [x] Preserve the two-per-ten special selection budget, including perilous branches inside ordinary chains. Verify the existing spacing rule remains enforced.
- [x] Keep final-heart phase transitions unless a specific encounter exception is explicitly designed and tested.
- [x] Keep rematches and Trials free of persistent item consumption and progression rewards. Do not introduce seasonal rewards or time-limited availability solely from the proposal text.
- [x] Keep online implementation, simultaneous Twin Beasts, additional heart phases, and optional new counter systems deferred unless separately added to scope.

## Shared implementation checklist

- [x] Inventory every named move below with a stable runtime ID and status: existing equivalent, extension, or new implementation.
- [ ] Define category, phase eligibility, spacing, telegraph, active hits, recovery, tracking cutoff, cooldown, and follow-up conditions for each move.
- [x] Implement reusable multi-hit sequencing with explicit hit events and per-target hit deduplication; do not accidentally apply a single hit every frame.
- [x] Route attacks through existing combat resolution; animations and effects must not apply independent damage.
- [x] Add safe cancellation/reset behavior for defeat, deathblow, pause, encounter exit, and phase changes while preserving uninterruptible special rules.
- [x] Integrate phase-specific selection, repetition limits, distance checks, and punishable recoveries.
- [ ] Connect each move to its animation, weapon alignment, warning category, audio, and visible hit timing.
- [ ] Implement required projectile, lane, ring, illusion, relocation, and weapon-switch modules only for moves that need them.
- [ ] Ensure hazards have clear tells, safe escape space, bounded lifetime, and cleanup on encounter reset.
- [x] Keep harmless decoys non-damaging and distinguish the real target without relying solely on color.
- [ ] Update `movesets.md` with verified runtime IDs and implemented behavior as each boss is completed.

## Encounter rollout

Complete all named rows and phase notes for each encounter, or explicitly document a deferred dependency. Do not mark an encounter complete by merely adding its existing generic attacks to a different pool.

- [ ] Gate Warden ? establish reusable chains, committed charge, sweep, and delayed retaliation.
- [ ] Storm Heir ? sword pressure, wind projectiles, and marked storm lanes.
- [ ] Marsh Colossus ? large-body attacks, grabs, throws, and the final-heart weapon transition.
- [ ] Mist Sentinel ? rhythmic long-blade combinations and spectral pressure.
- [ ] Dusk Father ? deceptive spacing, healing-pressure patterns, and readable follow-ups.
- [ ] Bridge Guardian ? polearm sequences and bridge-safe hazard placement.
- [ ] Hall of Echoes ? reconcile the seal encounter, then add marked repositioning and harmless decoys.
- [ ] Sky Dragon ? integrate proposed wind/lightning encounter patterns with the existing dragon presentation.
- [ ] The Last Oath ? sword/polearm sequences, ranged patterns, and the conditional final-heart finisher.
- [ ] Normal enemies ? integrate the listed novice, scout, sentinel, hunter, elite, shinobi, hound, and rooster variations.
- [ ] Veil Dancer ? agile chains, darts, marked aerial grab, and illusion/sweep phase changes.
- [ ] Twin Beasts ? distinct first/second beast patterns within the existing sequential encounter.
- [ ] Memory of the Father ? counter chains, powder, committed thrust, and marked spectral repositioning.
- [ ] Ash Demon ? large committed attacks, marked fire patterns, and escapable final-heart pressure.

## Acceptance checks

- [ ] Exercise every named move in a repeatable offline test or preview encounter, including its intended counter and miss recovery.
- [x] Verify multi-hit chains cannot double-hit from duplicate events and cannot hide perilous branches behind ordinary selection accounting.
- [ ] Verify tracking stops at the intended point and attacks do not strike before their visible tell ends.
- [x] Verify phase transitions deal no unintended damage and always return control/targetability correctly.
- [ ] Test defeat, deathblow, respawn, scene exit, and checkpoint recovery during chains and active hazards.
- [x] Verify posture breaks, deathblow windows, Mikiri, sweep avoidance, and existing special impact reactions still work.
- [ ] Check all story and optional encounters for reachable enemies, valid hitboxes, and navigable safe zones.
- [x] Verify rematches/Trials cannot spend owned items or grant progression resources.
- [ ] Review readability at 30 and 60 FPS and test on available Android hardware; explicitly record missing device validation.
- [ ] Record per-move implementation evidence and remaining limitations before checking off encounters.

## My additions / changes

- 
- 
- 

## Implementation log

- Planning: Moved the complete source proposal into this file and added integration priorities, compatibility checks, and acceptance criteria. No runtime code changed.


### Batch 1 - Named-move framework and Gate Warden ordinary patterns

- Added `scripts/boss_move_catalog.gd` and `scripts/boss_move_sequence.gd`. Definitions include phase eligibility, base strike sequence, inter-strike delay, cooldown, orbit, and final recovery; existing CombatRules profiles provide startup, hit shape, damage, and reach.
- Integrated **Gatebreaker Cadence** (`warden_gatebreaker`): overhead cut, cross cut, delayed heavy; adds a 0.22 s gap before the heavy and ensures 0.75 s total final recovery.
- Integrated **Iron Circuit** (`warden_iron_circuit`): counterclockwise footwork, cross cut, rising cut; adds a 0.08 s gap and ensures 0.50 s total final recovery. Bespoke shoulder/dust/audio tells remain pending.
- Integrated the **heavy-ending Last-Gate Advance** (`warden_last_gate_heavy`) on the final heart: advancing cut, advancing cut, heavy; 0.12/0.22 s gaps and 1.0 s total final recovery. The branching thrust ending is not implemented.
- Named patterns replace eligible ordinary selections while preserving the existing ten-choice special budget. Defensive beat duration now accounts for the full chosen pattern. No perilous attack is allowed inside this initial ordinary-only catalog.
- Each strike uses Fighter.start_attack/resolve_attack and its existing serial/hit guard. Follow-ups do not bypass startup, damage rolls, geometry, counters, or attack interruption. Out-of-range follow-ups stop instead of chasing with an instant hit.
- Added cancellation for reaction/stagger, execution locks, heart/phase changes, dead/missing opponents, and reset. Pausing freezes the normal physics-driven sequence. Cooldowns reset with a new practice attempt.
- Created [the 77-move integration inventory](docs/new_moveset_inventory.md). Planned IDs are documentation reservations, not callable attacks.

Reconciliation and timing decisions:

- Warden's actual existing specials include grabs as well as thrust/sweep across phases; the supplied baseline omitted grabs. This batch preserves those pools instead of silently changing them.
- Existing Mikiri, seals, optional challenge entries, sequential Twin Beasts, and the dedicated dragon visual are already implemented locally; source text describing them as wholly absent is historical.
- Existing base startup timings are retained: overhead 0.42 s, cross cut 0.24 s, rising cut 0.28 s, advancing cut 0.20 s, heavy 0.650/1.08 s. Proposed tells such as 0.65 s overhead are not silently substituted. Delays above are additional inter-strike gaps after the prior strike's existing recovery; final recovery adds only the difference from the base recovery.
- Existing hit direction/geometry and peril tracking behavior are reused. New per-move tracking cutoff curves, dedicated tells, and audiovisual choreography remain pending.

Validation:

- `tests/boss_move_sequence_smoke.gd` exercises all three patterns through real physics/combat, verifies ordered attacks and real damage, prevents duplicate impacts, and checks recovery, cooldown, phase eligibility, interruption/reset, distance cancellation, pause, and the special selection budget.
- Existing attack-variety, AI-rhythm, special-impact, deathblow, and all-54-stage combat regressions passed for this integration. Device readability and dedicated visual review remain pending.

Batch 1 next steps are superseded by the Batch 2 log below.


### Batch 2 - Full catalog first pass, marked effects and encounter integration

- Expanded the executable catalog from 3 to **85 patterns**: the 76 named combat rows, Last-Gate's alternate thrust ending, and eight normal-enemy phrases. Sealing Lanterns remains an encounter objective, now allowing any activation order. [Exact runtime recipes](docs/runtime_movesets.md) list every sequence, minimum tell, recovery, cooldown, phase and condition.
- Added thrust/sweep branches, conditional Warden retaliation, healing-observed Father pressure, successful-deflect Memory retaliation, final-heart selection, non-repeating choices when alternatives exist, and one-use low-health finishers. Every perilous branch needs an unused reservation from the existing two-per-ten choice budget; reservations cannot be replayed.
- Extended animation startup by retiming actor-local copies; preserved longer existing enemy thrust/sweep tells. Ordinary named attacks stop facing updates 0.12 s before impact; perilous attacks retain launch commitment. Thrust, sweep and grab steps add ground cues alongside their warning and weapon flash.
- Added bounded projectiles, sequential impact patches, lightning lanes, safe-center rings, a partial ember ring with two escape gaps, smoke, marked relocation and translucent non-colliding visual decoys. Walls block projectiles/relocation and occluded hazard placement. Hits call Fighter.receive_attack; duplicate impacts do not recur each frame. Ground ring bursts require evasion, while wind projectiles support guard/deflect.
- Removed the independent timed storm/dragon hazard spawner from normal play: named sequences now own their hazards so attacks cannot overlap with that old timer.
- Twin Beasts remain sequential. Their first/second-wave IDs use separate selection pools without changing the hound's appearance or adding simultaneous attackers.
- Added safe, non-damaging final-heart transition pauses (1.2 s default, 1.4 s storm/memory, 1.5 s demon, 1.7 s colossus). They wait for deathblow completion, clear outgoing attacks, reject combat input/damage during transition, then restore control. Current transition animation is the shared charge pose.
- Decoys copy only rendered nodes, with no Fighter scripts, collision, AI, audio or damage. This fixed material-lifetime errors found in the first implementation.

Validation:

- Catalog smoke (headless and rendered OpenGL compatibility, with no script/render errors): all 85 definitions execute with bounded duration and clean reset; phase/condition setup, special budget/spacing across boss styles and sequential beasts, and reservation replay rejection pass.
- Effect smoke: pre-impact tells, single-hit damage, safe ring center/outside/gaps, dangerous ring arcs, projectile deflection, deathblow cleanup, actual tree pause and safe phase transitions pass.
- Original sequence smoke: actual multi-hit melee damage, serial deduplication, cooldown, punish recovery, interruption, phase changes, pause and range cancellation pass.
- Attack-variety, AI-rhythm, special-impact, deathblow, campaign economy and Task 2 gameplay regressions pass. All 54 campaign stages approach/attack and accept real weapon hits after their objectives. Stage tests now advance effect physics along with Fighter physics and activate lanterns out of order.

Remaining work before Task 4 can honestly be marked complete:

- **Presentation and exact choreography:** named steps currently reuse existing clips. Colossus/Demon fist work, Veil kicks/perch throws/aerial grab, beast pounce staging, dragon crescents, marked ring expansion, projectile throw arcs, Memory shoulder check/kite and per-boss transition silhouettes need dedicated art/animation. Polearm and slab weapon switching is still pending; current combat geometry remains the existing weapon profiles.
- **Proposal-specific behavior:** puzzle decoys/safe-route reveal, Father's two-destination smoke choice, persistent floor spirit trail, sweeping charge travel, Colossus overhead-specific deflect opening, and finer per-move tracking/spacing tuning remain pending. Relocations currently choose one safe marked side destination; decoys drift in the copied pose rather than playing a complete independent strike clip. Smoke is presently visual and does not inflict a status effect.
- **Acceptance depth:** lifecycle tests cover every definition, but per-move visual hit alignment and every intended miss/counter path still need review. Rendered 30/60 FPS and Android readability/performance validation remain pending. No Android hardware validation is claimed.
- Future optional lightning-return mechanics, simultaneous Twin Beasts, additional phases and online integration remain outside this task's agreed implementation scope.


---

# Boss movesets and phase plans

> **Design proposal — moves, phase behavior and counters.** This is a filled, cleaned-up version of the supplied boss-list document, **not a claim that these animations or logic already run in Godot**.

## Scope and shared combat contract

- **Source-of-truth caveat:** The listed baseline moves, archetypes, AI styles and notes about `BossMovesets.PROFILES` are taken from the supplied document. The referenced game scripts were not included with this request, so their exact runtime state has not been independently verified.
- **Design language:** Attack patterns are inspired by the combat *principles* of Sekiro (rhythm, perilous recognition, spacing, phases), but every boss keeps its original in-game name. New move names, telegraphs and visual cues here are authored for this project, not literal copies of Sekiro animation assets.
- **Combat baseline:** 1,000 HP, maximum 800 posture, three hearts for the player, 180 ms initial perfect-deflect window. These design proposals must not silently alter the shared damage and posture calculations.
- **Phase system:** Phase 1 is the initial boss behavior, and **Phase 2 begins on the boss’s final heart** under the supplied current design. Extra phases or true multi-actor fights are explicitly labeled future work.
- **Frequency budget:** Keep boss perilous/special attacks to **at most two slots in each ten selected attacks**, separated by ordinary attacks, following the supplied `BossMovesets.PROFILES` note. Multi-strike ordinary chains count as one attack choice, but still must obey hit-by-hit telegraph rules. **Any perilous branch inside an ordinary combination consumes a special slot**, and cannot occur if the budget is exhausted.
- **Timing convention:** Durations given below are **suggested animation/event timings** (seconds), not values observed in Godot. **Tell** means preparation *before* an attack becomes active; recovery starts after its active frames. Tune on 30/60 FPS Android devices so impact animation, warning, sound and authoritative hit window align.
- **Perilous categories:** Thrust = leave linear lane (future dedicated thrust counter optional); sweep = jump/leave low arc; grab = leave grab capsule, never standard-block; spin = leave marked ring unless a specific counter is authored. These are **proposed counter contracts** and require actual movement/collision implementation.
- **Readability:** Telegraph through at least two channels (silhouette + sound/ground marker). No unavoidable overlapping hazards, invisible instant teleports, or hidden second hitboxes. Bosses should not damage players during cutscene-like transitions.
- **Item economy:** Individual boss rematches (`Echoes of Battle`) and gauntlets (`Trials of the Fallen`) are practice modes: no persistent inventory consumption and no skill-point/credit/XP/loot rewards. Optional seasonal bosses may reward their first real event clear under separate event rules.

## Story boss roster

| Stage | Boss | Primary combat lesson | Sekiro-inspired reference (design only) |
| ---: | --- | --- | --- |
| 6 | Gate Warden | Heavy weapon, charge/sweep reads | Gyoubu Oniwa’s momentum, reach and commitment |
| 12 | Storm Heir | Sword pressure and ranged hazards | Genichiro’s sword pressure, ranged harassment and storm escalation, with original wind-based attacks. |
| 18 | Hall of Echoes | Illusion observation and real-target reads | Folding Screen Monkeys’ observation/puzzle spirit combined with a new illusion-keeper duel; not a replica of the monkey chase. |
| 24 | Marsh Colossus | Large grabs and rhythm reversal | Guardian Ape’s wild-to-rhythmic contrast, redesigned as an original marsh titan rather than a copied ape. |
| 30 | Mist Sentinel | Long-blade cadence | The illusion of the Corrupted Monk: long rhythmic blade strings, sweeping arcs and spectral pressure. |
| 36 | Dusk Father | Healing pressure and deception | Great Shinobi Owl’s anti-heal pressure, trickery and hit-and-run exchanges |
| 42 | Bridge Guardian | Polearm chains and bridge positioning | True Corrupted Monk’s long-reach dance on a bridge, with original illusion and corruption hazards. |
| 48 | Sky Dragon | Wind lanes and lightning hazards | Divine Dragon’s wind-sword pattern and lightning-return encounter, adapted to a currently humanoid proxy with original celestial visual design. |
| 54 | The Last Oath | Multi-weapon final exam | Sword Saint Isshin’s escalating sword/polearm/projectile/lightning combat, adapted to the current two-profile/final-heart system. |

## Gate Warden — Stage 6

**AI style:** `warden`  
**Current ordinary attacks (from supplied list):** `overhead_cut, cross_cut, heavy, light_reverse, rising_cut, double_cut`  
**Current perilous attacks (from supplied list):** `thrust, sweep`  
**Current distinguishing behavior:** Heavy pressure and circling.  
**Design inspiration:** Gyoubu Oniwa’s momentum, reach and commitment (adapted as a grounded heavy-weapon duel; no horse or grappling system required).

### Moveset additions / changes

| Move name | Animation / sequence | Tell and timing (proposed) | Counter / recovery (proposed) |
| --- | --- | --- | --- |
| Gatebreaker Cadence | P1 / ordinary: overhead_cut → cross_cut → delayed heavy. Last blow tracks only during wind-up. | Raises heavy blade ~0.65 s; audible heel plant before the final hit; 0.22 s pause in the chain. | Deflect all three or dodge outside the final vertical arc; ~0.75 s recovery after the heavy. |
| Iron Circuit | P1 / ordinary: circles left, cross_cut → rising_cut while rotating into the player. | Left shoulder dips ~0.55 s; dust scuff marks the approach. | Deflect both; step inside the extended second swing for a single light counter; ~0.5 s recovery. |
| Gate-Line Charge | P1 / perilous thrust: two advancing steps then committed forward weapon point. | Weapon points straight at chest; distinct red thrust warning ~0.85 s before impact. | Sidestep beyond line; a future thrust-counter may punish it. No normal-block solution; ~0.9 s whiff recovery. |
| Low Barricade | P1 / perilous sweep: low stance → 180-degree leg-and-blade sweep. | Weapon drops to knee height ~0.70 s; warning is clearly different from the thrust. | Jump clear or retreat beyond radius; punish the planted recovery (~0.65 s). |
| Broken-Parry Retort | P2 / ordinary: after his own attack is deflected, he delays a reverse overhead_cut instead of immediately backing away. | Short one-handed recoil, blade rotates over shoulder ~0.48 s; never cancels into an instant hit. | Wait for the second beat, then perfect-deflect; ~0.65 s recovery. |
| Last-Gate Advance | P2 / ordinary: two advancing cuts ending in either a long heavy or a clearly announced thrust, with branches chosen before the tell. | Two drumlike footfalls (~0.55 s each); final blade high = heavy, point-forward = perilous thrust. | Read the final posture, deflect heavy or sidestep thrust; ~1.0 s recovery. |

### Phase 1 plan

- **Identity / preferred spacing:** A deliberate close-to-mid-range heavy guard, 2–4 m, teaching committed attacks and readable perilous choices.
- **Combinations / defensive behavior:** Prefer two-/three-hit chains and circling. Guard after a successful player attack, then retaliate only after a visible preparation beat.
- **Openings / counter opportunities:** Heavy finishers and missed thrusts offer one or two light attacks; no extended stagger loop.

### Phase 2 plan

- **Trigger:** Final boss heart (as currently specified); do not activate merely from a health threshold.
- **Transition cue / animation:** Drags weapon tip against the ground, plants feet, then steps into an enlarged guard stance; ~1.2 s invulnerable transition.
- **New moves / changed combinations:** Adds Broken-Parry Retort and Last-Gate Advance; slightly less idle time, but no faster-than-readable startup.
- **Recovery / counter opportunities:** Whiffed rush leaves a full second for counterattack; deliberate heavy remains his best punish point.

### Additional phases / notes

- If mounted combat is added later, it should be a separate locomotion/arena feature—not a silent dependency of this boss.
- Teaching goal: distinguish thrust versus sweep by **body and weapon pose**, not solely a warning icon.

## Storm Heir — Stage 12

**AI style:** `storm`  
**Current ordinary attacks (from supplied list):** `light, light_reverse, cross_cut, rising_cut, double_cut, retreat, overhead_cut, advancing`  
**Current perilous attacks (from supplied list):** `thrust, sweep`  
**Current distinguishing behavior:** Wind projectiles; lateral spacing.  
**Design inspiration:** Genichiro’s sword pressure, ranged harassment and storm escalation, with original wind-based attacks.

### Moveset additions / changes

| Move name | Animation / sequence | Tell and timing (proposed) | Counter / recovery (proposed) |
| --- | --- | --- | --- |
| Heir’s Seven Beats | P1 / ordinary: double_cut → cross_cut → rising_cut → two light slashes, with a deliberate hesitation before the closer. | Shoulders square ~0.45 s; short audible blade taps separate the quick hits; last beat has a longer 0.30 s gap. | Deflect rhythmically; the final beat is punishable for ~0.55 s. |
| Gale Thread | P1 / ranged: retreat then two narrow traveling wind blades at different horizontal offsets. | Sword traces bright wind trails ~0.65 s before release; lanes remain visible on the ground. | Move laterally through the gap or guard/deflect each blade if projectile defense is implemented; ~0.7 s recovery. |
| Storm-Piercer | P1 / perilous thrust: advancing dash from mid-range, ending in one linear stab. | Blade tip stays still while rear leg coils ~0.70 s; thrust icon and sound. | Sidestep; optional future thrust-counter. Whiff leaves ~0.75 s opening. |
| Falling Crest | P1 / perilous sweep branch: airborne vertical cut lands, then low sword sweep **only if** the low-stance tell plays. | Landing cut has ~0.58 s wind-up; visible crouch and red sweep tell ~0.52 s before sweep. | Deflect landing cut; jump the sweep, then one light punish. |
| Crosswind Return | P2 / ordinary: side hop → wind blade → advancing light_reverse; covers healing from long range. | Blue-white arc paints a side lane ~0.75 s; footstep precedes the advancing follow-up. | Avoid projectile laterally and prepare to deflect follow-up; ~0.6 s recovery. |
| Charged Tempest | P2 / arena hazard: points sword skyward and creates two **ground-marked** lightning lanes, not unavoidable instant damage. | Storm sound, elevated sword, ground tracing for 1.1 s before activation. | Leave highlighted lanes. Optional airborne reversal is a separate future mechanic; ~1.0 s recovery. |

### Phase 1 plan

- **Identity / preferred spacing:** Aggressive at 1.5–3 m, with short lateral retreats to 4–6 m for wind volleys.
- **Combinations / defensive behavior:** Trade short deflect exchanges, occasionally break with Gale Thread; never chain more than the special-attack budget.
- **Openings / counter opportunities:** A successful deflect of the last combo hit gives ~0.55 s. Retreat has a brief chase opening.

### Phase 2 plan

- **Trigger:** Final heart; maintain the existing storm hazard acceleration rule.
- **Transition cue / animation:** Sweeps blade across ground, lightning crawls along marked lanes; ~1.4 s transition including an explicit safe zone.
- **New moves / changed combinations:** Adds Crosswind Return and Charged Tempest; alternates sword pressure with **one** area hazard, rather than stacking them.
- **Recovery / counter opportunities:** Predictable projectile lanes and long lightning tell create punish windows; do not attack through unavoidable overlap.

### Additional phases / notes

- Ground lightning is the existing documented hazard category; a true **jump-and-return lightning counter** is proposed, not assumed implemented.
- Never launch a ranged volley immediately after an unreadable camera-crossing dash.

## Hall of Echoes — Stage 18

**AI style:** `illusion`  
**Current ordinary attacks (from supplied list):** `advancing, light_reverse, double_cut, retreat, rising_cut, cross_cut`  
**Current perilous attacks (from supplied list):** `spin, thrust`  
**Current distinguishing behavior:** Three lantern seals before the keeper duel.  
**Design inspiration:** Folding Screen Monkeys’ observation/puzzle spirit combined with a new illusion-keeper duel; not a replica of the monkey chase.

### Moveset additions / changes

| Move name | Animation / sequence | Tell and timing (proposed) | Counter / recovery (proposed) |
| --- | --- | --- | --- |
| Sealing Lanterns | Pre-duel encounter: three lanterns are activated by approaching their illuminated symbols; each reveals a safe route and disables one harmless decoy. | Lantern glow cycles every ~2.0 s; seal activation uses a clear interaction prompt. | Complete all three in any order. Avoid adding unavoidable enemy damage during puzzle controls. |
| Echo-Step Cut | P1 / ordinary: keeper feints backward, reappears at a *marked* side location, light_reverse → double_cut. | Ghost afterimage appears ~0.65 s before the real body moves; true body has bright weapon glint. | Face the marked location and deflect two hits; ~0.6 s recovery. |
| Resonance Needle | P1 / perilous thrust: ghostly spear-line projection followed by keeper’s committed stab. | Single bright straight floor line ~0.85 s; red thrust tell. | Dodge outside the line; ~0.75 s recovery. |
| Bell-Ring Spin | P1 / perilous spin: 360-degree spirit-blade burst centered on keeper, with inner and outer radius marks. | Bell toll and expanding ground circle ~0.95 s. | Exit the ring, or use an explicitly implemented invulnerability/dodge skill; ~0.9 s recovery. |
| False Procession | P2 / mix-up: two decoys mime an advancing strike while the visible real keeper performs cross_cut after a pause. | Decoys are translucent and have **no damaging collision**; real keeper casts a shadow; ~0.85 s tell. | Ignore decoys, deflect real attack, and punish ~0.6 s. |
| Keeper’s Refrain | P2 / ordinary: double_cut → delayed rising_cut → retreat; may end early when player is far away. | Bell pitches descend before the delayed third strike (~0.35 s pause). | Deflect the true third hit, then pursue; ~0.7 s recovery. |

### Phase 1 plan

- **Identity / preferred spacing:** Puzzle intro plus a mid-range keeper duel after all three seals; 2–4 m during combat.
- **Combinations / defensive behavior:** Lantern interactions are exploration state, not an additional boss heart. Keeper uses one feint before a simple two-hit punishable string.
- **Openings / counter opportunities:** Seal cues are safe to read; the real keeper stays targetable after Echo-Step Cut.

### Phase 2 plan

- **Trigger:** Final keeper heart; seal puzzle remains complete and does not reset on phase change.
- **Transition cue / animation:** All three lanterns ignite, casting long clear shadows; ~1.0 s transition.
- **New moves / changed combinations:** Adds harmless decoys and Keeper’s Refrain. Keep real hurtbox active and highlighted.
- **Recovery / counter opportunities:** Damage the real keeper after resolving a feint; never require guessing which of identical opaque models is real.

### Additional phases / notes

- Do not pretend the three-lantern interaction has been authored in Godot; the supplied document says the concept exists but boss combinations are incomplete.
- Accessibility: decoys vary by silhouette and sound, not only hue.

## Marsh Colossus — Stage 24

**AI style:** `colossus`  
**Current ordinary attacks (from supplied list):** `overhead_cut, cross_cut, heavy, light_reverse, rising_cut, double_cut`  
**Current perilous attacks (from supplied list):** `grab, sweep`  
**Current distinguishing behavior:** Large hurt capsule and slow pressure.  
**Design inspiration:** Guardian Ape’s wild-to-rhythmic contrast, redesigned as an original marsh titan rather than a copied ape.

### Moveset additions / changes

| Move name | Animation / sequence | Tell and timing (proposed) | Counter / recovery (proposed) |
| --- | --- | --- | --- |
| Boghand Slam | P1 / ordinary: raised fist/clublike arm smashes down, creating a small mud shock ring. | Both arms lift over head ~1.0 s; landing circle visible. | Side dodge, then punish stationary hands for ~1.1 s; ring is not a separate invisible second hit. |
| Mire-Roller | P1 / perilous sweep: shoulder drop and broad rolling body sweep. | Torso tips, mud sprays sideways ~0.9 s; low sweep warning. | Jump or retreat beyond radius; recovery ~1.0 s. |
| Reed-Cage Grasp | P1 / perilous grab: opens both arms and lunges in an easily read straight lane. | Open palms held ~0.85 s; grab warning uses unique two-hand silhouette. | Escape laterally; never treat normal block/deflect as grab protection. ~1.1 s recovery. |
| Mudburst Heave | P1 / ordinary ranged: scoops one heavy clod and throws into a clearly painted impact patch. | Ground dig ~1.2 s, marked impact circle appears before release. | Run under the throw arc or leave patch; ~1.2 s counter window. |
| Sunken Blade Dirge | P2 / ordinary: retrieves embedded iron slab, executes slow cross_cut → rising_cut → delayed overhead_cut. | Slab scraping sound and exaggerated shoulders ~0.78 s; final hit pauses 0.35 s. | Deflect in a steady rhythm; perfect-deflect overhead to stagger the titan briefly (~1.3 s opening). |
| Hollow Marsh Cry | P2 / non-perilous area pressure: crouches and exhales a short-range muddy shockwave, then rests. | Expanding dust/water ring for 1.15 s; no instant status ailment. | Sprint to outer radius or interrupt during inhalation only if stagger rules allow; ~1.2 s recovery. |

### Phase 1 plan

- **Identity / preferred spacing:** Huge body, 2–5 m, slow attacks but broad hit shapes; teaches grab versus sweep recognition.
- **Combinations / defensive behavior:** No more than two attacks per chain. Uses mud heave only to discourage staying at arena edge.
- **Openings / counter opportunities:** Long recoveries after slam, grab and throw; multiple light strikes possible but avoid permanent stagger.

### Phase 2 plan

- **Trigger:** Final heart; change from brawling to a slow iron-weapon duel.
- **Transition cue / animation:** Pulls rusted slab from mud and drags it to shoulder; 1.7 s non-damaging transition.
- **New moves / changed combinations:** More rhythmically deflectable chains, fewer grabs, slower but higher posture pressure.
- **Recovery / counter opportunities:** Perfect-deflecting the concluding overhead yields the clearest damage window.

### Additional phases / notes

- Large capsule must not cause contact damage by itself; only explicit attack hitboxes hurt.
- If no weapon animation exists, keep the simple existing move pool and mark Sunken Blade Dirge unimplemented.

## Mist Sentinel — Stage 30

**AI style:** `mist`  
**Current ordinary attacks (from supplied list):** `advancing, light_reverse, double_cut, retreat, rising_cut, cross_cut`  
**Current perilous attacks (from supplied list):** `sweep, thrust`  
**Current distinguishing behavior:** Circling and guard discipline.  
**Design inspiration:** The illusion of the Corrupted Monk: long rhythmic blade strings, sweeping arcs and spectral pressure.

### Moveset additions / changes

| Move name | Animation / sequence | Tell and timing (proposed) | Counter / recovery (proposed) |
| --- | --- | --- | --- |
| Veiled Measure | P1 / ordinary: four broad alternating slashes, deliberately slows before the fourth. | Long weapon tracing arc; ~0.65 s opening tell and 0.28 s pause before closer. | Deflect four beats. Ending recovery ~0.55 s. |
| Low-Moon Passage | P1 / perilous sweep: low circular arc after a harmless high feint. | Footwork sinks and weapon travels beneath waist ~0.76 s. | Jump or clear radius; one counter during ~0.7 s recovery. |
| Needle Through Fog | P1 / perilous thrust: straight step-in from long reach after two circles. | Point-forward glint held ~0.90 s; distinct from the low sweep tell. | Sidestep and punish ~0.8 s. |
| Processional Retreat | P1 / ordinary: rising_cut → retreat → advancing cross_cut only if player follows. | Blade rises at ~0.55 s; stepping back makes branch readable for ~0.65 s. | Do not chase blindly; deflect lunge and counter. |
| Mist-Mirror Cross | P2 / ordinary: briefly becomes translucent, but real hitbox stays visible and leaves an opaque shadow; double_cut from marked side. | Ground shadow travels to destination for ~0.80 s before the strike. | Turn to shadow and deflect; ~0.6 s recovery. |
| Grieving Circle | P2 / perilous sweep: larger low arc followed by an ordinary overhead_cut. | Low blade silhouette ~0.80 s, upward return ~0.50 s later. | Jump the sweep, then deflect or sidestep the overhead; ~0.85 s punish. |

### Phase 1 plan

- **Identity / preferred spacing:** Patient reach-oriented duel at 2–4 m.
- **Combinations / defensive behavior:** Guard disciplined, use long four-beat sequence sparingly and occasionally retreat. Avoid a constant unbroken combo.
- **Openings / counter opportunities:** A clean fourth deflect or a missed thrust gives a reliable punish.

### Phase 2 plan

- **Trigger:** Final heart.
- **Transition cue / animation:** Mist flows out from feet but clears around weapon and collision silhouette for readability.
- **New moves / changed combinations:** New marked-side reposition and expanded sweep; maintain existing special frequency limit.
- **Recovery / counter opportunities:** After Grieving Circle, the overhead recovery is longer than phase-one strings.

### Additional phases / notes

- Strong fog must not obscure the player, warning symbols or collision ground markers on mobile screens.
- Mirror effects are optional VFX and should not change authoritative hit detection.

## Dusk Father — Stage 36

**AI style:** `father`  
**Current ordinary attacks (from supplied list):** `cross_cut, double_cut, overhead_cut, retreat, rising_cut, advancing`  
**Current perilous attacks (from supplied list):** `thrust, sweep`  
**Current distinguishing behavior:** Spacing reacts to attacks; periodic healing-pressure check.  
**Design inspiration:** Great Shinobi Owl’s anti-heal pressure, trickery and hit-and-run exchanges (new names and visual presentation).

### Moveset additions / changes

| Move name | Animation / sequence | Tell and timing (proposed) | Counter / recovery (proposed) |
| --- | --- | --- | --- |
| Veteran’s Test | P1 / ordinary: two measured slashes; if blocked rather than deflected, he backs away and changes angle instead of attacking instantly. | Blade rests across shoulder ~0.55 s; second hit has audible 0.25 s delay. | Deflect both, then follow; ~0.55 s opening. |
| Ashmark Toss | P1 / area control: underhand dust pot marks a small circle; entering it briefly reduces **healing effectiveness** only if a status system is implemented. | Visible amber flask, arcing lob ~0.90 s, ground ring persists visibly. | Move outside marked ground; boss is open ~0.75 s during throw. MVP alternative: visual-only smoke cloud. |
| Stolen Footing | P1 / ordinary: evasive step backward → two narrow thrown shards → overhead_cut approach. | Backward hop and hand-to-belt pose ~0.60 s; overhead raised separately ~0.65 s. | Guard projectiles, then sidestep heavy; ~0.7 s recovery. |
| Oathbreaker Point | P1 / perilous thrust: charges from low stance after baiting an attack whiff. | Sword held horizontally at hip for ~0.80 s; red thrust tell. | Sidestep or use later-approved thrust counter; recovery ~0.8 s. |
| Raven-Dust Veil | P2 / deception: lays smoke, relocates only to one of two pre-marked floor positions, then advances with cross_cut. | Smoke begins at ~1.0 s before hit; footstep sound and glowing blade reveal true side. | Face revealed location, deflect, punish ~0.6 s. |
| Mercy Trap | P2 / perilous sweep branch: brief false stagger, then low blade sweep; cannot trigger during genuine posture break. | Distinctly wrong-footed low stance, visible red sweep warning ~0.85 s. | Do not strike automatic-looking stagger; jump then punish ~0.9 s. |

### Phase 1 plan

- **Identity / preferred spacing:** Adaptive veteran at 1.5–4 m; punishes careless healing without being omniscient.
- **Combinations / defensive behavior:** Uses observation windows: healing-check only if player actually begins item use, with distance and cooldown restrictions.
- **Openings / counter opportunities:** Thrown items and heavy approach yield clear openings.

### Phase 2 plan

- **Trigger:** Final heart.
- **Transition cue / animation:** Pauses, breaks a clay capsule of ash, makes one visible backward step; ~1.15 s transition.
- **New moves / changed combinations:** Adds readable reposition and fake stagger; does not break player lock-on invisibly.
- **Recovery / counter opportunities:** A failed Mercy Trap gives a large counter window; smoke lasts only long enough to affect positioning.

### Additional phases / notes

- Healing restriction is **proposed**, not part of the supplied existing item mechanics. It must not silently consume extra items.
- In replays, all practice-item allowances remain match-only; this fight cannot deduct persistent inventory.

## Bridge Guardian — Stage 42

**AI style:** `guardian`  
**Current ordinary attacks (from supplied list):** `light, light_reverse, cross_cut, rising_cut, double_cut, retreat, overhead_cut, advancing`  
**Current perilous attacks (from supplied list):** `sweep, thrust`  
**Current distinguishing behavior:** Bridge-aware lateral movement.  
**Design inspiration:** True Corrupted Monk’s long-reach dance on a bridge, with original illusion and corruption hazards.

### Moveset additions / changes

| Move name | Animation / sequence | Tell and timing (proposed) | Counter / recovery (proposed) |
| --- | --- | --- | --- |
| Bridge-Lantern Dance | P1 / ordinary: alternating four-swing polearm rhythm, finish with overhead_cut. | Weapon rolls high in wide circle ~0.63 s; last impact delayed 0.28 s. | Deflect rhythm; do not evade off bridge; ~0.65 s recovery. |
| Railing Spear | P1 / perilous thrust: one linear forward step toward bridge center, never off edge. | Polearm point catches light ~0.95 s with visible center-line trace. | Dodge toward open centerline side; ~0.8 s recovery. |
| River-Moon Sweep | P1 / perilous sweep: ground-level half-circle slash from far hip. | Lowering shoulders and blade ~0.75 s; distinct low arc. | Jump or backstep beyond edge-safe arc; ~0.65 s recovery. |
| Ferrying Reversal | P1 / ordinary: defensive retreat into rising_cut only if approached. | Retreat has a planted pivot ~0.60 s before returning hit. | Hold ground and deflect chase punishment; ~0.6 s recovery. |
| Shade of the Span | P2 / illusion: creates two translucent **non-damaging** afterimages that point toward real guard’s next advance. | Wind chime and ground shadow ~1.0 s; real polearm remains opaque. | Follow real shadow and prepare deflect; do not let illusions body-block on narrow bridge. |
| Rotten Current | P2 / area hazard: trailing slash marks two bridge tiles, then energy rises along them after delay. | Distinct tile illumination for ~1.2 s; one safe tile remains on each side. | Step into unmarked lane; recover ~0.9 s after activation. |

### Phase 1 plan

- **Identity / preferred spacing:** Disciplined long-range polearm duel at 2.5–4.5 m, staying within safe bridge bounds.
- **Combinations / defensive behavior:** Use wide attack strings and guard discipline; prioritise centerline repositioning over chasing player across edges.
- **Openings / counter opportunities:** Longest attack chain ends with a reliably punishable overhead.

### Phase 2 plan

- **Trigger:** Final heart.
- **Transition cue / animation:** Kneels, draws energy from bridge lanterns, and stands after ~1.4 s; no surprise hit on wake-up.
- **New moves / changed combinations:** Adds telegraphed afterimages and bridge tile hazards, never simultaneously with a perilous sweep.
- **Recovery / counter opportunities:** Real boss remains vulnerable after hazard resolves; avoid camera-blocking particles.

### Additional phases / notes

- Use bridge-edge navmesh clamps for both boss and player. Edge deaths must not come from unavoidable knockback.
- If adding a third phase later, implement an extra **boss heart** and explicit phase state; current profile supports final-heart only.

## Sky Dragon — Stage 48

**AI style:** `dragon`  
**Current ordinary attacks (from supplied list):** `light, light_reverse, cross_cut, rising_cut, double_cut, retreat, overhead_cut, advancing`  
**Current perilous attacks (from supplied list):** `spin, thrust`  
**Current distinguishing behavior:** Telegraphed ground lightning; currently a humanoid proxy.  
**Design inspiration:** Divine Dragon’s wind-sword pattern and lightning-return encounter, adapted to a currently humanoid proxy with original celestial visual design.

### Moveset additions / changes

| Move name | Animation / sequence | Tell and timing (proposed) | Counter / recovery (proposed) |
| --- | --- | --- | --- |
| Celestial Windcut | P1 / ranged: wide wind crescent travels from raised blade across the arena. | Large skyward motion ~1.0 s; bright wave begins at weapon tip, never spawns at player. | Move through gap between waves or guard if wave defense is explicitly supported; ~1.0 s recovery. |
| Crane-Line Pierce | P1 / perilous thrust: straight celestial blade thrust with long visible floor line. | White line draws for ~0.95 s, red thrust warning. | Leave line; ~0.9 s recovery. |
| Halo Sweep | P1 / perilous spin: circular wind ring expands from the boss, leaving an obvious inner safe region. | Halo builds ~1.20 s; ring edge is visually marked. | Stand inside safe radius or move beyond outer ring; ~1.1 s recovery. |
| Cloudfall Pattern | P1 / non-perilous area: three distinct ground-marked wind pillars activate sequentially, not together. | Each column projects a ring for ~0.90 s before its own hit. | Move into the next clear lane; no stun-lock across adjacent columns. |
| Thunder Root | P2 / current hazard: lightning visibly traces one or two ground lanes then strikes. | Glowing roots on floor for ~1.20 s; sky flash occurs only after the tell. | Leave lanes; large punish window while dragon recovers (~1.2 s). |
| Heaven’s Answer | P2 / **future optional mechanic**: charges a floating lightning focus above arena; player may leap/catch and return energy if such skill is designed. | 1.5 s focus charge; raised safe platform/ground target clearly identified. | MVP: avoid marked impact zone. Future: reflect to stun boss; not available until new mechanic code exists. |

### Phase 1 plan

- **Identity / preferred spacing:** Large-lane zoning boss; generally 6–12 m rather than a close duelist.
- **Combinations / defensive behavior:** Alternates windcuts with a single marked area pattern; keeps the humanoid proxy visible and targetable.
- **Openings / counter opportunities:** Wind recovery creates reachable damage windows, so this is not solely an endurance dodge test.

### Phase 2 plan

- **Trigger:** Final heart; existing dragon hazard intervals shorten but safe gaps remain.
- **Transition cue / animation:** Pillars pulse, floor roots illuminate; ~1.5 s transition with a protected no-damage pause.
- **New moves / changed combinations:** Adds Thunder Root, potentially Heaven’s Answer once coded. Never stack full-width wind and lightning with no escape route.
- **Recovery / counter opportunities:** Lightning tell exposes ~1.2 s recovery; a future reflection mechanic may shorten posture bar.

### Additional phases / notes

- The creature-sized dragon rig, tree grapples, airborne lightning return, and platforming are **not** claimed to exist.
- Design should work with the current humanoid proxy first; bespoke mesh and cinematic camera are later tasks.

## The Last Oath — Stage 54

**AI style:** `oath`  
**Current ordinary attacks (from supplied list):** `cross_cut, double_cut, overhead_cut, retreat, rising_cut, advancing`  
**Current perilous attacks (from supplied list):** `thrust, sweep`  
**Current distinguishing behavior:** Fast alternating orbit and mixed ordinary strikes.  
**Design inspiration:** Sword Saint Isshin’s escalating sword/polearm/projectile/lightning combat, adapted to the current two-profile/final-heart system.

### Moveset additions / changes

| Move name | Animation / sequence | Tell and timing (proposed) | Counter / recovery (proposed) |
| --- | --- | --- | --- |
| Oathkeeper’s Exchange | P1 / ordinary: three short katana-like cuts, brief pause, precision overhead_cut. | Straight-backed sword stance ~0.52 s; final high guard holds 0.30 s. | Deflect beats, punish overhead end ~0.65 s. |
| Silent Draw | P1 / ordinary: sheath/low-guard preparation followed by one long horizontal quickdraw cut. | Weapon settles at hip, audible breath ~0.85 s; impact is swift but never before tell ends. | Deflect on release or retreat outside range; ~0.75 s recovery. |
| Vow-Piercer | P1 / perilous thrust: one quick close step then committed straight thrust. | Hilt tightens, point forward for ~0.75 s; red thrust warning. | Sidestep or optional thrust counter; punish ~0.7 s. |
| Wind-Cleaving Oath | P1 / ordinary charged cut: blade charge releases narrow straight shockwave. | Glowing edge and straight aim guide for ~1.10 s. | Lateral dodge; boss fixed in recovery for ~0.95 s. |
| Standard of Ruin | P2 / ordinary: draws long polearm, broad sweep → delayed rising_cut → overhead polearm slam. | Visible weapon change during transition; first sweep wind-up ~0.75 s, final delayed 0.32 s. | Deflect polearm swings; punish landing ~0.80 s. |
| Fivefold Gale | P2 / ranged: five small wind pellets in a staggered row, immediately followed by a marked thrust **only if** close enough. | Raised off-hand ~0.70 s, five distinct flashes; thrust uses separate point-forward warning ~0.60 s. | Deflect/side-run pellets, read thrust tell and dodge; do not let projectile stagger hide warning. |
| Storm-Spear Verdict | P2 / hazard: leap and draw lightning into the polearm, then place a long marked lane strike. | Distinct airborne pose ~1.15 s, bright ground path and sound. | Move off lane; future lightning return optional. ~1.1 s recovery. |
| Last Breath Reprise | P2 / ordinary once per final heart below 35% HP: measured sword cut → polearm cut → long locked overhead finisher. | Clear stance shift and 0.45 s pause before finisher; never repeats immediately. | Perfect-deflect finisher or sidestep, then ~1.2 s punish. |

### Phase 1 plan

- **Identity / preferred spacing:** Close skill-check duel, 1.5–3 m: reads deflection without overusing specials.
- **Combinations / defensive behavior:** Sword exchanges and rare ranged windcut, with attack-pattern breaks; avoid inhuman 0-frame counters.
- **Openings / counter opportunities:** Silent Draw and overhead finishers provide fair retaliation after a read.

### Phase 2 plan

- **Trigger:** Final heart per current runtime; **not** three extra hearts as in Sekiro’s final sequence.
- **Transition cue / animation:** Touches sword to earth, draws ceremonial polearm and storm energy, ~1.75 s transition; no immediate damage.
- **New moves / changed combinations:** Adds reach, staggered ranged wind pellets and lightning. Low-HP subpattern Last Breath Reprise modifies choices *within* phase two.
- **Recovery / counter opportunities:** Polearm slam and lightning miss both leave ~0.8–1.1 s for attack. No unavoidable cross-screen combinations.

### Additional phases / notes

- A true three-/four-stage finale requires a separate story encounter state and extra boss-heart rules; it is an optional future upgrade, not an implemented profile.
- Keep the final fight mobile-readable: limit consecutive ranged/area patterns and avoid camera clipping in tall grass.

## Normal-enemy variations

Current archetypes from supplied list: `novice`, `scout`, `sentinel`, `hunter`, `elite`, `shinobi`, `hound`, `rooster`. Each gets a few readable variations—not a boss-level move pool.

| Archetype | Proposed variations | Tell / counter |
| --- | --- | --- |
| novice | Two-hit slow sword drill; occasional step-back counter. | Large 0.75 s high-guard tell; deflect the second hit or wait for the whiff. |
| scout | Single lunge, lateral feint, short retreat. | Back-foot plant ~0.6 s; sidestep lane, punish ~0.7 s. |
| sentinel | Guard-first single cut; defensive shove after repeated blocked attacks. | Shield/weapon presses forward ~0.7 s; backstep shove and punish recovery. |
| hunter | One thrown dart, then advancing slash if player remains far away. | Raised off-hand ~0.8 s; lateral dodge dart and deflect follow-up. |
| elite | Delayed third cut and one clearly marked thrust, not both in the same short chain. | Third strike held ~0.30 s; thrust clearly point-forward ~0.75 s. |
| shinobi | Backstep, one deceptive side switch, two fast light cuts. | Destination foot shadow ~0.6 s; deflect two hits; no invisible instant teleport. |
| hound | Low pounce, growl, brief side scramble; no blocking stance. | Crouch ~0.65 s; sidestep pounce, punish while recovering. |
| rooster | Wing-feint, jump peck, retreating flutter; modest hitbox. | Feathers flare ~0.6 s; dodge forward under jump, punish landing. |

## Planned optional bosses — Seasonal Hunts

These encounters are **not yet implemented** according to the supplied document. Completing a seasonal boss unlocks its standalone **Echoes of Battle** rematch permanently; replaying a memory or gauntlet spends no owned items and awards no progression resources.

### Veil Dancer

**Design inspiration:** Lady Butterfly’s nimble aerial control, kunai and illusion pressure with original wire-free movement.

| Move | Animation / sequence | Tell / counter (proposed) |
| --- | --- | --- |
| Silkstep Waltz | Two short diagonal kicks, then a cross-cut finisher. | A tapping-foot rhythm ~0.48 s; deflect, then ~0.6 s punish. |
| Ribbon Kunai | Leaps onto a low beam and releases three small darts in a fan. | Weapon glints ~0.75 s; move laterally or guard projectiles; ~0.8 s landing window. |
| Falling Veil | Perilous aerial grab from high perch, lands at one pre-marked circle. | Perch target marked for ~1.0 s; escape circle; ~0.9 s recovery. |
| Curtain Call | P2: non-damaging silhouettes drift toward player; real dancer dashes with a clearly lit sword. | Silhouettes transparent for 1.1 s; deflect real hit, ~0.7 s recovery. |
| Moon-Thread Sweep | P2: low sweep following two quick hand strikes. | Hands flash high then hips visibly drop ~0.75 s; jump low strike, punish. |

- **Phase 1:** One or two hearts as event configuration decides; lateral agile pressure, intermittent darts, punishable aerial recovery. No persistent item use.
- **Phase 2 / trigger:** Final heart: silk-banner illusion silhouettes and extra low sweep; illusions do not body-block or inflict independent damage. Transition: banner settles, lantern light changes (~1.2 s).
- **Additional phases / counters:** Use an original beam/perch layout rather than requiring Sekiro-specific wire jumping; shooting down airborne enemies is a future optional interaction.

### Twin Beasts

**Design inspiration:** The Guardian Ape rematch and mate: complementary beast timing, retained as two **sequential hounds** by the supplied runtime note.

| Move | Animation / sequence | Tell / counter (proposed) |
| --- | --- | --- |
| First Beast — Fang Rush | Three low body swipes ending in a long pounce. | Growl + lowered head ~0.72 s; sidestep pounce, punish ~0.8 s. |
| First Beast — Cornered Grab | Wide-armed close grab when cornered; commits to target position. | Open forelegs and sudden stop ~0.82 s; retreat/side dodge, ~1.0 s recovery. |
| Second Beast — Mirror Pounce | After intermission, a quicker side pounce from marked left or right lane. | Paw scratch + visible lane ~0.70 s; sidestep, punish ~0.7 s. |
| Second Beast — Howling Sweep | Low circling body sweep followed by an ordinary claw. | Low tail/shoulder sweep tell ~0.76 s; jump sweep, deflect follow-up. |
| Second Beast — Desperate Leap | Final-heart long hop from mid-range ending in slam. | Rear-up ~1.0 s; dodge impact circle; ~1.0 s recovery. |

- **Phase 1:** Current two-stage encounter is **sequential**, first hound alone. Teach pounce/grab then finish one combat heart/encounter segment.
- **Phase 2 / trigger:** Second hound enters **after** first is defeated. Faster feints and sweeps but no simultaneous duo until multi-enemy authority, camera, and collision have been tested.
- **Additional phases / counters:** A true two-beast simultaneous fight is future scope; do not accidentally describe it as implemented or assume two enemies can attack at once.

### Memory of the Father

**Design inspiration:** Owl (Father)’s aggressive counterplay and supernatural reposition, with an original spectral-kite visual rather than Sekiro’s owl.

| Move | Animation / sequence | Tell / counter (proposed) |
| --- | --- | --- |
| Reversal Lesson | Counter-deflect then shoulder check → two sword cuts. | Guard flashes ~0.50 s; deflect and retaliate after second cut. |
| Cinder Powder | Tosses bright powder, then a delayed overhead sword cut. | Powder cloud forms ~0.90 s with safe side indicated; evade cloud, punish ~0.8 s. |
| Lost-Son Thrust | Perilous long dash thrust after a fake retreat. | Backstep → chest-level point hold ~0.85 s; lateral evade, punish ~0.8 s. |
| Kite Shadow | P2: luminous paper-kite spirit arcs overhead; father moves to a glowing shadow marker and attacks. | Destination mark appears ~1.0 s before re-entry; deflect return slash. |
| Phoenix-Lantern Sweep | P2: spirit trail glows along floor while father commits to low sword sweep. | Ground strip and low sword ~0.95 s; jump sweep, then ~0.9 s punish. |

- **Phase 1:** Faster and more aggressive than Dusk Father, with longer counter chains and clear punish after Cinder Powder.
- **Phase 2 / trigger:** Final heart: marked spectral relocation, increased aggression, and one extra sweep branch. Transition ~1.4 s; keep real boss targetable and visible.
- **Additional phases / counters:** This is a limited-time optional boss; after first defeat, its individual Echoes of Battle rematch persists. Challenge replays never spend persistent items.

### Ash Demon

**Design inspiration:** Demon of Hatred’s large-scale fire hazards and deliberate dodging, redesigned as a volcanic ash brute.

| Move | Animation / sequence | Tell / counter (proposed) |
| --- | --- | --- |
| Cinder Fist | Two heavy forward punches followed by wide burning arm slam. | Arms draw back ~0.85 s, slam floor marked ~0.95 s; get behind/outside lane, punish ~1.0 s. |
| Singe Stampede | Perilous charging sweep across one straight lane; no homing after launch. | Scrapes flaming arm on ground ~1.05 s with visible lane; evade sideways, ~1.1 s recovery. |
| Ashfall Bombardment | P1 ranged: three distinct fire clumps arc toward marked patches. | Visible ember toss ~1.0 s, impact circles activate sequentially; keep moving laterally. |
| Cremation Leap | P2: jumps, lands in a circular ground blast with safe outer space. | Large jumping silhouette and circle ~1.3 s; leave ring, ~1.0 s counter window. |
| Sootfire Corridor | P2: one line of fire advances across arena, leaving open side channels. | Floor line glows 1.1 s before wave; step into safe lane, ~1.0 s punish. |
| Final Ember Ring | P2 below 40% HP, one wide sweep forms a **temporary partial** fire ring with two breaks. | Visible gaps before activation (~1.4 s); escape through gap or stay at safe center. No repeated unavoidable fire trapping. |

- **Phase 1:** Massive 4–7 m range-control fight: prioritize movement and positional reads rather than forcing every attack to be deflected.
- **Phase 2 / trigger:** Final heart: more marked fire zones and a single ring pattern. Transition ~1.5 s with clear no-damage lead-in; phase must not close all escape routes.
- **Additional phases / counters:** Burn accumulation, resistance tools and special fire shields are additional systems; do not claim they are currently supported. Replays remain no-consumption practice.

## Current documented runtime phase profiles (retained from source)

The uploaded source states that `BossMovesets.PROFILES` supplies distinct phase-one and final-heart ordinary/perilous pools for the humanoid story bosses and the Veil Dancer, Memory of the Father, and Ash Demon challenges. It states that ordinary attacks are selected without replacement within each phase pool, with selection priorities for distance closing, posture relief and guarded opponents. Special attacks occupy at most two slots per ten boss attacks, separated by ordinary attacks; final-heart defensive shares vary by boss and phase changes include a preparation beat.

It also states that deflect decisions shuffle **eleven successful reads into each twenty-read bag**, instead of depending on attack serial number, and that enemy RNG is recorded in the combat journal. The **Twin Beasts** implementation is described as two sequential hounds, **not** simultaneous enemies.

**Implementation boundary:** None of the authored moves, cues, encounter props, effects, status conditions, retargeting rules or counter animations above become implemented simply because this Markdown is edited. Align runtime attack identifiers and events with the current project scripts before treating any row as playable.

## Suggested build order / technical integration

1. **Do not replace the authority layer.** Keep HP/posture, damage rolls, hearts and item use in the existing authoritative simulation. Boss animation calls request attacks; it never authoritatively applies damage on its own.
2. **Add a reusable `AttackDefinition` resource or data table** with `move_id`, phase, category, range, tells, windup, active window, recovery, tracking cutoff, cooldown, hitbox profile, follow-up conditions and audiovisual event IDs. Preserve the current baseline `enemy_brain.gd` attack IDs as compatibility aliases.
3. **Add safe tell events first** (`tell_started`, `attack_active`, `attack_recovery`, `attack_finished`) for ordinary chains, then add perilous moves with exact movement-counter logic. Deflect is resolved at the server/authority using the existing 180 ms design window.
4. **Implement story bosses incrementally:** Gate Warden → Storm Heir → Marsh Colossus → Mist Sentinel → Dusk Father → Bridge Guardian → Hall of Echoes puzzle → Sky Dragon arena hazards → The Last Oath dual-weapon presentation.
5. **Add encounter-only systems as separate modules:** marked wind lanes, illusion clone visuals, floor tile hazards, status effects, multi-actor encounter controller, aerial reflection. Do not assume these exist because a boss description calls for them.
6. **Test on low/mid-range Android** for readability, input latency, camera obstruction, spawn safety, stacked hits, frame pacing and performance under VFX. Low-poly visuals and short-lived particles are preferred.
7. **Retain the practice exception:** `Echoes of Battle` and `Trials of the Fallen` allocate temporary match-only consumables, with zero inventory deductions and zero material rewards.

### Acceptance checks (per boss)

- Each perilous type has a distinct readable tell and an achievable counter; one special is never automatically chained into another.
- The final-heart transition cannot deal damage and does not leave the boss untargetable indefinitely.
- Whiffed signature moves always produce a punish window, and boss tracking stops before the impact frame.
- No clone/proxy can inflict invisible damage, and ground hazards have safe travel space.
- Enemy logic behaves the same in offline and future authoritative multiplayer simulations.
- Practice rematches do not consume persistent inventory or grant permanent resources.

## Inspiration references (research; not game assets)

- [Gyoubu Masataka Oniwa — combat overview](https://github.com/xuhangc/Sekiro-Document/blob/main/Bosses/Gyoubu%20Masataka%20Oniwa.md)
- [Genichiro Ashina — boss guide](https://www.neoseeker.com/sekiro-shadows-die-twice/Bosses/Genichiro_Ashina)
- [Folding Screen Monkeys — encounter overview](https://www.neoseeker.com/sekiro-shadows-die-twice/Bosses/Folding_Screen_Monkeys)
- [Guardian Ape — boss guide](https://ntgame.com/en/sekiro/bosses/)
- [True Monk — combat overview](https://github.com/xuhangc/Sekiro-Document/blob/main/Bosses/True%20Monk.md)
- [Great Shinobi Owl — combat overview](https://github.com/xuhangc/Sekiro-Document/blob/main/Bosses/Great%20Shinobi%20-%20Owl.md)
- [Owl (Father) — combat overview](https://github.com/xuhangc/Sekiro-Document/blob/main/Bosses/Owl%20%28Father%29.md)
- [Lady Butterfly — combat overview](https://github.com/xuhangc/Sekiro-Document/blob/main/Bosses/Lady%20Butterfly.md)
- [Demon of Hatred — boss guide](https://www.neoseeker.com/sekiro-shadows-die-twice/Bosses/Demon_of_Hatred)
- [Isshin, the Sword Saint — combat overview](https://github.com/xuhangc/Sekiro-Document/blob/main/Bosses/Isshin%2C%20the%20Sword%20Saint.md)

*These links explain design inspiration only. Do not distribute Sekiro models, animations, effects, dialogue, music or level assets in this original game.*
