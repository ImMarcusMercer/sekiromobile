# Phone feedback update ? 2026-11-20

The user reports 25?60 FPS on High for the other models on a low-end phone, and 5?18 FPS for Black Wolf on both Low and High. These are user-reported observations, not agent-captured benchmarks; the exact device/thermal conditions were not supplied.

Black Wolf (`wolf_two`, 1,909,436 triangles) is removed from active profiles, calibration and in-game credits. Both Twin Beasts waves now use `wolf_one`, preserving encounter ID, wave behavior, unlocks and checkpoint compatibility. Both Android presets exclude `assets/characters/boss_models/wolf_two/*`; the verifier also checks that its imported `.scn` cache is absent. Source files remain locally available for rollback, outside the shipped resource set. There are twelve active appearances.

Perilous/kanji attacks resist ordinary hit-stun, special-hit lock and knockback through startup/contact/recovery. Posture can fill, but its stagger is deferred until the attack ends, before queued/AI attacks can start. HP damage and lethal heart loss still work; deliberate Mikiri/jump counters remain valid. Existing attack/contact timestamps and deflect windows are unchanged.

Landed thrust impulse speed is now 11.25 (was 7.5), +50%, over the same .20 s duration. Ordinary damaging hits use speed 4.5 over .20 s. Deflected, blocked and dodged attacks do not push. Motion remains collision-aware; the perilous attacker cannot be pushed out of commitment by ordinary hits.

Player guarded recovery uses the normal 1? rate until three seconds after the last completed attack or received HP/posture damage, then 3? while guarding. Harmless dodges do not reset the damage timer. Existing health-dependent base recovery rates remain unchanged.

Default HUD hides arena/objective repetition, bar captions and explanatory peril text. Kanji, bars, hearts, button labels, subtitles, stagger/seal and deathblow prompts remain. Tutorial/focused-practice/puzzle instructions remain where required. Options > Accessibility > Show extra combat help text restores the detailed assistance. Boss Test metrics display compact FPS by default while retaining full measurements in its log.

Targeted validation: `phone_feedback_smoke`, `peril_windup_smoke`, `special_impact_smoke`, `guard_recovery_ui_smoke`, the twelve-model live encounter suite (including both Twin Beasts waves), and the existing Last Oath regression runner. Updated APK verification/receipt: `docs/ai_evidence/build.json`.
