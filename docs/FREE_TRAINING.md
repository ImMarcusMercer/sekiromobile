# Free training and attachment repairs

2026-11-27.

Open **Single Player → Training / Free Mode**, or the same entry in Dev Mode. Training opens with a setup panel. Choose a controlled model, opponent, behavior, environment, three Arts and two items; press **Apply setup and restart training**, then **Resume training**. Use **TRAINING TOOLS** during play to reopen the panel; Escape closes it.

The sandbox offers 25 character/boss options, including both players, the approved imported boss skins, the alternate Giant Warden, normal enemies and existing creature presentations. They are options, not 25 unique newly made meshes: Last Oath and Memory retain their current approved fallback art, and normal enemies can share base geometry. Black Wolf remains excluded. Restricted or staged art is not promoted by training.

Tools include:

- Direct control with the usual movement, guard, attack, dodge, jump, Art and item controls; swap control with the opponent.
- Idle/guard targets, repeated slash/thrust/sweep, or the selected opponent's normal AI.
- Unlimited resources/cooldowns and player invulnerability, independently configurable.
- Reset positions/refill, weapon preview, left/right/automatic guard preview, a basic attack selector, named moves, phase selection, target stagger for deathblows, and reduced health for healing checks.
- Five existing environments with training lanes, range markers and target posts. The default Training Court has darker stone and softer lighting for readable silhouettes.

Named moves keep their real phase, health, range, cooldown and counter prerequisites. The UI reports when a move is not available; it does not silently remove its combat rules. Creature options use their existing authored runtime presentation and the shared controller, rather than newly authored humanoid animation sets. Staged clips with unverified provenance remain unused.

All loadout grants and supplies are temporary. Training does not purchase/equip characters in the profile, award rewards, unlock memories, record campaign results, alter the checkpoint, or connect to multiplayer. Its setup remains in memory for the running game only. Dev Mode remains hidden in normal exports; the free-training feature is a normal Single Player entry.

## Screenshot repairs

**Left-hip sheath:** attaches to the Samurai's visible native pelvis instead of the hidden 65-bone driver. Native bind scale is accounted for. The mouth sits at the left belt; the closed end trails behind the hip. Original Shinobi retains its own pelvis attachment with the same corrected belt placement. This changes cosmetic attachment only; the back sword, melee damage geometry and attack timings are preserved.

**Dev Mode:** removed the nested content scroll that collapsed the boss list, widened this setup page, shortened the oversized explanatory labels, and scaled the header on shorter screens. Page layout is deferred until entries exist, preventing a heading-only cached scroll height. Bosses and Back remain reachable by touch, wheel and keyboard focus.

[Actual Godot screenshots](free_training_evidence/index.html).

## Verification and limits

- `tests/free_training_smoke.gd`: all 25 options instantiate as controlled actors and accept movement/attacks; verifies the Samurai's native sheath parent, environment setup, tool freezing/resume, unowned One Mind hold/release, reset, temporary supplies and unchanged profile/memories.
- `tests/menu_smoke.gd` and `tests/menu_readability_smoke.gd`: navigation, revised Single Player entry, standard 43% menu width at three viewport sizes, reachable final entry, and touch-scroll ownership.
- Arsenal smoke checks pass, including One Mind and Father/Oath counters. Network compatibility fingerprint remains unchanged.
- `tools/review_free_training.gd`: actual GL Compatibility captures at 1280×720 and 960×540; verifies Dev Mode's single content scroll and reachable bottom. Captures Samurai sheath fit during idle, block and walking.

This is a functional testing space built from existing art. It is not a new production-art milestone or a measured Android benchmark. Imported models retain their existing deformation/armor limitations; creature hit and weapon presentation retains existing shared gameplay approximations. No APK was rebuilt. Local reversible sources: `builds/free_training_backup/source-before.zip`.
