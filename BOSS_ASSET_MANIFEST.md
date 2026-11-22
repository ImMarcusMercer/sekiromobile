> **Current phone-test revision:** Black Wolf is disabled and excluded from builds; both Twin Beasts waves use the first playable wolf model. Twelve active appearances remain. See [PHONE_FEEDBACK_UPDATE.md](PHONE_FEEDBACK_UPDATE.md). Earlier thirteen-model results below are historical.

# Boss model integration manifest

Updated 20 November 2026. **Experimental models are now enabled by default for the assigned campaign/reflection/seasonal encounters.** The user explicitly authorized live integration without triangle-count gating. This supersedes the earlier isolated-pilot status. It is not production-art or Android performance approval.

Checkpoint: `8fde10f`, tag `pre-boss-model-integration-20261120`. Integration branch: `work/boss-model-integration-20261120`. Source downloads remain unchanged.

| Boss / appearance | Source file | Runtime triangles | Native skin bones | Integration |
|---|---|---:|---:|---|
| Gate Warden - Orc | `gate_warden_1_low.glb` | 21,590 | 97 | Enabled; experimental |
| Gate Warden - Giant | `gate_warden_2_low.glb` | 43,130 | 105 | Enabled; experimental |
| Storm Heir | `storm_heir_low_quality.glb` | 74,032 | 147 | Enabled; experimental |
| Hall of Echoes | `hall_of_echoes_low.glb` | 33,692 | 50 | Enabled; experimental |
| Marsh Colossus | `colossus_low.glb` | 61,174 | 50 | Enabled; experimental |
| Mist Sentinel | `mist_sentinel_low.glb` | 26,896 | 73 | Enabled; experimental |
| Dusk Father | `dusk_father.glb` | 170,227 | 50 | Enabled; experimental |
| Bridge Guardian | `bridge_guardian_low.glb` | 21,976 | 76 | Enabled; experimental |
| Sky Dragon | `sky_dragon_low.glb` | 50,553 | 273 | Enabled; experimental |
| Veil Dancer | `veil_dancer_low.glb` | 33,030 | 138 | Enabled; experimental |
| Twin Beasts - first | `twin_beasts_1.glb` | 35,323 | 154 | Enabled; experimental |
| Twin Beasts - second | `twin_beasts_2_low.glb` | 1,909,436 | 21 | Enabled; experimental |
| Ash Demon | `ash_demon_low.glb` | 388,398 | 25 | Enabled; experimental |

All appearances were loaded in their actual assigned encounter with 30 finite pose samples each, real player melee and a normal AI attack check. This is functional evidence, not a complete visual-quality verdict.

## Status table

| Boss | Import | Rig | Movement | Combat | Low | High | QA |
|---|---|---|---|---|---|---|---|
| Gate Warden - Orc | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Gate Warden - Giant | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Storm Heir | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Hall of Echoes | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Marsh Colossus | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Mist Sentinel | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Dusk Father | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Bridge Guardian | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Sky Dragon | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Veil Dancer | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Twin Beasts - first | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Twin Beasts - second | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Ash Demon | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| The Last Oath supplied Shogun | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED |
| Memory of the Father new assignment | BLOCKED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | BLOCKED |

Rig PARTIAL means a functioning weighted skin exists, with automatic weights or remaining deformation/grip/cloth limitations. Movement/Combat PARTIAL distinguish successful automated mechanics checks from complete manual visual acceptance. Low/High PARTIAL mean the existing rendering presets work with the same full-geometry runtime model; no new reduced mesh is claimed.

## Source and geometry policy

- All available low texture versions are used across rendering presets. They retain the supplied full base geometry. No decimation or polygon budget was applied.
- RONIN contains two side-by-side alternative figures. One complete figure is selected and rigged for Dusk Father; the supplied pair is preserved in `father_supplied_pair.blend` and the original download. The lower runtime triangle count is alternate-figure selection, not retopology.
- Monk, TROLL, RONIN and the second wolf have new experimental weighted rigs and editable `.blend` files.
- Orc native left-hand parenting was repaired while preserving global rest placement. Its original source is untouched.
- The first wolf retains its mesh/skin, but all 98 supplied animations, unused animation accessors and their binary views are removed. New original motion clips are used. Its separate mesh ownership still needs release provenance review.
- Last Oath remains on the existing working costume/rig: uploader explicitly identifies the selected Shogun as a Fortnite model posed for printing. Mortal Blade remains excluded as CC BY-NC. Memory of the Father remains unchanged because no separate replacement was assigned.

[Full original-file inventory](docs/asset_selection_v2/new_assets_scan.json), [checks](docs/boss_integration_runtime/checks.json), [evidence gallery](docs/boss_integration_runtime/index.html).
