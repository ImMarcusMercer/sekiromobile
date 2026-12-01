# Map Art Pass 2 ? reproducible review workflow

> **Owner visual acceptance: 28 November 2026.** The owner stated ?Maps are acceptable now.? Pass 2 is now the normal game default and is included in future Android exports. Baseline visuals remain available for rollback. Physical Android performance and a rebuilt APK remain pending. Earlier review-only/exclusion wording below describes the pre-approval evidence snapshot. The later LAN startup patch changes transport loading behavior, not map collision or combat rules.

Read `docs/Map Next Steps/MAPS_REVISION_2.md`, `docs/MAPS_PASS_2_REPORT.md` and the evidence gallery. This candidate is opt-in; the normal campaign and normal APK/AAB exports retain the baseline until owner art approval. Launch with:

```powershell
powershell -ExecutionPolicy Bypass -File tools/Run-Art-Pass-2.ps1
```

This supplies `-- --map-art-pass2` to the existing Godot project. All six arena configurations are available through the existing Reflection/Dev Mode/Free Training paths. The Hunt Ground dressing is the existing Twin Beasts encounter, not another enemy or progression change. Closing that session restores baseline behavior; the preview flag is not saved to the player profile.

Local source build, with no cloud generation:

1. Run `tools/asset_pipeline/Start-3D-Automation.ps1` to start the disposable, loopback-only Blender worker.
2. Run `python tools/asset_pipeline/prepare_maps_pass2_textures.py`, then `python tools/asset_pipeline/prepare_maps_pass2_licensed.py`. The second verifies authorized CC0 downloads/MD5 and preserves original files. Always run the licensed override after procedural preparation.
3. Through the pinned uvx MCP Python environment, run `run_maps_pass2_blender.py`, optionally `--only=temple_hall` (one module per MCP call). All 20 modules and three detail variants are built by default. Use explicit module names for a smaller rebuild.
4. Copy staged `modules/*.glb` to `assets/environments/map_pass2/modules/` and the geometry report alongside them. Keep the existing texture `.import` settings (VRAM compression and mipmaps). Runtime shaders bind shared maps; GLBs do not duplicate the photographs.
5. Run the same runner with `--finish-sources` after changing material images, then `--audit-sources` for editable-source/AO checks and clearly labeled Blender wire QA. Stop the disposable worker afterward.
6. Import using the pinned Godot 4.7.2 console with `--headless --editor --path . --quit`.
7. Run `tests/maps_pass2_smoke.gd`, `tests/graphics_settings_smoke.gd`, `tests/arena_safety_smoke.gd`, campaign and network regressions. The map test checks Low fallback when a requested variant is absent.
8. `tools/review_maps_pass2.gd -- --pass2 --preset=low` (or medium/high) captures actual Godot views. Omit `--pass2` for the live baseline. `tools/capture_maps_pass2_movies.py` records and encodes six combat clips. These offline fixed-60-Hz clips are not Android FPS measurements.

Architecture uses offline eight-ray vertex AO and spatial/material batching. Vegetation uses spatially partitioned MultiMesh instances and alpha scissor; medium/far architectural LOD retains the original source modules. Custom settings persist environment detail, vegetation density, shadow quality and effects quality independently. Scenery changes rebuild while paused, or at the next arena entry; no active combat state is migrated.

Do not enable Tripo generation or upload third-party assets without task-specific cost and rights approval. This run verified local MCP availability and found Tripo authentication required; it did not generate anything remotely.

Rollback: leave the preview off; `builds/maps_pass2_backup/before.zip` holds the pre-task environment/settings/export sources. Restore only task-specific files if later work exists. Existing `ArenaBuilder.use_map_upgrade` fallbacks remain. No commit, push, APK rebuild or server deployment is part of this art review.
