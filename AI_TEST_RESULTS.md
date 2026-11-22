> **Latest revision:** [Phone feedback changes](PHONE_FEEDBACK_UPDATE.md): Black Wolf excluded, stronger hit knockback, committed perilous attacks, 3 s guarded recovery, and minimal HUD. Prior APK sizes below describe earlier builds; current receipt is `docs/ai_evidence/build.json`.

# Mortal Blade — AI and UI validation

2026-11-20, Godot 4.7.2, GL Compatibility, Windows / Intel Iris Xe. No Android device benchmark or production animation approval is claimed.

## Implemented checks

| Suite | Coverage |
|---|---|
| advanced_enemy_ai_smoke | Proactive offense against permanent guard, delayed healing observation, physical recovery/stagger locks, actual timed blocks/deflections/failures, bounded history, independent boss profiles, 30/60/120 Hz cadence, no distant melee startup |
| boss_weapons_smoke | All 19 definitions: exact declared startup/recovery, baseline damage, target at visible contact vs remote target, real simulated damage, once-only arrow deflection, guardable spear, existing Mikiri, once-only spear contact, stagger cancellation and weapon-switch lock |
| advanced_boss_pilots_smoke | Twelve seconds each with real imported Colossus, Storm Heir and Guardian skins; Last Oath sword, final-heart polearm and low-vitality tiers using existing named timelines |
| touch_settings_smoke | Per-control preview, 60–180% size range, menu/pause sizing, atomic size+position save/reload, invalid values, safe-area clamping, existing global scale and joystick behavior |
| mortal_branding_smoke | Official name, window title, bounded logo layout, unchanged legacy Windows data folder |
| guard_recovery_ui_smoke | 2.3 s guarded-recovery boost/reset behavior, touch/wheel scrolling and responsive typography |
| menu_smoke | Existing navigation, options, Dev Mode boss entry, menu return and rewardless reflection contracts |
| tools/test_oath.ps1 | Seven existing strict suites: catalog, sequence, effects, all 54 stages, animation preview, continuity and combat |

The seeded defensive unit scenario recorded 4 actual deflections, 10 blocks, and 5 hits across 19 contacts (some of 24 attempted attacks miss). Eight-second pressure trials yielded 5/4/4 attacks at 30/60/120 Hz. These are small controlled observations, not final difficulty statistics.

## In-engine evidence

[Browsable evidence](docs/ai_evidence/index.html), [60 s normal-speed encounters](docs/ai_evidence/combat.mp4), [22.4 s defensive trials](docs/ai_evidence/defense-trials.mp4).

The first video records actual guard pressure and combat with Gate Warden, Marsh Colossus, Storm Heir, Bridge Guardian and Last Oath, twelve simulated seconds each. Its journal is `combat.json`. It includes native imported models and the optional AI overlay. No HP, timing or damage buffs were applied for the recording.

The second is a disclosed controlled drill: actors' HP/posture and positions reset between sixteen attempts; the enemy pressure deadline is deferred, while imperfect utility defense and ordinary damage remain active. Outcomes are stored in `defense-trials.json` and show both successful blocks/deflections and hits through failed defense. It is not presented as uninterrupted campaign play.

Godot MovieWriter records fixed 30 FPS at normal simulation speed. The first capture took 75 seconds wall time for 60 seconds simulation (80% real-time capture speed). CPU/GPU render times in its log exclude other gameplay/device costs; they are not a low-end-phone FPS measurement. Still images are actual Godot viewport captures, including anticipations/contact poses; they do not prove polished motion by themselves.

## Remaining limits and release gates

- Prototype procedural weapons and clips still need professional weapon art, bespoke audio, finger/shoulder weighting and transition polish. The current imported Colossus rig can visibly compress the shoulder/hand during a two-handed hold.
- This implements a gameplay experiment, not finished production animation. An animator should refine the editable `weapons/*` control clips and imported rig weights while retaining authoritative contact data.
- AI uses a bounded front/peripheral visibility and wall ray, not a complete stealth/navigation perception system. Steering remains local collision-aware steering; no new navmesh solver was added.
- Difficulty needs human playtesting. Pressure, parry reliability and punish frequency are tunable; the desired defensive decision distribution is not yet established across a representative campaign sample.
- Dedicated network play and packet-loss behavior of new PvE projectiles have not been separately certified. Damage remains in the shared authoritative simulation; no client mesh/animation callback owns damage.
- No connected phone: APK installation, thermals, RAM/GPU memory and sustained low-end Android FPS remain unvalidated. Existing model provenance holds are unchanged.
- Legacy tests intentionally pin previous AI/weapon behavior to detect changes to existing contracts. New tests and recordings explicitly enable the new controller/pilots; a legacy suite pass alone is not evidence of new-AI coverage.

An initial defensive video shutdown emitted an audio playback resource warning after its final reset; combat completed. The capture harness now stops effects before exit. Final unit suites disable output audio to avoid exit-only playback allocations; they do not modify live combat audio.


Final Android artifact: `builds/android/MortalBlade-BossTest.apk`, approximately 411 MiB, ARMv7 + ARM64, package `org.sekiromobile.bosstest`, label **Mortal Blade Boss Test**. Archive CRCs, all thirteen model remaps, seventeen AI profiles and the editable weapon library were verified. APK v2/v3 signatures verify. Build receipt and SHA-256: `docs/ai_evidence/build.json`. No device was attached. The prior `SekiroMobile-BossTest.apk` remains untouched as a fallback. Normal export label/output are Mortal Blade / MortalBlade.apk; that release APK was not rebuilt in this update.
