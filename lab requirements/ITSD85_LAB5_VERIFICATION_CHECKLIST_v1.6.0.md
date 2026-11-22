# ITSD 85 Mobile Game Lab — Project Verification Checklist

**Project:** Sekiro-Mobile  
**Baseline report:** `projectstate.md` — Android preset `version/name` **1.6.0**, snapshot **2026-11-09**  
**Assessment scope:** *ITSD 85 Lab: Mobile Game with Level Progression and Offline/Online Multiplayer* (39-page lab, Oct. 20, 2026)  
**Status:** **ASSESSED: OFFLINE DESKTOP PARTIAL; PHONE ACCEPTANCE NOT TESTED; ONLINE DEFERRED; AUDIO REPLACEMENT PLANNED**  
**Project modifications made by this assessment:** **Checklist, project-state policy note and evidence files only; no gameplay, audio assets, Android permissions or export settings changed.**  
**Separate assignment:** The 31-page Automated CI/CD lab has its own checklist and is *not* scored here.

## How to use this file

1. Start by documenting the **exact current source commit AND uncommitted changes**. The project-state report describes a working tree, not just Git HEAD.
2. Rebuild the Android APK **from that exact working tree**; the APK described in the report predates the latest moveset changes.
3. For each item, execute the test rather than assuming it passes from a code reference. Mark `[x]` **only after seeing evidence**.
4. Put screenshots, short videos, logs, and test output in a stable evidence folder (e.g. `docs/lab5/evidence/`) and record its path in the test log.
5. Re-run relevant smoke checks after fixes. **Source presence ≠ pass; desktop smoke test ≠ Android verification.**

### Status legend
- **Reported:** implemented according to `projectstate.md`, but not independently verified here.
- **Partial:** parts reported; full acceptance behavior not established.
- **Missing:** explicitly unimplemented according to the state report.
- **Unknown:** state report insufficient; inspect source and run test.
- **Verified (desktop):** reviewer-run checks with saved output; only the expressly tested desktop criterion is checked. This is not Android or instructor acceptance.
- **Deferred:** explicitly excluded from the current offline review by user instruction; still pending if required by the final lab rubric.
- **Not evidenced:** required material was not supplied or found in the inspected workspace; no claim is made about material held elsewhere.


## Assessment scope decision - 2026-11-09

Per the user's follow-up, **online integration is soon to be implemented and excluded from the current offline assessment**. R7, R8.2-R8.6 and R9.9 are deferred; the online portions of checkpoints, playtesting and demonstration remain pending. **Current commercial-game audio is temporary and soon to be replaced**; do not treat its presence as a completed release-asset requirement.

This scope adjustment does not waive the instructor's original mandatory requirements. The original checklist wording is retained for traceability. The full lab cannot be marked PASS while its required online/device/submission evidence is absent. No instructor exemption was supplied. This assessment uses this checklist as its rubric; it does not certify an independent page-by-page review of the lab PDF.

**Current offline decision: PARTIAL / PHONE VALIDATION PENDING.** **Full-lab submission decision: NOT READY.** Three narrowly scoped desktop criteria are verified; no R1-R10 group has complete acceptance evidence. Online and audio replacement are planned work, not current offline failures. Other gaps include Credits/GDD, phone testing, playtest data and submission artifacts.

### Evidence index

Evidence folder: [docs/lab5/evidence/2026-11-09](../docs/lab5/evidence/2026-11-09/).

| ID | Evidence | Scope |
| --- | --- | --- |
| S1 | [Source/build identity](../docs/lab5/evidence/2026-11-09/source-build.json), [Git status](../docs/lab5/evidence/2026-11-09/git-status.txt), [working-tree hashes](../docs/lab5/evidence/2026-11-09/working-tree-manifest.json) | HEAD plus dirty/untracked files, not a clean release commit; captured before checklist edits |
| S2 | [Source audit](../docs/lab5/evidence/2026-11-09/source-audit.json) | Source/configuration findings; source presence alone is not a runtime pass |
| B1 | [Source/build identity](../docs/lab5/evidence/2026-11-09/source-build.json) | Fresh hash of existing APK; no new export; Nov. 7 build metadata |
| D0 | [ADB device inventory](../docs/lab5/evidence/2026-11-09/adb-devices.txt) | No connected Android devices at assessment time |
| T1 | [Progress test](../docs/lab5/evidence/2026-11-09/progress-test.txt), [wrapper](../docs/lab5/evidence/2026-11-09/verify_progress.gd) | Five distinct catalog stages; sequential saves/rewards and corruption recovery; isolated temporary profile |
| T2 | [Campaign test](../docs/lab5/evidence/2026-11-09/campaign-test.txt), [wrapper](../docs/lab5/evidence/2026-11-09/verify_campaign.gd) | Automated stage entry/objectives, scripted victory/results, rewards, Reflection supplies and reload; isolated test paths |
| T3 | [Test result summary](../docs/lab5/evidence/2026-11-09/test-results.json) | Both processes exit 0; PASS output and no SCRIPT ERROR/assertion failures found |

Desktop checks use Godot 4.7.2 on Windows. T2 deliberately reduces enemy vitality to exercise victory; it is **not** a normal-play difficulty, full manual completion, touch or visual-readability test. No fresh APK, phone recording, external playtest or paper was produced during this evaluation.

## A. Ten mandatory acceptance requirements (R1–R10)

### R1 — Five or more distinct, progressively harder levels
**Baseline from projectstate.md:** Reported. `projectstate.md` describes **54 stages (45 normal, 9 bosses)**; consistent difficulty and on-device accessibility are not established.  
**Source to inspect:** `scripts/campaign_catalog.gd`, `scripts/main_menu.gd`, `scripts/main.gd`, stage/encounter rules.

- [ ] **R1.1** A fresh profile can enter Level 1 and complete it.
  - **Assessment: Partial.** Fresh-profile stage entry and a scripted victory passed on desktop (T2); enemy HP was reduced by the test, so normal-play completion is not demonstrated.
- [x] **R1.2** Levels **1, 2, 3, 4, and 5** exist and each has a distinct encounter or difficulty change.
  - **Assessment: Verified (desktop).** T1 executed Levels 1-5 catalog checks: novice, scout, sentinel, hunter and elite, each with a concrete goal. Progressive balance and phone accessibility remain unmeasured.
- [ ] **R1.3** Instructor can play Levels 1–3; Levels 4–5 appear in recorded demo footage.
  - **Assessment: Not tested.** No instructor-play session or Levels 4-5 demonstration footage supplied.
- [ ] **R1.4** Combat encounters are winnable, no softlock; progression curve is understandable.
  - **Assessment: Partial.** Earlier all-54-stage regression is reported in projectstate.md; this assessment did not play through the difficulty curve or certify all encounters winnable.

**Pass evidence:** Stage-select screenshots for 1–5, five stage test records, short video comparing progression/difficulty.  
**Result:** Blocked - distinct stages verified on desktop; normal-play, footage and phone acceptance missing.

### R2 — Clear objective displayed at the start of each level
**Baseline from projectstate.md:** Unknown. Encounter goals/objectives exist, but visible goal text at stage entry is not confirmed.  
**Source to inspect:** `scripts/encounter_mechanics.gd`, `scripts/main.gd`, HUD/notifications, stage catalog.

- [ ] **R2.1** Level 1 displays a concrete objective immediately when started (e.g. “Defeat all enemies”).
  - **Assessment: Partial.** T2 checks the Level 1 objective label at entry; main.gd:309 includes title and goal. No rendered phone screenshot was captured.
- [ ] **R2.2** Every one of Levels 2–5 displays the correct objective before interaction.
  - **Assessment: Partial.** T2 enters Levels 2-5 and checks their objective labels; source includes stage-specific goals. Before-input phone visibility is not established.
- [ ] **R2.3** Objective updates when a special encounter demands lantern seals, waves, or other prerequisites.
  - **Assessment: Partial.** encounter_mechanics.gd updates seal progress; main.gd:1158 updates waves. Found a wording mismatch: campaign_catalog.gd still says lanterns in order, while runtime permits any order.
- [ ] **R2.4** Text is readable on the smaller test phone and not hidden by notches or controls.
  - **Assessment: Not tested.** No smaller phone connected; safe-area code is not proof of readability.

**Pass evidence:** Five stage-start screenshots with objective visible; screen recording of a special objective if applicable.  
**Result:** Blocked - objective source/desktop checks support implementation; rendered/device evidence and objective wording correction remain.

### R3 — Win and lose states with complete result UI
**Baseline from projectstate.md:** Partial. Match outcomes/results exist, but required button semantics are not verified.  
**Source to inspect:** `scripts/main.gd`, results/menu UI, `scripts/game_session.gd`.

- [ ] **R3.1** Deliberate loss opens a visible **Try Again / Defeat** result.
  - **Assessment: Partial.** main.gd show_results(false) displays DEFEAT and a retry message; deliberate-loss UI flow not exercised in this assessment.
- [ ] **R3.2** Victory opens a **Level Cleared** result with performance indicator (e.g. score/time/stars).
  - **Assessment: Partial.** T2 verifies visible victory results and Next; source appends time, deflects, counters and damage taken. No rendered result screenshot/video recorded.
- [ ] **R3.3** **Retry** restarts the same level and does not improperly award resources.
  - **Assessment: Partial.** Retry/restart wiring exists; T1 verifies repeat-clear reward idempotence. Result-button interaction was not recorded.
- [ ] **R3.4** **Next** opens the next unlocked level after victory; disabled/hidden appropriately on loss or last stage.
  - **Assessment: Partial.** Next Stage wiring and loss/final-stage visibility conditions exist; T2 verifies Next appears after victory, not every transition/edge case.
- [ ] **R3.5** **Menu** exits safely to the main/level-selection menu.
  - **Assessment: Partial.** Main Menu callback exists; safe exit via the result button not demonstrated on video.

**Pass evidence:** Win and loss videos, both result screens, buttons used on video.  
**Result:** Blocked - results implementation and scripted victory supported; complete win/loss/button demonstration missing.

### R4 — Strictly locked sequential progression
**Baseline from projectstate.md:** Reported. Saved campaign clears and sequential unlocks are described; disabled future stages and lock icons must be checked.  
**Source to inspect:** `scripts/player_progress.gd`, `scripts/game_session.gd`, `scripts/main_menu.gd`.

- [ ] **R4.1** Fresh profile shows Level 1 unlocked; later levels clearly locked (prefer lock icon).
  - **Assessment: Partial.** T1 checks fresh Level 1 unlocked and Level 2 locked; menu adds LOCKED labels and disables future stage buttons. No fresh-menu screenshot.
- [ ] **R4.2** Locked levels cannot start through tapping or alternate menu paths.
  - **Assessment: Partial.** T2 rejects start_campaign_stage(2) on a fresh profile; menu preview/confirm also check unlocks. All alternate UI paths not exercised.
- [ ] **R4.3** Clearing Level N unlocks Level N+1, and not Level N+2.
  - **Assessment: Partial.** T1 checks Level 1 unlocks Level 2 and rejects an initially locked Level 3 completion; source uses predecessor-clear checks. A complete N/N+1/N+2 UI sequence is still needed.
- [ ] **R4.4** Failing a level does not unlock its successor.
  - **Assessment: Partial.** Loss path clears checkpoint and returns without recording a win; no deliberate failure/unlock assertion was run.
- [x] **R4.5** Unlock policy works even when levels are replayed and rewards cannot be duplicated.
  - **Assessment: Verified (desktop).** T1/T2 verify repeated completion does not duplicate first-clear rewards and progression survives profile reload. Phone UI acceptance remains separate.

**Pass evidence:** Before/after screenshots; save state; stage-select interaction video.  
**Result:** Blocked - desktop unlock/reward checks pass; required UI/phone progression sequence missing.

### R5 — Persistent local progress after force-closing
**Baseline from projectstate.md:** Reported. Save files include `user://player_profile.json`, `user://offline_checkpoint.dat` etc.; actual Android restart persistence not verified.  
**Source to inspect:** `scripts/player_progress.gd`, `scripts/game_session.gd`, save/load initialization.

- [ ] **R5.1** Clear Level 2 on a phone; Level 3 unlocks.
  - **Assessment: Not tested.** Desktop campaign progression is exercised by T2; this requirement explicitly needs a phone.
- [ ] **R5.2** **Force-stop** the app (not just pause) and relaunch; Level 3 remains unlocked.
  - **Assessment: Not tested.** No Android force-stop/relaunch evidence.
- [ ] **R5.3** XP, credits, inventory, loadouts and earned Arts persist correctly.
  - **Assessment: Partial.** T1 verifies stock, skill points and cleared-stage persistence; T2 checks profile/unlock reload. Complete XP/loadout/Arts phone roundtrip not run.
- [ ] **R5.4** Practice/Trial temporary supplies do **not** write to owned inventory.
  - **Assessment: Partial.** T2 verifies Reflection healing and retries leave owned profile stock unchanged. Trial behavior is reported historically, not rerun here.
- [x] **R5.5** Corrupted/missing save file has a safe fallback or recovery path.
  - **Assessment: Verified (desktop).** T1 tests missing-profile defaults, backup recovery, corrupt primary/backup fail-closed behavior, and failed-write rollback.
- [ ] **R5.6** Changing display title/version does not silently move or orphan the profile.
  - **Assessment: Partial.** Report now follows Android 1.6.0; runtime title remains v1.5 and user-data directory is unchanged. A future runtime-title rename has no demonstrated migration test.

**Pass evidence:** Before/after video; test log; save/load smoke result.  
**Result:** Blocked - desktop save/recovery checks pass; Android force-stop/full-profile persistence and rename safety unverified.

### R6 — Offline gameplay works in airplane mode
**Baseline from projectstate.md:** Reported offline architecture; on-phone airplane-mode test missing.  
**Source to inspect:** campaign startup, asset loads, save paths, offline mode selection.

- [ ] **R6.1** Enable airplane mode **before opening** the app; launch succeeds.
  - **Assessment: Not tested.** No phone airplane-mode cold launch; desktop headless startup passed.
- [ ] **R6.2** Choose Play Offline; enter, win, lose and retry a level without networking.
  - **Assessment: Partial.** Offline campaign is functional in T2; navigation is Single Player > Campaign rather than literal Play Offline. Airplane-mode play/win/loss/retry untested.
- [ ] **R6.3** Save, close and relaunch with airplane mode still enabled; progress remains.
  - **Assessment: Not tested.** No airplane-mode save/relaunch capture.
- [ ] **R6.4** No loading hang, failed network dependency, login demand or unhandled errors.
  - **Assessment: Partial.** No network implementation/login requirement found; focused desktop tests completed without script errors. This does not certify phone startup.

**Pass evidence:** Uncut airplane-mode screen recording showing phone status, gameplay, relaunch and saved unlock.  
**Result:** Blocked - offline architecture and desktop startup supported; airplane-mode phone test absent.

### R7 — Two Android phones share one actual multiplayer match
**Current assessment:** **DEFERRED / SOON TO BE IMPLEMENTED.** Online integration is excluded from this offline assessment; the current source has no connected multiplayer gameplay.  
**Lab-mandatory option:** **Option A: Phone A hosts, Phone B joins over the same Wi-Fi**. Laptop dedicated hosting does not replace it.  
**Source to inspect when developed:** LAN/ENet manager, lobby, multiplayer input/event replication, authority, disconnect cleanup.

- [ ] **R7.1** Two physical phones run the same current build and connect to the **same Wi-Fi**.
  - **Assessment: Deferred: online integration.** Excluded from current offline assessment by user instruction; Task 5 planned implementation. No phone-hosted LAN match is claimed.
- [ ] **R7.2** Host starts a listening ENet session; displayed host LAN IP is usable by guest.
  - **Assessment: Deferred: online integration.** Excluded from current offline assessment by user instruction; Task 5 planned implementation. No phone-hosted LAN match is claimed.
- [ ] **R7.3** Guest joins by IP; lobby shows both connected users.
  - **Assessment: Deferred: online integration.** Excluded from current offline assessment by user instruction; Task 5 planned implementation. No phone-hosted LAN match is claimed.
- [ ] **R7.4** Same match and arena start on both devices.
  - **Assessment: Deferred: online integration.** Excluded from current offline assessment by user instruction; Task 5 planned implementation. No phone-hosted LAN match is claimed.
- [ ] **R7.5** Each device can see the other player's actions/position update during an actual fight.
  - **Assessment: Deferred: online integration.** Excluded from current offline assessment by user instruction; Task 5 planned implementation. No phone-hosted LAN match is claimed.
- [ ] **R7.6** Host authority or a trusted server resolves hits, deaths and final winner; no divergent results.
  - **Assessment: Deferred: online integration.** Excluded from current offline assessment by user instruction; Task 5 planned implementation. No phone-hosted LAN match is claimed.
- [ ] **R7.7** Both phones show consistent match-end result and can return safely to menu.
  - **Assessment: Deferred: online integration.** Excluded from current offline assessment by user instruction; Task 5 planned implementation. No phone-hosted LAN match is claimed.
- [ ] **R7.8** Online item use and inventory policy follow the mode contract (ranked stock vs private practice stock); do not silently implement ranked rewards in casual LAN.
  - **Assessment: Deferred: online integration.** Excluded from current offline assessment by user instruction; Task 5 planned implementation. No phone-hosted LAN match is claimed.

**Pass evidence:** **Two-phone side-by-side video** showing lobby, both viewpoints, combat and same final result.  
**Result:** Deferred - online integration excluded from current offline assessment; remains pending for final lab.

### R8 — Offline/Online mode selection and graceful network errors
**Baseline from projectstate.md:** Partial UI scaffolding; actual connect/error flows missing.  
**Source to inspect:** main menu, mode select, lobby, network-error handling.

- [ ] **R8.1** Main menu clearly offers Offline and Online modes.
  - **Assessment: Partial.** Single Player and Multiplayer menu entries exist. Online subtree states it is currently unavailable; no working online mode claimed.
- [ ] **R8.2** Online opens a functional Host/Join lobby with IP entry and visible status.
  - **Assessment: Deferred: online integration.** Host/Join, connection errors and disconnect handling are not implemented; exclude from current offline assessment, retain for final lab scope.
- [ ] **R8.3** Joining while Wi-Fi is off shows a clear error **without freezing/crashing**.
  - **Assessment: Deferred: online integration.** Host/Join, connection errors and disconnect handling are not implemented; exclude from current offline assessment, retain for final lab scope.
- [ ] **R8.4** Unreachable host or invalid IP times out and returns to mode select.
  - **Assessment: Deferred: online integration.** Host/Join, connection errors and disconnect handling are not implemented; exclude from current offline assessment, retain for final lab scope.
- [ ] **R8.5** Host leaves mid-match: guest gets an informative message and safe return path.
  - **Assessment: Deferred: online integration.** Host/Join, connection errors and disconnect handling are not implemented; exclude from current offline assessment, retain for final lab scope.
- [ ] **R8.6** Guest leaves mid-match: host gets a clear outcome and can cleanly restart/leave.
  - **Assessment: Deferred: online integration.** Host/Join, connection errors and disconnect handling are not implemented; exclude from current offline assessment, retain for final lab scope.

**Pass evidence:** Videos of successful entry and at least two failure/disconnect scenarios; errors checked in logs.  
**Result:** Partial / Deferred - mode menu exists; online lobby/errors/disconnects deferred.

### R9 — Current build runs on a real phone, fixed orientation, touch controls
**Baseline from projectstate.md:** Partial. Existing APK is version 1.6.0 but **older than latest source changes**. Current build and physical-device performance unverified.  
**Source to inspect:** `export_presets.cfg`, project display settings, `graphics_quality.gd`, touch UI and controllers.

- [ ] **R9.1** Rebuild an APK from the current working tree and record commit, build date, hash, Android version name/code.
  - **Assessment: Not tested.** Existing APK hash freshly measured (B1), but no new export was made. Its Nov. 7 build metadata predates the latest working-tree changes.
- [ ] **R9.2** APK installs, launches and enters a playable scene on **Phone 1**.
  - **Assessment: Not tested.** ADB inventory D0 contains no connected Android devices.
- [ ] **R9.3** Same APK installs and runs on **Phone 2** (different screen size/OS desirable).
  - **Assessment: Not tested.** Second phone unavailable; same-build installation not tested.
- [ ] **R9.4** Orientation stays fixed as specified and UI respects safe areas.
  - **Assessment: Partial.** Project specifies landscape orientation and expand/canvas_items scaling; safe-area layout code exists. Physical orientation/fit not tested.
- [ ] **R9.5** Joystick, Attack, Deflect, Dash, jump, deathblow, item/Art, pause and menu are tappable and responsive.
  - **Assessment: Not tested.** Touch controls exist in source; multi-touch/device responsiveness not tested.
- [ ] **R9.6** Visuals, font and touch targets remain usable on the smaller phone.
  - **Assessment: Not tested.** No smaller-phone font/target-size measurement.
- [ ] **R9.7** Frame pacing is acceptable during real deflect-heavy battles; record FPS and worst stutters where possible.
  - **Assessment: Not tested.** No real-phone FPS/frame-time or stutter capture.
- [ ] **R9.8** Battery/heat acceptable after **10 minutes** of play on each phone.
  - **Assessment: Not tested.** No ten-minute battery/thermal sessions on either phone.
- [ ] **R9.9** Android export enables **Internet** and **Access Network State** for online mode; current report says these are disabled.
  - **Assessment: Deferred: online integration.** Both permissions are currently false in export_presets.cfg. Enable and validate when online integration begins; unchanged during this assessment.

**Pass evidence:** Install/build log, screenshots, 2-phone matrix, 10-minute thermal observations, gameplay capture.  
**Result:** Blocked / Deferred - no current-source Android rebuild or two-phone evidence; online permissions deferred.

### R10 — Minimum title, pause, audio and mobile presentation
**Baseline from projectstate.md:** Mostly reported; requires on-device usability checks.  
**Source to inspect:** menu scenes, Preferences autoload, audio controls, credits, pause/settings.

- [ ] **R10.1** Title/start screen and Main Menu with Play, Settings and Credits are reachable.
  - **Assessment: Partial.** Main menu includes Single Player and Options, but no in-game Credits destination was found. Credits remains an offline presentation gap.
- [ ] **R10.2** Every screen has working navigation/back behavior; Android system Back is handled.
  - **Assessment: Partial.** Desktop Escape/back handlers exist; no explicit Android system-Back notification handler found in inspected menu/match/pause scripts. Device behavior unverified.
- [ ] **R10.3** Every playable level has pause menu with Resume, Restart, Sound on/off and Quit to Menu.
  - **Assessment: Partial.** Pause provides Resume, Restart attempt, Main Menu and Options > Sound; not a direct top-level Sound toggle. Every-level/mobile interaction remains untested.
- [ ] **R10.4** Sound on/off actually mutes/unmutes and persists after relaunch.
  - **Assessment: Reported.** Audio/settings source implements saved toggles; actual mute/unmute and relaunch was not rerun in this assessment.
- [ ] **R10.5** UI is legible and touchable on both phones (lab suggests ~9 mm minimum target and ≥28 px text in 720-wide reference layout).
  - **Assessment: Not tested.** No physical touch-target or readability measurement on two phones.
- [ ] **R10.6** Original/properly licensed assets; in-game Credits and `docs/CREDITS.md` attribute author and license.
  - **Assessment: Partial / audio replacement pending.** Asset source notes exist, but docs/CREDITS.md and an in-game Credits page are absent. Current extracted audio is scheduled for replacement; a complete release attribution audit remains required.
- [ ] **R10.7** No copyrighted Sekiro game assets, character models, logos or commercial sound recordings remain in the release build.
  - **Assessment: Deferred: audio to be replaced.** assets/sounds/README.md and tracked WAV/OGG paths confirm extracted Sekiro recordings remain integrated. Accepted as temporary prototype content for this assessment only; criterion cannot be checked until replacements and a release audit are complete.

**Pass evidence:** Screen-by-screen screenshots on a phone; audio and pause demonstration; license audit.  
**Result:** Partial - offline menu/pause/audio features exist; Credits/back/device checks incomplete; audio replacement planned.

---

## B. Mandatory phone-test matrix (Lab Phase 7)

Fill **Pass / Fail / Not tested**, record model, Android version and test date. Use the **same source-identifiable APK** on both phones.

| Test | Phone 1 (model/OS): not provided | Phone 2 (model/OS): not provided | Evidence |
| --- | --- | --- | --- |
| App installs and opens | Not tested | Not tested | D0: no connected phones; no test evidence |
| Layout fits; nothing cut off | Not tested | Not tested | D0: no connected phones; no test evidence |
| Touch controls respond | Not tested | Not tested | D0: no connected phones; no test evidence |
| Progress saved after force-close | Not tested | Not tested | D0: no connected phones; no test evidence |
| Offline works in airplane mode | Not tested | Not tested | D0: no connected phones; no test evidence |
| Online match between the phones | Not tested | Not tested | Deferred online integration; no device match |
| Frame rate smooth / no visible stutter | Not tested | Not tested | D0: no connected phones; no test evidence |
| Battery/heat acceptable after 10 minutes | Not tested | Not tested | D0: no connected phones; no test evidence |

**Device information:** Neither phone model/OS supplied; no devices connected (D0).  
**APK SHA-256 (existing older APK only):** `2fc7db5f8393f230a1a8aa085eec6b18d3bedd54c30a12ea88d577a84ab43d79`; no current-source APK rebuilt.  
**Build timestamp and HEAD:** Existing APK metadata: `2026-11-07T11:38:43.6187572Z`; assessed source HEAD `6af8ad81e72693f82501ccb22e98731813ae7ea0` **plus dirty/untracked changes (S1)**. APK-to-current-source equivalence is not established.  
**Actual FPS observations:** Not measured; no phone FPS, stutter or thermal data.

## C. Week-by-week checkpoints (evidence, not just code)

- [ ] **Checkpoint 1 (Week 1):** One-page GDD approved by instructor; photo of paper prototype.
  - **Assessment:** Not evidenced: approved GDD and paper-prototype photo not supplied.
- [ ] **Checkpoint 2 (Week 1):** Project cloned by team members; opens in Godot, F5 launches; Git setup.
  - **Assessment:** Partial: local Git/source and headless Godot startup confirmed; team cloning and F5/instructor evidence not established.
- [ ] **Checkpoint 3 (Week 3):** Video shows L1 clear, L2 fail, L3 still locked, L2 clear, L3 unlocked, unlock survives app restart.
  - **Assessment:** Not evidenced: desktop tests do not replace the prescribed unlock/failure/restart video.
- [ ] **Checkpoint 4 (Week 3):** Airplane-mode video including saved progress after app relaunch.
  - **Assessment:** Not tested: no airplane-mode recording.
- [ ] **Checkpoint 5 (Week 4):** Two-phone completed online match; results on both; Wi-Fi-off error demo.
  - **Assessment:** Deferred: online integration and two-phone/error demonstration planned.
- [ ] **Checkpoint 6 (Week 4–5):** Screenshots of all screens on phone + `docs/CREDITS.md`.
  - **Assessment:** Partial: source/UI exists; phone screen captures and docs/CREDITS.md are missing; audio replacement planned.
- [ ] **Checkpoint 7 (Week 4):** Latest APK and complete two-phone test matrix.
  - **Assessment:** Not complete: existing APK is older than source; two-phone matrix is untested.
- [ ] **Checkpoint 8 (Week 5):** 5+ observation sheets, 15-question feedback forms, analysis, three or more fixes, retest with 2 new players.
  - **Assessment:** Not evidenced: no external participant survey/observation/retest package.

**Lab schedule:** Five weeks. **Feature freeze at start of Week 5**—only playtest-driven fixes afterwards.

## D. Playtesting and analysis verification

- [ ] **D1** At least **five participants outside the development team**; participant consent obtained (guardian consent if under 18).
  - **Assessment: Not evidenced.** No participant/consent records supplied or located in the inspected deliverables.
- [ ] **D2** Each tester attempts Levels 1–3 offline, plus an online match; observations recorded (attempts, time, confusion, bugs).
  - **Assessment: Not evidenced.** No external tester observation sheets; online portion deferred.
- [ ] **D3** Each completes the lab's **15-item, five-point Likert survey** and open-ended questions.
  - **Assessment: Not evidenced.** No completed 15-item surveys supplied.
- [ ] **D4** Compute mean and standard deviation, and **n**, for each survey item; note means below 3.5.
  - **Assessment: Not evidenced.** No participant dataset from which to compute mean, SD and n; no invented statistics.
- [ ] **D5** Compute per-level completion rate and mean attempts; review stages below 60% completion or over 4 attempts on average.
  - **Assessment: Not evidenced.** No measured completion-rate/attempt dataset.
- [ ] **D6** Group qualitative themes and count respondents mentioning each theme.
  - **Assessment: Not evidenced.** No qualitative response dataset or respondent counts.
- [ ] **D7** Record **at least three issues/fixes**, including severity and before/after evidence.
  - **Assessment: Partial.** Task logs contain development fixes, but these are not three documented playtest-driven fixes with participant evidence.
- [ ] **D8** Retest the fixes with **at least two new players** and record outcomes.
  - **Assessment: Not evidenced.** No two-new-player retest records.
- [ ] **D9** Use anonymized participant IDs (T1, T2, ...), not identifying names/media in public evidence.
  - **Assessment: Not evidenced.** No participant dataset supplied; anonymization cannot yet be assessed.

## E. Submission, source, research paper and demonstration

### Project/Git and evidence package
- [ ] **E1** A GitHub repo contains the **actual Godot source** and committed work from team members; current build's working-tree state is committed/frozen for review.
  - **Assessment: Partial.** Local Git HEAD and dirty source are captured (S1); many runtime files are uncommitted. Team contributions, remote accessibility and a frozen build commit are not established.
- [ ] **E2** Root `README.md`: pitch, controls, offline/online hosting instructions, Godot/export setup, screenshots, build/release link, playtest results and credits.
  - **Assessment: Partial.** README has controls, offline modes, run instructions and test notes. Functional hosting instructions are deferred; submission links, playtest results, final credits and current screenshots need completion.
- [ ] **E3** `docs/GDD.md`: one-page GDD with genre, core mechanics, stage goals, win/lose, level table, unlocking, offline/online policy, screens, art credits and risks.
  - **Assessment: Missing.** docs/GDD.md was not found. CORE/CREATION design notes are not evidence of the required approved one-page GDD.
- [ ] **E4** `docs/CREDITS.md`: all reused models, textures, animations, music, SFX, fonts; licenses compatible with distribution.
  - **Assessment: Missing / audio replacement pending.** docs/CREDITS.md was not found. Complete author/license attribution and replacement audio before final submission.
- [ ] **E5** Evidence folder includes screenshots, playtest sheets/CSV, phone matrix and GDD.
  - **Assessment: Partial.** This assessment adds source/build metadata, source audit and desktop logs. Required phone screenshots, participant sheets/CSV and GDD remain missing.
- [ ] **E6** No keystores/private keys, passwords, auth tokens, downloaded restricted assets or APK binaries committed improperly.
  - **Assessment: Partial / audio replacement pending.** Tracked filename scan found no APK/keystore/JKS/.env matches; this is not a full secret-history audit. Extracted WAV/OGG assets are tracked and scheduled for replacement.
- [ ] **E7** GitHub release with the graded APK and paper; repository/release links accessible to instructor.
  - **Assessment: Not evidenced.** No graded release URL/paper/instructor-access evidence supplied; no remote publication performed.

### Demonstration
- [ ] **E8** Two-to-three-minute video: title, level progression/unlocks, win/loss, offline airplane mode, two-phone online match.
  - **Assessment: Not evidenced.** No required 2-3 minute video supplied; online segment deferred.
- [ ] **E9** Seven-minute live demo rehearsed: 30s pitch; 2min level unlock; 1min airplane mode; 2min two-phone match; 1.5min playtest findings/fixes.
  - **Assessment: Not evidenced.** No live-demo rehearsal evidence; online segment deferred.

### Publication-ready paper
- [ ] **E10** IEEE conference two-column template; **5–7 pages** excluding appendix.
  - **Assessment: Not evidenced.** No submission paper supplied/found for layout or page-count review.
- [ ] **E11** Abstract 150–250 words; identifies tester count, results and conclusion.
  - **Assessment: Not evidenced.** No abstract/tester dataset supplied.
- [ ] **E12** **At least 12 references** in IEEE style, including **at least 6 from the past five years**; every source cited.
  - **Assessment: Not evidenced.** No paper bibliography supplied; reference count/recency not assessed.
- [ ] **E13** Covers introduction/RQs, related work, game design, implementation, evaluation method, results, discussion, conclusion/future work.
  - **Assessment: Not evidenced.** No research paper sections supplied for review.
- [ ] **E14** Reports mean, SD and n for all 15 Likert items; stage completion metrics, top issues and retest changes.
  - **Assessment: Not evidenced.** No survey/stage metrics or paper reporting them supplied.
- [ ] **E15** Contains labelled figures/tables, source architecture, flow diagram, consent/anonymization statement and appendix evidence.
  - **Assessment: Partial.** projectstate.md contains a source architecture diagram, but required paper figures, consent statement and appendix are not supplied.
- [ ] **E16** Individual contribution log completed for each student; submission links and paper turned in.
  - **Assessment: Not evidenced.** No individual contribution logs or submission receipts supplied.

### Optional bonuses (NOT substitutes for R1–R10)
- [ ] **BONUS** Star-world unlocking, online leaderboard, tutorial, accessibility options or functional Nakama deployment, if desired and actually validated.
  - **Assessment: Partial.** Tutorial and accessibility features exist; no bonus acceptance demo, leaderboard or functional Nakama deployment established.

---

## F. Reproducible project test commands

**For final Android acceptance**, freeze an identifiable working tree and **rebuild the APK**. This assessment ran the focused desktop wrappers listed in the evidence index; the additional example commands below were not all executed. The `projectstate.md` reports an existing older APK dated Nov. 7, 2026, which does not certify the current Nov. 9 source.

```powershell
# Capture version and source identity
git rev-parse HEAD
git status --short

# Known local smoke checks from projectstate.md
godot --headless --path . --script tests/level_combat_smoke.gd
godot --headless --path . --script tests/boss_move_catalog_smoke.gd
godot --headless --path . --script tests/boss_move_effects_smoke.gd

# After a fresh Android export, record the APK checksum
Get-FileHash .\builds\android\SekiroMobile.apk -Algorithm SHA256

# Install current APK on connected Android test phone
adb install -r .\builds\android\SekiroMobile.apk

# Example force-stop for R5 (reopen manually and inspect unlocks)
adb shell am force-stop org.sekiromobile.game
```

**Caution:** Headless regression checks can affect user saves unless isolated. Follow test scripts' save-isolation instructions. Check Godot logs for `SCRIPT ERROR`, assertion failures, and timeouts even when exit code is zero. For multiplayer, **phone A must itself host**; a Windows headless server is an optional additional topology, not a replacement for the required phone-hosted test.

## G. Verification log

All entries dated 2026-11-09 (Asia/Manila); exact capture time, full HEAD and old APK hash are in S1/B1. Tester: Codex automated assessment, not instructor acceptance.

| Check | Source/build | Platform | Req IDs | Result | Evidence | Limitation |
| --- | --- | --- | --- | --- | --- | --- |
| Source/configuration audit | S1 dirty working tree; old APK only | Windows | R2-R10, E1-E6 | Partial; online deferred; audio replacement planned | S1, S2, B1 | No runtime/device pass inferred from code |
| Five-stage/progression/save check | Same runtime tree; no APK | Godot 4.7.2 headless | R1.2, R4.5, R5.5 | PASS within desktop scope | T1, T3 | No phone or difficulty certification |
| Campaign/Reflection regression | Same runtime tree; no APK | Godot 4.7.2 headless | R1/R2/R3/R4/R5 supporting evidence | PASS assertions; group acceptance still partial | T2, T3 | Scripted victories, no UI videos or normal-play completion |
| Device discovery | No current APK installed | ADB | R5/R6/R7/R9/R10 | Not tested: no connected devices | D0 | No model/OS, FPS, thermal or airplane-mode data |

**Current offline gaps:** current-source Android rebuild; two-phone offline validation; readable screen/objective evidence; result-navigation demonstration; explicit Credits and attribution; GDD; playtests/statistics; paper/video/release/contribution evidence. Correct stale ordered-lantern objective text and review Android Back handling. **Deferred work:** online integration, its permissions/error flows and two-phone match demonstration. **Planned replacement:** extracted commercial-game audio before the final release audit.

## Final acceptance gate

These are the original **full-lab** gates, not a score for the reduced offline scope. Online portions remain deferred and audio replacement remains planned; neither is silently marked passed. The current offline review is also incomplete pending phone and submission evidence.

- [ ] All mandatory R1–R10 tests have saved PASS evidence.
- [ ] A **single current APK** has been run and evaluated on **two phones**.
- [ ] All required Week 1–5 checkpoints and playtest evidence are attached.
- [ ] Two-phone LAN match, disconnect/error behavior and airplane-mode save tests have been witnessed.
- [ ] Submitted GitHub release, video, paper and contribution evidence match the tested build.

**Reviewer:** Codex (automated source/desktop assessment)  **Date:** 2026-11-09, Asia/Manila  **Decision:** **NOT READY for full lab; offline assessment PARTIAL.**
**Critical open issues:** Current APK/two-phone evidence, offline UX/credits, participant evaluation and submission artifacts. Online integration deferred; audio replacement planned. No instructor waiver or final acceptance claimed.

---

## Source references

1. *ITSD 85 Lab: Mobile Game with Level Progression and Offline/Online Multiplayer*, Oct. 20, 2026: requirements pp. 2–3, level flow pp. 13–14, LAN mode pp. 16–20, UI/build/test matrix pp. 21–23, playtesting pp. 24–26, schedule/rubric/deliverables pp. 26–29, research/submission pp. 29–35.
2. `projectstate.md`, version **1.6.0**, snapshot **Nov. 9, 2026**, including uncommitted local changes, architecture, feature inventory, historical test evidence, and outstanding limitations.

This file is a filled **acceptance assessment**. T1/T2 document the desktop tests actually run; other items retain their stated limitations. It is not instructor acceptance and does not change the game runtime, online integration or audio assets.
