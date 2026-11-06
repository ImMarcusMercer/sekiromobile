# Movement and animation enhancement pass

- [x] Improve directional gait, foot contact, hips, torso, head and hand articulation.
- [x] Improve ready/guard poses, dash, airborne poses and attack follow-through.
- [x] Refine all five combat arts and perilous attack presentation without changing counter timing.
- [x] Add layered clothing pieces, fabric detail and movement to separate outfit assets.
- [x] Refine katana materials and replace the simple scabbard with a detailed sheath.
- [x] Add continuous white weapon trails to special attacks and kanji attacks.
- [x] Enhance bright clash sparks and white weapon flashes with bounded effect lifetimes.
- [x] Verify motion/effect invariants and combat regressions in Godot.
- [x] Inspect rendered poses/effects, update documentation and run the game.

Implemented details

- Distance-driven directional cadence, world-space stance contacts with terrain raycasts, toe/heel roll, acceleration and braking.
- Independent pelvis/chest/head articulation, overhead clavicle lift, curled fingers, two-handed guard recoil, asymmetric jump tuck and dash push-off/braking.
- Supporting footwork for ordinary attacks, sweep/grab and all five Arts; distinct gale coil/extension, descent weight transfer, whirlwind rotation, flow combination and reversal guard motion.
- Smooth fitted coat/sleeves, loose trousers, denser folded tails, skinned inner robe, layered lapels, shoulder panels, bracers, shin wraps, waist cords, belt pouches and gently moving sash ends. Male/female assets stay separate from the base bodies.
- Retained textured katana with refined PBR finish; curved/tapered lacquer sheath with metal fittings and woven sageo. Reflection sky, character shadows and 2x MSAA improve surface/pose readability.
- World-space white blade ribbons on special/perilous attacks and defensive reversal, fading over 0.22 seconds with bounded sample counts. White lightning streaks accompany shock impacts.
- Brighter velocity-oriented gold sparks, sharp white contact core and lingering fine embers. Effects expire automatically.

Verification

- `tests/movement_enhancement_smoke.gd`: directional contacts, finite poses, settling stops, nine offensive special trails plus defensive reversal, expiry/interruption, five Arts' footwork, clothing/sheath detail, lightning and clash cleanup.
- `tests/base_character_smoke.gd`: both supplied body rigs, attack/guard/walk/dash/jump/heal/kneel/menu poses, outfit binding and weapon attachments.
- `tests/level_combat_smoke.gd`: all 54 stage enemies approach/attack and take weapon hits after objectives.
- AI rhythm, attack variety, sweep counter, peril timing/armor, deathblow, special skills, combat presentation and front-end regression checks pass.
- Graphical captures inspected for menu, guard, directional gait, special trails, lightning and clash effects. Desktop GL Compatibility verified; physical Android performance has not been measured.

Launch: updated game opened successfully in Godot 4.7.2, main menu, 1280 x 720.


## Special impacts and reference showcase

- [x] Landed thrust, charged thrust and gale hits deal 15% more posture damage and apply a 0.20s decaying backward impulse (7.5 initial speed), using collision-aware movement.
- [x] Deflects, Mikiri counters and dodges retain their existing response and receive no thrust impulse/posture bonus.
- [x] Sweep hits apply a 0.20s hit reaction/control lock; evaded/countered sweeps do not apply it. This is separate from the full-posture deathblow window.
- [x] Remove leftover dash/thrust-lunge speed when forced movement expires, preserving existing lunge distance.
- [x] Refine the player showcase toward the reference: turned back, lowered over-shoulder gaze, raised elbow, blade angled down-left across the shoulder, closer camera and cooler portrait lighting. Refine the separate tied-hair accessory.
- [x] Verify player/enemy impacts, wall collision, counters, sweep lock expiry, existing peril armor/timing, dash/thrust distance, menu navigation and rendered showcase.

Validation: `special_impact_smoke.gd`, `rhythm_presentation_smoke.gd`,
`sweep_counter_smoke.gd`, `peril_windup_smoke.gd`, `attack_dash_smoke.gd`
and `front_end_smoke.gd`.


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
