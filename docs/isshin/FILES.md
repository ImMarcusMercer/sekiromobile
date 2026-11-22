# Files for this implementation

New runtime scripts:

- `scripts/oath_move_data.gd` — 14 scoped recipes, phase/branch/once/range data.
- `scripts/oath_timeline.gd` — absolute clocks within BossMoveSequence.
- `scripts/oath_animations.gd` — editable keyframe authoring/load adapter.
- `scripts/oath_equipment.gd` — original polearm, sheath/hilt and switching states.

Updated existing runtime files (pre-existing user changes retained):

- `scripts/boss_move_catalog.gd`, `scripts/boss_move_sequence.gd`,
  `scripts/boss_move_effects.gd`, `scripts/enemy_brain.gd`.
- `scripts/fighter.gd`, `scripts/base_character_pose.gd`,
  `scripts/enemy_appearance.gd`, `scripts/encounter_mechanics.gd`.
- `scripts/combat_camera.gd`, `scripts/main.gd`, `scripts/weapon_trail.gd`.

Editable and runtime assets:

- `art_source/oath/last_oath_polearm.blend`.
- `assets/weapons/oath/last_oath_polearm.glb`, its import metadata and `SOURCE.json`.
- `assets/characters/animations/oath_choreography.tres` (34 clips).
- `art_source/isshin_before_implementation/` (nine initial script snapshots).

Tools and tests:

- `tools/animation_preview.gd` (existing preview subject/weapon/marker support).
- `tools/build_oath_polearm.py`, `tools/build_oath_animations.gd`.
- `tools/oath_review.gd`, `tools/oath_clip_review.gd`, `tools/document_oath.gd`,
  `tools/test_oath.ps1`.
- `tests/oath_test_fixture.gd`.
- Extended `tests/boss_move_catalog_smoke.gd`, `boss_move_sequence_smoke.gd`,
  `boss_move_effects_smoke.gd`, `animation_preview_smoke.gd`.
- Added isolated-fixture setup to existing `tests/level_combat_smoke.gd`,
  `animation_continuity_smoke.gd`, `combat_smoke.gd`.
- Godot-generated `.uid` metadata for new scripts.

Documentation and evidence:

- `ISSHIN.md` (implementation/quality-target links; original proposals retained).
- `docs/runtime_movesets.md`, `docs/new_moveset_inventory.md`.
- `docs/art_overhaul/NEXT_GRAPHICS_TARGET.md` and refreshed imported-asset inventory.
- `docs/isshin/IMPLEMENTATION.md`, this list, test logs, review JSON and actual PNG
  captures under `docs/isshin/evidence/` (excluded from engine imports).

`campaign_catalog.gd`, `boss_movesets.gd`, `combat_rules.gd`, `combat_geometry.gd`,
original character/katana assets, save schema and Android version were inspected
and not changed for this implementation.
