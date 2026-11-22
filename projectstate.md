# Mortal Blade ? current update (2026-11-20)

Renamed the live game/window/Android label, new original blade wordmark/icon, retained existing package IDs and Windows user-data path. Added per-button 60?180% resize preview with atomic layout/size saves. Advanced delayed-perception AI and independent boss profiles are enabled; hammer/bow/spear pilots target Colossus/Storm Heir/Bridge Guardian. Last Oath retains its original timeline. See AI_TEST_RESULTS.md for coverage and remaining prototype animation/device gates. Earlier project notes below are historical.

# Project State — Version 1.6.0

**Live experimental boss integration — 2026-11-20:** checkpoint `8fde10f`
(`pre-boss-model-integration-20261120`) precedes the new work on
`work/boss-model-integration-20261120`. Thirteen appearances across eleven boss
encounters are now enabled by default, including both selectable Gate Warden
variants and both sequential beasts. Four missing skins were generated in
Blender; full source geometry is retained, with one figure selected from RONIN's
two-figure scene. All supplied wolf clips and their binary/accessor data were
removed; newly authored quadruped clips are used. Last Oath's Fortnite-derived
replacement and noncommercial Mortal Blade remain excluded; Memory of the Father
keeps its prior unassigned appearance. The model toggle restores earlier visuals.
The separate Android Boss Test flavor exposes direct boss selection and measured
performance HUD/logs without sharing the normal Android app's save sandbox.
See the five updated boss reports and `docs/boss_integration_runtime/` for checks,
known automatic-skinning/material limitations, captures and build information.
This is a user-authorized phone-test experiment, not production-art acceptance.
Earlier dated entries below describe prior states.

**Downloaded-asset rescan — 2026-11-20:** `Downloads/new assets` now has 27 GLBs
(five added; all prior 22 source hashes unchanged). Gate Warden Orc/Giant
high/low pairs and Dusk Father RONIN are present. Orc has a 97-joint skin and
nine clips; Giant has a 105-joint skin and two clips. RONIN has no skin/clips,
340,877 triangles and 37 materials. This rescan does not integrate them or change
the campaign. See the updated boss manifest and machine-readable scan.

**Boss asset pilot — 2026-11-20:** implemented an excluded, playable Bridge
Guardian skin study at `labs/boss_assets/bridge_guardian/Playable.tscn`, with a
native 76-joint skin, polearm fitting, retargeting and two-hand grip work over
the unchanged combat controller. Full headless normal-command encounter tests
ended in victory; pose/sequence checks and seven existing regressions passed.
This is a functional prototype, not production art approval. Mist Sentinel has
actual GL Compatibility material captures and nine approximate conversion
warnings. The selected Last Oath Shogun is explicitly described by its publisher
as a Fortnite model and is blocked before rigging; Mortal Blade and Animated
Wolf clips remain held. The normal campaign and multiplayer logic are unchanged.
See [manifest](BOSS_ASSET_MANIFEST.md), [implementation](ANIMATION_INTEGRATION.md),
[QA and limitations](BOSS_VISUAL_QA.md), [credits](ASSET_CREDITS.md), and
[graphics status](GRAPHICS_QUALITY.md). Android performance remains untested.

**Player appearance update — 2026-11-20:** the user-provided `samurai.glb` is now
the official default player, using a 96-bone presentation adapter over the existing
65-bone control rig. The original model remains selectable under Options >
Graphics. Missing old preference keys migrate to Samurai; character selection is
saved without changing progression data. Gameplay, hit timing and boss identity
remain unchanged. Runtime preparation removes the ground and duplicate sword,
mounts the supplied katana on the live weapon control, and reduces textures
to 1K (about 97MB source to 32MB runtime); no separate sheath exists, so the
existing sheath remains. Source is retained and excluded from the
Android export. Asset credits preserve the embedded Xiaoyuyao / CC BY 4.0 notice.
Samurai-specific checks passed 111 pose samples plus real movement, melee,
deflect and guard. The seven existing Oath/shared suites also passed. This is a
targeted update; the historical subsystem report below is not a fresh full audit.
Android device performance and cinematic-quality deformation remain unverified.

| Report field | Value |
| --- | --- |
| Report version stamp | **1.6.0** |
| Snapshot date | **2026-11-13, Asia/Manila** (networking delta; earlier subsystem evidence retained) |
| Project | Sekiro Mobile / offline combat prototype |
| Scope | Current local working tree, including uncommitted changes |
| Git HEAD at inspection | `6af8ad8`; this commit alone does not represent the working-tree snapshot |
| Primary platform targets | Windows development and Android |
| Overall state | Playable offline prototype; substantial systems implemented, content and presentation unfinished |
| Inspection method | Source, configuration, asset documentation, task logs, and existing build metadata |

## Purpose and maintenance

This is the project's reusable state report. When a project-state report is requested, update this file from the current source and supporting evidence. It records what exists, how the project is organized, what has been validated, and what remains incomplete.

Keep implemented behavior, planned features, and verified results separate. Refresh the date when reporting. From now on, use the Android preset `version/name` in `export_presets.cfg` as the source of truth for the report version stamp (currently **1.6.0**). Do not independently increment the report version or change application names or save-schema versions to match it. Record newly run checks separately from historical results. Preserve a short revision history at the end.

This snapshot is a documentation update, not a new build or fresh full regression run. Prior validation cited below comes from the recent implementation work and task logs.

## Executive state

The application starts at a main menu and supports offline campaign combat, guided training, arena duels, boss rematches, Trials, progression, equipment/loadouts, consumables, and saved settings. Combat centers on vitality, posture, hearts, deflection, Mikiri, sweep avoidance, and posture deathblows.

The campaign contains 54 prototype stages: 45 normal encounters and nine story bosses. Four additional optional boss entries exist. Task 4 provides 85 executable first-pass patterns across bosses and normal enemies. These patterns are not 85 individually finished animations; many compose existing clips and shared effect modules.

Animation infrastructure now includes editable full-body resources, procedural pose correction, secondary clothing motion, creature motion, and an inspection/export tool. Close-up contact, cloth clearance, distinctive boss choreography, and final artwork remain unfinished.

Private LAN Practice PvP now includes host/guest and dedicated-server lobbies, authoritative combat, equipment, opponent kanji warnings, deathblows, results and bounded client movement interpolation. The user reports Practice PvP testing passed; automated desktop ENet checks also pass. Input prediction, latency fairness, mobile refinement, public modes and backend remain pending. The code-5 APK predates the latest source changes and needs rebuilding for current-source phone validation.

## Version and build identity

| Layer | Current value | Interpretation |
| --- | --- | --- |
| This report | 1.6.0 | Follows Android preset `version/name` |
| `project.godot` application name | Sekiro-Mobile v1.5 Three-Arena Combat Prototype | Historical title; the game now contains more than three arena layouts |
| Project feature declaration | Godot 4.3 / GL Compatibility | Configuration declaration, not proof of testing every compatible engine version |
| Development validation engine | Godot 4.7.2 stable | Engine used for the recent Windows checks |
| Android preset | Version name 1.6.0; version code 5 | Rebuilt from current source on 2026-11-13 |
| Existing APK metadata | 1.6.0/code 5, built 2026-11-13 09:21 Asia/Manila | Includes LAN practice launch, combat, deathblows and impact events; phone runtime validation pending |
| Player profile schema | Version 1 | Persistence schema, independent of release/report versions |

`builds/android/SekiroMobile.apk` is a 124.7 MiB release-engine export signed with the existing local Android test certificate, supporting arm64-v8a, armeabi-v7a and x86_64. Rebuilt on 2026-11-13, its v2/v3 signatures verify and its certificate matches code 4. Network permissions and packaged network scripts were checked. Physical-phone runtime validation is pending.

The preset uses package ID `org.sekiromobile.game`, immersive display, and enabled internet/network-state permissions in the current source preset (Task 5 Batch 1). The code 4 APK includes both permissions, verified from its packaged manifest. Future report stamps follow the Android preset. The legacy 1.5 application title remains unchanged because changing the application name can change the default save-data location; reconcile that title with save migration before a release rename.

## Architecture

The project uses Godot 4, GDScript, Node3D scenes, CharacterBody3D fighters, and the GL Compatibility renderer. Much of the scene hierarchy, UI, arena decoration, and character presentation is constructed in scripts. The two principal `.tscn` files are small script-backed entry scenes.

```mermaid
flowchart TD
    Boot[project.godot and autoloads] --> Menu[MainMenu.tscn / main_menu.gd]
    Menu --> Session[GameSession: mode and attempt configuration]
    Session --> Match[Main.tscn / main.gd]
    Match --> Arena[ArenaBuilder and EncounterMechanics]
    Match --> Player[Player Fighter]
    Match --> Enemy[Enemy Fighter]
    Input[Keyboard / mouse / touch / controller] --> Player
    AI[EnemyBrain and phase profiles] --> Enemy
    AI --> Catalog[BossMoveCatalog]
    Catalog --> Sequence[BossMoveSequence]
    Sequence --> Enemy
    Sequence --> Effects[BossMoveEffects]
    Player --> Rules[CombatRules / CombatGeometry / CombatJournal]
    Enemy --> Rules
    Effects --> Resolution[Fighter.receive_attack]
    Rules --> Resolution
    Match --> UI[HUD / pause / camera / feedback]
    Match --> Saves[Session / Progress / Records]
```

### Runtime responsibilities

| Component | Responsibility |
| --- | --- |
| `scripts/main_menu.gd` | Navigation, campaign/stage selection, character/enemy showcase, progression-facing pages |
| `scripts/main.gd` | Match assembly, input integration, HUD, combat feedback, paired deathblows, waves, results and scene transitions |
| `scripts/fighter.gd` | Movement, action timers, commands, attacks, defense, reactions, posture/heart state and damage resolution |
| `scripts/combat_rules.gd` | Shared combat constants and attack profiles |
| `scripts/combat_geometry.gd` | Weapon contact geometry |
| `scripts/combat_journal.gd` | Bounded local state/action journal and action eligibility; not rollback or network authority |
| `scripts/enemy_brain.gd` | Defensive rhythm, contextual attack choice, footwork, obstacle avoidance and special-choice budget |
| `scripts/boss_movesets.gd` | Boss phase pools and defensive profiles |
| `scripts/boss_move_catalog.gd` | Named pattern data: style, phase, steps, tells, recovery, cooldown and conditions |
| `scripts/boss_move_sequence.gd` | Ordered execution, special reservations, recovery, interruption and cleanup |
| `scripts/boss_move_effects.gd` | Marked projectiles, lanes, patches, rings, decoys, smoke and relocation; damage routes through Fighter |
| `scripts/encounter_mechanics.gd` | Lantern objectives, environmental interactions and final-heart transitions |
| `scripts/campaign_catalog.gd`, `arena_builder.gd` | Encounter configuration and arena construction |
| `scripts/skill_catalog.gd` | Combat Arts, consumables, costs and equipment definitions |
| `scripts/fighter_animations.gd`, `base_character_pose.gd` | Animation selection/build support, timing alignment, skeletal posing, IK and blending |
| `scripts/base_character_visual.gd`, `enemy_appearance.gd` | Imported body integration and enemy presentation |
| `scripts/boss_wardrobe.gd`, `secondary_motion.gd` | Separate outfits, attachments and bounded garment/accessory motion |
| `scripts/creature_motion.gd`, `dragon_visual.gd` | Procedural creature and dragon presentation |
| `scripts/combat_camera.gd` and UI/control scripts | Camera behavior, circular controls, joystick, layouts, settings and notices |

### Autoload services

| Autoload | Script | Responsibility |
| --- | --- | --- |
| CombatSound | `combat_audio.gd` | Combat sound playback |
| Preferences | `game_preferences.gd` | Settings and input/layout preferences |
| Graphics | `graphics_quality.gd` | Graphics presets and runtime quality options |
| ThemeSound | `theme_audio.gd` | Contextual theme music |
| Records | `offline_records.gd` | Local personal performance records |
| Progress | `player_progress.gd` | Profile, inventory, upgrades, purchases and rewards |
| Session | `game_session.gd` | Mode policies, attempts, boss unlocks, Trials and checkpoints |
| Network | `network_manager.gd` | Private LAN connection, compatibility handshake, lobby membership/readiness and cleanup; no combat authority yet |

`main.gd` and `fighter.gd` still carry substantial responsibilities. Existing extraction into animation, camera, encounter and other modules is useful but does not complete the refactoring plan in Task 2.

## Implemented gameplay

### Modes, progression and content

- Campaign: 54 sequential prototype encounters with saved clears and first-clear rewards; repeated clears do not grant duplicate progression rewards.
- Story bosses: Gate Warden, Storm Heir, Hall of Echoes, Marsh Colossus, Mist Sentinel, Dusk Father, Bridge Guardian, Sky Dragon and The Last Oath.
- Optional boss entries: Veil Dancer, Twin Beasts, Memory of the Father and Ash Demon. Existing `seasonal` labels do not establish a live service or online schedule.
- Guided Training: nine lessons covering movement and core combat concepts.
- Offline arenas: Ember Rooftop, Windswept Reed Field, Celestial Court, Ravine Bridge and Echo Monastery.
- Reflection of Strength: unlocked boss rematches. Trials chain unlocked bosses with carried combat state and shared temporary supplies.
- Rematches/Trials use practice supplies and do not consume persistent owned stock or award progression resources.
- Credits, XP, skill points, vitality/posture upgrades, saved loadouts, three Art slots and two item slots.
- Five Arts: Whirlwind Cut, Piercing Gale, Iron Descent, Flowing Edge and Ash Reversal.
- Four consumables: Vitality Flask, Steadfast Charm, Crimson Sugar and Blood Oath Sugar. Interruptible casts and confirmed-use inventory accounting are implemented.
- Offline checkpoints support attempt recovery, including campaign waves and Trial carryover.

### Combat contract

| Mechanic | Current baseline |
| --- | --- |
| Vitality / posture / hearts | 1,000 / 800 / three starting hearts; mode/upgrade rules can modify effective values |
| Deflect window | 180 ms |
| Held thrust threshold | 0.30 s |
| Dash | 0.22 s duration; 0.55 s cooldown; directional movement or neutral forward Mikiri attempt |
| Mikiri window | 0.32 s |
| Held block posture | 0.35 multiplier |
| Enemy posture break | Kneeling stagger; three-second deathblow opportunity; no automatic heart deduction |
| Expired enemy deathblow window | Recovers 25% total posture, leaving 75% filled |
| Single-player deathblow | Deducts one heart on activation; impact is guarded against duplicate application |
| Local PvP deathblow policy | Provisional 35% maximum-vitality damage at impact; not a working network mode |
| Sweep hit lock | 0.20 s when the sweep connects |
| Other special hit lock | 0.30 s baseline |
| Thrust impact | Knockback and 1.15 posture multiplier on applicable landed thrust hits |
| Player thrust lunge | 2.5 times dash speed, with collision-aware movement |

Attacks include alternating cuts, overhead/cross/rising cuts, advancing/retreating attacks, multi-hit patterns, held thrusts and Combat Arts. Enemy perilous attacks retain extended tells and ordinary-interruption resistance. Existing Mikiri and sweep counters remain supported.

AI targets a 10% opening allocation and a 55/45 defense/attack split in its baseline active rhythm, with boss phase overrides. Boss special choices are capped at two per ten, separated by ordinary choices; named perilous branches consume that same budget.

### Task 4 moveset state

All 77 proposal rows are mapped: 76 named combat rows have executable first passes, while Sealing Lanterns is an encounter objective. The alternate Last-Gate thrust ending and eight normal-enemy phrases bring the runtime catalog to 85 patterns.

Implemented modules include multi-hit sequencing, cooldowns, phase/health/condition gates, single-use special reservations, marked hazard tells, non-colliding decoys, side relocation, safe-center rings and an ember ring with escape gaps. Storm/dragon attacks own their hazards rather than overlapping an independent periodic spawner. Twin Beasts remain sequential.

Lantern seals now activate in **any order**. Final-heart transition pauses clear outgoing actions and are non-damaging. These changes supersede older README descriptions of ordered lanterns and independently timed hazards.

Full proposal completion is still pending. The runtime inventory and exact recipes are in [new_moveset_inventory.md](docs/new_moveset_inventory.md) and [runtime_movesets.md](docs/runtime_movesets.md).

## Presentation, UI and input

- Main menu is the default scene; campaign stage selection includes enemy presentation and match confirmation.
- HUD uses bars, centered posture presentation, compact status elements, red enemy deathblow markers and contextual notifications.
- Circular touch controls and visible joystick; touch Attack/Deflect remain available without a dedicated heavy-attack touch button.
- Default keyboard/mouse: WASD/arrows move, Space jumps, Shift dashes, left mouse attacks/holds thrust, right mouse guards/deflects, F activates deathblow, Tab toggles lock-on, Esc pauses. K retains heavy attack; Arts use 1/2/3 and equipped items E/Q.
- Keyboard rebinding, saved touch placement, control size/opacity and joystick dead-zone settings exist. Status bars are not draggable control targets.
- Sound, Controls, Button Mapping, Camera and Accessibility options; dismissible controls tutorial with a saved do-not-show preference.
- Lock-on/free camera, camera distance/sensitivity/inversion, reduced motion, pause menu and controller mappings.
- Graphics presets, render scale, shadows, particle density and 30/60 FPS settings; safe-area-aware mobile UI.
- Larger blood/spark effects, red category kanji, white weapon flashes and attack trails.

Physical controller and phone usability remain separate validation tasks; configuration support is not device certification.

## Animation and assets

The humanoid base uses the supplied Quaternius male/female skinned models. Separate shinobi outfits, boss wardrobe assets, katana/scabbard assets and Kenney particle resources are integrated. Creature and dragon presentation remains partly procedural/prototype art.

Animation resources under `assets/characters/animations/` include 28 additive clips and full-body libraries containing 37 player clips and 42 enemy clips. Runtime works with actor-private copies. Generators protect existing resources unless their explicit overwrite flag is supplied.

Current motion features include gait cadence, foot placement/locking, upper-body blend control, combo pose continuity, guarded movement, readiness/fatigue, counter reactions, smooth stagger recovery, paired deathblows and bounded accessory/cloth motion. Three-bone mantle skinning and floor-plane compression are approximations, not full cloth collision simulation.

`tools/AnimationPreview.tscn` supports clip selection, scrubbing, speed, viewpoints, outfits, paired actors, timing labels, screenshots and sampled frame export. It does not replace live collision/damage testing.

Combat SFX and contextual theme music are present. Voice-line writing and dialogue infrastructure exist, but recorded performances are unfinished. See `assets/sounds/README.md`, asset source/license notes and `docs/voicelines/voicelines.md`; existing commercial-game audio requires release replacements as already documented by the project.

## Persistence and mode boundaries

| Local file | Owner / purpose |
| --- | --- |
| `user://player_profile.json` | PlayerProgress: economy, inventory, XP, upgrades, owned Arts and loadouts; validation and backup handling |
| `user://boss_memories.cfg` | GameSession: boss unlocks |
| `user://offline_checkpoint.dat` | GameSession: resumable offline attempt data |
| `user://preferences.cfg` | Preferences: settings, controls and layouts |
| `user://offline_records.json` | Records: non-economic performance records |

Persistent inventory and temporary practice allowances are separate. Reward receipts and confirmed item use guard against duplication. These are local offline safeguards; client save files and command sequencing are not trusted online authority.

The application name affects the default Godot user-data directory. Renaming it needs save-location/migration review rather than an incidental version-title edit.

## Validation evidence and limitations

The recent Task 4 work recorded the following passes. They were **not rerun for this report-only change**:

| Evidence | Coverage |
| --- | --- |
| `boss_move_catalog_smoke.gd` | 85 definitions, bounded execution, cleanup, special budget/spacing and reservation replay rejection; headless and rendered Compatibility runs |
| `boss_move_sequence_smoke.gd` | Actual melee damage, ordered strikes, hit deduplication, cooldown/recovery, interruption, phase gating and pause |
| `boss_move_effects_smoke.gd` | Tell timing, single hits, ring safe zones/gaps, projectile deflection, cleanup, pause and phase transitions |
| `level_combat_smoke.gd` | All 54 campaign enemies approach/attack and accept weapon hits after objectives; out-of-order lantern activation |
| Attack-variety / AI-rhythm checks | Attack variety, defensive behavior, special spacing and footwork |
| Special-impact / deathblow checks | Thrust/sweep reactions, counters and single-player versus local PvP execution policy |
| Campaign / Task 2 gameplay checks | Rewards, supplies, optional unlocks, checkpoint data and replay economy rules |

Task 3 also records animation continuity, preview, body/outfit, creature and rendered pose checks. These establish regression coverage, not complete artistic approval. Older tests remain useful but should be rerun when their affected systems change.

Outstanding validation includes physical Android performance/thermals, current APK installation, 30/60 FPS combat readability per move, all boss/body/outfit contact combinations, full campaign balance and end-to-end optional-encounter review.

## Current evaluation scope

Per the 2026-11-09 follow-up, online integration is **soon to be implemented** and excluded from the current offline assessment. Existing extracted commercial-game audio is **temporary and soon to be replaced**. These are planned work items, not completed release requirements. The original mobile-game lab still requires its online/device/submission evidence unless the instructor approves a scope change.

The filled [Lab 5 verification checklist](<lab requirements/ITSD85_LAB5_VERIFICATION_CHECKLIST_v1.6.0.md>) records fresh focused desktop checks, source/build identity, absent connected-phone evidence and the remaining requirements. That dated evaluation did not include the later code 4 APK rebuild; the new build still does not establish physical-phone or full lab acceptance.

## Remaining work and priorities

| Priority | Work | Main tracker |
| --- | --- | --- |
| High | Complete named-move choreography and exact behaviors: boss weapons/slab/polearm switching, aerial/perch attacks, fists/kicks, pounces, throw arcs, spirit trails and distinct phase poses | [task4.md](task4.md) |
| High | Finish proposal-specific puzzle decoys/routes, smoke destination choices, charging travel and overhead-specific counter openings | [task4.md](task4.md) |
| High | Refine grips, foot contact, counter alignment, cloth clearance and complete motion review | [task3.md](task3.md) |
| High | Build current source and profile real low-/mid-range Android phones; verify screen fit, touch and thermal behavior | [task2.md](task2.md) |
| Medium | Diversify chapter layouts and encounters; review progression rewards, upgrades and full campaign difficulty | [task2.md](task2.md) |
| Medium | Replace remaining proxy artwork and finish voice performances/audio content | [task2.md](task2.md), [voicelines.md](docs/voicelines/voicelines.md) |
| Medium | Continue splitting large match/fighter responsibilities while preserving behavior | [task2.md](task2.md) |
| Later | LAN, authoritative network combat, accounts, Classic/Ranked matchmaking, backend and trusted results | [task5.md](task5.md) |

Task 2 has substantial implemented systems but open content/device/refactoring items. Task 3 and Task 4 remain incomplete. Task 5 Batch 1 implements ENet lobbies for host-plus-guest and dedicated-server-plus-two-clients. CombatAuthority, per-player simulation, snapshots, match results and backend remain pending. Proposed Nakama/PostgreSQL and dedicated combat simulation are not deployed services.

## Task 5 implementation delta - 2026-11-10

Multiplayer > Practice PvP now offers real private-LAN Host/Join and readiness, with clear messaging that combat is unavailable. Version/rules mismatch, full rooms, unreachable hosts, cancellation, guest departure and abrupt host loss have separate-process desktop test evidence. The CLI `-- --server --bind ADDRESS --port PORT` starts a dedicated ENet lobby without a local player slot or menu scene. No ranked rewards or owned-stock mutations are enabled.

Android network permissions are enabled in the export preset and in the subsequently rebuilt 1.6.0/code 4 APK. The prior lab checklist remains a dated assessment; these desktop results do not satisfy its two-phone match requirement. The previous user deferral of online evaluation has not been treated as a full lab exemption; the new request starts implementation.

Tests passed: both real ENet loopback topologies and actual CLI startup/host loss; LAN menu lifecycle (headless/rendered); main-menu/offline-duel navigation; campaign regression; save/progression and deathblow policy regressions. Logs are under `builds/validation/task5/`. See [LAN setup and protocol](docs/LAN_SETUP.md) and [network combat baseline](docs/network_rules_baseline_1.6.0.md). No physical-device, replicated-fight or public-service claim is made.

## Repository and operating notes

| Location | Contents |
| --- | --- |
| `scenes/` | Menu, match and boss entry scenes |
| `scripts/` | Runtime gameplay, UI, presentation and persistence |
| `assets/` | Characters, clothing, animation libraries, weapons, UI, fonts, sounds and effects |
| `tests/` | Godot smoke/regression and visual review scripts |
| `tools/` | Asset/animation generation and preview tooling |
| `docs/` | Design, networking plans, balance, moveset inventory and voice-line writing |
| `builds/android/` | Local APK, build metadata and validation artifacts |
| Root task documents | Feature plans, implementation history and outstanding acceptance items |

The working tree has many modified/untracked implementation files. This report does not claim they are committed or released. `.gitignore` excludes generated caches/builds, archives, PDFs, downloaded staging assets, source audio banks, secrets and local editor files; runtime assets and Godot import/UID metadata are intended to remain tracked.

Open `project.godot` in Godot and press **F5** to start at the menu. For a command-line launch with Godot on PATH:

```powershell
godot --path .
```

Example focused checks:

```powershell
godot --headless --path . --script tests/boss_move_catalog_smoke.gd
godot --headless --path . --script tests/boss_move_effects_smoke.gd
godot --headless --path . --script tests/level_combat_smoke.gd
```

Inspect logs for `SCRIPT ERROR` and assertion failures as well as exit codes. Some Godot test failures can continue until a timeout. Review a test's save isolation before running it against a developer's existing profile.

For current behavior, prefer executable source and recent validation over historical prose. Known stale documentation includes older README lantern ordering and Task 3's initial twelve-clip baseline; later implementation logs and current resources supersede those statements.

## Revision history

| Date | Report stamp | Change |
| --- | --- | --- |
| 2026-11-09 | 1.5 | Created the reusable state report; documented current offline features, architecture, persistence, assets, build-version mismatch, prior validation and unfinished work. No runtime or export settings changed. |
| 2026-11-09 | 1.6.0 | Aligned report version with the Android preset; established Android `version/name` as the source for future report stamps. Preserved the original 1.5 history entry and existing runtime/save settings. |
| 2026-11-09 | 1.6.0 | Recorded offline assessment scope: online integration deferred, temporary audio replacement planned; linked the filled Lab 5 checklist and focused desktop evidence. |
| 2026-11-10 | 1.6.0 | Started Task 5: ENet LAN lobby/CLI server foundation and Android network permissions; recorded desktop connection/regression tests. Combat replication remains pending; APK unchanged. |
| 2026-11-10 | 1.6.0 | Rebuilt APK with version code 4, current Task 4/5 code and network permissions. Verified package/resources and same signing certificate. SHA-256: `a7eea380f332d397988f712373dfb2215309636e29533f11b3c347e06b49124a`. Previous APK preserved under `builds/android/previous-code3/`; physical-device testing pending. |

### 2026-11-10 - Task 5 combatant-state isolation

User reports working host/guest and dedicated ENet lobby connections and Ready/Not
Ready changes; device-specific evidence was not supplied. Source now includes
CombatantState, an injectable per-fighter private-practice loadout and temporary
inventory with separate activation/confirmation sequences. Fighter retains the
existing offline GameSession path when no private state is supplied. Two-fighter
isolation, skills, deathblow modes and save regression tests passed. This does not
start LAN combat: authority, input/snapshot replication and match flow remain
pending. APK remains the earlier 1.6.0/code 4 build and does not include this batch.

### 2026-11-10 - Task 5 simulation ownership and input seam

Added CombatAuthority and shared Fighter.simulate_step. Two registered human
fighters are advanced once per authority tick using bounded, validated input
queues and independent acknowledgments. Held input clears after a 30-tick timeout.
Authority movement/guard/dash, malformed/replayed input, stock isolation, general
combat, skills and deathblow regressions passed. The service is not yet wired to
ENet or match startup; the lobby remains connection/readiness only. Dedicated
render-free extraction and replicated combat remain pending. APK unchanged.

### 2026-11-10 - Task 5 ENet startup barrier

Implemented internal NetworkMatchFlow loading/countdown/running states with
server-created configuration, explicit participant/server readiness, loading
timeouts, reliable start/cancellation and late-join rejection. Separate-process
ENet startup tests passed for both host/guest and dedicated/two-client topologies,
with loader completion simulated by tests. The menu does not start this service;
playable scenes, input transport and snapshots remain pending. Source compatibility
contract is now 1.6.0-lan-startup-2. The existing code-4 APK uses the older contract
and must be rebuilt to connect to current source; no APK rebuild in this batch.

### 2026-11-11 - Connected LAN simulation integration

Added an internal NetworkPracticeWorld with real server-owned human fighters and
snapshot-only client replicas. First snapshot gates scene readiness. Transport
sender identity feeds bounded/rate-limited input packets; authoritative movement,
vitals, basic action/animation state and input acknowledgments replicate at 20 Hz.
World cleanup follows cancellation/leave. Normal menu launch is still disabled:
rendered arena/UI, device input, interpolation, full snapshot state, paired
executions and results remain unfinished. Source contract is 1.6.0-lan-world-3;
the existing APK is unchanged and incompatible with this current source contract.

### 2026-11-11 - Network practice view and input adapter

Added a graphical-only local participant view with camera, floor/lighting, status
bars, circular combat buttons, joystick and desktop input. NetworkInputDriver
retains press/release and discrete edges until acknowledged; the view only sends
network inputs. Driver tests passed. Actual graphical host/guest movement test
passed and screenshot was inspected; off-screen anchors were corrected and
rechecked. Live physical touch and button-to-server integration are not yet
verified. The normal lobby launch remains gated pending remaining combat/UI work;
the APK is unchanged. Detailed remaining limitations are in task5.md Batch 6.

### 2026-11-11 - Live control delivery and authoritative results

Graphical ENet tests now inject screen-touch events into real combat buttons with
the production input driver active. Guard/release, focus-loss release, quick attack
and jump passed. Server elimination now sends reliable final state and an idempotent
result, stops simulation/input, and displays the local outcome without rewards.
Host/guest and dedicated/two-client result tests passed using server-side elimination
fixtures. These tests do not replace full duel/deathblow or physical-phone validation.
Source contract is 1.6.0-lan-results-4; APK unchanged. Lobby launch remains gated.

### 2026-11-11 - Network PvP deathblow authority

Implemented validated deathblow requests, paired staging/locks, 0.9-second single
35%-HP impact, heart loss only on HP depletion, and 2.4-second recovery. Network
posture breaks now have the requested 3-second window and 75% expiry recovery.
Locks and clip phases replicate; final results wait for sequence completion.
Authority tests and ENet remote activation tests passed in both topologies using
server-created posture/HP fixtures. F and a touch button request activation.
Cinematic effects, marker, smoothing and dedicated paired-event messaging remain;
normal lobby launch is still gated. Contract: 1.6.0-lan-deathblow-5; APK unchanged.

### 2026-11-13 - LAN menu launch and deathblow presentation

Private practice now launches from Multiplayer > Practice PvP after both players
mark Ready and the host selects Start practice. Dedicated server rooms start
automatically after both clients are ready. A projected red marker requests
execution through the input driver, and reliable execution-serial impact events
produce deduplicated effects. Both ENet topologies passed impact checks. Graphical
marker activation and menu launch/restoration passed with injected test input.
The current arena is a neutral practice floor. Interpolation, full presentation,
mobile UI refinement and physical-phone acceptance remain pending. Current source
contract is 1.6.0-lan-effects-6. Phone testing requires an updated APK.

### 2026-11-13 - Android code 5 rebuild

Rebuilt version 1.6.0/code 5 with current source and contract 1.6.0-lan-effects-6.
APK size is 130787189 bytes. SHA-256 is
`df7e820d72c68639eecf3d7093cd821018c0dcad761f32ba3f1e38c959612834`.
Verified signatures, matching code-4 certificate, package/version, network permissions
and inclusion of network runtime scripts. Previous artifacts are preserved in
builds/android/previous-code4. Source manifest and build-info were refreshed.
Physical-phone testing is the next validation step.

### 2026-11-13 - Multiplayer validation and core combat parity

Recorded the user's passed Practice PvP test. Added configurable private-room arts
and items, touch equipment controls, replicated stock/cooldowns/buffs/cast and
movement states, opponent-facing red thrust/special kanji and confirmed combat
feedback. Graphical ENet tests passed for held-thrust warning, item/Art usage and
alternate lobby loadouts. The red thrust glyph was visually inspected. Both
network deathblow topologies passed with expanded compressed snapshots. Source
contract is 1.6.0-lan-core-7. The previous code-5 APK predates these changes.

### 2026-11-13 - Client movement smoothing

Added a bounded 100 ms position/facing interpolation buffer and separate client
presentation transforms. Camera and indicators follow displayed positions;
execution, heart changes, large corrections and results reset smoothing. Packet
gaps hold the latest received pose. Buffer tests, graphical controls and marker
execution, plus both ENet deathblow/result topologies passed. Local prediction and
independent movement delivery remain pending. Source contract remains core-7;
no APK rebuild was performed for this batch.

## Android rebuild - 2026-11-13

Rebuilt `builds/android/SekiroMobile.apk`: version **1.6.0**, Android code **6**,
network contract **1.6.0-lan-core-7**, including Batch 10 combat access/warnings
and Batch 11 movement interpolation. Export completed without script/export errors.
Verified v2/v3 signing, matching code-5 certificate, package/version, network
permissions and new motion script inclusion. Previous code-5 artifacts are preserved
in `builds/android/previous-code5`. Physical-phone validation of code 6 is pending.
SHA-256: `c8ed450507e66c4424d843028eff5f82a18d5ef42c0b4a699e094e50d66bd792`.

## Practice presentation parity - 2026-11-15

- [x] Restore network replica walking/guard gait, airborne and landing poses using replicated grounded state, preserving preview behavior offline.
- [x] Replicate playback speed and allow clips to advance between snapshots; correct significant phase drift instead of seeking every snapshot. Apply received vitality loss to the existing hit-reaction pose layer.
- [x] Use saved single-player button positions, touch size/opacity and safe-area bounds in Practice PvP. Add control/equipment icons, named Arts and held-thrust charge ring.
- [x] Place player health/Focus at top right, opponent health top left, posture bars centered, and show heart dots with readable labels and contextual combat messages.
- [x] Follow the opponent with a smoothed duel camera and camera-relative movement.
- [x] Add Menu/Escape with controls help, Resume and Leave. Opening releases held input and hides combat controls; multiplayer simulation continues.
- [x] Verify graphical controls, saved mapping use, menu release/resume, held-thrust warning, marker execution, offline animation continuity and touch layout regressions. Visually inspect updated HUD.

PvP keeps server-authoritative combat, damage-based deathblows and temporary
supplies. No campaign rewards or global pause are introduced. Local prediction,
latency fairness, free-camera mode and full arena scenery remain separate work.
Source compatibility is `1.6.0-lan-presentation-8`; update all peers and dedicated
servers together. Physical-phone validation of this presentation pass is pending.

APK rebuilt and verified: **1.6.0 / code 7**, 124.7 MiB, same signing key as code 6.
Both ENet deathblow/result topologies passed. Prior APK preserved in
`builds/android/previous-code6`. SHA-256: `b26a3f5b15df0332c0c7b409d760fc57ddb5d2cad14cd4f49a47c32bbe83fc5c`.
