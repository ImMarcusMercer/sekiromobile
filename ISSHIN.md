# ISSHIN.md — Final-Boss Animation and Combat Implementation Specification

> **29 November storm/sidearm revision:** [Current implementation and controls](docs/OATH_STORM_AND_SIDEARM.md) supersede older ranged/lighting descriptions: phase-two/three volleys use a side gun and bullets; final-life lightning prioritizes legal special tickets, jumps/suspends/channels before release, and supports airborne catch → Attack return, with three-second shock on a missed return. See the report for explicit damage/cooldown tuning. No extra heart is added.

> **Implementation evidence:** [The Last Oath runtime integration, verified timing adaptations, tests and remaining release gates](docs/isshin/IMPLEMENTATION.md).  
> **Next graphics update:** [User-supplied reference quality target](docs/art_overhaul/NEXT_GRAPHICS_TARGET.md). The current costume is not claimed to meet that visual bar.

> **Project:** Sekiro-Mobile (Godot 4 / GDScript)  
> **Target encounter:** Stage 54, **The Last Oath** (`oath` AI style)  
> **Reference:** Sword Saint Isshin's sword → spear/projectiles → lightning escalation  
> **Status:** IMPLEMENTATION HANDOFF — proposed choreography and timings, **not Sekiro source-file extraction**  
> **Project baseline reviewed:** `projectstate.md` v1.6.0 (2026-11-09) and `BOSS_MOVESETS_FILLED.md`  
> **Integration scope:** The Last Oath only. Do **not** replace other bosses, change the save schema, or alter shared combat values.

## 0. Read this first — instructions to the implementing AI agent

1. Inspect the **current repository**, not just this document. Locate the Stage 54 encounter and actual runtime recipes first; the v1.6.0 report and moveset proposal are snapshots, not a guarantee of present code.
2. Upgrade **The Last Oath**, the project's original final boss. This is an *inspired-by* combat implementation, **not a request to copy Isshin's copyrighted animations, model, audio, or other game assets**. Preserve the boss's original name, art identity, game lore, and existing named attacks.
3. **Owner-authorized reference revision, 2026-11-29:** retain three hearts and map the footage's escalation to those existing lives. This supersedes the older final-heart-only and 35%-storm policy throughout this document:
   - **Tier S / Sword:** first life, three hearts remaining.
   - **Tier P / Polearm:** second life, two hearts remaining; sword, polearm and ranged pressure.
   - **Tier L / Storm:** third life, one heart remaining; retain the mixed pool and allow lightning at full vitality. No additional heart or Genichiro encounter is added.
   - `BossMovesets.phase()` remains a two-value weapon-pool index for compatibility with existing move dictionaries; `encounter_phase()` identifies the three lives. See [reference findings](docs/BOSS_GAMEPLAY_REFERENCE_FINDINGS.md) and [implementation evidence](docs/BOSS_REFERENCE_IMPLEMENTATION.md).
4. Start from the eight existing named-move identities (mapping in §2). Retain their existing attack and counter semantics where already functional; expand them into readable, distinct animation and event sequences.
5. **All `ms` below are proposed animation-authoring values**, measured from the start of the named sequence. They are **not verified Sekiro frame data**. Treat them as data to tune with real gameplay and Android measurements. The only documented estimate from the community reference is an approximately **2.8-second Ashina Cross charge**.
6. Make actual changes, tests, and in-engine previews when given access to the repository. **Do not claim work was integrated or validated solely because this document exists.**

### Existing project contracts — do not silently change

| Contract | Baseline / constraint |
| --- | --- |
| Stage and boss | Campaign Stage 54, `The Last Oath`, `oath` style |
| Overall combat | 1,000 base vitality, 800 base posture, three starting hearts; existing upgrades apply |
| Perfect deflection | **180 ms** player input window; never enlarge globally to excuse unreadable animation |
| Mikiri / thrust response | Existing **0.32 s** Mikiri window; mark thrusts distinctly |
| Sweeps | Must remain jump-avoidable; existing sweep contact lock **0.20 s** |
| Boss deathblow | Posture-break → three-second deathblow opportunity; heart removal on confirmed execution |
| Special choice budget | **At most two special/perilous choices per ten**, separated by ordinary choices. A perilous branch within an otherwise normal chain reserves a special slot. |
| Phase trigger | Sword on first life; mixed weapons on second; lightning eligible from third-life entry |
| Phase transition | No attack damage or overlapping hazards while the phase cutscene/transition is active |
| Story vs practice | Standard campaign economy preserved; memories/gauntlets are rewardless and consume **no persistent inventory** |
| Target devices | Low-to-mid-range Android, responsive controls, visible weapon arcs at 30 FPS; scalable presentation up to 60 FPS |

## 1. Where to implement

Inspect these real project files and adapt to their **actual** interfaces. Do not invent APIs and then assume they exist.

| Project file / asset | Required responsibility |
| --- | --- |
| `scripts/campaign_catalog.gd` | Confirm Stage 54 references The Last Oath and the correct encounter profile. |
| `scripts/boss_movesets.gd` | Preserve the `oath` phase pools, defense/attack rhythm and special-choice budget. |
| `scripts/boss_move_catalog.gd` | Add/extend the eight named moves with explicit timed steps, tells, gating, cooldowns and recovery. |
| `scripts/boss_move_sequence.gd` | Play steps in order; reserve branch budget; cancel on interruption/phase change/death; never double-hit. |
| `scripts/boss_move_effects.gd` | Reuse existing marked projectiles, lanes, wind effects and lightning-like hazards. Do not add unmarked damage. |
| `scripts/enemy_brain.gd` | Choose attacks by player range, approach angle, recent parry, recovery, item use and phase sub-profile. |
| `scripts/fighter.gd` | Reuse existing attack/guard/posture/damage commands; **do not duplicate damage resolution**. |
| `scripts/combat_geometry.gd`, `combat_rules.gd` | Align weapon collision and attack profiles with existing geometry and balance. |
| `scripts/fighter_animations.gd`, `base_character_pose.gd` | Author/retarget clips, precise sword/polearm contact, blending, foot lock and hit-reaction continuity. |
| `scripts/boss_wardrobe.gd`, `enemy_appearance.gd` | Support a **real visible polearm model**, weapon grips and transitions; preserve original costume. |
| `tools/AnimationPreview.tscn` | Inspect every clip at 0.25×, 0.5×, 1× and from front/side/back with contact markers. |
| `docs/new_moveset_inventory.md`, `docs/runtime_movesets.md` | Update canonical inventory only after actual code integration. |
| `tests/boss_move_catalog_smoke.gd`, `tests/boss_move_sequence_smoke.gd`, `tests/boss_move_effects_smoke.gd`, `tests/level_combat_smoke.gd` | Extend existing tests rather than creating parallel, disconnected mock systems. |

**Architecture rule:** Keep data definitions separate from animation clips, AI selection and authoritative combat hit resolution. A mesh/particle animation must never become a second damage source.

## 2. Preserve the existing eight named moves

These names are the project's existing proposed identity. The Isshin reference pattern is inspiration for each one, **not a replacement of the name or existing design**.

| Existing name | Primary specification in this file | Implementation tier | Status to check in current source |
| --- | --- | --- | --- |
| **Oathkeeper's Exchange** | S01: triple slash + delayed overhead | S | Existing first-pass recipe; enhance choreography/timing |
| **Silent Draw** | S02: quickdraw; S03: extended charged draw and cancel | S | Add sheath alignment, two contact events and optional range branch |
| **Vow-Piercer** | S04: committed thrust; S05: parry → palm → thrust | S | Existing thrust counter must continue working |
| **Wind-Cleaving Oath** | S06: vertical ranged wind cut; S07: close circular cut variant | S | Reuse marked wind projectile/hazard modules |
| **Standard of Ruin** | P01: polearm 3-hit; P02: mixed sword/polearm chain | P | Existing proposal: wide sweep → delayed rising cut → overhead smash |
| **Fivefold Gale** | P03: **five** staggered wind pellets → optional marked thrust | P | **Keep five projectiles**, not an automatic swap to Isshin's four gunshots |
| **Storm-Spear Verdict** | P04: lightning-marked lane; L01: stronger low-HP visual variant | P/L | Existing lane/counter behavior must remain. Lightning *reversal* is future-only unless verified implemented. |
| **Last Breath Reprise** | L02: sword → polearm → delayed overhead finisher | L | Eligible once per final heart below 35% vitality |

Additional move **variations** in §4 are optional repertoire enrichment; they should reference those eight roots or be clearly added as new entries. Do not silently multiply the special budget by counting every stage of a combination as an independent AI decision.

## 3. Animation timing, space and event conventions

- **Clock:** `t_ms = 0` is first frame of the chosen move. All times are relative to that clock. `impact_ms` means the intended **center** of a contact frame, not the entire attack duration.
- **Direction:** `L/R` are **the boss's anatomical left/right while facing the player**. Specify horizontal/vertical/diagonal relative to this convention. The player's screen left/right may reverse as the camera moves.
- **Distance:** meters are **suggested arena-space targets**, subject to existing CharacterBody3D scale, weapon reach and collision. Never teleport directly into the player's body.
- **Telegraph:** show at least two channels (silhouette + audio, material glint or floor marker). Perilous attacks must display the correct **thrust** or **sweep** identity before active frames.
- **Contact:** trigger the existing attack profile through a named animation method track or a sequence event. A registered strike gets one target hit maximum, even when a blade overlaps for multiple physics frames.
- **Cancelable windows:** must respect current guard, stagger, death, boss transition and attack-interruption rules. No phantom hits after cancellation.
- **Tracking:** actor may adjust facing during anticipation; lock or strongly reduce tracking during committed active frames. No 180° rotation in the final 100 ms before impact.
- **Branching:** determine branch before the distinguishing tell. A cancel/sweep/thrust variant needs its own telegraph and reserved special slot.
- **Visuals:** root/body movement, sword attachment, contact spark and sound must all agree on the same hit event.

### Suggested animation/event data schema (adapt to actual catalog)

```gdscript
# DOCUMENTATION EXAMPLE ONLY. Do not assume these keys match current APIs.
var proposed_move := {
    "id": "oathkeepers_exchange",
    "phase": 1,
    "tier": "S",
    "range_m": Vector2(1.4, 3.0),
    "duration_ms": 2050,
    "recovery_ms": 650,
    "events": [
        {"at_ms": 0, "kind": "tell", "animation": "oath_s_exchange_start"},
        {"at_ms": 250, "kind": "step", "local_direction": "right", "distance_m": 0.35},
        {"at_ms": 540, "kind": "melee_contact", "strike_id": "s1", "arc": "right_to_left_diagonal"},
        {"at_ms": 810, "kind": "melee_contact", "strike_id": "s2", "arc": "left_to_right_horizontal"},
        {"at_ms": 1100, "kind": "melee_contact", "strike_id": "s3", "arc": "right_to_left_diagonal"},
        {"at_ms": 1420, "kind": "melee_contact", "strike_id": "s4", "arc": "overhead_vertical"},
        {"at_ms": 1421, "kind": "recovery_begin"}
    ]
}
```

**Do not copy this object directly into production** until its event names/types have been mapped to `BossMoveCatalog` and `BossMoveSequence`. In the actual implementation, authoritative hit windows should be driven by the real clip's animation markers and checked by `Fighter.receive_attack` through existing rules.

## 4. Step-by-step movement library

**Status for all entries below: proposed authoring timings, not extracted animation frame data.** Use 60-FPS footage and in-engine contact review to retime these proposals. Include distinct clips/pose keys for *anticipation, locomotion, strike, follow-through, recovery*.

### 4A. Tier S — sword-first encounter (existing Phase 1)

#### S01 — Oathkeeper's Exchange: three cuts + delayed overhead

**Type:** ordinary four-contact chain. **Preferred range:** 1.4–3.0 m. **Proposed length:** 2,050 ms (including 650 ms recovery).

| Time | Body and footwork | Blade path / event |
| --- | --- | --- |
| 0–250 ms | Tall guarded stance; lead foot plants; eye/torso tracks target | Katana sits near right hip; audible sword movement |
| 250–400 ms | Sidestep **boss-right** ~0.35 m; shoulders rotate | Blade loads right |
| **540 ms** | Forward weight transfer and hip rotation | **Hit 1:** high right → lower left diagonal |
| **810 ms** | Recoil across midline, rear foot advances | **Hit 2:** left → right horizontal |
| **1,100 ms** | Short forward cut, minimal telegraph | **Hit 3:** right → left diagonal |
| 1,100–1,350 ms | **Intentional pause**; plants both feet; raises sword high | Readable overhead warning |
| **1,420 ms** | Hips/shoulders drive heavy downward strike | **Hit 4:** overhead vertical, existing heavy profile |
| 1,420–2,050 ms | Sword finishes low, then returns to guard | **650 ms punish recovery** |

**Rules:** First three contacts are deflectable. The final overhead must be visibly slower than the first hits; no sudden invisible fourth collision. Each strike has independent hit deduplication.

#### S02 — Silent Draw: immediate quickdraw

**Type:** ordinary single or two-hit Iaijutsu variant. **Range:** 1.8–3.5 m. **Suggested length:** 1,400 ms.

| Time | Body and footwork | Katana / event |
| --- | --- | --- |
| 0–400 ms | Lowers body; left hand steadies scabbard; front foot angles toward player | Sword fully sheathed at **left hip** |
| 400–700 ms | Visible held breath / blade-glint tell; forward leg coils | Right hand closes on hilt |
| **820 ms** | Fast forward slide ~0.75 m | **Hit 1:** sheathed draw across torso, approximately left → right |
| **960 ms** | Small shoulder reversal | **Optional Hit 2:** intersecting high diagonal; use only if branch is chosen/told |
| 960–1,400 ms | Slows, sword settles at hip height | ~440 ms recovery; adjust if two-hit variation used |

**Rules:** No attack hitbox during the entire sheathing/charging pose. If the optional second hit exists, mark it separately; otherwise the existing `Silent Draw` remains single-hit.

#### S03 — Silent Draw: charged cross / close-range cancel

**Type:** special variation (must reserve special budget). **Reference:** Ashina Cross stance. **Range:** medium; branch depends on player proximity.

1. **0–400 ms:** Sheathes blade, draws right foot back, keeps torso square.
2. **400–2,600 ms:** Patient charged stance with blade-glint tell. Community reference estimates **~2,800 ms** of charge for Isshin's original technique; do not assume this automatically balances our mobile boss.
3. **~2,800 ms:** On **far/medium branch**, execute the first fast crossing draw (`high-right → low-left`); a second intersecting cut follows ~120–180 ms later. Track exact angles after animation review.
4. **Close-range cancel branch:** If approached **before** the draw commitment, visibly abort and perform `hilt strike` → `low sweep`. Suggested impacts **+350 ms** and **+850 ms** after cancel start. Show a distinct red **sweep** tell for at least ~600 ms before low contact.
5. **Recovery:** 550–800 ms after the chosen final contact.

**Rules:** Branch once, before its distinct tell; never fire both charged draw and cancel sweep; close cancel consumes perilous budget. Use a separate cancel clip to prevent popping between sword/sheath positions.

#### S04 — Vow-Piercer: lateral-step perilous thrust

**Type:** perilous thrust. **Range:** 1.8–4.0 m. **Proposed length:** 1,650 ms.

| Time | Body and footwork | Katana / event |
| --- | --- | --- |
| 0–350 ms | Steps boss-right; front shoulder rolls back | Sword tip turns toward player |
| 350–850 ms | Rear foot coils; feet and sword form clear straight-line tell | Red thrust warning + distinct sound |
| **1,000 ms** | Lunges ~1.0–1.5 m on a committed line | **Thrust hit** directly forward; existing thrust damage/profile |
| 1,000–1,650 ms | Plant foot, slow withdrawal | Clear whiff/reversal recovery |

**Rules:** Existing Mikiri/dash counter must work. Do not turn the thrust into a lateral sweep collider. No player tracking in final committed lunge.

#### S05 — Parry Retort: slash → palm → thrust

**Type:** special conditional chain; reserve special budget when final thrust is selected. **Proposed length:** 1,700 ms.

1. **0–300 ms:** Short advancing step; sword loads to boss-right shoulder.
2. **~460 ms:** One diagonal `upper-right → lower-left` katana hit.
3. **~780 ms:** Off-hand palm or hilt pressure strike straight forward; use a short-range attack profile and obvious torso lean.
4. **780–1,130 ms:** Draw back the blade point and display distinct thrust tell.
5. **~1,210 ms:** Perilous straight thrust with committed step.
6. **1,210–1,700 ms:** Recovery; no auto-counter on the same frame as player's deflection.

**Rules:** If the player deflects, preserve the counter rhythm; the thrust is Mikiri-compatible and still requires a proper warning.

#### S06 — Wind-Cleaving Oath: vertical wind blade

**Type:** charged ordinary/special projectile depending on current catalog classification. **Range:** 3–10 m. **Suggested length:** 2,050 ms.

1. **0–600 ms:** Sword shifts high; knees and torso settle; a narrow visible wind line forms in front.
2. **600–1,100 ms:** Charge with blade and aim direction readable (existing proposed tell: **1.10 s**).
3. **~1,250 ms:** Overhead **high → low vertical** cut; issue projectile exactly once.
4. **1,250–1,550 ms:** A single narrow wind wave travels along its **marked lane**. If a delayed second effect exists, expose it beforehand and do not stack hidden damage.
5. **1,250–2,050 ms:** About 800 ms stationary recovery; projectile continues only as intended by current effects code.

**Rules:** A dodge outside the line must remain a valid counter. Projectile contact uses existing `boss_move_effects.gd` event pipeline, not a new damage loop in the VFX script.

#### S07 — Circular Wind Slash / Mangetsu-inspired option

**Type:** optional special close-range variant to S06. **Suggested length:** 1,750 ms.

1. **0–450 ms:** Blade draws to left hip; feet widen; wind curls around torso.
2. **450–950 ms:** Broad wind-charge animation. Display outward ring/circle before hit.
3. **~1,050 ms:** One **horizontal 360° sword/wind** sweep, with authored safe spacing or defensible response.
4. **1,050–1,750 ms:** Stops rotational momentum, visibly recovers.

**Rules:** Do not treat as an unavoidable instant radius hit. Do not spawn a second hidden ring on sword contact. Budget this as a special.

#### S08 — Cloud Step / advancing draw (optional ordinary spacing move)

**Type:** ordinary gap closer. **Suggested length:** 1,050 ms.

1. **0–250 ms:** Tilts head and shoulders; rear foot compresses.
2. **250–550 ms:** Accelerates ~1.5–2.5 m toward the target along a collision-tested path.
3. **~660 ms:** One diagonal forward katana hit.
4. **660–1,050 ms:** Recovery and stable turn back toward the player.

**Rules:** Do **not** teleport or snap the actor to the animation's target if collisions or arena boundaries disagree.

### 4B. Tier P — polearm + ranged pressure (existing Phase 2 / final heart)

#### P00 — Transition into final-heart polearm phase

**Non-damaging transition; proposed 1,750 ms.** Keep current proposed cue: sword touches earth, ceremonial polearm is drawn, storm begins. Clear all outgoing strikes/hazards and reserve no attack during transition. Reequip visibly; update skeleton grips and hurtbox/camera readiness **before** releasing AI control. If actual project lacks a modeled polearm, create one or explicitly identify the missing asset: **a sword-only pose is not acceptable as a finished polearm attack**.

#### P01 — Standard of Ruin: broad sweep → rising cut → overhead

**Type:** ordinary three-contact polearm sequence. **Range:** 2.4–5.0 m. **Suggested length:** 2,650 ms.

| Time | Body and footwork | Spear/polearm path |
| --- | --- | --- |
| 0–750 ms | Wide stance, spear extends across body, whole torso winds | First **wide lateral** tell; maintain existing 750 ms first windup |
| **850 ms** | Steps through into first arc | **Hit 1:** boss-right → boss-left horizontal sweep |
| 850–1,250 ms | Plants front foot, lets spear tip continue around body | Momentum and readable delay |
| **1,380 ms** | Rear hand draws shaft upward | **Hit 2:** low → high rising polearm slash |
| 1,380–1,720 ms | Raises spear overhead, freezes for **~320 ms** | Distinct overhead tell |
| **1,860 ms** | Drops torso with planted lead foot | **Hit 3:** overhead high → ground vertical smash |
| 1,860–2,650 ms | Polearm remains low; heavy breathing/foot reset | **~790 ms** punish recovery |

**Rules:** Each hit has its own blade/polearm segment; sweep is **ordinary** unless specifically marked perilous. Do not label normal wide cuts as red perilous sweeps without changing the selected branch budget and counter contract.

#### P02 — Mixed sword + polearm pressure string

**Type:** ordinary multi-hit with **optional** special ender. **Suggested length:** ~3,100 ms before optional branch.

1. **0–300 ms:** Sidestep boss-right and rotate toward player; katana active.
2. **~520 ms:** Katana **high-right → low-left** slash.
3. **~790 ms:** Katana **left → right** counter-slash.
4. **790–1,300 ms:** Shift hand placement/weapon pose; visible transfer to polearm.
5. **~1,470 ms:** Spear **horizontal** cleave across wide frontal cone.
6. **~1,990 ms:** Spear **high → low** heavy smash.
7. **1,990–2,550 ms:** Intentional delayed shoulder/shaft rotation.
8. **~2,650 ms:** Wide **rotational** spear sweep; ordinary arc, not automatically perilous.
9. **2,650–3,100 ms:** Recovery or **separately selected/told** optional thrust branch.

**Rules:** The katana must be attached and rendered correctly while used; define how polearm is stowed or held between sword strikes. Optional thrust uses an additional red point-forward tell and consumes a reserved special slot. Stop chain if character is interrupted.

#### P03 — Fivefold Gale: five wind pellets → marked thrust

**Type:** ranged named attack; conditional **perilous branch**. **Suggested length:** 2,850 ms with branch.

| Time | Body / VFX | Event |
| --- | --- | --- |
| 0–700 ms | Raises free hand or weapon; displays five-projectile charge tell | No damage before cue |
| **820 ms** | Recoil 1 | Pellet 1 |
| **990 ms** | Recoil 2 | Pellet 2 |
| **1,160 ms** | Recoil 3 | Pellet 3 |
| **1,330 ms** | Recoil 4 | Pellet 4 |
| **1,500 ms** | Recoil 5 | Pellet 5 |
| 1,500–2,100 ms | Only **if player is in valid range and special budget reserved**, points polearm straight forward with red line and thrust sound | Thrust tell **>=600 ms** |
| **2,180 ms** | Committed forward step | Perilous thrust; existing Mikiri/avoidance counter |
| 2,180–2,850 ms | Reload/settle, recoil and recovery | No further hits |

**Rules:** Keep **five wind pellets** as specified in this project. Sekiro's reference gun volley has **four** shots; it is a *reference*, not grounds to overwrite the named existing ability. Every projectile must be independently visible/deflectable if current projectile rules permit. Avoid pellet hitstun concealing the thrust tell.

#### P04 — Storm-Spear Verdict: airborne lightning-marked lane

**Type:** special environmental/weapon attack. **Range:** up to marked arena lane. **Suggested length:** 2,650 ms.

1. **0–350 ms:** Rear foot plants; polearm points skyward; short windup.
2. **350–1,150 ms:** Leaps/raises spear into a **distinct lightning-ready airborne pose**; storm sound increases; camera keeps player and blade readable.
3. **~1,150 ms:** **Ground lane is already visible and aligned** with impending strike. Maintain >=600 ms between clear safe-zone indication and damaging lane contact.
4. **~1,800 ms:** Releases downward/diagonal lightning-polearm attack and activates **one** marked line hitbox; no invisible area damage outside the lane.
5. **1,800–2,650 ms:** Lands, stows polearm, ~850 ms recovery.

**Rules:** Until an actual airborne catch/return mechanic passes tests, the required counter is **leave the marked lane**. Do **not** promise Sekiro's Lightning Reversal mechanic simply because lightning VFX exist.

#### P05 — Retreating polearm cleave (optional ordinary spacing attack)

1. **0–200 ms:** Back-foot push begins; spear held across forward shoulder.
2. **~450 ms:** Jump/step **backward 1.2–2.2 m** while executing a wide horizontal polearm contact.
3. **450–950 ms:** Land and regain footing; option to enter P03 only as a **new, separately budgeted** choice.

**Rules:** Retreat collision must match the actual visible spear arc; no backwards pass through walls/player.

#### P06 — Leaping polearm smash (optional heavy; heal-pressure variant)

1. **0–450 ms:** Distinct crouch/raise tell; aim chosen early.
2. **450–850 ms:** Jump forward with bounded target tracking and collision-tested trajectory.
3. **~1,100 ms:** **High → low** polearm overhead contact at landing location.
4. **1,100–1,850 ms:** Clearly punishable post-land recovery.

**Rules:** If triggered by item use, require a readable tell and valid range. Never apply an unavoidable instant punish during an interruptible item cast.

#### P07 — Long spear swings → perilous thrust (optional reserved branch)

1. **0–650 ms:** Wind back to boss-right, body rotates visibly.
2. **~780 ms:** Wide right → left spear hit.
3. **~1,230 ms:** Reversed left → right spear hit.
4. **1,230–1,900 ms:** Pull spear point straight toward player; show red thrust cue.
5. **~1,980 ms:** Committed 1.0–1.8 m thrust, Mikiri-compatible.
6. **1,980–2,650 ms:** Punishable recovery.

**Rules:** Ender must not appear if special budget unavailable; choose the ordinary two-swing recovery instead.

#### P08 — Low polearm sweep (optional special branch)

1. **0–700 ms:** Visible knee bend and polearm drops below waist; distinct red sweep warning.
2. **~850 ms:** Rotational low 180–270° sweeping contact. No high hitbox.
3. **850–1,500 ms:** Balance recovery and clearly marked opening.

**Rules:** Jump avoids the active low arc; do not conflate with a thrust or area-ring attack.

### 4C. Tier L — low-vitality storm escalation inside existing Phase 2

> Unlock only when The Last Oath is on its **last heart** and the current-heart vitality is **below 35%**. This is a **sub-profile**, not an extra deathblow/heart. No automatic hazard or damage at the threshold; cue the change during a safe recovery/transition opportunity.

#### L01 — Storm-Spear Verdict: stronger lightning variation

**Type:** same named attack and special budget as P04; alter animation and clarity, **not** the player's counter rules.

1. **0–450 ms:** Pulls polearm high and **leans backward**; crackling electricity visibly follows metal.
2. **450–1,150 ms:** Controlled backward or forward hop to emphasize difference from baseline.
3. **1,150–1,800 ms:** Bright lane projection and warning sound establish safe exit.
4. **~1,850 ms:** Lightning-infused long diagonal spear cut; exactly one existing marked-lane damage event.
5. **1,850–2,750 ms:** Longer end-phase recovery; leave an honest counter opportunity.

**Rules:** Don't silently add a jump-and-return lightning mechanic. If implemented later, it needs its own new action, readable input, frame/collision testing and explicit design approval.

#### L02 — Last Breath Reprise: sword → polearm → delayed overhead

**Type:** special-appearance **ordinary** named end-phase signature unless source classifies it differently. **Activation:** once per final heart, after health <35%. **Proposed length:** 3,350 ms.

| Time | Body and footwork | Weapon / event |
| --- | --- | --- |
| 0–400 ms | Exhales, lowers stance, switches to sword-ready grip | Readable opening pose |
| **620 ms** | Advancing step | **Hit 1:** katana high-right → low-left diagonal |
| 620–1,150 ms | Transfers stance and main grip to polearm | Weapon change clearly visible |
| **1,350 ms** | Full-body lateral rotation | **Hit 2:** polearm right → left broad cut |
| 1,350–1,950 ms | Plants feet, polearm rises high | Overhead finisher telegraph |
| 1,950–2,400 ms | **Deliberate 450 ms pause** before finishing | Player gets a distinct deflection beat |
| **2,480 ms** | Committed downward weight transfer | **Hit 3:** **overhead high → low** polearm finisher |
| 2,480–3,350 ms | Extended end lag | **~870 ms** punish recovery |

**Rules:** One activation per final-heart lifetime; preserve on interruption according to the current reservation rules, so it cannot repeatedly requeue. Ensure no double damage from overlapping sword and polearm colliders.

#### L03 — Double wind slash (optional late-tier technique)

**Type:** optional ranged special. If implemented, make it a visual/behavioral branch of Wind-Cleaving Oath with proper special reservation.

1. **0–700 ms:** High sword charge, two distinct projected wind lines.
2. **~850 ms:** First vertical/diagonal wind projectile.
3. **~1,280 ms:** Second differently angled projectile from visible sword recovery.
4. **1,280–2,100 ms:** Honest recovery and projectile cleanup.

**Rules:** Prefer separating the projectile trajectories enough to be readable at 30 FPS. An optional deflect of the first projectile may cancel the second **only if explicitly coded and tested**.

## 5. Required boss decision policy

Implement with the existing `EnemyBrain` / `BossMovesets.PROFILES` flow, not a second competing state machine.

| State | Prefer | Avoid / gating |
| --- | --- | --- |
| Sword at close range | S01 sword rhythm, S02 draw, ordinary baseline cross/double/rising cuts | No repeated S03/S04 specials without budget and visible tells |
| Sword at medium range | S04 straight thrust (if reserved), S06 wind line, S08 approach | No unavoidable no-tell dash hit |
| Sword after player deflection | Guard/safe exchange, occasional S05 measured retort | No zero-frame instant retaliation |
| Final-heart entry | P00 **non-damaging** transition, then P01/P02 | No old sword hitboxes persisting across equip/phase switch |
| Polearm at close range | P01, P02, defensive retreat P05 | No overlapping unsafe wind-projectile and melee contact |
| Polearm at medium/far range | P03 five pellets, P06 leap if fair, P07 thrust if budget | No projectile → thrust without new point-forward cue |
| Player uses healing item | Optional P06 reaction with range/cooldown and sufficient startup | No instant cross-map teleport or auto-hit |
| Final-heart HP <35% | Eligible L02 **once**, L01 variant; optional L03 if integrated | No extra heart, phase reset, or unlimited chain of specials |

**AI rhythm controls:** Maintain baseline 55/45 defense/attack and about 10% opening allocation unless the existing `oath` profile intentionally overrides it. Per every ten selected moves, no more than two moves/branches classified as special or perilous; separate those selections with ordinary moves. Define cooldowns and minimum recovery so special event eligibility cannot bypass the budget.

## 6. Animation and art production requirements

The final boss should be one of the first assets to reach the project's **production-quality** visual bar.

### Mandatory assets

- Original named final-boss body and layered costume; no unlicensed Sekiro model/texture/audio extraction.
- High-quality **katana**, sheath and **polearm** meshes with proper left/right hand attachments.
- Correct dual-weapon switching: sheathed sword state, sword active state, polearm active state, optional both-active transitional pose.
- Animation clips for: sword idle/guard, step-right, dash, three cuts, delayed overhead, quickdraw, hilt/palm strike, thrust, low sweep, charge, wind slash, polearm equip, broad cut, rising cut, overhead smash, retreat cleave, forward leap, five discrete projectile firing gestures, lightning lift, lightning landing, low-vitality finisher, recovery, stagger and deathblow readiness.
- **IK/foot lock**, blade-contact orientation and torso-weight transfer so long weapon arcs do not pass through the boss's body or the arena floor.
- Time-locked deflection sparks at actual blade contact, directional trails, readable wind/lightning tells and per-strike audio. Do not let particles obscure the boss's hands or weapon tip.

### Animation rule

Use existing `fighter_animations.gd` / full-body and additive animation resources and `AnimationPreview.tscn` where possible. **Do not replace an authored timing event with a vague procedural pose** and then call it completed. Align the *visual hit* with the existing authoritative contact event and preserve readable anticipation at 30 FPS.

### Performance rule

Use mobile-compatible GL Compatibility rendering, shared materials, sensible texture resolution and low-cost spark/wind variants. Benchmark real Android devices if available. A desktop-only visual pass is not proof of phone playability.

## 7. Counterplay and collision acceptance matrix

| Attack family | Expected response | What tests must establish |
| --- | --- | --- |
| Ordinary katana multi-hit | Deflect each contact or dodge its actual arc | Exactly one damage/posture event per strike and no invisible delayed hits |
| Heavy overhead | Deflect or sidestep | Strong readable high guard; ~0.65–0.9 s recovery |
| Perilous straight thrust | Existing Mikiri or sidestep | Mikiri window stays 0.32 s; forward-only commit; clear warning |
| Perilous low sweep | Jump/leave low blade arc | No standing-height phantom collision; jump avoids hit |
| Draw/cancel mix-up | Respond to branch-specific sheath/hilt tells | Exactly one branch executes; branch budget reserved and cleanup correct |
| Wide polearm ordinary attack | Deflect/dodge actual spear arc | No instant full-radius damage when merely raising spear |
| Five staggered wind pellets | Deflect/avoid five individually marked projectiles | Five unique shot events; no doubled projectile collision; no hidden thrust |
| Ranged wind cut | Leave marked lane or use supported projectile defense | Lane matches actual projectile path, visual and hit time |
| Lightning-marked lane | Exit visible safe/unsafe lane | Floor tell precedes strike; **no assumed lightning reversal** |
| Final-heart signature | Deflect sword, polearm, delayed overhead | Once-per-final-heart gate; no repeat due to interruptions |

## 8. Implementation phases and measurable acceptance gates

### Gate A — Runtime audit before editing

- [ ] Confirm Stage 54's boss ID, actual `oath` profile, phase trigger and existing move IDs in current source.
- [ ] Identify actual `BossMoveCatalog` step schema, `BossMoveSequence` event hooks and damage routing.
- [ ] Record currently passing checks; keep uncommitted user changes intact.
- [ ] Identify available sword/polearm rigs, clips, sound/VFX and which assets are still placeholders.
- [ ] Establish the migration map from the current eight moves to §4 sequences without deleting functional branches.

### Gate B — Full sword-tier integration

- [ ] S01–S06 work in the live Stage 54 encounter, including attack contact, recovery, cancellation and normal/perilous classification.
- [ ] If S07–S08 are added, they work with the current special budget and pathing.
- [ ] Charged quickdraw selects **one** visible branch and uses proper sheath positions.
- [ ] Deflect, thrust/Mikiri, sweep/jump and posture deathblow still work.
- [ ] `AnimationPreview` shows no major foot sliding, hand clipping or sword contact drift.

### Gate C — Polearm/final-heart integration

- [ ] Existing final-heart trigger enters P00 exactly once, clears outgoing damage and transitions safely.
- [ ] Visible polearm model and hand placements are correct in Godot.
- [ ] P01–P04 work with actual animation events, attack geometry, VFX and sound.
- [ ] Fivefold Gale spawns **five**, not four, documented pellets; perilous thrust branch is readable and budgeted.
- [ ] Additional P05–P08 choices are gated and do not make the boss unfair or unreachable.

### Gate D — Low-health escalation

- [ ] Tier L is eligible only at **final-heart vitality <35%**, without an additional deathblow or heart.
- [ ] L02 executes **at most once per final heart**; no reservation replay or repeated reset after stagger.
- [ ] L01 retains marked-lane counterplay and does not claim unsupported lightning-return controls.
- [ ] Optional L03 has two distinct wind events and is legible at phone resolution.

### Gate E — Automated and visual verification

- [ ] Run the project's current catalog, sequence, effects and level-combat smoke tests; save logs with command and Godot version.
- [ ] Add deterministic Stage 54 tests for selection budget, branch exclusivity, six or more distinct hit timing events, stagger interruption, phase transition, duplicate-hit prevention and once-per-final-heart eligibility.
- [ ] Inspect each clip in `AnimationPreview.tscn` at 0.25× and 1× from front and side; record actual contact times (frames + milliseconds).
- [ ] Run the fight in Godot at 30 FPS and 60 FPS; visually inspect projectile/lane warns and all counter categories.
- [ ] On real Android phones **if available**, verify readable tells, no major frame spikes, stable collisions, no overdraw explosion, acceptable heat in a 10-minute play session.
- [ ] Update the runtime moveset docs with **implemented versus pending** status; never label proposed timings as measured.
- [ ] Provide actual file paths, before/after capture, tests run, failures, and remaining asset requirements. No fabricated validation results.

### Suggested Godot test commands

```bash
godot --headless --path . --script tests/boss_move_catalog_smoke.gd
godot --headless --path . --script tests/boss_move_sequence_smoke.gd
godot --headless --path . --script tests/boss_move_effects_smoke.gd
godot --headless --path . --script tests/level_combat_smoke.gd
```

The tests listed above are **recorded paths from the v1.6.0 report**; confirm they still exist before running. Review assertion messages and `SCRIPT ERROR` output, not only process exit codes. Do not alter actual user saves or test against unisolated persistent profiles.

## 9. Do not scope-creep without approval

- Do **not** add a third/fourth boss heart or rewrite the entire campaign to reproduce the original Sekiro encounter.
- Do **not** replace **Fivefold Gale's five pellets** with a literal pistol asset without a separate design decision.
- Do **not** add an assumed lightning-reversal input or claim it already works because the model carries electricity.
- Do **not** increase global health, posture, deflect window, item counts, credits, rewards, XP or Combat Focus balancing as part of this boss animation task.
- Do **not** import copyrighted Sekiro geometry, motion captures, textures, sounds, voice lines, or animations.
- Do **not** mark all 24 reference patterns as implemented when only eight existing names are authored. Record optional variants as pending if unfinished.
- Do **not** increment the package version. The user's version rule and `export_presets.cfg` Android `version/name` remain authoritative for a future intentional release update.

## 10. Research references and accuracy note

- [Sword Saint Isshin gameplay move list — Sekiro community wiki](https://sekiro-shadows-die-twice.fandom.com/wiki/Isshin,_the_Sword_Saint). Documents phase-1 thrust/sweep branches, Ashina Cross (~2.8 s estimated charge), three-hit attacks, phase-2 spear/gun patterns and phase-3 lightning/double wind slashes.
- [Sekiro Sword Saint Isshin attack guide — GameWith](https://gamewith.net/sekiro/article/show/8618). Distinguishes phase-1 draw/counter attacks, phase-2 combo endings and four-shot gun burst, and phase-3 lightning. **The timestamps in that guide are positions in demonstration videos, not animation startup/impact durations.**
- **Internal project:** `projectstate.md` v1.6.0 and `BOSS_MOVESETS_FILLED.md`, especially **The Last Oath — Stage 54**. These establish project-specific phase, naming, budgets and feature contracts and take precedence over literal Sekiro replication.

### How to replace proposed values with measured values later

Record 60-FPS gameplay video with each attack visible from startup to recovery, then log the first anticipation frame, foot plant, blade-contact frame(s), red perilous cue, cancellation point, projectile spawning and recovery completion. At 60 FPS, each video frame represents roughly **16.67 ms**. A frame-accurate measurement requires original stable-frame-rate footage; do not pass off the proposed timings above as measured facts.

---

**Definition of success:** Stage 54's **The Last Oath** feels like a distinctive, polished, fair final sword-combat examination, with visibly correct weapon use, deliberate multi-hit rhythms, reliable deflect/thrust/sweep counters, a safe final-heart polearm transition and a memorable low-health storm finish—all without breaking the existing Sekiro-Mobile systems.
