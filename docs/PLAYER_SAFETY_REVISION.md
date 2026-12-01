# Player rig, One Mind and arena safety revision

> Later update: [directional recovery and Samurai shoulder attachment repair](DIRECTIONAL_ROLL_SHOULDER_REPAIR.md), including the updated network build.

Implemented 28 November 2026. [Actual Godot screenshots and normal-speed videos](player_safety_revision_evidence/index.html).

## Player repairs

Original Shinobi fingers now use relative curl rotations without applying the rest rotation twice. Samurai preserves its authored native finger-chain shape instead of inheriting incompatible global finger rotations. Its glove remains a supplied closed grip, not a newly sculpted hand. Mesh weights and compatible skeletons remain intact.

Both models turn the torso during thrust windup. Forward hand targets follow the animated body offset; arm IK is re-solved after smoothing during attacks and skill preparation. The offhand is shifted clear of the hip carry.

648 pose samples passed finger-shape, palm attachment and thrust forearm clearance checks on the visible rigs. Minimum inflated torso-proxy value: 1.01375 (outside >= 1). Samurai native finger-rest error: 0.0000169 native rig units. Guard regression passed 1,320 poses; both gait and Samurai compatibility checks passed. These are bone/proxy tests, not exhaustive mesh self-collision or cloth simulation. Extreme poses and armor overlap still require visual testing.

## One Mind

Hold retains slow movement. Release combines the upward cut with a collision-aware forward dash capped at 1.10 m. The existing 1.3-second pause and six rapid cuts remain. Attack may queue the sideways dash slash during the burst, or trigger it up to 1.50 seconds after the burst ends. The recovery/ready stance persists through this window. The follow-up costs no second focus charge; damage is unchanged.

Both recordings show successful follow-up input 1.40 seconds after the burst, with approximately 1.10 m opening movement. Tests cover early, late and expired inputs, duplicate authoritative input edges, all seven purchased Arts and The Last Oath dodge/block response.

## Arena safety

Eight-meter invisible collision walls protect current arena edges. Visible field/hunt rock blockades and court/practice stone coping complement existing rooftop rails, monastery walls and bridge end barriers. **Ravine Bridge west/east cliffs remain open for intentional jumps and falls**, as requested. Its north/south ends remain protected.

Physics checks cover high-edge rays, walking, jumping and dashing; Bridge side rays remain clear. Low/Medium/High retain identical safety collisions. Shared PBR materials and MultiMesh batches reduce repeated draw submissions. Central spawns and existing floors remain; outer boundary collisions intentionally change in this revision.

Editable packed sources: `art_sources/blender_work/maps_revision/boundary_rocks.blend` and `boundary_wall.blend`. Six exported Low/Medium/High GLBs: `assets/environments/map_kit/boundary_*`. Generated locally through Blender MCP, reusing existing CC0 material sources recorded in the map kit LICENSES.md. Rock geometry is 240 triangles Low / 360 Medium and High; stone coping is 960 triangles per repeated segment. These are geometry counts, not measured device performance.

## Compatibility and limitations

Network build: `mortal-blade-arsenal-16`. Rules fingerprint: `7639d9e738db8032f1fa7e01af402d2ea05a4f31202cfee8cb836d89cdbd5b8f`. Updated clients and authoritative server must match. No server deployment or WAN test was performed.

Evidence uses actual Godot GL Compatibility rendering. Fixed-60-Hz normal-speed video captures are not device FPS measurements. No APK rebuild or physical Android benchmark was performed. Production visual approval remains pending owner review.

Targeted pre-change backup: `builds/player_safety_revision_backup/before.zip`. No commit or push. Clean test logs and machine-readable receipts accompany the gallery.
