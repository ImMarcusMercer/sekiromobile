# Implementation checklist

## Store update — 2026-11-23

- [x] Main-menu Store with bulk supplies, Combat Arts and cosmetic characters.
- [x] Original default; Samurai permanently purchasable for 300 earned credits.
- [x] Profile v1→v2 migration preserves progress/currency and enforces ownership;
  unlock/equip/payment commit atomically, with no charges on failed saves.
- [x] Original/Samurai appearance is replicated per private participant; tested
  with a purchased Samurai owner and an Original guest on real local services.

See [Store rules/evidence](docs/STORE.md). Price is provisional. Trusted online
economy, public internet and Android acceptance remain separate gates. APK unchanged.

Source of truth: `docs/CREATION.md` (primary roadmap), `docs/CORE.md`, and `docs/NETWORKING.md`, together with the user's subsequent requests. Checked means implemented and verified in the prototype, not production-ready or phone-tested. Unchecked items may have partial scaffolding; that is stated explicitly. The build now has **54 playable prototype stages / 9 story-boss prototypes**. Finished authored boss art, dialogue, stage design and four optional Seasonal Hunt bosses remain separate work; the earlier 78-stage roster is superseded. Online/LAN/backend work is deferred until after offline work, per the latest user request.

## Current batch: offline foundations

- [x] Jump: keyboard and circular touch button, grounded jump, air movement, jump animation, landing feedback, no unlimited mid-air jumps.
- [x] Persistent player profile with validated load, atomic writes, backup recovery, and failure-safe mutations.
- [x] Five playable normal campaign stages with visible objectives, increasing AI difficulty, stage selection, sequential unlocks, and saved clears.
- [x] Campaign win/lose results with Retry, Next, and Main Menu; repeated clears must not duplicate first-clear rewards.
- [x] First original boss prototype at stage 6, and a playable unlocked Reflection rematch after its campaign defeat.
- [x] Guaranteed first-clear credits and random 1–3 skill points; prototype rewards must be documented as provisional.
- [x] Vitality Flask stock/purchase and interruptible healing with consumption only on successful activation.
- [x] Actual inventory persists across heart loss, retries, stage changes, and restarts; failed saves never grant free healing.
- [x] Separate free, temporary practice/reflection supplies, reset per attempt rather than per heart.
- [x] Guard recovery after 0.5 seconds at 150%; no recovery during hit reactions, healing, or stagger.
- [x] Automated gameplay/persistence checks, graphical checks, and a running build after this batch.

## Existing implemented prototype

- [x] Main menu at startup; posed player and imported katana, left-side choices, keyboard/touch navigation.
- [x] Single Player campaign/training/offline duels, real Options, Quit, and pause/menu navigation. The temporary Test shortcut has been removed from the public menu.
- [x] Multiplayer menu entries for Practice PvP, Classic, and Ranked; online functionality is not implemented.
- [x] Five editable procedural arenas and a close follow camera with camera-relative controls and saved distance.
- [x] Visible joystick, circular action buttons, simultaneous touch input, and focus-loss cleanup.
- [x] Vitality/posture/focus bars, remaining-life markers, centered posture bars, compact status HUD.
- [x] Light/reverse slashes, movement-selected advance/retreat/spin, held thrust, buffered combos, guard and deflect.
- [x] Directional dash, neutral forward dash, timed Mikiri counter, cooldown and short evasion window.
- [x] Shared attack/damage rules, correlated HP/posture damage rolls, base 1,000 HP / 800 posture / 3 hearts.
- [x] 180 ms deflect window and baseline block/deflect posture multipliers.
- [x] HP-dependent posture recovery, temporary full-posture stagger, and HP-based heart loss.
- [x] Attack/block/deflect/hit/stagger/Mikiri animations and automatic final-heart deathblow with cinematic camera.
- [x] Red danger kanji and sound for enemy thrust/spin windups, with counter/interruption cleanup.
- [x] Imported katana, Kenney clash/sweep/dust effects, 22 extracted combat effects and three converted music tracks; Sound / Enable Sound defaults ON.
- [x] Boss-memory roster/unlock persistence and rewardless mode policies; All nine story bosses have playable prototype rematches.

## Combat and items remaining

- [x] Posture-break deathblow opportunity: attack/F within 2.8m during the enemy's three-second kneeling window. A red circle with a shrinking timer ring and a slightly tilted, offset camera emphasize the target. One heart is removed at cinematic impact; survivors stand and resume combat. If unused, the window expires to 75% posture (25% recovered). Player posture stagger remains 1.8s.
- [x] Enemy rhythm reserves 10% for openings and splits active time 55/45 between defense and attacks; 11/20 incoming defensive reads deflect. Creatures retain evasive defensive movement. Training bots retain their lesson behavior.
- [x] Boss-specific circling, retreat, bridge pacing, slow heavy pressure and closing steps instead of stationary defense.
- [x] Held block receives 35% of the previous block posture intake; timed-deflect posture intake is unchanged.
- [x] Connected kanji-category hits lock movement, jumping and dash for 0.3s on either fighter; dodges and deflects avoid this lock. Ordinary strikes still cannot interrupt committed enemy special attacks.
- [x] Player charged thrust lunges at the existing dash speed plus 150% (2.5x / 28.75 units per second) for a 0.22s burst. Collision and a target-spacing clamp stop the lunge from passing through opponents.
- [x] Humanoid models enlarged 15%; supplied CC0 Universal Base Characters male/female bodies, skeletons, textures and hairstyles replace procedural humanoids. Existing combat/menu poses drive the imported rigs. Katana, separate scabbard and particle effects retained. Creature models remain procedural.
- [x] Create initial separate skinned male/female shinobi outfit scenes and meshes, fitted to the base skeletons.
- [ ] Refine fabric textures, cloth folds, extreme-pose fit, hems, boss outfits and cloth simulation.
- [x] Deathblow presentation uses a kneeling victim, reaching/grabbing arm, forward braced cut, leg/foot poses, timed blade impact, withdrawal/collapse and a closer rolling camera; all root/leg poses reset for survivors.
- [x] Deathblow pose recovery: stop the corpse animation, reset the visual root immediately, and keep idle root tracks upright after a surviving heart loss or practice reset.
- [x] Enemy kanji attacks add a 0.3-second preparation phase (reduced by 0.4s): distinct ready pose established in 0.12s and held, no walking during setup, committed starting direction, and synchronized attack animation/impact. Covers thrust, spin, sweep, grab and Piercing Gale; player attack timing is preserved.
- [x] Enemy kanji attacks resist ordinary hit interruptions and voluntary dash/jump cancellation throughout setup, strike and recovery. HP/posture damage still applies; Mikiri, posture breaks and heart loss still stop attacks.
- [x] Dedicated capsule hurt volumes and directional box / circular attack volumes, vertical overlap, narrow thrusts, low sweeps, and wall obstruction checks.
- [x] Aerial slash, sweep avoidance, one jump counter per enemy sweep, unblockable sweeps/grabs, counter hints and danger kanji. Elite/Warden AI uses sweeps and grabs.
- [x] Explicit combat-state journal, RNG seed and ordered event logs (256-entry ring), input sequence/tick validation, duplicate rejection, existing attack buffers and impact-only dash cancellation.
- [ ] Full replay/rollback integration and combat-state/cancel tuning under real network delay and device frame times.
- [x] Three configurable Combat Art slots, Focus costs, per-Art cooldowns, acquisition and persistent equipment/loadouts.
- [x] Five original prototype Arts: Whirlwind Cut, Piercing Gale, Iron Descent, Flowing Edge and Ash Reversal; shared local resource/equipment/state validation.
- [x] Steadfast Charm, Crimson Sugar, Blood Oath Sugar, interruptible casts, expiry, mutually exclusive sugar buffs, acquisition, stock/cooldown/buff UI.
- [x] Two separate usable-item equip slots (provisional count), E/Q and circular touch controls.
- [x] Local mode-policy implementation: ranked usable count is min(owned, remaining cap); private/Test/Reflection have equal temporary supplies independent of owned stock. Heart loss never refills stock or caps.
- [x] Local item idempotence: nonce/sequence receipt and stock consumption saved atomically; duplicate/stale activation rejected; trusted local reconnect snapshots merge durable counts and cannot roll uses backward.
- [ ] Trusted server-owned stock, authenticated online activation acknowledgments and full fighter-state reconnect recovery. Local saves/snapshots are not secure online authority.
- [x] Offline stat upgrades, persistent XP/player level, and base-stat normalization in PvP/Test/Reflection; numerical scaling remains provisional.
- [x] Skill-point stat training, credit item/Art store, optional rarer first-clear Art drops, and gameplay acquisition without paid competitive advantage.
- [ ] Balance recovery, combo cancels, stagger, heart resets, item caps, cast interruption, rounding and normalized PvP on physical devices.
- [ ] Replace imported commercial-game assets/audio with original release assets (the user requested them for this local prototype).

## Campaign and bosses remaining

- [x] 54 sequential, saved prototype stages: 45 normal stages and nine boss stages, with first-clear rewards and no repeat farming.
- [x] Five playable collision layouts: Ember Rooftop, Windswept Reed Field, Celestial Court, Ravine Bridge and Echo Monastery.
- [x] Falling below a platform returns fighters to safe ground with a provisional 10% vitality / 80 posture penalty instead of leaving the match stuck in an endless fall.
- [x] Lantern-seal objectives: touch three visible lanterns in order before fighting the protected keeper.
- [x] Mountain Hound / Watch Rooster procedural creature models, bite/peck attacks and shorter hurt capsules; Violet Shadow opponents with different AI and clothing.
- [x] Later normal stages use two/three sequential opponents; player vitality, hearts, Focus, buffs and owned supplies carry through, with rewards only after the last opponent.
- [x] Gate Warden / stage 6: mobile heavy/thrust/grab/sweep gameplay prototype and final-heart pressure phase.
- [x] Storm Heir / stage 12: sword/thrust pressure, deflectable or dodgeable wind projectiles and phase change.
- [x] Hall of Echoes / stage 18: lantern pursuit/seal objective followed by an illusion-keeper duel.
- [x] Marsh Colossus / stage 24: larger silhouette/hurt capsule, heavy/grab pattern and pressure phase.
- [x] Mist Sentinel / stage 30: sweep and guard discipline prototype.
- [x] Dusk Father / stage 36: heavy/thrust and healing-pressure prototype.
- [x] Bridge Guardian / stage 42: narrow bridge, alternating sweeps and thrusts.
- [x] Sky Dragon / stage 48: environmental lightning circles avoided by movement/jumping; humanoid proxy artwork, not finished dragon art.
- [x] The Last Oath / stage 54: mixed attack-pattern final duel with a last-heart pressure phase and campaign ending text.
- [x] Original chapter names, short clear-text lore and visible objectives for the prototype campaign.
- [ ] Fully authored level design, richer narrative/dialogue, boss-specific skeletal models/animations, mounted Warden/dragon artwork and polished multi-phase transitions. The playable prototypes do not complete these art/design requirements.
- [ ] Device-tested difficulty scaling and encounter balance across all chapters.

## Boss Memories and optional events

- [x] All nine defeated story bosses permanently unlock playable offline Reflection rematches; scene/unlock checks and save repair are retained.
- [x] Reflection, Trials and Guided Training grant no XP, credits, skills, loot or ranked results and never spend owned inventory.
- [x] Trials of the Fallen: select two or more unlocked bosses in listed order; carry vitality, hearts, Focus, buffs, cooldowns and remaining temporary items between bosses. Retry/defeat restarts from the first boss with fresh temporary supplies.
- [x] Durable non-economic records: best clear time and most perfect deflects for each Reflection and ordered Trial roster.
- [x] Four permanent optional challenge prototypes: Veil Dancer, sequential Twin Beasts, Memory of the Father, Ash Demon. Finished bespoke art remains pending.
- [ ] Rotating Seasonal Hunts, event rewards/inventory policy and returning schedules. These require decisions and/or online scheduling and are deferred.
- [x] Permanent optional-boss Reflection unlocks and outfit color rewards after optional challenge victories.
- [ ] Server-validated event scheduling; never treat the device clock as secure authority.

## Authoritative LAN multiplayer

- [ ] `NetworkManager.gd`, `PhoneHostLAN.gd`, `DedicatedServerLAN.gd`, shared `CombatAuthority.gd` and shared protocol.
- [ ] Option B: headless laptop server with two clients; server is not a combatant.
- [ ] Option A: phone-hosted Host/Join, two phones on the same Wi-Fi without internet or a laptop.
- [ ] ENet/UDP port 7777 (configurable), two-combatant limit, clear errors and disconnect handling.
- [ ] Map each peer to one fighter; reject commands targeting another fighter or unauthorized actions.
- [ ] Clients submit inputs, not trusted damage, inventory, health or victory results.
- [ ] Server validation of timing, deflects, hit geometry, cooldowns, focus, arts, inventory and item activation.
- [ ] Authoritative movement/combat/animation snapshots; unreliable replaceable state, reliable critical events.
- [ ] Sequence numbers/timestamps, duplicate rejection, interpolation, prediction/reconciliation and bounded lag handling.
- [ ] Reconnection, abandonment rules, reliable result/inventory acknowledgments and server-side mode policies.
- [ ] Private PvP: no progression rewards/ranked results, no actual inventory changes, equal temporary allowances.
- [ ] Initial 30 Hz authoritative simulation and 15?20 Hz snapshots, configurable and measured separately from rendering FPS.
- [ ] Network diagnostics and reproducible latency/jitter/loss/disconnect tests; compare phone-hosted vs laptop-hosted performance.
- [ ] Two real Android devices tested on LAN, including deflect fairness, frame times and thermal impact.

## Online backend and public PvP

- [ ] Nakama + PostgreSQL accounts, authentication, persistent progression/inventory and local Docker setup.
- [ ] Trusted allocation/join tickets between backend and Godot dedicated combat servers.
- [ ] Ranked exact-player-level matchmaking; never widen levels automatically.
- [ ] Authoritative online results and durable rewards; ranked wins grant 5 skill points, private wins grant none.
- [ ] Classic unranked online PvP (user request); explicitly define economy/inventory policy before rewards.
- [ ] Abuse/replay protection, save-failure handling, disconnect outcomes and exploit testing.
- [ ] Linux VPS deployment, secure networking, logs/monitoring, backups and service operations.
- [ ] WAN latency, packet loss, reconnect and Android testing.

## Options, presentation and release validation

- [x] Saved Options: SFX volume/mute, camera distance, reduced warning motion/shake, high-contrast bars, hint visibility, focus-loss pause and keyboard remapping with duplicate-key swaps.
- [x] Esc/Start/touch pause freezes combat, effects, timers and cinematics; Resume, Controls, Options, Restart and Main Menu. Nine guided playable training lessons use only temporary supplies.
- [x] Gamepad stick/button input and keyboard remapping are implemented and checked with synthetic input; physical controller/Android testing remains pending.
- [ ] Skeletal animation, authored character art, textures, VFX/audio, cosmetics and narrative polish.
- [x] Reed-field decoration uses three MultiMesh batches instead of individual tuft draw nodes.
- [ ] LOD/material optimization and physical low/mid-range-phone profiling; no FPS claim is made.
- [x] Android SDK, compatible JDK 23, Godot 4.7.2 export templates, presets and reproducible signed test APK builds.
- [ ] Physical-device touch, orientation, resolution, FPS/1% lows, timing, memory and thermal tests.
- [ ] Airplane-mode campaign, progress survival across force-close/reopen, and offline boss-replay acceptance.
- [ ] Lab acceptance: five levels, goals, results/retry/next/menu, save/unlock persistence, Android controls, two-phone LAN Host/Join.
- [ ] Release licensing/content review, packaging and distribution after gameplay/backend/device validation.

## Decisions preserved

- Latest user changes override older defaults: quick light attacks, heavy at 1.08× speed, charged-thrust lunge, directional dash/Mikiri, 1.8s player stagger and a 3s enemy deathblow window. Enemy window expiry restores 25% of maximum posture, leaving 75% filled.
- Prototype campaign reward amounts, supply prices and temporary practice allowances are explicitly provisional, not approved final balance.
- Campaign/ranked stock must never refill automatically at a heart loss, restart, stage change, or mode change.
- Boss replay and private-room supplies are a separate temporary allowance; optional-boss events never block the main campaign.
- Unavailable online modes, unauthored bosses and untested Android performance must not be labeled complete.

## Current implementation notes and verification

The latest offline batch expands the first block into all 54 playable prototype encounters and nine story-boss prototypes. Five procedural collision layouts, creature opponents, ordered-lantern objectives, multi-opponent stages, boss ranged/environmental mechanics and last-heart pressure phases add variety. Finished authored levels, mounted/dragon art, skeletal animation and polished narrative remain unchecked; generated encounter content is not claimed as finished bespoke artwork.

Controls: **Space / JUMP** jumps; **Shift / DASH** dashes; **left mouse** attacks (hold for thrust); **right mouse** guards/deflects. J/L remain alternate attack/guard keys. **E/Q** use the two equipped items; **1/2/3** use equipped Combat Arts; **F** executes a staggered enemy in range. K is heavy attack. Jump uses a 0.18-second input buffer, 0.08-second coyote window, 7.4 initial upward speed and the existing gravity. The drink takes 1.2 seconds and restores a rolled 180?220 HP only after successful stock consumption. A hit interrupts it without spending a flask.

Provisional economy: stage first-clear credits are 20/25/30/35/40/60, skill rewards are 1?3, and one flask costs 10 credits. Repeat clears do not grant more first-clear rewards. Test and Reflection receive two free temporary flasks per attempt; heart loss does not refill them. Offline duels and campaign use owned persistent stock. These defaults are configurable prototypes; ranked server-backed inventory and final balancing remain pending.

Storage: `user://player_profile.json` stores stage clears, credits, skill points and owned flasks using temp-file replacement and a validated backup. `user://boss_memories.cfg` retains permanent boss unlocks. Save errors do not grant rewards/healing; the results screen can retry saving. No ranked authority is claimed for these local saves.

Verified checks:
- `tests/progress_save_smoke.gd`: sequential unlocks, reward idempotence, stock, atomic saves, failure rollback, backup/corruption handling.
- `tests/jump_heal_smoke.gd`: real keyboard/touch jumping and landing, no mid-air double jump, heal interruption, temporary/persistent inventory, save failure and guard recovery timing.
- `tests/campaign_smoke.gd`: six configured encounters, actual victory/result flow, boss unlock and playable rewardless Reflection.
- `tests/menu_smoke.gd`: startup, menu branches, arena selection and navigation.
- Existing attack, combat, audio, deathblow and peril-indicator regression checks.
- Graphical inspection of campaign selection, jump, healing/controls and the results overlay in Godot 4.7.2 on Windows. Android hardware and networking remain untested.

## Combat / items batch details

Go to **Single Player > Campaign > Supplies / Combat Arts / Loadout > Equipment / Training**. Buy all four consumables or learn Arts with credits, equip three Arts and two items, train vitality/posture with skill points, and save/use three equipment sets. Equipment is snapshotted when an attempt starts. The starter Art is Whirlwind Cut; Test fills empty Art slots with free sample Arts while preserving equipped choices. Hover an Art button for its Focus cost and description; gray means insufficient Focus, and its ring shows cooldown. Deflects, Mikiri and connected attacks build Focus. Test and Reflection use temporary supplies; they grant no progression.

Original prototype roster (the docs specify the system but no named Arts):

| Art | Focus | Cooldown | Behavior |
| --- | --- | --- | --- |
| Whirlwind Cut | 25 | 5s | Wide circular slash |
| Piercing Gale | 35 | 7s | Long thrust; deflectable and Mikiri-counterable |
| Iron Descent | 40 | 9s | Overhead strike, high posture damage |
| Flowing Edge | 30 | 6s | Two alternating hits; interruption cancels the second |
| Ash Reversal | 30 | 8s | 0.45s deflect stance; successful deflect answers with a cut |

The item table in CORE/CREATION is implemented: Charm removes 120-160 posture; Crimson grants +15% vitality/+10% posture damage for 12s; Blood Oath reduces maximum vitality by 35% and grants +25% vitality/posture damage for 10s. Sugars replace each other. Expiry restores the maximum without granting free healing; heart loss clears buffs. Flask cast is 1.2s; other casts are 0.8s; confirmed use starts a 3s shared item cooldown. Interrupted casts consume nothing. Stagger prevents using items. Costs: Flask 10, Charm 12, Crimson 18, Oath 20 credits; Art prices 60-100 credits. Ranked caps and temporary allowances are provisionally two per item per attempt. These are implemented local rules, not an online service.

First-clear XP: 25 normal / 100 boss; level = 1 + floor(XP / 100). One skill point buys +25 maximum vitality or +20 maximum posture, up to ten steps each, in single player only. Repeat clears grant no XP or Art drops. Optional drops use a deterministic first-clear roll with lower frequency than guaranteed skill points; reward retries do not reroll an already committed clear. Existing version-1 saves migrate by adding missing fields while preserving inventory, currency and clears. No retroactive rewards are created. Art costs/scaling/drop rates remain provisional.

`tests/special_skills_smoke.gd` covers input remapping and mouse/UI ownership, old-save migration, purchases/equipment/loadouts/upgrades, duplicate/stale commands and item activations, ranked cap and stale-snapshot recovery, hurt volumes/aerial/sweeps/grabs/jump counters, all five Arts, interrupted casts, sugar replacement/expiry/damage, posture-heart finishers and equipment UI. Existing combat/campaign/audio tests remain regression checks. Graphical captures exercise equipment and the updated arena HUD on Windows. Android/network authority and release asset replacement remain unchecked.

Next implementation order: offline playtesting and balance; authored level/boss art, animation and narrative; Android export and physical-device offline validation. LAN, online accounts/matchmaking, backend inventory, ranked and server-scheduled events are deferred until later.

Pose/windup regression checks: `tests/deathblow_smoke.gd` verifies surviving victims stay upright across subsequent animation frames and after reset; `tests/peril_windup_smoke.gd` verifies the additional 0.3s for all five enemy kanji attacks, held ready poses, movement/facing commitment, repeated-hit resistance through recovery, damage and posture/heart-loss outcomes, and unchanged ordinary/player timings. Mikiri remains covered by attack/dash checks.


## Latest offline batch / how to use

- **Single Player > Campaign:** 54 stages / nine chapters. Continue resumes the next unlocked encounter. Existing saves keep their clears and continue to stage 7 after the Warden. Later chapters have hounds, roosters, shadows, lantern seals and reinforcements. New stage prices/rewards are provisional; first-clear XP remains 25 normal / 100 boss.
- **Single Player > Guided Training:** movement, jump, slash, deflect, Mikiri, sweep jump counter, Combat Art, flask and posture deathblow. Training cannot kill the player/bot through normal HP damage and never spends actual stock or awards progression.
- **Single Player > Offline Duels:** five arenas. **Esc**, controller **Start**, or **PAUSE** opens a real pause overlay. Main Menu is also directly available in the HUD.
- **Reflection Of Strength > Trials / Personal Records:** select at least two defeated bosses, then fight them in listed order with carried resources. Temporary supplies are one pool for the entire run, not refilled per boss/heart. Restarting a failed/completed trial begins at boss one. Individual Reflection retry always starts a fresh attempt.
- **Options:** settings persist in `user://preferences.cfg`. Capture a new keyboard key by selecting its binding; duplicate keys swap and Esc cancels capture. R/T/Esc remain reserved. LMB/RMB remain attack/deflect. Live keyboard hints reflect saved bindings. Reduced motion affects warning motion and impact shake. Gamepad uses left stick, A jump, B dash, X attack, Y heavy, LB guard, D-pad left/up/right Arts, down item 1, right-stick click item 2, Start pause.
- **Records:** `user://offline_records.json` saves best clear time and maximum perfect-deflect count separately from the economic profile. Clear times exclude pauses and deathblow cinematics. A record save never awards currency or changes inventory.

Verification: `tests/offline_features_smoke.gd` uses isolated profile, memory, settings and record files. It exercises all 54 sequential stage configurations/rewards, nine unlocks, both new layouts, creature models, three-lantern seals, boss phases, actual wind-bolt deflection/lightning avoidance, real multi-opponent victories, all nine training steps, real pause/input remapping/controller events, saved settings/records, two-boss trial victories/carryover/retry and rewardless Reflection. It passed headless and graphical runs in Godot 4.7.2 on Windows. `tests/offline_visual_smoke.gd` captures new encounters, pause/help, trials and campaign menus without changing saves. Existing combat/audio/item/persistence regression checks are retained. Phone performance, physical gamepads, airplane-mode APK testing and all online systems remain unverified or deferred.

Latest rhythm/presentation verification: `tests/rhythm_presentation_smoke.gd` measures the defensive ratio, checks distinct boss movement vectors, seeded 35% block damage, special-hit movement locks and counter exceptions, charged-thrust speed/distance, enlarged rigged base models, kneeling and exact three-second window expiry, red marker/camera roll, finisher/reset poses, actual nonzero music-bus audio and the saved Sound toggle. It passes headless and graphical runs. `assets/sounds/music/sources.json` records the copied-bank stream IDs, durations and converted-file hashes; raw FSB banks are never passed to Godot's music player.


## Universal base character integration

- [x] Extract Godot glTF base models, textures, hairstyles and CC0 license from the supplied archive; record source hashes and repair three broken image URI aliases.
- [x] Reusable male/female base scenes and a skeleton pose bridge for existing movement, combat, healing, kneeling, deathblow and menu controls.
- [x] Preserve the imported katana/PBR maps, scabbard and Kenney particle effects; mount equipment on the imported skeleton.
- [x] Keep bodies independent of clothing, with a dedicated clothing mount and separate outfit scenes, meshes, skins and authoring instructions.
- [ ] Author separate outfits and boss-specific visual identities; replace the procedural pose bridge with polished authored animation clips where needed.

The source pack contains no animation clips. This integration deforms the supplied
skeletons using the existing game's animation controls; it does not claim finished
bespoke character animation. Runtime source and outfit notes are in
`assets/characters/universal_base/README.md` and `assets/characters/clothing/README.md`.


Character integration verification: `tests/base_character_smoke.gd` passed both
headless and graphical runs in Godot 4.7.2, with captured male/female, combat,
kneeling and menu poses. Attack/dash/Mikiri/particles, deathblow/reset and the full
offline feature suite passed headless regression runs. The rhythm/presentation
suite passed graphically, including real music output; its headless audio capture
returned silence in this environment and is not counted as a passing audio check.


## Deathblow input and movement polish

- [x] Execute a posture deathblow from the posture-breaking attack's recovery once its hit has landed. Buffer a deliberate finisher press for up to 0.45s during short player recovery; preserve reach, line of sight, stagger and enemy window checks.
- [x] Activate deathblow by pressing the enemy's red marker with mouse or touch. The bright outer ring indicates clear path/in-range availability; the tooltip explains when to move closer. Attack and F remain valid inputs.
- [x] Remove the heavy attack touch button; primary combat buttons are Attack and Deflect. Heavy keyboard/controller actions remain available.
- [x] Two-handed face-height held guard with a blade across the face, bent knees, wider staggered feet and guarded walking.
- [x] Cyclic walking with foot lifts, contact/return phases, hips and torso weight shifts and free-arm swing; movement direction controls the foot travel for strafing/backward movement.
- [x] Dash anticipation, lowered torso, extended leading/trailing legs and recovery; smooth skeletal joint transitions without changing gameplay hit timing or dash speed.

Validation: `tests/deathblow_input_smoke.gd` covers real marker touch/mouse input,
posture-hit recovery, short input buffering/expiry, blocked paths, range, stagger,
expired windows and the new button labels. Expanded `tests/base_character_smoke.gd`
checks lifted walking feet, two-handed forward guard and dash leg extension in
addition to capturing poses. Attack/dash/Mikiri, deathblow reset and graphical
rhythm/presentation checks remain regression coverage.


## Level combat, AI rebalance and reference guard

- [x] Audit all 54 stages with live AI simulation and actual weapon hits after objective completion, including both creature sizes and boss bodies.
- [x] Fix the short-range approach mismatch: enemies approach within their selected attack's reach instead of stopping at 1.9/2.1m outside a 1.65m grab.
- [x] Steer AI around collision props and away from unsupported ground/arena edges using the real physics world.
- [x] 55% timed deflect response schedule (11/20 reads, without repeated rerolls). Reserve 10% of a cycle for a vulnerable pause and split remaining active time 55% defense / 45% attack. The three requested percentages overlap; 55/45 applies to the non-opening portion.
- [x] Stage 9 and other Lantern Seal stages visibly show their intentional protected keeper state: gold ward, SEALED label, numbered TOUCH target and objective feedback on blocked weapon hits. All three lanterns release the keeper's AI and damage protection.
- [x] Reference-based high guard: both hands beside the face, blade across the face, raised elbows, torso twist, lowered hips and wider staggered feet; walking keeps the guard.

Verification: `tests/ai_rhythm_smoke.gd` measures the phase ratios and 11/20 deflect
reads, reproduces the old short-range grab stall and verifies pursuit around a
real collision pillar. `tests/level_combat_smoke.gd` simulates all 54 stage enemies,
checks sealed-hit feedback and release, and confirms real heavy hits damage each
opponent. Graphical captures inspect stage 9's ward/prompts and front/back guard
poses. The full offline feature suite and graphical rhythm/presentation regression
checks passed. These changes preserve the lantern objective rather than removing
its intentional protection mechanic.


## Mode-specific deathblows, mobile opponents and menu portrait

- [x] Single-player posture deathblow immediately removes one heart at activation. Impact only plays effects; duplicate impact updates cannot remove another heart. The existing paired animation and surviving-heart recovery remain.
- [x] PvP posture deathblow applies vitality damage at impact, rather than an automatic heart. Provisional value: 35% of the victim's current maximum vitality. A surviving victim keeps reduced HP and existing buffs; only normal HP depletion takes a heart. The match mode is snapshotted at activation.
- [x] Cover local PvP rule branches for Practice, Classic, Ranked and private-room modes. This does not implement multiplayer transport or server authority; those remain deferred.
- [x] Give regular enemies lateral orbits, periodic direction reversals, retreat steps against incoming attacks and style-specific spacing. Bosses vary spacing and more orbit directions. Obstacle/edge steering and the 55/45 active rhythm / 10% opening windows remain.
- [x] Preserve planned AI attack timing while circling: AI light attacks no longer silently become longer movement-selected spinning attacks. Player movement-selected attack variations remain.
- [x] Improve main menu character presentation: close three-quarter portrait, shoulder-held katana, face light, fine circular frame, lower fade and caption, head turn, breathing and subtle pointer parallax; Reduced Motion suppresses the new motion.

Validation: `tests/deathblow_modes_smoke.gd` checks immediate single-player hearts,
idempotent impact, all local PvP mode branches, preserved damaged HP/buffs, mode
snapshot and lethal vitality depletion. Expanded `tests/ai_rhythm_smoke.gd` verifies
regular-enemy direction reversals and actual lateral displacement while retaining
phase ratios, deflect reads, short-range approach and obstacle pursuit. Menu
navigation, graphical character/menu captures, existing deathblow and Combat Arts
regressions cover the changed integration paths. PvP damage balance is provisional.

## Posture break correction

- [x] Full or exceeded posture clamps at the cap and causes stagger only, including posture restored or applied outside the direct-hit path. Hearts remain unchanged until explicit deathblow confirmation or normal HP depletion.
- [x] Clear stale buffered finisher inputs on a new enemy stagger; a fresh press is required for the new opportunity.
- [x] Verify exact/overflow posture, direct and guarded posture damage, player/enemy behavior in offline/PvP rule modes, window expiry and explicit finisher activation in tests/posture_stagger_smoke.gd. Existing deathblow input and mode checks remain regression coverage.



## Attack variety and player-facing UI cleanup

- [x] Replace short special/basic loops with ten-beat humanoid phrases: at least five ordinary variations per style, specials capped at 20% for bosses / 10% for other experienced humanoids / none for novices, with at least three ordinary attacks between warnings.
- [x] Add ordinary cross, rising and overhead cuts with different poses, startup, damage and widths; add an interruptible two-cut sequence with two separately defended/damaged impacts. Creature-specific attacks remain intact.
- [x] Preserve the 55/45 defense/attack rhythm, 10% openings, movement and existing kanji commitment/counter mechanics.
- [x] Remove the public Test shortcut, prototype/version footer, dev window-title wording and Reset/Arena HUD buttons. Keep player retries in Pause and internal automated-test entry points.
- [x] Original SVG navigation, supply, Art and action icons; matching icons in equipment lists and touch controls, fitted labels, and hidden empty combat slots that do not intercept touches.
- [x] Add menu breadcrumbs and make Esc return to the related parent page; retain text labels, focus navigation and item descriptions alongside icons.

Verification: `tests/attack_variety_smoke.gd` audits 100 planned attacks for each of
15 humanoid styles and checks four actual ordinary attacks, both two-cut impacts
and interruption. Expanded menu checks cover icons, equipment-choice icons,
breadcrumbs and parent navigation. Graphical captures inspect the main menu,
supplies, equipment, HUD and new attack poses. AI rhythm, Combat Arts and all
54-stage combat checks pass with the revised roster. Developer-facing documentation
and test harnesses retain technical terms intentionally; these are not UI copy.


## Combat presentation, first clothing assets and camera controls

- [x] Larger red blood spray on player/enemy vitality hits and finishers; larger/brighter clash sparks and flashes, with timed cleanup.
- [x] Floating damage/result notices: adverse player feedback below the character in red; inflicted damage and successful responses above the opponent. Enemy deflects/blocks are labeled as player attack outcomes.
- [x] Distinct always-red grab/sweep/thrust/shock kanji, plus generic peril; expand the bundled font with all five glyphs and retain its license.
- [x] Bright white weapon glint shortly before a kanji strike; lightning hazard also has a weapon cue.
- [x] Smooth 0.42s kneeling for both fighters and a dedicated 0.38s stand-up recovery after stagger expiry, preserving the existing stagger/window durations.
- [x] Dedicated Whirlwind, Gale, Descent, Flow and Reversal animation clips, including a separate Flow return cut; keep actual impact timing, costs and counters.
- [x] First Wolf-inspired default shinobi outfit as separate male/female scene, mesh and skin files, with coat/sleeves, scarf, sash, trousers, wraps, boots, split tails and a head-mounted topknot. Enemy coat colors vary; bodies remain separate.
- [x] Touch/Tab/controller-RB lock toggle; free orbit via middle-mouse drag, right-side touch drag and right stick, movement-facing when unlocked, higher locked framing, collision checks and old binding migration.
- [ ] Further sculpted cloth detail, fabric texture work, extreme-pose garment fit, physics cloth and distinct boss outfits.

`tests/combat_presentation_smoke.gd` checks real camera inputs, notification placement
and color, blood/clash counts, bundled glyph coverage, glints, gradual kneel/rise,
all five Art clips and separate skinned clothing. Graphical captures inspect the
result. Existing posture-only, deathblow input/mode, Art, peril windup and menu
checks protect gameplay behavior. Physical controllers and Android performance
remain unverified; the first outfit is an initial fitted asset set.


Final presentation regression: the full offline feature suite, all 54 live stage
combat checks (graphical), posture-only/explicit-deathblow rules, dedicated Art
checks, peril timing, menu navigation and the new camera/presentation check pass.
The stage audit explicitly synchronizes its disabled player capsule after test
teleports. Held block and enemy AI wait for the stand-up clip rather than cutting
it off; deliberate player actions remain responsive. Old binding migration is
checked with customized Jump/Dash keys and a collision on the new lock key.


## Showcase, sweep counters and front-end flow

- [x] Over-the-shoulder main-menu player pose, head turn and shoulder-held katana based on the reference; distinct enemy/creature showcases for selected stages.
- [x] Campaign Continue and stage buttons open an opponent preview plus an explicit match confirmation; cancel does not launch or spend resources, and Back restores the player.
- [x] Top-right menu profile panel for level/XP, credits and skill points, with circular XP progress. Hide in settings; show an empty Unranked badge on the unavailable ranked page rather than inventing rank data.
- [x] Remove persistent combat control text; first-match/session Controls card has a saved Do not show again checkbox that closes it immediately. Controls remains accessible in settings/pause.
- [x] Categorized Sound, Controls, Button Mapping, Camera and Accessibility settings; Controls shows button functions and saved bindings, while Camera owns distance, sensitivity, inversion and reduced motion.
- [x] Touch/mouse button-layout editor with normalized saved positions, live application, reset/cancel, screen bounds and focus-loss drag cleanup; joystick and all combat/menu/pause controls move, status bars remain fixed.
- [x] Restyled pause card with stage/opponent context, icons, Controls, categorized Options, mapping shortcut, hierarchical Escape navigation and restart/leave confirmation.
- [x] Enemy sweep setup extended to 1.27s (0.55s extra windup versus 0.3s for other perils); white cue at 0.38s before strike, 0.28s second-jump buffering, lower airborne threshold and 3.4m counter reach.
- [x] Successful sweep jump counters interrupt the sweep so it cannot hit after the counter. Ordinary hits retain the prior uninterruptible-special behavior.

`tests/front_end_smoke.gd` checks showcase replacement/restoration, stage confirm/
cancel, profile visibility, settings categories, saved tutorial dismissal, pause
navigation and real touch layout dragging/save/reload/cancel without moving health
bars. Graphical captures inspect each screen. `tests/sweep_counter_smoke.gd`
physically simulates early double presses, a 3.2m counter, canceled sweep damage and
single-jump evasion at the white cue. Menu, jump/heal, peril and offline regressions
are retained; saved profile data and existing custom key bindings are preserved.


## Movement and animation enhancement pass

Tracked in `task.mb`, with a Markdown copy in `task.md`.

- [x] Speed/distance-driven directional gait with world-space ground contact, foot roll, smoother acceleration/stops and asymmetric airborne poses.
- [x] Pelvis/chest counterrotation, stabilized head, overhead shoulder articulation, finger grip and two-handed guard recoil.
- [x] Supporting footwork and weight transfer for ordinary attacks, perilous moves and all five combat Arts; improved dash push-off/transit/braking without changing counter timings.
- [x] Smoother coat/sleeves, cloth normal detail, denser folded tails, separate skinned under-robes and modular lapels/wraps/shoulder layers/cords/pouches/sash pieces for both body variants.
- [x] Refined textured katana PBR finish, curved detailed lacquer scabbard with fittings/sageo, reflection lighting, character shadows and 2x MSAA.
- [x] Continuous fading white blade trails for special/kanji moves and reversal, white lightning impact streaks and brighter layered clash sparks/embers with bounded lifetime.
- [x] Graphical motion/assets/effects verification and existing combat/UI regressions, including all 54 stages' approach/attack/hit behavior.

`tests/movement_enhancement_smoke.gd` adds directional contact/stop checks, finite
skeletal poses, nine offensive special trails plus defensive reversal, supporting
Art footwork, asset detail and effect cleanup checks. Base-model, AI rhythm,
attack variety, sweep, peril windup, deathblow, special skills, presentation and
front-end checks pass. The new motion remains procedural on the supplied rig;
Android hardware performance has not yet been measured.


## Special impact tuning and showcase refinement

- [x] Landed thrust/charged/gale attacks: +15% posture damage and collision-aware decaying knockback (0.20s, initial speed 7.5); no bonus/knockback on deflect, Mikiri or dodge.
- [x] Undodged sweep hits: 0.20s hit stagger and input lock, independent of the full-posture deathblow window. Preserve sweep jump counters and special armor.
- [x] Reset forced dash/lunge velocity at expiry to retain the intended travel distance.
- [x] Reference-inspired shoulder blade pose, raised elbow, lowered gaze, closer framing, cooler lighting and a more visible tied-hair accessory in the main menu; keep stage-opponent previews.

`tests/special_impact_smoke.gd` checks both fighters, all three thrust kinds,
posture bonus, counters, sweep lock expiry, wall collision, reset and posture-only
breaks. Existing rhythm/presentation, sweep, armor, dash and front-end tests cover
the related regressions; the front-end test also checks the shoulder blade's
projected down-left angle and the player-specific pose settings.


## Android APK export

- [x] Install the matching Godot 4.7.2 Android export templates and configure the existing Android SDK/JDK.
- [x] Add a reusable Android export preset, launcher icon and `tools/export_android.ps1` build helper.
- [x] Enable Android ETC2/ASTC texture imports, landscape orientation and conservative Android OpenGL light limits.
- [x] Export `builds/android/SekiroMobile.apk` using the optimized release engine and this machine's local Android test signing certificate.
- [x] Include ARM64, ARMv7 and x86-64; exclude downloaded archives, source sound banks, docs, tests and development tools.
- [x] Verify APK v2/v3 signatures, SHA-256, package metadata and installation on an Android 16 emulator.
- [x] Visually verify the menu and Stage 1; exercise campaign confirmation, tutorial dismissal and touch movement/attack/jump controls.
- [x] Save installation instructions, checksum, build metadata and emulator validation captures alongside the APK.

Artifact: `builds/android/SekiroMobile.apk` (124.2 MiB), package
`org.sekiromobile.game`, version 1.5.0 / code 1, Android 7.0+ / API 24 minimum.
Physical ARM phone performance remains untested. The emulator test uses hardware
OpenGL; its software SwiftShader renderer encountered a known shader-linking issue.

## Phone screen fit

- [x] Expand the canvas to the device aspect ratio instead of letterboxing to 16:9.
- [x] Verify viewport coverage and touch control bounds at 16:9, 19.5:9, 20:9, ultrawide and 4:3 sizes (`tests/screen_fit_smoke.gd`).
- [x] Increment Android version to 1.5.1 / code 2 for installation over the existing test build.
- [x] Rebuild and signature-verify APK 1.5.1; install and visually verify full-screen menu/combat on a 2340x1080 Android 16 emulator. Captures are in `builds/android/validation/`.

## Task 2 implementation

See `task2.md` for the current offline implementation status, validation evidence and explicit remaining art/device work. See `movesets.md` for boss phase planning and `docs/offline_balance.md` for reward ranges and economy review.
