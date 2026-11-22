# Production review — rejected, revision required

**2026-11-20 authorization update:** the user subsequently chose the provided
Samurai as the official default player and authorized compatibility work. That
specific asset is integrated through a presentation adapter. The rejected
procedural candidates discussed below remain rejected, and the broader three-asset
art-quality and Android-performance gates remain open.

The user rejected the player and Last Oath candidates. Their additional armor,
color changes and bounded construction fixes do not meet production quality.
They must not be promoted or propagated. The Dev Mode inspection label explicitly
identifies them as rejected; the normal campaign path remains unchanged.

## Revised approval boundary

Approval requires **all three**: player, Last Oath and Ember Rooftop. Rooftop work
is part of this first milestone, not contingent on a completed character alone.
No expansion into other enemies, bosses or arenas until these three demonstrate
convincing craftsmanship in the actual game. The previous audit/progress text
describing an exclusively character-first environment hold is superseded here.

## Tool limitation and feasible production route

The available procedural garment builders produce low-detail fitted surfaces and
repeated armor strips. Their outputs do not demonstrate professional anatomical
sculpting, tailored cloth construction, retopology or corrective deformation.
Changing their parameters again is not a credible route to the requested finish.
Blender can host the proper production workflow, but the existing automated
builders are not a replacement for that skilled asset-authoring work.

Required work packages, using the existing rig and gameplay contracts:

| Asset | Modeling and deformation | Texture/lighting work | Review evidence |
| --- | --- | --- | --- |
| Player | Refined anatomy/head/hands; pattern-cut jacket with sleeve caps/gussets, fitted small armor and straps; constructed boots; shoulder/elbow/hip corrective weights and shapes | UV layout; sculpted/baked folds and seams; complete skin/cloth/leather/metal albedo, normal, roughness, metallic and AO where useful; authored wear | Neutral front/back/both sides/three-quarter, close face/hands/boots, raised guard and extreme strides, live combat |
| Last Oath | Original fitted layered swordsman costume; asymmetric silhouette with restrained armor; modeled collars/closures; bespoke katana/scabbard and polearm; shaft/torso clearance | Character-specific cloth/skin/hair/lacquer/metal maps; restrained final-heart material change without hiding body | All player views plus sheathing, weapon switch, every Oath contact and recovery/interrupt transition |
| Ember Rooftop | Authored interlocking deck, roof-tile/eave/ridge/support kit, carved trim and ornaments; detailed distant castle and landscape layers; unchanged combat footprint/collisions | UV/atlas and high-to-low normal bakes for aged wood, stone and slate; layered sky/clouds/haze; directional sunlight and balanced ambient fill | Matched old/new cameras; separate neutral-material and final-lighting comparisons; playable floor and boundary verification |

Use an experienced character/environment artist working in Blender (or compatible
sculpt/DCC tools), with texture painting and high-to-low baking in Blender or a
dedicated PBR painting tool. A commissioned original asset or a verified licensed
production asset can provide the foundation; check its rig, mobile costs and
license before integration. No external asset has been purchased, commissioned,
downloaded or represented as completed by this revision.

Deliver editable source, exportable low mesh, UVs, material maps and provenance
together. Prefer a complete well-fitted hero asset over decorating the rejected
shell. Test each revision on the existing 65-bone skeleton before promotion.

## Motion review

`tools/record_combat_review.gd` uses Godot MovieWriter at fixed 60Hz. It sends real
movement, light-input and guard commands against the normal boss AI. It does not
enlarge deflect windows, synthesize damage or retime attacks. This is a normal-speed
**offline-rendered** combat recording, not evidence the machine renders at 60FPS
in real time. The low-cadence WebP comparison is retained only as historical art
inspection, not acceptable evidence of smooth motion.

The recording should expose the current deficiencies, not certify animation.

[Full-speed combat recording](evidence/combat-fullspeed.mp4) contains 842 encoded
frames at 60fps (approximately 14 seconds), rendered offline in 38 seconds.
The journal confirms movement, one successful player attack, eight boss contacts
and an actual perfect deflect. Three player light-input attempts did **not**
produce a full combo under boss pressure: full combo/recovery coverage is still
required. This clip does not certify foot planting or correct grip alignment.
The MovieWriter run reported eight leaked objects / four resources at process
teardown despite scene cleanup; that capture-tool teardown issue remains open.
Normal menu smoke tests passed. The recording is not a clean full acceptance run.

Assess plant/sliding, shoulder/elbow deformation, grip/contact, starts/stops and
recovery frame by frame. Preserve ISSHIN contact metadata, counterplay and damage
ownership when adjusting visual arcs. A later recording must also exercise
final-heart switching and the full polearm repertoire.

## Performance and acceptance

The 8/10 goal remains a subjective target, not an assigned score. No production
asset milestone is passed. No new environment or polished character is claimed.
Device acceptance requires sustained actual play on named Android hardware with
frame-time distributions, memory/thermal observations and Low/Medium/High captures.
Offline MovieWriter and readback-heavy desktop sampling cannot provide that proof.
Keep GL Compatibility, controls, collisions, saves, balance and phase rules intact.
