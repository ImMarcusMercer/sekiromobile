# Mortal Blade

**Store update:** Original Shinobi is the free default. Unlock Samurai for
**300 earned credits** in **Main Menu > Store > Characters**. Items support bulk
purchases; Combat Arts are also available. [Rules, save migration and evidence](docs/STORE.md).
Current source contract: `mortal-blade-online-dtls-13`. Production APK rebuilt as
**1.7.0 / code 9**, with Dev Mode hidden and the same signing key/package.
[Actual-phone internet testing and server setup](docs/ONLINE_PHONE_TESTING.md).

Multiplayer patch **1.6.1**: [compatibility audit and two-device test procedure](docs/multiplayer_compatibility/REPORT.md). Private LAN practice is implemented; Classic/Ranked internet matchmaking remain unavailable. Both peers need the new build.

Internet server integration: [Task 5 assessment and remaining work](docs/multiplayer_compatibility/INTERNET_REPORT.md) (2026-11-23). No online server is deployed; direct-IP WAN play remains untested.

[Online batch 1](docs/multiplayer_compatibility/ONLINE_BATCH_1.md) adds streaming
movement/acknowledged action events and a real locally tested Nakama account
adapter. [Backend setup](backend/README.md). Public rooms/matchmaking remain
pending; the existing APK has not been rebuilt with the new source contract.

[Online batch 2](docs/multiplayer_compatibility/ONLINE_BATCH_2.md) connects private
rooms, atomic server allocation and signed account/slot admission to real local
Nakama and Godot ENet tests. Hosted service, online-room menu and Android WAN
acceptance were pending at that stage (contract `mortal-blade-online-admission-11`).

[Online batch 3](docs/multiplayer_compatibility/ONLINE_BATCH_3.md) adds
**Multiplayer > Private Online** with account and invitation-room screens, loadouts,
Ready, match entry/return and cancellation cleanup. Tested with two graphical
clients and a real local backend. Configure a private endpoint first; public
hosting and Android WAN acceptance remain pending.

[Online batch 4](docs/multiplayer_compatibility/ONLINE_BATCH_4.md) adds
certificate-verified DTLS protection to the online gameplay channel, public
certificate delivery through the backend, and private server identity setup.
Local real-backend encrypted combat is tested; authenticated reconnect, public
hosting and cross-network Android validation remain unfinished.

Official game name: **Mortal Blade**. The existing Android application IDs and Windows save directory are retained for upgrade/save compatibility. New exports are `MortalBlade.apk` and `MortalBlade-BossTest.apk`.

Button Mapping now supports per-control size and position editing. See [AI implementation/testing](AI_TEST_RESULTS.md) and [in-engine evidence](docs/ai_evidence/index.html) for the advanced AI and prototype weapon pilots.

# Sekiro Mobile / offline combat prototype

Open `project.godot` with Godot 4.3+ and press F5. Startup opens the main menu. Windows validation uses Godot 4.7.2; Android hardware and network play are not verified.

## Play

- **Experimental boss models:** thirteen assigned appearances are enabled across campaign and boss rematches. Options > Graphics can restore previous models or switch Gate Warden between Orc/Giant. Last Oath's blocked replacement and Memory of the Father's unassigned replacement remain unchanged. See [implementation and limitations](ANIMATION_INTEGRATION.md) and [current engine evidence](docs/boss_integration_runtime/index.html).
- **Phone testing:** `builds/android/SekiroMobile-BossTest.apk` installs as a separate app with Dev Mode boss selection and FPS/frame/allocation readouts. Normal APK exports keep Dev Mode hidden. Checkpoint before integration: `8fde10f`, tag `pre-boss-model-integration-20261120`.

- **Player character:** Original Shinobi is the default. Unlock/equip Samurai through **Store > Characters**. Ownership and equipment persist in the player profile; attribution remains under **Options > Asset Credits**.

- **Single Player > Campaign:** 54 saved sequential prototype encounters, 45 normal stages and nine boss prototypes. First clears grant credits, 1-3 skill points and XP; repeat clears grant no duplicate rewards. Stage 6 unlocks chapter two. Existing saves are preserved.
- **Guided Training:** nine playable lessons teach movement, jump, slash, deflect, Mikiri, sweep counter, Combat Art, healing and posture deathblow. Free temporary supplies, no progression rewards.
- **Offline Duels:** Ember Rooftop, Windswept Reed Field, Celestial Court, Ravine Bridge and Echo Monastery.
- **Reflection Of Strength:** permanently unlocked rematches against defeated story bosses. **Trials / Personal Records** lets you chain two or more unlocked bosses, carrying hearts, vitality, Focus, buffs, cooldowns and one shared pool of temporary supplies. Defeat/retry restarts the trial. Neither replay mode spends owned stock or grants rewards.
- **Options:** separate Sound, Controls, Button Mapping, Camera and Accessibility pages. Controls explains actions and offers keyboard rebinding. Button Mapping lets you drag and save touch controls; status bars stay fixed. Camera holds distance, sensitivity, vertical inversion and reduced-motion settings.
- **Multiplayer > Practice PvP:** private LAN host/join lobby, compatibility checks and readiness are implemented. Combat replication is not available yet. Dedicated lobby startup and connection tests: [LAN setup](docs/LAN_SETUP.md). Classic, Ranked, accounts and backend remain deferred.

## Default controls

| Input | Action |
| --- | --- |
| WASD / arrows / visible joystick | Camera-relative movement |
| Space | Jump; jump again near an airborne sweep counter opportunity |
| Shift | Directional dash; neutral forward dash for timed Mikiri against thrusts |
| Left mouse / J | Tap slash; hold thrust; movement selects slash variations |
| Right mouse / L | Guard; timed press deflects |
| K | Heavy attack |
| 1 / 2 / 3 | Equipped Combat Arts |
| E / Q | Equipped items |
| F / attack near staggered foe | Posture deathblow |
| Esc / PAUSE / controller Start | Pause, help, options, restart or menu |
| R / T | Restart attempt / cycle Test or offline-duel arenas |

Gamepad: left stick moves; A jumps, B dashes, X attacks, Y heavy attacks, LB guards; D-pad left/up/right selects Arts, down uses item 1, right-stick click uses item 2. Touch action buttons are circular and support simultaneous touches. Physical gamepad/mobile validation remains pending.

## Combat and progression

Base combat has 1,000 vitality, 800 posture, three hearts and a 180ms deflect window. Player posture stagger lasts 1.8s. A full-posture enemy kneels for a three-second deathblow window, marked by a red circle/timer ring and a slight camera tilt/offset. If unused, the enemy recovers 25% of total posture, leaving 75% filled. A surviving deathblow victim stands upright and resumes fighting; a final-heart victim remains defeated. Enemy kanji attacks retain an extra 0.3s ready pose (0.55s for sweeps) and resistance to ordinary interruptions. A connected special locks movement/dash/jump for 0.3s; dodging/deflecting avoids this. Held block receives only 35% of the previous posture intake.

Enemy AI reserves 10% of its combat rhythm for openings and splits the remaining active time 55/45 between defense and attacks. Defensive reads deflect 11 out of 20 incoming attacks; boss-specific footwork includes obstacle/edge avoidance. Player held thrust adds a 0.22s forward lunge at 2.5x dash speed (+150%), stopping short of the target. Humanoid fighters use the supplied Quaternius male/female skinned base models, with existing combat clips driving their skeletons. Actor scale remains 15% larger. The first shinobi outfit is a separate skinned scene; the katana, scabbard and particle assets are retained. Deathblows add a reaching grab, braced blade impact and kneeling/collapse poses.

The campaign adds lantern seals, short creature opponents, later sequential reinforcements, boss last-heart pressure, wind projectiles that can be deflected and lightning circles avoided by movement/jumping. Bosses are gameplay prototypes: mounted/dragon artwork, authored animations and rich narrative are unfinished.

Campaign > Supplies / Combat Arts / Loadout sells four consumables and five original Arts. Equipment / Training configures three Art slots, two item slots, saved sets and skill-point stat upgrades. Arts consume Focus and have separate cooldowns; build Focus by attacking/countering. Flask and other item casts are interruptible; only successful confirmed use consumes persistent stock. Sugars replace each other and expire. Owned stock never refills on heart loss/retry; replay/training supplies are separate temporary allowances. Stat upgrades affect single player; replay/test/PvP stats are normalized.

Economic progress is stored atomically in `user://player_profile.json` with a validated backup. Boss unlocks use `boss_memories.cfg`; settings use `preferences.cfg`; non-economic personal records use `offline_records.json`. Local files are not trusted online authority.

## Assets and remaining work

Characters/layouts are editable procedural prototypes. The supplied katana, Kenney particles, extracted combat SFX and three converted music tracks are bundled. **Options > Sound > Enable Sound** defaults ON and controls music/effects; combat effects can also be muted independently. Title, duel and boss contexts use separate streamed OGG tracks converted from the existing copied banks. See `assets/sounds/README.md`, the sound source manifests, and bundled licenses. Commercial-game audio needs original release replacements. Reed-field decoration uses MultiMesh batching; no phone FPS claim is made.

See [progression.md](progression.md) for verified features and unfinished artwork, authored content, Android/device checks and deferred online systems.

## Verification

Run `godot --headless --path . --script res://tests/offline_features_smoke.gd` for the expanded offline acceptance check. It uses isolated saves and covers all 54 stage configurations, progression, nine bosses/unlocks, objectives, projectiles/hazards, training, settings/pause/controller input, records, gauntlet carryover and rewardless replays. Run `tests/offline_visual_smoke.gd` with the graphical renderer for captures of the new screens/encounters. Existing `tests/*_smoke.gd` cover combat, audio, deathblows, peril windup/armor, items, menus and persistence.

`tests/rhythm_presentation_smoke.gd` verifies the new defensive rhythm, boss movement, reduced block posture, special-hit lock, charged-thrust lunge, larger rigged base models, three-second kneeling/red-marker window, camera cue, finisher recovery and actual theme playback/toggling.


Character assets: [source and integration notes](assets/characters/universal_base/README.md).
Open `assets/characters/universal_base/base_male.tscn` or `base_female.tscn` to inspect
an independent body. `Fighter.character_variant` selects the live body; shinobi
and illusion campaign encounters use the female base. The first separate shinobi outfit is included for both variants.
`tests/base_character_smoke.gd` exercises both bodies, bone-mounted equipment,
combat/menu poses and kneeling; graphical runs save captures to the system temp folder.


Deathblow: press the red enemy marker, Attack, or F while in range with a clear
path. The marker's bright outer ring indicates reach. The posture-breaking hit
can transition directly from recovery into the finisher; short blocked inputs
are buffered for 0.45s. The enemy's three-second window still applies.
Touch combat uses **Attack** and **Deflect**; hold Deflect for the raised two-hand
guard. The heavy touch button is removed; keyboard K/controller Y still work.
Walking/guarded walking include foot lift and weight shifts; dashes use a lower
full-body lunge with smooth pose transitions.


Stage 9 and other **Lantern Seal** encounters protect and freeze the keeper until
the three gold lanterns are touched in order. Follow the numbered **TOUCH** prompt;
a gold ward and **SEALED** posture label mark the protected enemy. Hitting the ward
now explains the objective. After lantern three, the keeper moves and takes hits.
The held guard now raises both hands and holds the blade across the face, with
raised elbows and a lower, wider staggered stance based on the supplied references.


Single-player posture deathblows now deduct exactly one heart immediately on
activation. PvP mode rules instead apply a provisional 35% maximum-vitality hit at
impact; surviving victims keep their remaining HP and buffs. Only normal vitality
depletion removes a PvP heart. These are locally tested combat rules; online
matchmaking, transport and server authority remain deferred.
Regular enemies now circle, reverse direction, step out of incoming attacks and
vary distance as well as approach; AI movement retains the prior defensive ratio
and vulnerable openings. The main menu has a closer three-quarter character
portrait, face fill light, a fine circular frame and lower fade. Breathing and
pointer parallax respect Reduced Motion. Clothing remains a separate later task.


Enemy attack variety: humanoid attack phrases now mix alternating light cuts,
cross cuts, rising cuts, overhead cuts, advances, retreats and interruptible
two-cut sequences. Bosses use at most two kanji attacks per ten planned attacks;
other experienced humanoids use one and novices use none. At least three ordinary
attacks separate warnings. Hounds/roosters retain their creature attacks.

Menus now use matching outline icons for navigation, supplies, Combat Arts and
equipment choices. Breadcrumbs show the current section; Esc returns to its parent.
The public Test shortcut, prototype/version footer and arena Reset/Arena buttons
have been removed. Restart remains available in Pause. Empty item/Art slots are
hidden in combat, and icon labels resize to fit. Internal test-mode tooling remains
available to automated checks without being presented as a player menu option.


Combat presentation: vitality hits create a larger red blood spray; blocks and
perfect deflects create brighter, larger sparks. Received damage, enemy deflections
and other adverse combat messages appear low beside the player in red. Damage and
results dealt to enemies appear above them. Peril categories use red glyphs:
grab U+6355, sweep U+8599, thrust U+7A81, shock U+96FB, other peril U+5371. A bright
white weapon glint cues the final preparation before perilous strikes.

**Lock-on:** tap LOCKED/FREE or press Tab (controller RB). Unlock to orbit using
middle-mouse drag, a touch drag in unused space on the right, or the right stick.
Free movement faces the travel direction; locked view tracks the opponent from a
slightly higher position. Tab can be rebound; older saved bindings are preserved.
The paired deathblow still controls its own cinematic camera.

Characters now lower into stagger over about 0.42s and rise through a 0.38s recovery
pose. Each of the five Combat Arts has a dedicated pose clip. The default character
wears the first Wolf-inspired shinobi outfit, fitted independently for both base
bodies. Outfit scenes, meshes, skin bindings and a topknot accessory are in
`assets/characters/clothing/shinobi/`; see its parent README for authoring and fit
limitations. More cloth detail and simulation remain future polish.


The controls card appears once per session on entry to a match unless dismissed
permanently. Checking **Do not show again** saves the choice and immediately closes
the card. Revisit **Options > Controls** at any time; its reset-prompt action allows
the card on a future match. The old always-visible control text is hidden.

Boss sweeps have a 1.27s setup, including an extra 0.25s of preparation. Their white
weapon cue appears 0.38s before impact. Jump at that cue; press Jump again nearby
for a counter. A 0.28s second-press buffer and 3.4m counter reach make quick double
presses reliable. A successful stomp interrupts the sweep; ordinary hits still
cannot cancel committed specials.

Campaign stage selections now preview that opponent and require confirmation
before starting, including Continue. Cancel leaves the preview available; Back
restores the player showcase. The menu player uses an over-the-shoulder katana
pose. Level/XP, skill points and credits live in the top-right menu profile panel;
XP uses a circular meter. Ranked's circle remains Unranked until online ranks exist.
Settings hides this panel. Pause has contextual stage information, Controls,
Options, Button Mapping and confirmations for restarting/leaving.

Button positions are saved as normalized coordinates in preferences.cfg. Save
applies immediately to the current arena; Reset restores the editor defaults and
Cancel discards edits. Joystick, actions, Arts/items, lock, menu and pause can move.
The fixed combat status bars are excluded from editing.


Movement now uses smoother acceleration/stops, distance-driven directional steps,
planted ground contacts and toe roll. The rig distributes motion through hips,
chest, shoulders and head, with two-handed guard recoil, stronger dash/jump poses
and supporting footwork for cuts and all five Arts. Combat impact/counter timings
remain unchanged. Special/kanji moves draw short white trails from the actual
blade path; reversal and lightning also have white effects. Clashes combine a
white contact core with brighter gold streaks and fine embers.

The separate shinobi outfit now includes fitted layered coat/sleeves, folded
tails, a skinned under-robe, lapels, wraps, shoulder panels, belt cords, pouches
and moving sash ends. The original textured katana gains a refined PBR finish;
the scabbard is a curved lacquer sheath with metal fittings and sageo wrapping.
Reflection lighting, shadows and 2x MSAA improve readability. See `task.mb` for
the enhancement checklist and validation, and `tests/movement_enhancement_smoke.gd`
for the new graphical regression check.


Landed thrust-type hits now apply 15% more posture damage and a short decaying
backward push that respects walls. Deflect, Mikiri and dodge avoid those additions.
Sweep hits impose a 0.20s hit stagger/control lock; full-posture stagger remains a
separate deathblow opportunity. Dash/lunge velocity stops carrying over after its
forced movement ends. The main-menu player has a closer over-the-shoulder blade
pose with raised elbow, lowered gaze, cooler lighting and a tied-hair accessory.


## Android APK

The current installable build is `builds/android/MortalBlade.apk`, **1.7.0 / code 9**
(380.5 MiB), with Dev Mode hidden. [Phone internet test guide](docs/ONLINE_PHONE_TESTING.md).
Copy the APK to an Android 7.0+ device, open it in its file manager and allow
installation from that app if Android prompts. Only the `.apk` is needed.

This uses the optimized release engine and the local Android test signing key.
ARM64, ARMv7 and x86-64 are included. This build passes package/signature/resource
checks; Android boot, physical-phone performance and cross-network acceptance
still need testing. The previous code 8 APK is preserved under
`builds/android/previous-code8`.

Rebuild on this configured Windows machine:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/export_android.ps1
```

Godot Editor Settings must point to the installed Android SDK and Java SDK.
Build output includes `INSTALL.txt`, a SHA-256 checksum, `build-info.json` and
validation captures. Keep the same signing key/package for updates. Android
export setup follows the [Godot Android export documentation](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html).

## Offline expansion (1.6.0)

Options includes Graphics and Touch Controls. Focused Practice repeats a chosen enemy move. Optional Challenges unlock after Stage 6; wins unlock their Reflections and outfit colors. Replay modifiers include Fragile, Iron and No Items. Twin Beasts is currently sequential.

Campaign and Trial checkpoints can be resumed from Single Player after closing the app. They restore the last wave/boss boundary, not every frame; spent stock is preserved. First-clear credits vary from 80% to 120% of the displayed stage baseline, based on survival and counters. Repeat clears remain rewardless.

Bosses use separate phase attack pools; models have separate wardrobe assets and additive authored skeletal motion. Sky Dragon now has its own procedural dragon visual. Dialogue captions work without voice recordings; Sound includes independent music volume and crossfades. These remain prototype assets rather than finished production art.

See `task2.md` for remaining acceptance work, `movesets.md` for editable boss plans and `docs/offline_balance.md` for balance notes.
