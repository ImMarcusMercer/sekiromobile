> **Current phone-test revision:** Black Wolf is disabled and excluded from builds; both Twin Beasts waves use the first playable wolf model. Twelve active appearances remain. See [PHONE_FEEDBACK_UPDATE.md](PHONE_FEEDBACK_UPDATE.md). Earlier thirteen-model results below are historical.

# Graphics quality — integrated phone-test models

All rendering presets now use the prepared full-geometry models. The supplied low texture versions are used where available; the high/low source pairs have identical triangle counts. No decimation was applied. RONIN's smaller runtime mesh is one selected figure from a two-figure scene, not a reduced-detail LOD.

| Preset | Render scale | Shadow atlas | Particles | Frame cap |
|---|---:|---|---:|---:|
| Low | 0.6 | Off | 0.35 | 30 |
| Medium | 0.8 | 1024 | 0.65 | 60 |
| High | 1.0 | 2048 | 1.0 | 60 |

These existing settings change rendering cost, not physics, AI, reach or combat timing. Bridge uses its approved low texture model across every preset. Godot-generated distance LOD may still exist on imports; no validated reduced base mesh is claimed.

Options > Graphics includes Downloaded boss models and the Gate Warden appearance selector. Changes apply next match. Turning imported models off restores the prior presentation for comparisons.

## Android Boss Test

`builds/android/SekiroMobile-BossTest.apk` is a separately signed debug test flavor with package `org.sekiromobile.bosstest`. It installs beside the normal app and uses separate Android app data. The debug-only `boss_asset_testing` feature exposes Dev Mode for direct boss selection. Normal Android exports keep Dev Mode hidden.

The test flavor supports ARMv7 and ARM64. Version remains 1.6.0/code 7. GL Compatibility remains selected. The normal export preset retains its prior architectures and package ID. Runtime profiles/calibration/credits JSON are explicitly included; Downloads, lab sources and blocked source models are excluded.

The on-screen performance label and `user://boss_device_metrics.jsonl` report actual engine FPS, frame p95 over up to 300 samples, engine CPU allocation, process/physics time and draw calls. CPU allocation is not GPU memory or total Android RSS. ADB can retrieve the debug file through run-as when a device is attached. Hardware measurement has not been performed by the agent.

Shader caveats: specular/glossiness conversion is approximate for Orc/Mist; RONIN normal/albedo UV-set mismatch remains. Dielectric cloth/skin defaults were corrected on RONIN and excessive dragon emission reduced, without expensive screen effects.
