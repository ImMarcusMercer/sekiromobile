# Boss gameplay reference findings

Reviewed 2026-11-29. Analysis only; no encounter, animation, material, phase, damage or networking changes made for this review.

## Sources and limits

Local sources: `Video References/Owl_Father_Short_Gameplay.mp4` (2:35.29) and `Video References/Sword_Saint_Isshin_Full.mp4` (9:16.68). Reviewed full-timeline frame surveys at five-second intervals, then selected exchanges at 0.25–1 second intervals. This is visual sampling, not uninterrupted normal-speed playback, audio analysis, exact frame-data measurement or a source-code inspection of Sekiro. Timestamps below are approximate. Extracted analysis frames and the repeatable extraction helper remain in ignored `asset_staging/boss_reference_review/`; originals are unchanged.

Important identity correction: the Owl clip HUD says **Great Shinobi - Owl**, and the encounter takes place on the castle rooftop. It is not Owl (Father). The player dies, and a second boss phase is not verified. This clip supports general Owl pressure and footwork, but does not establish Father-specific phase changes, fire-owl attacks or the previously requested Mikiri/vault/backstab choreography. Purple feather effects centered on the player must not be interpreted as boss teleportation.

The Isshin recording begins directly with a Reflection of Strength Isshin encounter. It does not show a Genichiro opening encounter. Player death/resurrection near 1:10–1:17 is not a boss phase change.

## Observed exchanges

| Source / timestamp | Visible evidence | Transferable design lesson |
| --- | --- | --- |
| Owl 0:22–0:28 | Close sword pressure, backward airborne disengagement, closing attack and another retreat. | Retreat can preserve initiative; change distance with a purpose instead of simply orbiting. |
| Owl 0:44–0:50 | Projectile contact, closing overhead leap, low landing recovery, player punish, boss guard/deflect and renewed pressure. | A finite punish opportunity should end in a readable defensive response and retaliation, preventing indefinite basic-hit loops. |
| Owl 1:44–1:54 | Separation, player healing, renewed boss approach and airborne overhead attack. | Spacing and recovery choices matter; the boss re-establishes a threat across the gap. This alone does not prove internal input reading. |
| Isshin 0:24–0:32 | Committed thrust/advance, sword exchange, loaded stance and released cutting effect. | Distinguish anticipation, body travel, contact and follow-through. Timing variation needs readable poses. |
| Isshin 1:57–2:08 | First boss deathblow, vitality/posture reset, spear extraction and first polearm actions. | The second boss life introduces a materially different range and weapon vocabulary. |
| Isshin 3:22–3:32 | Airborne approach, wide polearm actions, ranged pressure, separation and another entry. | Mix ranges inside an encounter; a retreat is not automatically permission to chase or heal. |
| Isshin 7:00–7:03 | Second boss deathblow and final-life reset. | Final phase begins at the third life, not at low health within it. |
| Isshin 7:21–7:24 | Aerial lightning attack early in the final life. | Lightning belongs to the final phase from its early exchanges. |
| Isshin 8:18–8:41 | Low boss vitality and high accumulated posture; posture remains high through several gaps and renewed exchanges. | Vitality reduction makes accumulated posture pressure easier to retain. |

## Interpretation: pressure and posture

The bosses control threat, range and rhythm, but the player can earn initiative. Safe attacks, accurate deflections and recognizable recovery punishes still matter. Permanent boss immunity or a boss that always wins its turn would remove that interaction.

The footage supports a health/posture relationship rather than simply a huge posture bar. Healthy bosses can erase intermittent pressure during pauses; lower vitality makes pressure stick. Sustained accurate play can still achieve a posture break before vitality reaches zero. These recordings do not supply exact recovery constants, hidden AI probabilities or proof that every possible attack-spam policy fails.

Recommended direction: reward measured one/two-hit punishes and deflections; let repetitive attacks meet an earned guard/deflect response, spacing change or committed retaliation. Use observable action history and current commitment cues rather than omniscient instant counters to unseen inputs. Preserve finite, legible recovery opportunities.

## Current implementation comparison

- `scripts/enemy_brain.gd` uses sinusoidal orbit/preferred-distance choices. Movement should become more closely connected to attack entry, retreat coverage, re-entry angle and recovery rather than merely adding more orbiting.
- `scripts/ai/enemy_controller.gd` stops ordinary movement during many attack/reaction locks. This contributes to static exchanges. Existing sequence controllers already own some committed motion, so the solution is to extend and connect that ownership rather than add a second independent motion system.
- `scripts/oath_timeline.gd` already has collision-aware committed movement and jump events. Preserve its Fighter/collision authority while aligning animation feet, hips and weapon path to actual displacement.
- `scripts/fighter.gd` already applies vitality-dependent passive posture recovery. `CombatRules.recovery_per_second()` currently supplies 36/28/20/12 posture per second across health bands, with NPC guarding at 1.5 times recovery. Blocked posture is already discounted globally. Measure boss-specific pacing before proposing numeric changes; do not globally alter player/network rules to solve one encounter.
- Existing anti-spam memory and deflection-earned retaliation provide useful foundations. Reference review does not establish that their current in-engine presentation matches the footage.

## Proposed Last Oath phase revision

`ISSHIN.md` currently maps the first two hearts to sword, the last heart to polearm, and storm to below 35% final-heart vitality. `BossMovesets.phase()` likewise returns phase two only at one remaining heart. That differs from this footage.

For the requested reference alignment, propose:

1. First life: sword fundamentals, measured advances, deliberate draw/committed attacks.
2. Second life: sword plus spear and ranged pressure; broader spacing and mixed-rhythm strings.
3. Third life: retain the second-life fundamentals and add lightning from early in the phase, with an earned player counter opportunity.

Retain three boss lives and the existing campaign identity. Do not add the absent Genichiro prelude. Changing phase triggers is an explicit encounter-balance change to document and test separately from visual improvements. No such change has been applied by this review.

## Animation and graphics priorities

1. Full-body authored choreography: planted support foot, hip loading, torso rotation, shoulder/elbow alignment, stable two-hand grip, weapon follow-through and recovery. Avoid solving movement by sliding a posed model or instantly rotating during contact.
2. Purposeful footwork: covered backward steps/leaps, angled re-entry, readable planted turns and recovery steps. Match visual displacement to the existing collision-owning actor.
3. Weapon contact: align the visible blade and guard response with existing authoritative contact times; keep damage emission in the existing combat system.
4. Attack readability: identify thrust/sweep/overhead through body silhouette and weapon preparation before relying on warning icons or particles.
5. Selective effects: short directional steel-contact sparks, weapon-following trails, landing dust and distinct lightning anticipation/release. Avoid long opaque effects hiding hands, feet and hit contact.
6. Surface and lighting consistency: cloth/metal roughness separation, restrained highlights and clear character/background separation. Reference fidelity is not established by particle count or additional triangles.

## Evidence required for a subsequent implementation

Capture matched in-engine before/after exchanges at normal speed: chase versus retreat, basic spam versus deflection response, overhead punish, spear entry/exit, all three Last Oath life transitions and early final-phase lightning. Include front/side/rear grip and foot-plant inspection. Measure boss posture retention across healthy and injured states; compare repeated-attack policies against deliberate attack/deflect play. Keep damage, existing attack contact times, the 180 ms deflect window, saves and network authority unchanged unless a separate gameplay change is explicitly agreed. Physical Android frame-time, memory and thermal validation remains pending until measured on a named device.
