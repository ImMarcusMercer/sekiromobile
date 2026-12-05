# Mortal Blade: The Last Oath — menu and UI overhaul

Implemented 4 December 2026 on branch `ui/menu-overhaul-20261204`. Status: working Godot implementation for owner review. Desktop GL Compatibility validation and Android test export are provided; actual-phone acceptance and an 8/10 visual-quality rating are not claimed.

## Review the actual results

* [Before/after gallery, original-size screenshots and interaction recording](docs/menu_ui_evidence/index.html).
* [Normal-speed navigation recording](docs/menu_ui_evidence/navigation-interactions.mp4): real Godot GUI events, including gamepad accept, touch chapter/stage selection, modal cancellation, quantity/purchase, Art equip, character preview/rotation and graphics selection. It is a 30 FPS fixed-step MovieWriter recording, not a real-time Android benchmark.
* [Responsive layout evidence](docs/menu_ui_evidence/layout-checks.json), [regression results](docs/menu_ui_evidence/regression-results.json), [local online integration receipt](docs/menu_ui_evidence/network-result.json) and [source/evidence manifest](docs/menu_ui_evidence/verification.json).
* Android review build: `builds/android/MortalBlade-MenuReview.apk`. It is the existing **Test** flavor (`org.sekiromobile.bosstest`, version 1.8.2/code 13), not the production Play bundle. See `docs/menu_ui_evidence/android-review.json` for its identity, hash and verification results.

Screenshots use a disposable demonstration profile (16 cleared stages, 257 credits and 525 XP). They do not represent edits to the owner's saves. The original UI was captured before the scene was switched, with an additional old stage-confirmation capture loaded from its preserved source. All images are actual Godot renders; no concept or AI-generated renders are used as evidence.

## Problems addressed

The old interface reused a 43%-width scrolling column for unrelated pages, kept the large logo and live character visible everywhere, nested campaign/equipment scrolling, represented purchases as text actions and placed Back inside scrolling content. Its player preview defaulted to a rear pose. Those choices restricted a 54-stage campaign to a few visible rows and hid loadout fields.

The new interface uses a shared compact header, flexible body and fixed footer. Content layout changes with the task rather than inheriting the main-menu column:

| Screen | Final structure |
| --- | --- |
| Main | Main-only logo, 24 px navigation on the left, bounded front/three-quarter studio preview on the right, compact profile and context footer |
| Single Player | Saved-run/next-stage Continue panel; Campaign, Equipment, Training and Challenges cards |
| Campaign | Nine chapter cards with actual chapter names, map thumbnails, completion counts and sequential gates |
| Chapter | Six stage cards; distinctive boss status, actual enemy and objective information for available stages |
| Encounter | Actual opponent preview, objective, first-clear/replay reward information and explicit Start/Replay action followed by confirmation |
| Store | Items, Combat Arts and Characters tabs; product grid and separate detail/purchase region; live character preview only where useful |
| Equipment | All three Art slots and two consumable slots together; compatible selection panel, explicit Equip action and three saved loadouts |
| Reflection / Optional | Available/locked boss cards, actual selected-boss preview, explicit start, existing modifiers and separate Trials/Records navigation |
| Training / Challenges | Guided, focused and permitted Free Training grouped separately from equipment; optional challenges and offline duels remain accessible |
| Multiplayer | Full-width mode cards; unavailable Classic/Ranked clearly disabled; existing LAN/Private Online lobby widgets retained |
| Options | Full-width category rail and independent settings scroller; segmented choices, switches and sliders; preview hidden |
| Profile | Actual level, XP, credits, skill points, cleared stages and existing vitality/posture upgrades |

The fixed footer owns Back and primary actions. It is never placed in a content scroller. Active tabs/selections use antique gold; keyboard/controller focus has a separate ivory outline. Returning through navigation restores the previous focus and content scroll position. Labels no longer concatenate unrelated navigation, state and price information with slashes. Authored stage titles and descriptions are still read directly from their source catalogs.

## Contracts and data retained

Campaign content comes from `CampaignCatalog.CHAPTERS`, `STAGES` and `stage()`. All 54 IDs, stage gates, checkpoint/resume behavior, reward calculations, boss identities and encounter scene identifiers remain intact. Selecting a stage no longer automatically opens its start dialog; Start/Replay does.

Store values come from `SkillCatalog` and `StoreCatalog`. Product selection only inspects; a separate action purchases. Quantity controls use the existing 1–99 range, purchases use `PlayerProgress`'s transactional APIs, a same-frame latch blocks accidental duplicate item/art purchases, and character purchase uses a confirmation dialog. Previewing an unowned Samurai does not equip/unlock it, and leaving the preview restores the equipped model. Character statistics are unchanged.

Equipment uses the existing `equip`, `save_loadout`, `use_loadout` and `upgrade` methods. Only owned Arts can be selected. The existing rule allowing known consumables to be equipped even at zero stock is retained; ownership/consumption checks remain in the game APIs. Failed saves are reported rather than treated as successful purchases or upgrades.

Reflection, optional challenges, trial ordering, temporary supplies, no-reward boundaries and unlock conditions still use the existing session/catalog APIs. Free Training and Dev Mode remain gated by `GameSession.dev_mode_available()`, including release/test-flavor distinctions. Desktop Quit is explicit; Android omits the main-menu Quit entry and uses system Back/confirmation behavior.

`LanLobby`, `OnlineLobby`, account/room handling, match authority and gameplay input contracts were reused. Menu controller bindings are added only for menu lifetime and removed when the lobby is disabled for network combat or when the menu exits. No combat bindings, damage values, contact clocks, deflect windows, gameplay animations or save schemas were redesigned.

An integration test exposed a pre-existing backend metadata mismatch: Nakama still advertised `mortal-blade-arsenal-14`, while the shipped client contract is `mortal-blade-enemy-block-25`. The backend advertisement now matches the **unchanged client contract**. RPCs, ticket formats, rules fingerprints and transport authority were not changed. A small CI consistency test prevents future drift.

## Components and modified files

* `scenes/MainMenu.tscn` now uses `scripts/ui/menu_controller.gd`, which reuses the previous scene's stage/action helpers without invoking its old UI builder. The original `scripts/main_menu.gd` remains available as a reversible reference/fallback.
* `scenes/ui/components/ScreenShell.tscn` owns the compact header, flexible content/preview region and fixed footer. `MenuCard.tscn` plus `scripts/ui/components/menu_card.gd` provide structured image/title/status cards.
* `scripts/ui/menu_screens.gd` builds the purpose-specific screens from actual catalogs and handles navigation memory, selection and explicit UI actions. It is scene-owned, not a new autoload/UI manager.
* `scripts/ui/menu_input_bindings.gd` scopes A/B, D-pad, left-stick and shoulder UI bindings without rewriting gameplay input.
* `assets/ui/themes/menu_theme.tres` is the shared theme. Existing Cinzel and body/icon resources are reused.
* `scripts/settings_panel.gd` adds the full-width category-rail mode and segmented selectors. Its default compact mode remains compatible with the existing pause menu. Existing options, touch button placement/resize editor, audio values and asset credits remain accessible. A subsequent mobile-controls revision removed keyboard-binding settings and desktop/controller instructions from menus, tutorials, combat help and PvP help; player-facing guidance now describes touch controls. Unsupported master/voice/controller-gameplay settings were not fabricated.
* `assets/ui/thumbnails/` contains resized screenshots of the existing maps and actual menu renders of the two player models. `sources.json` records their provenance. Existing asset attribution remains intact; About also identifies the base rig, Poly Haven environment authors, particles and fonts.
* Menu/store/layout/rotation/LAN/online regression fixtures were adapted to the new hierarchy and deliberate selection semantics. New behavioral/layout tests are included in the normal CI runner.
* `tools/record_menu_overhaul.gd`, `record_menu_interactions.gd`, `create_menu_thumbnails.gd` and `package_menu_evidence.py` reproduce captures, thumbnails and the review gallery. The legacy scene snapshot for reproduction is preserved locally under ignored `asset_staging/menu_ui_backup/`.

## Theme and responsive behavior

The palette uses charcoal/ink surfaces, warm ivory text, muted gray-green supporting text, antique gold selections and restrained crimson accents. Main branding is 48 px, screen headings 28 px, main navigation 24 px, card headings 18 px, detail headings 20–30 px, body text 17–20 px and secondary/context text 15–16 px at the 1280×720 reference. Principal controls have at least 48 logical pixels of height. Outer margins are 28 horizontal/20 top/16 bottom, panel padding 18/16, and component gaps generally 6–22 px.

HBox/VBox/Grid/Margin/Panel/Scroll containers allocate available space. Grid column counts adapt to measured width. The existing responsive-font system still handles logical viewport density; UI is not scaled twice against physical resolution. Android safe bounds come from the existing `ControlLayout.safe_rect()`. Footer/header geometry and all five equipment slots were checked at 1280×720, 1920×1080, 1600×900, 1920×1200, 2400×1080 and 2340×1080. Simulated safe-area math passes; physical cutout/system-navigation behavior is still pending.

The preview lives in its own clipped `SubViewportContainer`/3D world, so the actor cannot draw across controls. Its render updates and animation processing stop when hidden. Lower render-scale preferences halve preview width/height, existing shadow preferences control studio shadows, and low-density particles are disabled. A single detailed actor is reused/replaced on demand; unselected character/map cards use static thumbnails. There is no extra graphics manager or expensive menu post-processing. Screen fades last 160 ms. Touch rotation starts only within the preview region; buttons, scrolling and dialogs get their own input.

## Verification and limitations

* **14 Godot regression suites passed**, covering gameplay plus the new menu, layout, store, rotation and online-menu checks. The long-standing menu smoke and LAN menu smoke also passed separately.
* **36 graphical layout cases passed**, with original-size PNGs, visible fixed footers and all five loadout slots accessible. Mouse/touch rotation, D-pad focus, controller accept, Escape/back, scroll/focus restoration and menu-binding removal were exercised using actual Godot input events.
* Real isolated Nakama/PostgreSQL tests passed account/authentication behavior, room allocation, tickets, unauthenticated rejection, two-client DTLS match entry, authoritative controls, cosmetic appearance, Ready, return, logout and cancellation. This is loopback testing, not public internet certification. An initial admission assertion under concurrent rendering was timing-sensitive; serial validation passed without relaxing assertions or changing combat/network timing. Under-load/device networking remains a follow-up.
* The Android review APK exported and its signature was checked. Its local debug key can differ from the ephemeral CI Test APK key; Android may reject an update between those identities. Production signing, Play upload and installation on a physical phone were not performed.
* Graphical layout snapshots on the Windows development PC (Intel Iris Xe, GL Compatibility) observed roughly **74–79 MiB of Godot static allocator memory** for the original-player screen sweep. This excludes GPU/driver memory and is not process RSS, peak Samurai/boss memory, a mobile frame-rate measurement or a thermal test. See the per-screen JSON for exact observations.
* The interaction movie contains 806 frames at 30 FPS (26.9 seconds). Capture/encoding overhead means its MovieWriter timings must not be reported as real-time Android performance.
* Combat Art previews were updated on 5 December 2026 to run actual Fighter activation/simulation in the isolated menu World3D, with temporary combat state and a hidden out-of-range aim reference. Weapon selection, gameplay-retimed clips, movement, One Mind hold/release/finisher and Mortal Draw effects now use their normal game paths. Saved Focus, inventory, economy and loadouts are unchanged. Reactive counter responses still require their combat condition; the preview shows their activation stance. [Current preview evidence](docs/art_preview_evidence/index.html). Physical gamepad hardware, real Android safe areas, weak-device memory/heat and touch/IME behavior still require owner device testing.
* About shows a configured application version when supplied, otherwise the truthful development/release build state plus engine/contract; artifact semantic versions remain in build metadata. No unsupported version or setting is invented.

The next quality gate is owner review of the in-engine gallery/recording and the Test APK on the target phone. This implementation is a substantial structural replacement of the former shared-list UI; final visual acceptance and device certification remain open.
