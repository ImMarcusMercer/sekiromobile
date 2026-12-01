# Staged visual adapter / animation contract

Current combat presentation work is documented in [COMBAT_POLISH_UPDATE.md](COMBAT_POLISH_UPDATE.md). Its original Blender control library is consumed by the existing source/native adapters. It does not promote the staged Guardian mesh or replace the network schema. The explicit owner-requested zero/90-posture two-jump sweep correction is separately fingerprinted. This document's Guardian pilot evidence remains historical and separate.

The existing `Fighter`, `CombatRules`, `BossMoveSequence`, weapon controller and network authority own gameplay. Art exports do not supply damage callbacks, replace attack timers or change colliders.

The Female Warrior pilot has **76 native bones and no source animation clips**. Existing controls drive the existing **65-bone gameplay skeleton**, then `scripts/boss_models/bridge_skin.gd` applies native rest corrections, limb mapping, grip fitting and foot targets. This is bone/rest-space retargeting, not copying animation tracks onto arbitrary names.

The live adapter now exposes a small `create_skin_model()` factory. Its default path remains unchanged. The excluded test-only subclass supplies a staged PackedScene and otherwise uses the same adapter methods. The live campaign registry never references the staged export. Variant selection occurs at scene creation; Medium/High map to the same Low resource. No mid-attack mesh/skeleton replacement is installed.

The test manually owns Fighter and effect clocks once per 60 Hz simulation tick. Animation players use manual advancement for repeatability; effect `_physics_process` handlers are disabled for automatic updates and invoked once by the harness. Neither introduces another runtime authority.

For pose comparison, both adapters receive identical source bone poses. Their BoneAttachment socket transforms are refreshed before measurement: otherwise the deferred engine socket update produces a false hand-position mismatch. With that correction, the genuine Blender export differs by roughly 0.00000385 m at the sampled joints.

Current checks: 60 samples across 12 clips, 30 simulated idle seconds, locomotion and turns, ten block contacts, perfect deflection, all six Guardian move IDs, current spear presentation, Mikiri and sweep jump counter, posture-break/deathblow poses, final-heart phase transition, quality changes during an attack, identical hurt volume, protected user saves and unchanged combat fingerprint. Exact timings and limitations are in [BOSS_VISUAL_QA.md](BOSS_VISUAL_QA.md).

The ~59-second silent MovieWriter video runs at normal simulation speed. Its 60 FPS output rate is fixed; it does not measure real-time Android performance. Owner review of cloth, anatomy, fingers, contact readability and foot sliding is still required. No source Twin Beasts animation or Sekiro animation/model data was imported by this pipeline.
