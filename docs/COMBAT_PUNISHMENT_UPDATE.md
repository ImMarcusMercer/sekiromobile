# Boss recovery and perilous-hit revision

Implemented in source on 29 November 2026. No APK rebuilt in this revision. Restart the game to load these changes. Both multiplayer peers must use the updated build.

## Behavior

| Change | Runtime behavior |
|---|---|
| Boss recovery | Boss actors may begin an uninterrupted 1.8-second channel at 60% posture or above, before their posture breaks. Completion removes 30% of maximum posture. Two uses per fight, 20-second cooldown measured from cast start. |
| Channel vulnerability | HP and posture damage still apply. Attacks do not flinch or cancel the channel. Heart loss/death cancels it. It does not spend player inventory or refill at a boss phase/heart change. |
| Recovery presentation | Dusk Father uses a two-hand, upright-katana channel. Other humanoids use the channel or a braced pose, respecting their weapon mounts. Creature adapters use a restrained native channel pose. No new downloaded animation or model is introduced. |
| Spear Pierce | Uses the existing thrust movement owner, at 75% katana lunge speed over the same time window. Collision and target-gap limits still apply. Focus cost, cooldown, contact time and damage are unchanged. |
| Enemy perilous hits | All existing enemy peril categories roll 300–400 HP damage, including warned spin projectiles. Posture values and counter windows are unchanged. Player attack damage is unchanged. |
| Knockdown | A successful, nonlethal enemy perilous HP hit knocks the player away through collision-aware movement and selects a front/back/left/right fall from the incoming direction. The fall lasts 0.8 seconds; afterward a directional dash starts the existing 0.95-second roll/stand recovery. |
| Counter safety | Block, deflect, Mikiri and dodge outcomes do not trigger the new knockdown. Heart-loss presentation takes precedence. Full posture resets after the floor recovery once, preserving the existing prevention of a second stagger. |
| Dragon Flash | The two wind projectiles add zero posture on perfect deflection to either fighter. Deflecting the opening katana slash still applies ordinary deflect posture. Projectile block/hit values are unchanged. |

The captured Father Mikiri/backstab is a separate, non-kanji counter: its existing damage, capture lock, face-first fall and roll controls remain unchanged. Ordinary Dragon Flash projectiles remain ordinary projectiles; their HP damage has not been raised to 300–400.

## Evidence and validation

- [Browsable in-engine evidence](combat_punishment_evidence/index.html)
- [Normal-speed gameplay video](combat_punishment_evidence/gameplay.mp4), 1280×720, 60 frames per second, approximately 14 seconds.
- [Dusk Father channel](combat_punishment_evidence/frame-0110.png), [backward knockdown](combat_punishment_evidence/frame-0460.png), [side-impact sequence](combat_punishment_evidence/frame-0720.png).
- Reproducible capture: `tools/review_combat_punishment.gd`, actual Godot 4.7.2 GL Compatibility, approved existing player and Dusk Father models in Ember Rooftop. Inputs are scripted through the real Fighter/action paths. The recording uses fixed-rate offline movie capture; it is **not an Android performance benchmark**.
- Editable presentation clips: `scripts/combat_recovery_animations.gd`; generated inspection library in ignored `asset_staging/combat_punishment/recovery_controls.tres`. Existing native rigs, imported models and collision ownership are retained. The library contains presentation tracks, not damage callbacks.
- Pre-change source backup: ignored `asset_staging/combat_punishment/source-before.zip`.

Regression logs are under `builds/validation/combat-punishment-*.log`. The targeted core test covers actual 30 and 60 Hz physics: finite boss recovery, delayed restoration and hit immunity; Pierce/katana travel ratio; all four impact orientations, action lock and directional recovery; actual Dragon Flash wave deflections; opening-slash posture punishment; perilous damage bands. Measured unobstructed travel is 4.74375 m for Pierce and 6.325 m for katana thrust at both rates.

All ten affected suites passed without script errors: [core mechanics](combat_punishment_evidence/core-final.log), [combat follow-up](combat_punishment_evidence/followup.log), [boss sequences](combat_punishment_evidence/boss.log), [network actions and poses](combat_punishment_evidence/network-final.log), [peril windup](combat_punishment_evidence/peril.log), [compatibility](combat_punishment_evidence/compatibility.log), [skills/save/inventory](combat_punishment_evidence/skills.log), [reference Arts](combat_punishment_evidence/reference.log), [488-pose reference clearance](combat_punishment_evidence/pose.log), and [648-pose player rig review](combat_punishment_evidence/rig.log). The existing clearance suites validate previously supported combat poses, not an exhaustive visual review of every new boss recovery pose.

The network arsenal test covers authenticated hold/release, duplicate rejection, Mortal Draw and directional floor/roll snapshot round-trips. Snapshot pose assertions allow the existing 80 ms presentation blend to settle. The compatibility, peril windup, special-skill, reference-art, boss sequence and combat follow-up suites check the affected surrounding mechanics.

Network contract is now `mortal-blade-combat-recovery-21`, fingerprint `a12056bce6b49e447fca756d7d4b71c70deb39993ba9748806f6e2a1381b4682`. RPC/input names are retained; snapshots add recovery state and fall orientation. Older peers are deliberately incompatible with the changed combat rules. Existing APK verification reads each build's recorded contract rather than hardcoding the previous contract.

## Remaining validation

Physical Android testing, frame times, thermal behavior and phone controls remain pending. Dusk Father and the player have actual in-engine image evidence here; every other boss recovery pose has not been individually visually approved. The new clips reuse existing control rigs and clearance solvers; they do not constitute a new art-production milestone or a claim of zero clipping across every imported mesh. No campaign model promotion, source animation import, economy change or save migration was performed.

## Suggested next anti-spam changes — not implemented

1. After two consecutive basic-hit flinches, let bosses guard or parry the next basic attack. Keep HP damage and genuine attack-recovery openings meaningful; tune the reset interval through playtesting.
2. After two or three blocked basics, use a clearly telegraphed parry-counter with a cooldown. Base adaptation on observed attack history and the existing delayed perception system.
3. Reward measured offense after deflects, Mikiri and head stomps with safer openings, rather than allowing an endless basic-hit stun loop.

These are proposed tuning values, not verified balance results. Keep counter tells readable: [Mike Stout, Enemy Attacks and Telegraphing](https://www.gamedeveloper.com/design/enemy-attacks-and-telegraphing) explains the role of pre-attack animation and audiovisual cues in giving players a fair defensive response.
