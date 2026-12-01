# One Mind and Dusk Father combat revision

> Later revision: [player repairs, extended One Mind and arena safety](PLAYER_SAFETY_REVISION.md). Earlier collision/timing claims below describe the historical build.

Implemented 27 November 2026. Review the [actual Godot recordings and screenshots](combat_revision_evidence/index.html). Both Original Shinobi and Samurai are covered.

## Controls and timing

Hold One Mind to keep the sheathing stance. Movement remains available at **30% of normal walking speed** (1.2 m/s); walking legs continue beneath the held upper-body pose. Release the skill button to begin the attack.

| Time after release | Action |
|---|---|
| 0?0.35 s | Large upward draw; opening contact at 0.35 s |
| 0.35?1.65 s | Pause: exactly **1.3 seconds from opening contact to first rapid cut** |
| 1.65?2.15 s | Six rapid cuts, 0.10 s apart |
| 1.50?2.27 s | Attack-button press buffers the optional finisher |
| 2.27 s | If buffered, start a large sideways slash and short collision-aware forward dash |
| +0.24 s | Finisher contact; +0.76 s total finisher recovery |

An early attack tap is consumed rather than becoming an unintended thrust. Without a buffered attack, the final sideways slash does not execute. The finisher spends no second focus charge. Existing opening/rapid-cut damage, focus cost, store price and cooldown are retained; the former automatic finisher's damage is now attached to the optional slash. Its forward travel is capped at 0.95 m and stops before an opponent in the lane. Obstructions remain solid.

## Dusk Father choreography

I examined the complete local `docs/owl_mikiri_animation_reference.mp4`, including the finish and fall. The new motions are authored for the existing rigs: thrust catch, initial lift, tucked vault and turn, landing behind, raised-sword wind-up, downward backstab, withdrawal, and progressive face-first collapse. No animation data was extracted from the reference.

The vault lasts 0.95 s and reaches 2.9 m above its starting root height to clear the existing upright collision capsules. Horizontal crossing occurs while airborne. It uses real collision checks and retains the escape/blocked-path cancellation checks. The backstab has a 0.60 s wind-up and 1.10 s recovery; its existing damage is retained. Sword presentation aims at the victim's posed upper back, and the support arm is solved after pose blending.

On a connected backstab, the victim falls over 1.65 s, then **remains face-down**. Waiting, attacking, jumping or pressing neutral dash does not automatically stand them up. Hold a movement direction and press **Dash / ROLL** to play the 0.95 s roll-over and stand recovery. Movement uses ordinary collision. Further hits still deal damage and keep the victim down; a hit can interrupt the roll. No extra invulnerability was added. The animation-finished callback is prevented from resetting a fallen character to idle.

## Validation

- Both player models: slow charge walking, opening-to-burst interval, six rapid cuts, optional finisher, interruption cancellation, real Dusk Father counter, prolonged floor wait, neutral-input rejection, additional damage while down, directional roll and restored control: PASS.
- Authoritative input stream: ordered hold/release, buffered finisher executed once despite repeated packets, timeout cancels preparation, late release rejected: PASS.
- Snapshot round-trip: down state with zero fall time remains down; roll timer/direction and Euler order replicate; standing resets roll orientation: PASS.
- Native Samurai rig: 219 pose samples pass. Revised sequence's maximum palm retargeting error: about 0.00000213 m. This measures matching the driver palm, not universal mesh-intersection freedom.
- Guard regression: 1,320 sampled poses pass the existing inflated torso-proxy check; minimum normalized proxy distance 1.0080. Both walking rigs retain leg lengths within about 0.00000102 m.
- Base-character and network compatibility tests pass. Save/profile data are unchanged.

[Test logs](combat_revision_evidence/logs/arsenal_network_smoke.txt), [machine-readable gameplay checks](combat_revision_evidence/checks.json), and both capture receipts are included in the gallery folder.

## Network and review limits

The combat contract is now **mortal-blade-arsenal-15**. Clients and server must run matching updated code; older builds are deliberately incompatible. Fingerprint: `158590dac16cf78516eccd4bdb9f742c5b374cce56eb038641fdee5a6525b976`.

The videos are actual Godot GL Compatibility rendering in Free Training, captured at fixed 60 Hz and encoded for normal-speed playback. They are scripted repeatable gameplay demonstrations, not phone performance measurements or a public-server test. Each includes a held moving stance, upward slash, pause, burst, buffered finisher, the real delayed AI counter, fall, floor wait and manual recovery.

These are procedural animations fitted to the current models, not a frame-for-frame cinematic recreation or a claim of production art approval. The vault remains intentionally high to clear gameplay capsules. The existing rigid clothing and carried weapons can still intersect the floor during the fall/roll; there is no cloth simulation or ragdoll. The player retains the existing upright gameplay collision capsule while down. Android performance and real internet latency remain untested for this revision. No APK/AAB was rebuilt.

## Reproduce

Run `tests/combat_revision_smoke.gd` and `tests/arsenal_network_smoke.gd` with the project's Godot console executable (`--headless --path . --script <file>`). Capture with `tools/review_combat_revision.gd --write-movie <path>.avi --fixed-fps 60`; pass `-- --original` for Original Shinobi. The default capture uses Samurai. Test fixtures isolate the profile, and captures use Free Training rather than campaign saves.
