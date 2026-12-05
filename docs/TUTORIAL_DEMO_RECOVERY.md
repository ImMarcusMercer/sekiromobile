# Tutorial, presentation demo and recovery fixes

Implemented 5 December 2026. [Actual Godot screenshots and recording](tutorial_demo_evidence/index.html).

## Play

- **Tutorial:** Single Player → Training → Guided Training. Seven short exercises in one Celestial Court arena: basic attacks → blocking → deflecting → Mikiri → second-jump counter → deathblow → airborne lightning return. Successful combat results advance the lesson; the first sweep-dodge jump does not complete the head-stomp exercise. Failed attempts can be retried safely, and a knockdown displays the directional Roll instruction. No rewards or owned supplies are spent.
- **Demo Mode:** available in the editor and dedicated Test APK. The subsequent 1.10.0 results-screen release hides and disables Demo Mode in normal production exports at the owner's request; its launch entry point also enforces the testing gate. Choose Dusk Father, The Last Oath, or **Fight Both** in that order. Each fight/retry starts fresh with temporary supplies and the equipped character/loadout. No campaign unlock is required or granted; no credits, records or saved inventory are awarded/consumed. The demo preserves the campaign checkpoint. It suppresses the first-run controls popup for presentation. The Last Oath retains its three phases, including phase preparation after posture executions.

## Recording findings and changes

The supplied reference is `docs/gameplay.mp4`, 15.94 seconds, 1918×1146, encoded at 30 FPS. It was inspected in sequential frames, with enlarged HUD views around the heart change and roll. Original footage is preserved locally.

At roughly **3.3 seconds**, a damaging hit coincides with already-low player vitality, followed by a heart decrease and vitality refill. This does **not** establish that posture alone caused the heart loss. Existing posture/stagger paths were already intended to preserve hearts. The vitality-loss entry point now explicitly rejects heart loss while HP remains positive and journals the reason. Legitimate vitality deaths and deliberate deathblow executions remain possible. New tests cover full/overflow posture, guard breaks, nonlethal hits during recovery and genuine lethal damage; this is not an invulnerability change.

The **12–14 second** sequence shows the player getting hit while down/recovering and returning through an awkward interrupted roll/stand. Two state/clock problems are corrected:

1. The recovery animation is sampled from the same physics clock as its unchanged **0.95-second** recovery lock. It reaches the standing endpoint before input unlocks, restores its normal animation callback mode and clears stale skeletal blending.
2. Ordinary damage continues to land during a roll but no longer replaces a half-completed roll with a new prone hold. A new perilous hit, lightning, Father backstab or lethal damage can still interrupt recovery. A spent heart cannot restore the previous life's prone state after vitality is refilled. Directional travel and facing are retained; full posture resets at the protected recovery's end rather than causing a second stagger.

No new damage source, input/RPC verb or attack timing was introduced. Damage values, the 180 ms deflection window, the 90-posture second-jump counter, boss choreography, campaign progression and existing save/economy schemas are retained.

## Implementation and verification

`training_lesson.gd` replaces the old nine-exercise lesson. `game_session.gd`, `main.gd` and `ui/menu_screens.gd` provide public presentation entry/results and the ordered tutorial integration. `fighter.gd` owns the recovery clock, safe state restoration and vitality guard. Deathblow outcome handling also queues the existing Oath phase preparation. Legacy phase/reset test fixtures now explicitly set HP to zero before simulating a vitality death. The broader offline feature test delegates the replaced tutorial sequence to the new real-combat end-to-end test.

- **19 Godot CI suites passed**, including combat, campaign, authority/network transport, Arts, store/menu navigation and the new tutorial/demo/recovery checks. [Receipt](tutorial_demo_evidence/regression-results.json).
- The tutorial test performs real attacks, blocks, deflection, Mikiri, both jumps, an execution and the actual lightning catch/return in the same scene. Demo tests start without any boss unlocks, check fresh supplies and saved-state preservation, and verify Oath phase preparation after executions.
- **96 recovery cases** cover both player models, four fall orientations, four roll directions and 15/30/60 Hz simulation steps, including a damaging hit mid-roll. The existing 32-case directional-distance/facing test also passed.
- **42 graphical layout cases** passed: the existing 36 core menu combinations plus Demo Mode at all six landscape resolutions. Real phone cutouts remain pending.
- The normal-speed recording is **578 frames at 30 FPS (19.3 seconds)**, driven by scripted combat commands through the running scene. It demonstrates all seven exercises, a roll with a mid-recovery hit, the completed standing pose and both demo entries. Fixed-step MovieWriter capture is **not** a real-time Android performance or thermal benchmark.

No APK/AAB was rebuilt, no server was deployed and no changes were committed or pushed. Restart the desktop game to load the new scripts. Physical-phone verification remains pending.

For the current build variants and redesigned result screens, see [Battle Results UI](../BATTLE_RESULTS_UI.md). The screenshots and recordings above document the earlier tutorial implementation.
