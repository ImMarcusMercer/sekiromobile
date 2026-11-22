# Asset credits and restrictions

The following publisher credits apply to the experimental runtime copies. Original GLB metadata and public API snapshots remain under `art_source/boss_integration_v2/`; source hashes and conversion notices are under `art_source/boss_integration_runtime/`. CC BY labels are publisher claims, not independent ownership adjudication.

| Role | Creator | Source | License |
|---|---|---|---|
| Gate Warden - Orc | Riltariki (https://sketchfab.com/Riltariki) | [Low-poly orc](https://sketchfab.com/3d-models/low-poly-orc-62f1637181cb4f6aa38897f5b7ab5edf) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Gate Warden - Giant | luch.pok (https://sketchfab.com/lvintoniyak) | [Lowpoly Giant Warrior (rigged)](https://sketchfab.com/3d-models/lowpoly-giant-warrior-rigged-66588f8fd6f64212abe49c7c6cababa9) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Storm Heir | dark_igorek (https://sketchfab.com/dark_igorek) | [Shadowflame Samurai](https://sketchfab.com/3d-models/shadowflame-samurai-03def921ed814b3a9de5c5962b86a45c) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Hall of Echoes | creator424 (https://sketchfab.com/creator4241) | [Monk](https://sketchfab.com/3d-models/monk-a37a0ea77f654aee830920ed148ec0f2) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Marsh Colossus | Robin.Mikalsen (https://sketchfab.com/Robin.Mikalsen) | [TROLL](https://sketchfab.com/3d-models/troll-a2b22d2fd97e4f63909fcb9fb8cb53d6) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Mist Sentinel | bigrad1 (https://sketchfab.com/bigrad1) | [Warriror Monk](https://sketchfab.com/3d-models/warriror-monk-e7280e57dd9a4ce08bdcb671d1b66147) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Dusk Father | dj256 (https://sketchfab.com/dj256) | [RONIN](https://sketchfab.com/3d-models/ronin-1ba5693b714c4e9fbf5f3689b16909ae) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Bridge Guardian | Chenchanchong (https://sketchfab.com/Chenchanchong) | [Female Warrior](https://sketchfab.com/3d-models/female-warrior-4146f2baae544bde97a1cfa2d3c16b28) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Sky Dragon | MAXDESIGN-3D (https://sketchfab.com/MAXDESIGN) | [Chinese dragon](https://sketchfab.com/3d-models/chinese-dragon-a5ad5ec06f43461f95bb93e95fe7553b) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Veil Dancer | infinitymanpk (https://sketchfab.com/infinitymanpk) | [Anime Dancer - Fully Rigged 3D Model](https://sketchfab.com/3d-models/anime-dancer-fully-rigged-3d-model-7b400503a66f4c9bafd267e9f77b05c1) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Twin Beasts - first | emptypen2477 (https://sketchfab.com/emptypen2477) | [Animated Wolf](https://sketchfab.com/3d-models/animated-wolf-0d82257ee1454f87a05458980e43f1b2) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Twin Beasts - second | Pigcraft (https://sketchfab.com/s8819296) | [Black Wolf – Pale-Eyed Fierce Dark Predator](https://sketchfab.com/3d-models/black-wolf-pale-eyed-fierce-dark-predator-d14d5e0957f5450eb025a18635bb0d77) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |
| Ash Demon | sunita.gupta198011 (https://sketchfab.com/sunita.gupta198011) | [Lava Monster (Rigged)](https://sketchfab.com/3d-models/lava-monster-rigged-42b6480b0dec45d8b5aa03b41fb2521c) | CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/) |

## Changes and restrictions

- Native humanoid skins are driven by the existing game animation controls; source clip timing never owns damage. Existing live weapons replace incompatible attached display weapons. The Samurai player continues using its included katana.
- Monk, TROLL, RONIN and black wolf use new smooth four-influence capsule weights and fitted armatures. These are automatic prototype weights, not professional manual weight refinement. Editable source is retained.
- RONIN: one of two figures selected; solid cloth/skin materials corrected from omitted glTF metallicFactor (default 1) to dielectric behavior. A normal/base-color UV-set warning remains.
- Dragon: supplied publisher animation retained; emission reduced for readability. No new damage logic or resized collision added.
- First wolf: all supplied animation objects, accessors and curve binary views stripped. Only newly authored skeletal clips and paw IK run. Publisher model license is CC BY; independent mesh provenance remains unresolved for release.
- Mortal Blade high/low: the entire standalone weapon, every material and embedded map remains restricted by the noncommercial notice. It is not in production resources or the phone-test APK.
- Last Oath Shogun high/low: complete affected Fortnite-derived model remains excluded. Recoloring, renaming or rigging would not clear it.
- Existing Samurai source/katana credits remain under `ASSET_LICENSES.md` and Options > Asset Credits.
- All new runtime creator/source/license/modification records are displayed under Options > Asset Credits. This test integration is not release rights clearance or creator endorsement.
