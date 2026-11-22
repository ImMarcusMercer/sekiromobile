> **Current phone-test revision:** Black Wolf is disabled and excluded from builds; both Twin Beasts waves use the first playable wolf model. Twelve active appearances remain. See [PHONE_FEEDBACK_UPDATE.md](PHONE_FEEDBACK_UPDATE.md). Earlier thirteen-model results below are historical.

# Boss visual QA — experimental phone build

The assigned models are integrated for user testing. They are **not certified production-quality art**. Functional smoke checks are passing; detailed deformation, material and physical-device acceptance remain PARTIAL/UNTESTED.

[Actual engine gallery](docs/boss_integration_runtime/index.html) and [raw checks](docs/boss_integration_runtime/checks.json).

## Known limitations

- Automatically weighted robes, armor, fingers, shoulders, hips and knees can pinch or intersect in extreme poses. No manual professional weight painting is claimed. RONIN material detail is inconsistent in the supplied scene; some pieces are solid colors. Its alternate figure is preserved separately.
- Native rigs have different finger counts and twists. Palm targets and finite matrices are not perfect fingertip wrapping or contact-quality proof. Some source attachments are hidden in favor of existing live game weapons.
- Colossus/Demon fist choreography and quadruped gait are experimental authored skeletal motion/IK. Some pose transitions and foot/paw plants can still slide or snap under rapid turns and interruptions.
- The dragon retains its prior logical encounter/collision proxy. The long visible body does not have newly authored per-segment hurtboxes. Its swimming clip and attack layering are a first integration, not a finished creature encounter redesign.
- Mist and Orc emit approximate specular/glossiness conversion warnings. The prepared RONIN emits a normal/base-color UV-set warning; exact source-shader parity is not established.
- The full second-wolf base mesh remains 1.91M triangles and the demon 388k. GPU memory, frame pacing, thermals and crashes on low-end devices are deliberately unresolved until hardware testing.
- New-model gameplay samples are short per-boss snippets, not complete winning fights or exhaustive combo/recovery certification. Existing Bridge full-encounter evidence remains historical evidence for that adapter.
- Wolf source animation provenance is unresolved, so supplied curves were completely removed. Separate mesh provenance and RONIN's source-component provenance remain release review concerns. Last Oath's explicitly Fortnite-derived replacement and Mortal Blade remain blocked.

## Results

Actual assigned encounter loads, 390 sampled poses, unchanged weapon roots, player melee and normal boss AI attacks passed. Seven existing strict suites and the Samurai regression passed. These do not turn every visual row into PASS. Original source files and a Git checkpoint are retained.

Android acceptance must come from the real phone. The dedicated Boss Test build displays measured FPS, recent frame p95 and Godot CPU allocations, and writes `user://boss_device_metrics.jsonl`. Allocations exclude GPU memory and are not total Android process RAM. No device FPS or performance score is claimed here.
