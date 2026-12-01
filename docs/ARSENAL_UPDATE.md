# Mortal Blade arsenal and boss counters

Implemented 2026-11-27. Engine: Godot 4.7.2 / GL Compatibility. This is a combat and equipment update, not approval of the broader production-art milestone.

## Controls and shop

Buy these permanent Arts in Store > Arts, then equip them in an Art slot. Existing ownership, save data and the Original Shinobi/Samurai character choices remain intact.

| Art | Credits | Focus | Cooldown | Behavior |
|---|---:|---:|---:|---|
| Spear / Needle Pierce | 90 | 25 | 5s | Long forward thrust; Mikiri counterable |
| Spear / Reaping Crescent | 110 | 35 | 7s | Broad low sweep; jump counterplay |
| Spear / Driving Fang | 130 | 40 | 8s | Bounded advance and two timed spear jabs |
| Hammer / Ironfall | 120 | 40 | 8s | Slow overhead blow with high posture damage |
| Hammer / Crushing Wheel | 110 | 35 | 7s | Broad hammer swing |
| Hammer / Earthbreaker | 150 | 50 | 11s | Ground shock ring; jump or leave its radius |
| One Mind | 180 | 55 | 12s | Hold Art to prepare; release the same slot for draw cut, six rapid cuts and finisher |

One Mind spends focus and starts cooldown on preparation. Taking a hit, losing focus, opening a menu or losing online input cancels it; cancellation does not refund focus. Releasing another slot does nothing. Its direction commits on release; opponents can sidestep, guard, interrupt or escape its reach. Damage still uses real overlap and wall checks, not a cinematic guaranteed hit. Spear/hammer Arts temporarily replace the live weapon and return to the katana afterward.

## Equipment and enemies

Both playable skins receive an open, empty left hip saya and an original Ashen Oath blade stowed in the existing back sheath. The active katana retains its existing grip. During One Mind preparation a temporary sheathed hilt appears at the hip; hands follow its mouth/grip. The blade remains on the back during the Art.

Spear: Bridge Guardian and Thrust Hunter (plus guardian reinforcement waves). Hammer: Gate Warden, Marsh Colossus and Court Sentinel. Existing switch locks, two-hand IK, contact geometry and damage rules apply. These assignments use the existing expanded-boss-weapons preference. Other boss designs are unchanged.

Dusk Father reads delayed, visible charge/thrust tells, prepares a Mikiri and must actually counter a contacting thrust before vaulting. The collision-tested vault lands behind the player and attempts a real backstab: 280–340 HP and 260–330 posture, in addition to the Mikiri posture penalty. On hit the victim recoils, falls face first, remains prone briefly and gets up. The boss waits through that recovery. Stop repeating obvious thrusts, create distance, obstruct the vault or evade after the Mikiri recoil to break the follow-up. A facing lock prevents automatic target lock from spinning the victim through the vault; player movement becomes available after recoil.

The Last Oath responds to a visibly released One Mind with a real lateral dash, followed by a timed guard stance. Holding the Art alone does not trigger the dodge. Committed attacks, recovery, stagger and a five-second response cooldown limit this defense. The compact sidestep is timed to the draw and ends before the rapid cuts, so subsequent contacts are actually guarded. Guard consumes real posture and can break. Both counters use perception latency and line-of-sight checks, not raw keyboard/touch input. They use the advanced-enemy-AI preference.

## Source and provenance

Editable runtime meshes: `assets/weapons/player/*.tscn`. Rebuild source: `tools/build_player_arsenal.gd`. Locally exported interchange copies: `art_sources/player_arsenal/*.glb` (ignored by Git and game import). These four weapon/sheath models are original procedural geometry, with metallic/roughness materials; no external model geometry is copied.

The provided `Downloads/new assets/mortal_blade_high.glb` identifies Sam Carrier and CC-BY-NC-4.0 in its metadata. It was used only to understand the requested weapon category; the archive/model is excluded from export. No claim is made that it is commercially licensed. The GIFs are choreography references; no animation or texture data was extracted into runtime assets. Existing character/katana license status remains documented separately in ASSET_LICENSES.md.

Seven original icon images were generated with `image_gen.imagegen`, then converted by `tools/prepare_painted_icons.gd` into 192×192 runtime RGBA PNGs. Originals and exact prompts: `art_sources/arsenal_icons/`. Runtime: `assets/ui/painted_icons/`. The in-engine icons sheet is `arsenal_evidence/icons.png`.

## Verification and evidence

`tests/arsenal_smoke.gd` validates seven purchases/duplicate safety, icon loading, carry meshes, six visible weapon contacts, One Mind hold/release/wrong-slot/cancel/cooldown, eight-hit sequencing, real Father Mikiri/vault/backstab/prone/recovery and Last Oath draw dodge and actual burst deflect/block contacts. `tests/arsenal_network_smoke.gd` validates authoritative ordered hold/release, duplicate rejection, exactly-once release and timeout cancellation. Existing store, special skill, boss weapon, advanced AI, input stream, compatibility and DTLS transport suites also pass. Vault evasion and obstruction checks pass. Real Nakama/PostgreSQL accounts, room APIs, encrypted two-client combat, production menu entry/return and cancellation pass in the final isolated backend run.

Actual Godot screenshots: `arsenal_evidence/`. Reproduce with `tools/review_arsenal.gd`. The comparison room is deliberately neutral and is not presented as a new campaign arena. `tools/record_arsenal.gd` captures normal-speed gameplay simulation; `combat.mp4` is encoded from Godot's 60 Hz fixed-frame MovieWriter output. This is an animation review, **not a phone or real-time performance benchmark**.

Network contract is now `mortal-blade-arsenal-14`; rules fingerprint: `6541a920140d0bee41a7246ae7aabfff2e18f4b620c32555fb7a8d8dd7cc6bd5`. Update server and clients together. Older source-13 clients are intentionally incompatible. No public online server has been deployed.

Remaining validation: real-phone frame time, touch feel, weapon balance and WAN tests. Animations are original control-rig/IK animation, not motion capture. The face-first fall is an authored root/spine pose rather than physical ragdoll. Equipment fit is verified in the neutral room for both skins; extreme poses may still need refinement. Do not treat this as production-art approval.
