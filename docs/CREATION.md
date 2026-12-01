# CREATION.md — Original 3D Sword-Duel Mobile Game

> **Primary current project roadmap.** Consolidated from approved discussions; maintained alongside `CORE.md` (combat specification) and `NETWORKING.md` (networking specification). Historical versions may exist separately. Updated 2026-10-31.

**Document package version: v1.3** (future revisions increment by 0.1: v1.3, v1.4, etc.).

## Project vision
Original Sekiro-inspired (not a clone) 3D arena sword-fighting game built in Godot 4 / GDScript for Android. Three game modes: offline single-player campaign, online ranked 1v1 matchmaking, and casual private-room 1v1 PvP. Original art, naming, animations, combat implementations and assets; no Sekiro game files required.

## Approved foundational rules
- Per combatant: 1,000 HP, 800 maximum accumulated posture damage, and 3 hearts/lives per match (subject to testing).
- HP reaching zero or a successful deathblow following posture break removes one heart. Exact between-heart reset and deathblow opportunity duration remain to be tuned.
- Posture accumulates toward 800; at threshold, posture break creates a deathblow opportunity. Recovery reduces accumulated posture toward zero.
- Combat Focus is a limited resource for Combat Arts; individual Arts also have cooldowns.
- Three freely configurable Combat Art slots; saved loadouts may be switched outside combat in a later phase.
- Skill points: 1–3 randomly earned from single-player levels; 5 per **ranked online victory** (none for private-room wins). Skill points can upgrade stats including posture; scaling and PvP balance require testing.
- Combat Arts acquired through random prize drops or credits earned from levels. Art-drop probability lower than skill-point-drop probability; guaranteed credits with optional rare Art drops are preferred.
- Ranked online matchmaking is **exact player level only** (e.g. Level 3 matches Level 3, regardless of progress/XP within that level); do not widen matchmaking levels without a new decision.

## Combat tuning baseline — current provisional values

### Attack values
Damage is rolled within ranges per connected attack, not a constant. Server-authoritative in PvP. For initial implementation, correlate HP and posture rolls so a stronger hit tends to inflict more of both. Attack startup is fixed initially, not randomized.

| Attack | HP damage | Posture damage | Startup |
|---|---:|---:|---:|
| Light | 20–28 | 30–42 | 300 ms |
| Heavy | 40–56 | 54–74 | 650 ms |
| Sprint | 25–35 | 36–52 | 400 ms |
| Charged heavy | 60–84 | 74–102 | 1,000 ms |

### Defense and deflection
| Outcome | HP taken | Defender posture added | Attacker posture added |
|---|---|---|---|
| Perfect deflect | 0 | 10–20% of incoming posture damage | 120–140% of incoming posture damage |
| Normal block | 0 | 90–110% of incoming posture damage | 0 |
| Failed defense / clean hit | 100% of rolled HP damage | 100% of rolled posture damage | 0 |

- Initial perfect-deflect timing window: **180 ms**, to be tuned on actual Android hardware and under network latency. Do not randomize this timing per hit.
- Deflection multipliers above are ranges, not fixed constants; selection/distribution must be made predictable and fair enough for PvP testing. Example light-attack perfect deflect: approximately 3–8 defender posture and 36–59 attacker posture (before rounding).
- Special/unblockable attack rules are deferred.
- The above is the **balanced** deflect model; alternative high-risk/mobile-friendly variants are not approved defaults.

### Posture recovery — retained testing baseline
Recovery varies with remaining HP. Values below are posture damage removed per second while recovery is active.

| Remaining HP | Recovery / second | Time to clear 400 posture (continuous recovery) |
|---|---:|---:|
| 76–100% | 32–40 | 10–12.5 s |
| 51–75% | 24–32 | 12.5–16.7 s |
| 26–50% | 16–24 | 16.7–25 s |
| 0–25% | 8–16 | 25–50 s |

- Recovery pauses while attacking, deflecting, in hit reaction, or staggered.
- Neutral stance: starts after **1.5 seconds** without attack, damage, or deflection.
- Holding guard: starts after **0.5 seconds** and recovers at **150%** of the normal rate; blocking an attack briefly interrupts recovery.
- Posture does not recover while posture-broken; recovery never makes posture negative.
- Consecutive successful deflections keep the attacker under pressure and interrupt their recovery.
- These are provisional playtest values, **kept for now**; do not silently alter them.

## Usable items — approved inventory and consumption behavior

Store update (2026-11-23): supplies, Arts and cosmetic characters use earned credits
through Main Menu > Store. Original is the default; Samurai is a permanent unlock
for a provisional 300 credits. See [STORE.md](STORE.md) for implementation details.

- Usable items are separate from the three Combat Art slots. **Two equip slots** is an initial UI proposal, not a final confirmed limit.
- Each player has a **persistent actual inventory count** per item, shared across **offline single-player and ranked PvP**. Private rooms do not alter this inventory.
- **Offline and ranked PvP:** each successfully confirmed combat use subtracts exactly **1** from actual persistent inventory. No automatic refill on heart loss, level start/end, match start/end, or mode change. Zero owned stock prevents activation in these modes.
- **Ranked PvP:** impose equal per-match maximum-use limits for both players; usable count is `min(actual_owned, match_limit - already_used_in_match)`. Equal caps do not guarantee equal stocks: inventory disparity/fairness must be tested later.
- **Private-room PvP:** purely for entertainment and practice. No skill points, credits, drops, XP, ranked results or other progression rewards. No actual inventory deduction. Each player gets equal **temporary match-only item allowances**, independent of owned stock, which reset for each new private match and expire afterward. Exact allowances are provisional.
- Item use is charged only on **authoritatively confirmed successful activation** (actual inventory in offline/ranked; temporary allowance in private rooms), not merely on button press; rejected activation consumes neither. Define interruption behavior consistently (e.g., if effect activates before interruption, charge is spent; if canceled before activation, it is not).
- For ranked online play, authoritative server validates item ownership, match limits, effects and durable inventory decrement; protect against replay, duplicate requests, disconnects, and failed saves. Do not grant free usage on persistence failure.
- Items can be earned/unlocked through gameplay/credits; no paid competitive advantage in ranked PvP.
- Item **effects, exact per-match caps, acquisition economy and PvP fairness are subject to later playtesting**. Previous suggested actual-inventory 'charges refresh per heart/match' behavior is superseded by persistent consumption in offline/ranked. Temporary private-room allowances are a separate exception.

### Initial item candidates (names and numbers provisional)
| Original working name | Proposed effect | Priority |
|---|---|---|
| Vitality Flask | Restore 180–220 HP; ~1.2 s drink animation, interruptible | First usable item |
| Steadfast Charm | Remove 120–160 accumulated posture | After core healing |
| Crimson Sugar | +15% HP damage and +10% posture damage for 12 s | After core healing |
| Blood Oath Sugar | Temporarily -35% max HP; +25% HP/posture damage for 10 s | Advanced/later |

- Previous suggested 2 flask uses, 1 charm/sugar use **per heart** are **not approved as replenishing actual-inventory charges**. Exact PvP match-use caps are undecided.
- Suggested 0.8 s buff use animation and 3 s between item activations remain candidates, not finalized.
- Use original item identities rather than copying proprietary Sekiro assets or names.


## Campaign structure — approved direction
- **Three modes:** offline single-player, online ranked matchmaking, and casual private-room PvP. Offline remains playable in airplane mode.
- **Stage cadence:** five normal levels followed by one boss stage; repeat (normal stages 1–5, boss stage 6; normal stages 7–11, boss stage 12, etc.). Level n+1 unlocks only after clearing n; progress must survive force-close/reopen.
- **Early normal enemies:** original equivalents of dogs, roosters, and basic swordsmen. **Later normal enemies:** tougher swordsmen, elite duelists and purple-ninja-style opponents. Difficulty and enemy combinations increase over time.
- **Boss order:** **Return / Dragon's Homecoming (non-Shura route)** for permanent story bosses; optional reference bosses are rotating side quests, not required campaign stages; see the roster below. All shipped bosses use original identities and assets.
- **Lab MVP:** at least five distinct normal levels with visible goals, results/retry/next/menu, unlock/save persistence, touchscreen Android controls, airplane-mode offline play and a two-phone LAN match. The first boss can follow level 5 as stage 6, beyond the five-level minimum.

## Campaign boss route — v1.3 decision: Return / Dragon's Homecoming with optional-boss events
- **Selected reference:** Sekiro's Return / Dragon's Homecoming (the non-Shura route), remaining loyal to Kuro and ending with the Sword Saint confrontation. The ending's extra quest objectives do not automatically require additional boss fights.
- **Permanent campaign:** Five normal stages followed by one **required story boss**. This six-stage cadence repeats. The roster below is a chosen linear adaptation, not Sekiro's sole canonical route. Use original boss identities, visuals, dialogue, lore, and music.
- **Optional bosses:** Moved out of the mandatory campaign into **Seasonal Hunts**, limited-time side quests that rotate and return. Their event availability never blocks campaign completion. Clearing an optional boss once permanently unlocks its individual **Echoes of Battle** rematch, even after the event expires.
- **No Shura-exclusive bosses** (Emma or Isshin Ashina) in this selected route.

| Campaign boss stage | Reference encounter (internal inspiration only) | Original gameplay role |
|---:|---|---|
| 6 | Gyoubu Masataka Oniwa | Mounted/mobile heavy-attack boss |
| 12 | Genichiro Ashina | Multi-phase sword-and-ranged pressure |
| 18 | Folding Screen Monkeys | Arena puzzle and pursuit |
| 24 | Guardian Ape | Unorthodox heavy enemy and phase change |
| 30 | Corrupted Monk (illusion) | Sweeping patterns and posture discipline |
| 36 | Great Shinobi Owl | Feints, counters and anti-heal pressure |
| 42 | True Corrupted Monk | Advanced sweeps and thrusts |
| 48 | Divine Dragon | Environmental timing and spectacle |
| 54 | Genichiro, Way of Tomoe → Isshin, the Sword Saint | Final multi-phase precision duel |

**Revised long-term campaign scope:** **9 mandatory boss stages + 45 normal stages = 54 campaign stages**, rather than the earlier 78-stage plan. This is a design target, not the five-week lab deliverable. The five-level lab minimum remains the immediate priority.

| Seasonal Hunt reference boss | Event design role |
|---|---|
| Lady Butterfly | Fast agile duelist and feint challenge |
| Headless Ape | Escalating/multi-target phase challenge |
| Owl (Father) | High-pressure elite duel and counterplay |
| Demon of Hatred | Large-area hazard and positioning challenge |

These four are the **initial optional-boss event roster** from the v1.2 plan; more original event bosses may be added later. Event duration (7/14/30 days), reward details, and rotation order remain undecided. Events should return rather than be permanently missable. Main campaign remains playable offline. For the prototype, an offline event calendar can be used, but device-clock changes make it unsuitable for secure limited-time reward enforcement; later server-validated events can use Nakama.

### Boss Memories — permanent replay and nostalgia modes

**Echoes of Battle** (inspired by Reflection of Strength): Defeating a story or event boss once permanently unlocks its individual rematch. Unlimited retries, no entry cost, no skill points, credits, loot, XP, ranked results, or persistent inventory use. Track optional personal bests such as completion time and perfect deflects. Boss rematches are practice, not farming.

**Trials of the Fallen** (inspired by Gauntlet of Strength): Multi-boss challenges assembled from bosses the player has unlocked. Unlimited attempts, no entry cost, no skill points, credits, loot, XP, ranked results, or persistent inventory use. Losing restarts the challenge; optional personal records and non-economic recognition only. **Earlier proposed gauntlet reward payouts are superseded.**

**Inventory exception:** Both Boss Memories modes provide free, temporary challenge-specific item allowances, reset for each attempt. They never decrement, grant, or refill the real persistent inventory. Rejected activations do not use a temporary allowance. The same separation applies to casual private PvP; offline campaign and ranked PvP still consume actual items on confirmed activation. Boss Memories and campaign progression should work offline after unlocks are saved locally.

**Seasonal Hunts are separate from Boss Memories:** Active first-time event quests may grant event rewards (subject to future balancing and secure validation), and their item-consumption policy is **not yet decided**. Once a boss is cleared, replaying it through Echoes of Battle is always free and rewardless.

**Originality requirement:** Sekiro boss names are development references only; the released game must use original names, characters, designs, arenas, music, animations and narrative. References: https://www.powerpyx.com/sekiro-shadows-die-twice-how-to-get-all-endings/ ; https://www.simplegamer.co.uk/sekiro-boss-order-complete-list-of-all-bosses/ .

## Development phases (core functionality → almost optional)

### Phase 1 — Offline core combat / Android prototype (highest priority)
1. Create Godot 4 3D arena, original character placeholders, camera, touchscreen movement/attack/guard/deflect UI.
2. Implement configurable HP, posture, hearts, attack ranges/startups, hitboxes, attack states, block, deflect window, stagger, deathblow and posture recovery using values above.
3. Build deterministic/testable damage rolls, combat event logs, input buffering and timing instrumentation.
4. Implement basic enemy AI: approach, attack telegraphs, defend, punish, distance management.
5. Build generic usable-item framework and **Vitality Flask**, including persistent item count, confirmed consumption, cancellation/interruption rules, and UI count display. Local persistence can be a prototype, but must later be server-owned for online play.
6. Export Android debug APK and test on physical devices for timing, controls, framerate, and thermals.

**Exit criteria:** A complete offline duel with responsive deflects, posture breaks, healing, and reliable inventory deduction.

### Phase 2 — Single-player progression and inventory economy
1. Level selection and five-normal-levels-then-boss campaign encounters; save progress. Build Boss Memories rematches after core campaign functionality; seasonal events are later scope.
2. Credits, random 1–3 skill-point rewards, stat upgrades and actual player-level tracking.
3. Persistent usable-item acquisition and inventory management; no automatic replenishment.
4. Add Steadfast Charm and Crimson Sugar after core item tests.
5. Implement 3 Combat Art slots, Combat Focus, cooldowns, prize/store acquisition, and rarity balancing.

**Exit criteria:** Progression persists across restarts and item consumption works across all single-player levels.

### Phase 3 — Authoritative multiplayer prototype
1. Implement both LAN topologies using shared combat authority: Option A phone-hosted Host/Join for the lab and Option B laptop headless dedicated server for current testing; clients send inputs, not trusted combat results.
2. Test two Android players on LAN in both topologies; authority validates combat, deflect timing, HP, posture, hearts, Focus, Arts and mode-specific item rules (no actual deductions in private rooms).
3. Implement tick/snapshot replication, interpolation, prediction/reconciliation and latency/jitter/loss tests as needed.
4. Guarantee duplicate/replayed item activations cannot consume twice or give free effects in inventory-consuming modes; safely handle reconnect/disconnect.
5. Apply equal temporary item allowances in private rooms and equal inventory-backed per-match caps in ranked; verify balance in testing.

**Exit criteria:** Reliable two-phone LAN combat with authoritative outcomes and correct private-room no-reward/no-inventory behavior; inventory-backed ranked play remains a later phase.

### Phase 4 — Accounts, exact-level matchmaking, public PvP
1. Add Nakama + PostgreSQL for accounts, persistent progression, inventory and **exact-level** matchmaking; Docker for local services.
2. Implement trusted match allocation/join tickets between Nakama and Godot dedicated combat servers; not automatic integration.
3. Validate and persist online match results and rewards server-side; ranked online wins award 5 skill points; private-room matches award none.
4. Deploy Godot combat server + backend to Linux VPS; secure traffic, authentication, monitoring and persistence.
5. Test WAN latency, fairness, reconnection, exploit resistance and Android networking.

### Phase 5 — Boss Memories, seasonal events, optional depth and polish
- Implement Echoes of Battle and Trials of the Fallen as permanent, offline-capable, rewardless practice modes with free temporary items and optional personal records.
- Implement rotating Seasonal Hunts with optional bosses; preserve permanent rematch unlocks and avoid insecure offline reward farming.
- Multiple saved Combat Art loadouts, switchable outside matches.
- Blood Oath Sugar and additional original consumables; advanced AI/boss patterns.
- Expanded Combat Arts, animation/VFX/audio, cosmetics, accessibility and optimization.
- Store/economy polish, tutorials, rankings and release packaging.


## Networking options and development priority
- **Option A — Phone-hosted LAN:** Phone A hosts the authoritative ENet/UDP server and plays; Phone B joins via the host's LAN IP. Required demonstration path for the lab. Extra host CPU/thermal load is possible; measure it.
- **Option B — Laptop dedicated LAN server:** Run Godot headlessly on a laptop; both Android phones connect as clients. **This is the currently selected networking prototype for implementation/testing**, even though Option A remains the lab acceptance priority.
- Use `NetworkManager.gd`, `PhoneHostLAN.gd`, `DedicatedServerLAN.gd`, and **one shared** `CombatAuthority.gd`; do not fork combat rules. Compare both modes using FPS, 1% low FPS, RTT/jitter, tick time, deflection responsiveness and device heat.
- Private-room sessions use no-reward/no-inventory rules in either topology. Ranked internet matchmaking comes later with Nakama + PostgreSQL + trusted Godot combat servers; exact player-level matching remains mandatory.
- See `NETWORKING.md` for the architecture, test matrix, and provisional tick/snapshot rates.

## Technical stack and boundaries
- **Client/game:** Godot 4 + GDScript, Android export; Mobile renderer or Compatibility depending on devices.
- **Real-time PvP:** Godot ENet/UDP with authoritative phone host (Option A) or separate Godot headless laptop server (Option B); dedicated server is required for future trusted ranked PvP. Firebase RTDB is not the combat transport.
- **Backend later:** Nakama + PostgreSQL; Docker for local development; Linux VPS for public service.
- **Tools:** Git/GitHub; optional Blender; Android SDK, OpenJDK 17, Godot export templates and ADB for APK builds.
- Build offline first. Nakama/PostgreSQL/Docker are **not required** for the initial combat prototype.

## Open balance decisions / testing backlog
- Exact HP/posture scaling from skill points, posture recovery sampling and rounding, attack recovery frames, combo cancel rules.
- Whether deflect multiplier variability is rolled randomly or determined by attack strength/quality of timing; avoid unpredictability in competitive PvP.
- Posture-break/deathblow duration, hearts/HP reset rules, and attack special cases.
- Exact item match-use caps, number of equipped item slots, activation/cancellation timing, inventory rewards and how unequal item stocks affect ranked fairness.
- Exact Android input timings, server-side deflect validation, lag compensation, and combat feel under internet latency.


## v1.4 implementation note — low-poly combat vertical slice

The v1.4 package includes an original Godot 4 offline prototype (`project.godot`, `scenes/Main.tscn`, `scripts/`) with procedural low-poly player/enemy/sword/courtyard, rudimentary AnimationPlayer sword poses, keyboard and touch inputs, basic AI, and a combat rules baseline. This is a **prototype implementation**, not a full realization of the mechanics or networking described in these specifications. In particular, networking Options A/B, ranked, progression, boss modes, item persistence, skeletal animation and finished Android build are **not implemented**. See `README.md` for testing and limitations. This package uses version **1.4**; the next documentation/resource package should be **1.5**.


## v1.5 visual prototype implementation note
Three original inspiration-based arenas (Ember Rooftop, Windswept Reed Field, Celestial Court) and enhanced procedural low-poly character visuals are included in the Godot prototype. Arena cycling is a practice/demo feature. Visual quality 5/10 is a design aspiration, not a validated result. Combat rules remain unchanged; Android FPS and Godot runtime validation remain outstanding.
