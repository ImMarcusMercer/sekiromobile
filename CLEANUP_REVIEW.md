# Project cleanup review

7 December 2026. Quarantine only: no permanent deletion.

Moved **3,177 files in 69 groups (10.44 GiB logical content)**. No move failures.

[Move manifest](todelete/2026-12-07-185547/manifest.json) | [Validation](todelete/2026-12-07-185547/validation.json) | [Review-only assets](todelete/2026-12-07-185547/asset-review.json)

## What moved

| Category | GiB | Files |
|---|---:|---:|
| generated android output | 2.459 | 535 |
| temporary tools or cache | 0.146 | 2,418 |
| old build | 4.563 | 61 |
| old ci download | 1.377 | 3 |
| generated resource export | 0.407 | 1 |
| removed runtime model | 0.111 | 9 |
| raw capture with mp4 | 1.373 | 15 |
| python bytecode | 0.002 | 135 |

The Black Wolf runtime conversion was already excluded after the owner's phone test and absent from the active 12-role model profile. Its textures, import metadata and unused original-motion resource moved together. The original download, editable sources and provenance documents remain; no third-party animation was integrated.

All 15 moved raw AVI captures have matching-basename MP4 copies with duration within 0.15 seconds. The MP4s remain in their published evidence folders. AVI masters are NOT byte-identical duplicates: deleting them forfeits higher-quality re-encoding.

Generated Android intermediates were moved from `android/build/build`; build sources, templates and libraries remain. The next Gradle export will regenerate intermediates. Old CI download archives and redundant historical APK/AAB copies are archived, not part of the current game or server flow.

## Retained deliberately

- Live and approved fallback assets, both player rigs, all 12 active boss models, maps, gameplay scripts and save data.
- Original Downloads, art_source and art_sources; editable Blender files, source backups and licenses.
- Root samurai.glb and textures: authoring tools still consume the original, although gameplay uses the converted model.
- Current production APK, Test APK, Play 1.10.0 AAB, one pre-update Test APK rollback copy, and the historical AAB needed for upload-certificate continuity.
- PlayTest APK: legacy bundle validation still consumes it.
- Current root .godot cache and active cicd-demo/node_modules.
- Published MP4 footage, source references, screenshots, JSON evidence and source/evidence ZIP deliverables.
- Junction-backed baseline projects. The initial broad size estimate followed junctions and overcounted shared live assets/evidence. Those figures do not represent reclaimable space. Linked snapshots and their targets were retained.

**727 additional assets** lacked a complete literal path in scanned runtime text and were left in place. This is a review heuristic, not proof of non-use: dynamic catalogs, constructed paths, embedded GLB dependencies, UID imports, fallbacks and authoring tools must be checked.

## Verification

- Godot import plus combat, campaign and menu suites: PASS.
- Current Test APK: CRC, exact runtime JSON, all 12 active model remaps, source exclusions and Black Wolf absence: PASS.
- Post-check hashes confirm 1,031 protected live/source/current-build files unchanged; metadata confirms all 652 original source files unchanged.
- Python helper suite: 19 passed on Ubuntu/WSL. Windows ran the same suite with 3 Linux-only tests skipped; remaining tests passed. Five cases specifically test quarantine path bounds, file/folder restoration, changed-source retention and overwrite refusal.
- Every moved destination and its file sizes were checked. SHA-256 inventories were recorded before same-volume atomic moves.
- Validation regenerated 3 Python cache directories at their original paths; their older copies remain in quarantine.
- Follow-up rebuild on 7 December 2026: Test debug APK and signed Play AAB both exported successfully as 1.10.1 (code 16), without restoring quarantined files. Gradle intermediates regenerated successfully.
- Both builds passed compiled UI/feature-gate and archive checks. Play bundle passed bundletool validation, package/version, upload-certificate continuity, official release-engine and 16 KB native-library alignment checks. Test APK passed debug-engine, signing continuity, manifest and alignment checks.
- Each fresh build retains the same 1,627 packaged game-resource paths as its 1.10.0 predecessor. No resources were added or removed; 1,624 decompressed resource hashes match. Only generated class/UID caches and the sparse package index differ. This is packaging evidence, not a physical-device gameplay guarantee.
- Neither `todelete/` nor `cicd-demo/` is packaged. See `builds/android/MortalBlade-1.10.1-verification.json`, `results-build-verification.json` and `MortalBlade-1.10.1-resource-comparison.json`.
- Phone boot/performance testing remains pending; no Google Play upload was performed. Quarantined recordings and historical releases retain their archival value even though the rebuilt app does not require them.

## Restoration

Restore all groups:

```powershell
python tools/quarantine_unused.py restore todelete/2026-12-07-185547/manifest.json
```

Restore one historical build:

```powershell
python tools/quarantine_unused.py restore todelete/2026-12-07-185547/manifest.json --only builds/android/MortalBlade-1.9.0.aab
```

The helper checks hashes and refuses to overwrite any original path recreated since cleanup. It reports conflicts and still processes other groups. Regenerated caches may therefore remain quarantined after a bulk restore. Historical scripts or links expecting an archived output need that group restored first.

## Storage and exclusions

**Moving to todelete does not free physical disk space. Nothing has been deleted.** Review per-group deletion policies before removing quarantined content, especially raw recording masters and rollback artifacts. Original downloaded/editable art is outside this quarantine.

The quarantine has a root .gdignore, is ignored by Git and is excluded from all four export presets. The online deployment and new local demo source/workflows remain in place. One legacy APK verifier now tolerates removed Black Wolf metadata while retaining actual package-exclusion checks.

## Moved group index

| Original path | MiB | Category |
|---|---:|---|
| `android/build/build` | 2518.51 | generated_android_output |
| `asset_staging/node24` | 135.77 | temporary_tools_or_cache |
| `asset_staging/local_demo_tools` | 0.71 | temporary_tools_or_cache |
| `asset_staging/local-demo-chrome` | 6.18 | temporary_tools_or_cache |
| `asset_staging/local-demo-chrome-python` | 7.22 | temporary_tools_or_cache |
| `cicd-demo/dist` | 0.05 | temporary_tools_or_cache |
| `builds/android/MortalBlade-1.9.0.aab` | 491.66 | old_build |
| `builds/android/MortalBlade-1.9.0.aab.sha256` | 0.00 | old_build |
| `builds/android/MortalBlade-before-1.8.1.apk` | 380.51 | old_build |
| `builds/android/MortalBlade-before-1.8.1.apk.idsig` | 3.01 | old_build |
| `builds/android/MortalBlade-before-1.8.2.apk` | 510.85 | old_build |
| `builds/android/MortalBlade-before-1.8.2.apk.idsig` | 4.03 | old_build |
| `builds/android/MortalBlade-BossTest-before-1.10.0-20261204-172913.apk` | 493.89 | old_build |
| `builds/android/MortalBlade-BossTest-before-1.10.0-20261204-172913.apk.idsig` | 3.90 | old_build |
| `builds/android/MortalBlade-BossTest-before-1.10.0-20261204-173334.apk` | 493.89 | old_build |
| `builds/android/MortalBlade-BossTest-before-1.10.0-20261204-173334.apk.idsig` | 3.90 | old_build |
| `builds/android/MortalBlade-BossTest-before-1.8.2.apk` | 360.47 | old_build |
| `builds/android/MortalBlade-BossTest-before-1.8.2.apk.idsig` | 2.85 | old_build |
| `builds/android/MortalBlade-MenuReview.apk` | 493.86 | old_build |
| `builds/android/MortalBlade-MenuReview.apk.idsig` | 3.90 | old_build |
| `builds/android/previous-code3` | 125.54 | old_build |
| `builds/android/previous-code4` | 125.81 | old_build |
| `builds/android/previous-code5` | 125.80 | old_build |
| `builds/android/previous-code6` | 125.81 | old_build |
| `builds/android/previous-code8` | 383.21 | old_build |
| `builds/android/SekiroMobile-BossTest.apk` | 411.01 | old_build |
| `builds/android/SekiroMobile-BossTest.apk.idsig` | 3.25 | old_build |
| `builds/android/SekiroMobile.apk` | 124.74 | old_build |
| `builds/android/SekiroMobile.apk.idsig` | 0.99 | old_build |
| `builds/android/SekiroMobile.apk.sha256` | 0.00 | old_build |
| `builds/ci/download-review/MortalBlade-CI-Test.apk` | 491.42 | old_ci_download |
| `github cicd/MortalBlade-CI-Test-e896a9f4b85b3c03c0cf53d68d70b77e531e3523.zip` | 471.47 | old_ci_download |
| `github cicd/MortalBlade-Server-e896a9f4b85b3c03c0cf53d68d70b77e531e3523.zip` | 446.66 | old_ci_download |
| `asset_staging/combat_polish/android-resource-check.zip` | 416.51 | generated_resource_export |
| `assets/characters/boss_models/wolf_two` | 113.79 | removed_runtime_model |
| `docs/3d_automation_evidence/guardian.avi` | 139.98 | raw_capture_with_mp4 |
| `docs/ai_evidence/combat.avi` | 198.03 | raw_capture_with_mp4 |
| `docs/ai_evidence/defense-trials.avi` | 74.88 | raw_capture_with_mp4 |
| `docs/arsenal_evidence/combat.avi` | 64.96 | raw_capture_with_mp4 |
| `docs/boss_integration_runtime/all-models.avi` | 146.37 | raw_capture_with_mp4 |
| `docs/boss_integration_v2/evidence/bridge-combat-aligned.avi` | 100.65 | raw_capture_with_mp4 |
| `docs/boss_integration_v2/evidence/bridge-combat.avi` | 206.99 | raw_capture_with_mp4 |
| `docs/combat_revision_evidence/original.avi` | 80.87 | raw_capture_with_mp4 |
| `docs/combat_revision_evidence/samurai.avi` | 81.24 | raw_capture_with_mp4 |
| `docs/player_guard_update/directional-guard.avi` | 43.77 | raw_capture_with_mp4 |
| `docs/player_guard_update/guard.avi` | 51.45 | raw_capture_with_mp4 |
| `docs/player_model_update/after.avi` | 41.91 | raw_capture_with_mp4 |
| `docs/player_model_update/before.avi` | 42.53 | raw_capture_with_mp4 |
| `docs/ravine_bridge_evidence/ravine-combat.avi` | 62.19 | raw_capture_with_mp4 |
| `docs/visual_rebuild/evidence/samurai-default.avi` | 70.04 | raw_capture_with_mp4 |
| `asset_staging/boss_reference_implementation/baseline_project/tools/__pycache__` | 0.22 | python_bytecode |
| `asset_staging/boss_reference_implementation/baseline_project/tools/asset_pipeline/__pycache__` | 0.10 | python_bytecode |
| `asset_staging/cicd-review/python/pypdfium2/__pycache__` | 0.01 | python_bytecode |
| `asset_staging/cicd-review/python/pypdfium2/internal/__pycache__` | 0.02 | python_bytecode |
| `asset_staging/cicd-review/python/pypdfium2/_helpers/__pycache__` | 0.16 | python_bytecode |
| `asset_staging/cicd-review/python/pypdfium2_cfg/__pycache__` | 0.00 | python_bytecode |
| `asset_staging/cicd-review/python/pypdfium2_cfg/_shared/__pycache__` | 0.01 | python_bytecode |
| `asset_staging/cicd-review/python/pypdfium2_cli/__pycache__` | 0.08 | python_bytecode |
| `asset_staging/cicd-review/python/pypdfium2_raw/__pycache__` | 0.12 | python_bytecode |
| `asset_staging/cicd-review/python/yaml/__pycache__` | 0.25 | python_bytecode |
| `asset_staging/cicd-review/python/_yaml/__pycache__` | 0.00 | python_bytecode |
| `backend/deploy/__pycache__` | 0.01 | python_bytecode |
| `builds/online/python/yaml/__pycache__` | 0.25 | python_bytecode |
| `builds/online/python/_yaml/__pycache__` | 0.00 | python_bytecode |
| `cicd-demo/test/__pycache__` | 0.04 | python_bytecode |
| `cicd-demo/tools/__pycache__` | 0.03 | python_bytecode |
| `tools/__pycache__` | 0.24 | python_bytecode |
| `tools/asset_pipeline/__pycache__` | 0.10 | python_bytecode |
| `tools/ci/__pycache__` | 0.04 | python_bytecode |
