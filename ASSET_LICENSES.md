# Asset license records

## Original Stormlock sidearm and synthesized shot — 29 November 2026

Project-authored locally using `tools/asset_pipeline/build_oath_sidearm.py`; no external geometry, images or audio samples were inputs. Editable Blender source is preserved in ignored `art_sources/oath_sidearm/stormlock_sidearm.blend`. Runtime files are `assets/weapons/oath/stormlock_sidearm.glb` and `assets/sounds/sfx/oath_sidearm.wav`. No third-party attribution dependency was introduced by these original creations. The rigid prop has 4,916 triangles, four parameter-based materials and no image textures, rig or clips. [Integration/provenance report](docs/OATH_STORM_AND_SIDEARM.md) and evidence manifest record hashes and measured statistics. These notes do not grant rights to any pre-existing third-party asset or the reference game's footage.

## New boss package review - 20 November 2026

See [ASSET_CREDITS.md](ASSET_CREDITS.md) for exact supplied-file attribution,
component restrictions and modification notices, and
[BOSS_ASSET_MANIFEST.md](BOSS_ASSET_MANIFEST.md) for technical status.
Live publisher metadata identifies the supplied Last Oath Shogun as a Fortnite
model posed for printing; the complete model is blocked, irrespective of its
publisher CC BY label. Mortal Blade high/low remain noncommercial, and Animated
Wolf clips remain on provenance hold. None was imported into production or the
new playable lab. Bridge and Mist copies are isolated and excluded from export.

## Supplied Samurai default - 20 November 2026

The user explicitly selected the supplied root `samurai.glb` as the official
default player. This is the Xiaoyuyao model, not the Grab3D research character.
Its embedded metadata identifies [samurai by 小玉耀 (Xiaoyuyao)](https://sketchfab.com/3d-models/samurai-3876ba2ad649407a9fcdc30f9484c2aa)
under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
Attribution, source and license links, and modification notice are displayed
under Options > Asset Credits. Original metadata, source hash and conversion
manifest are retained in `assets/characters/samurai/SOURCE.json`.

`tools/prepare_samurai_runtime.py` removes the presentation ground and duplicate
sword, retains one supplied katana plus body geometry and skin weights, and
resizes textures to 1K with transparency preserved. At the user's request the
supplied katana is now mounted on the existing live weapon control. Inspection
found two identical katana meshes and no separate sheath; the existing game
sheath is retained. The original source and its extracted copies are excluded from
APK export; the prepared runtime model and its textures are included.

The Samurai publisher credits Glennosaurus for the katana; that credit is now
also shown in the game. Its independent component license has not been verified;
the embedded CC BY 4.0 notice applies to the supplied model as published. The
original source is preserved locally. The design-reference concern remains below;
user selection and local testing do not independently establish uploader
ownership or certify production art quality.

## V2 — 20 November 2026 (supersedes any inferred V1 clearance)

Only the files explicitly listed below were newly downloaded. Research approval
is not integration approval. The V2 ZIP contains CC0 originals/studies and our
own test evidence; it contains no Shuriken, Blendkit, BOOTH or restricted standalone
models. The earlier V1 section below remains a historical record.

| Files / publisher | Exact evidence | Rights and concerns |
| --- | --- | --- |
| Ninja rigged GLB and .blend — Grab3D | [Rigged LICENSE](https://grab3d.com/dl/ninja-rigged/LICENSE.txt), [manifest](https://grab3d.com/dl/ninja-rigged/manifest.json), copies in `art_source/asset_selection_v2/originals/` | CC0-1.0; attribution optional. Manifest discloses AI-generated mesh/textures, Meshy auto-rig and Blender cleanup. No claim of hand-authored topology or independent IP clearance |
| Samurai rigged GLB and .blend — Grab3D | [Rigged LICENSE](https://grab3d.com/dl/samurai-rigged/LICENSE.txt), [manifest](https://grab3d.com/dl/samurai-rigged/manifest.json), local copies | CC0-1.0; attribution optional. Same AI provenance, plus publisher-added finger rig. Rights granted only to extent publisher holds them |
| Japanese House GLB — Grab3D | [LICENSE](https://grab3d.com/dl/japanese-house/LICENSE.txt), local copy; publisher catalog metadata | CC0-1.0; procedural Blender-script origin; no attribution required |
| Japanese Bridge GLB — Grab3D | [LICENSE](https://grab3d.com/dl/japanese-bridge/LICENSE.txt), local copy; catalog metadata | CC0-1.0; procedural origin; no attribution required |
| Reduced Ninja/Samurai lab studies | Derived from the above CC0 GLBs by local decimation script; editable study sources and conversion log retained | Research derivatives; CC0 source rights permit sharing. Do not attribute these conversions to the original creator as their work. They are not production approvals |

### Untested or excluded V2 sources

- [Japanese Samurai Warrior w2 — Dr toxic](https://www.blendkit.com/asset-gallery-detail/f4d4ba28-c542-4be7-b346-5d7e033ef168/) is marked Free / Royalty Free on its specific page. This is not CC0. [Provider license](https://www.blendkit.com/docs/licenses/) permits commercial derivative projects without mandatory attribution, while restricting asset resale. No model file was obtained or included; preserve the accepted download terms before any source-file distribution.
- [Japanese House — ali alipour](https://www.blendkit.com/asset-gallery-detail/cc49adb8-f86d-4f19-808c-f50538c818c6/) and [Japanese House Gate — Sun CG](https://www.blendkit.com/asset-gallery-detail/bc9e05b6-7471-4a1f-bf9a-95138eb3e263/) likewise display Free / Royalty Free. No downloaded archive, source material inspection or raw-file redistribution clearance is asserted.
- [Raytracing Temple — motimoti3d](https://booth.pm/en/items/5105947) explicitly releases its distributed data under CC0. The normal free-download link required sign-in. No asset archive obtained, no file/Godot test, no redistribution here.
- [Shuriken free model license](https://shuriken.studio/legal/models), version 2026-11-13: permits commercial projects and modifications, no credit required; prohibits standalone model/asset-pack redistribution. AI-made provenance is disclosed. Not CC0, not downloaded, not included in the research ZIP.
- LOWPO Samurai free tier: asset-specific itch page declares CC0; free FBX pair has no animations. Paid animation/source tiers excluded. No files downloaded.
- Abderrahim-brs Samurai: explicit noncommercial restriction; rejected.
- styloo Ninja: current page requires payment despite stale free search results; rejected under no-budget scope. No paid download attempted.
- Remon Gabriel's Anime Samurai: free/Royalty Free page has Naruto/Sasuke tags and EEVEE-specific shading; original-character rights unresolved, not recommended or downloaded.
- No ripped game assets, account tokens, private download credentials, paid files or unlicensed reuploads were used.

`downloads.json` records exact requested URLs, SHA-256 and failed requests.
`production_integrity.json` verifies the game files were unchanged during V2.
Checked 19 November 2026. Research/staging only. No legal guarantee about uploader ownership is implied by a platform license label. Do not use extracted commercial game models. No purchased assets or project dependencies.
## Per-model records
Official metadata snapshots: `art_source/asset_selection/<model-id>.json`. Each includes the actual license object and creator. CC BY 4.0 permits commercial use and adaptation with attribution and indication of changes; preserve these records for exported and source distributions. Do not claim endorsements.
| Asset | Creator | License evidence / source |
| --- | --- | --- |
| [RONIN](https://sketchfab.com/3d-models/ronin-1ba5693b714c4e9fbf5f3689b16909ae) | dj256 | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); [per-model API](https://api.sketchfab.com/v3/models/1ba5693b714c4e9fbf5f3689b16909ae) |
| [Lowpoly_samurai_rigged](https://sketchfab.com/3d-models/lowpoly-samurai-rigged-1c4ccd5c4ba0490f8c126977a77d7eee) | 07_MYsT_00 | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); [per-model API](https://api.sketchfab.com/v3/models/1c4ccd5c4ba0490f8c126977a77d7eee) |
| [FREE 3D Samurai Model](https://sketchfab.com/3d-models/free-3d-samurai-model-878fd7d143cb423db4a880463cc363d4) | wartan3d | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); [per-model API](https://api.sketchfab.com/v3/models/878fd7d143cb423db4a880463cc363d4) |
| [samurai](https://sketchfab.com/3d-models/samurai-3876ba2ad649407a9fcdc30f9484c2aa) | 小玉耀 | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); [per-model API](https://api.sketchfab.com/v3/models/3876ba2ad649407a9fcdc30f9484c2aa) |
| [Samurai](https://sketchfab.com/3d-models/samurai-0ac619b7b276445cb69c1887dd21ede9) | MR.Sirapop | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); [per-model API](https://api.sketchfab.com/v3/models/0ac619b7b276445cb69c1887dd21ede9) |
| [Young female samurai Character](https://sketchfab.com/3d-models/young-female-samurai-character-c9574316ae6a42ce9edc671111f5fedf) | Syed's Creation | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); [per-model API](https://api.sketchfab.com/v3/models/c9574316ae6a42ce9edc671111f5fedf) |
| [Japanese Temple Roof](https://sketchfab.com/3d-models/japanese-temple-roof-930bd96d9a674e2fb1c8f8d9db2746d2) | Tokuwa | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); [per-model API](https://api.sketchfab.com/v3/models/930bd96d9a674e2fb1c8f8d9db2746d2) |
| [Japanese Temple Blender 3D Model](https://sketchfab.com/3d-models/japanese-temple-blender-3d-model-42fd1d27e2b14ef3ab12bc92274849c7) | Dinendra Neyo | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); [per-model API](https://api.sketchfab.com/v3/models/42fd1d27e2b14ef3ab12bc92274849c7) |
| [Japanese Shrine | Temple](https://sketchfab.com/3d-models/japanese-shrine-temple-8c9e6031fc334dac89e436b1975a52ce) | nandana.sethu.10 | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); [per-model API](https://api.sketchfab.com/v3/models/8c9e6031fc334dac89e436b1975a52ce) |
| [Feudal Japanese House](https://sketchfab.com/3d-models/feudal-japanese-house-e157a21ff99f44949ab8a49c65d411e8) | local.yany | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); [per-model API](https://api.sketchfab.com/v3/models/e157a21ff99f44949ab8a49c65d411e8) |

## Supporting assets

- Every Poly Haven entry in ASSET_SELECTION.md (Rough Wood, Roof Tiles 14, Japanese Stone Wall, Leather Red 02, Rough Linen, Metal Plate, Brown Mud Leaves 01 and Leafy Grass): CC0-1.0 as specified by each asset page and [official asset license](https://polyhaven.com/license). Commercial use, modification and redistribution allowed; attribution optional. Roof Tiles 14 is the only downloaded PBR set. The license applies to asset content, not the website logo/trademarks.
- [Kenney Particle Pack](https://kenney.nl/assets/particle-pack) and [Smoke Particles](https://kenney.nl/assets/smoke-particles): respective pages identify CC0. Optional credit: Kenney.nl. Not newly downloaded here.
- [Quaternius Universal Animation Library](https://quaternius.itch.io/universal-animation-library): CC0-1.0 on official pack. Only free Standard is in scope; paid Pro/source are not free deliverables. Not downloaded here.
- [Mixamo official FAQ](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html): permits royalty-free commercial games with free Adobe ID. This is not CC0/open asset licensing. No standalone redistribution proposed; preserve accepted download terms and verify them before packaging source files. No account or animation download was accessed.

## Holds and rejects

Xiaoyuyao's samurai credits another creator's katana and a design reference; the uploader's CC BY label does not independently settle those component rights. Hold pending clarification. Reject noncommercial-only Low Poly Rigged Samurai Character + Sword by Abderrahim_Brs (not downloaded), and all extracted Sekiro/Ghost of Tsushima/Nioh assets regardless of uploader labels. Inspired original work and extracted game assets are not the same provenance claim.

Model attribution template: ?<title> by <creator>, <original URL>, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Changes: <describe actual changes, or 'none; publisher thumbnail used for review'>.? Metadata/preview evidence is in staging. No attribution record here authorizes integration before owner selection.


## Arsenal update (2026-11-27)

Ashen Oath blade, hollow hip saya, Reed Yari and Iron Mountain hammer are original procedural geometry generated by `tools/build_player_arsenal.gd`; no third-party model geometry was imported into these four runtime TSCNs. Original skill icon artwork was generated with image_gen.imagegen; prompts and full-size sources are retained in `art_sources/arsenal_icons/`, with 192x192 runtime copies in `assets/ui/painted_icons/`.

The supplied `mortal_blade_high.glb` identifies Sam Carrier and CC-BY-NC-4.0 in embedded metadata. It is not integrated or shipped. The back sword is an independently constructed original mesh. Reference GIFs supply motion direction only; no source game animation/model data is included by this update. Existing character/katana rights questions listed above remain unresolved by this weapon update.

## Ravine Bridge environment ? 27 November 2026

Original local bridge/temple/ravine geometry and sky, with Poly Haven CC0 wood/rock material maps. See [runtime source/license inventory](assets/environments/ravine_bridge/LICENSES.md) and [implementation/evidence](docs/RAVINE_BRIDGE_UPDATE.md). No new third-party character models or restricted assets were promoted.
## Environment map kit (28 November 2026)

All five arenas and the hunt-ground visual variant reuse original project geometry plus verified cached CC0 Poly Haven Wood Planks / Rock Face 03 maps. Earth, ceramic and skies are original procedural project assets. [Exact sources, creators, license terms and modifications](assets/environments/map_kit/LICENSES.md), [original download receipts](assets/environments/map_kit/original-texture-receipts.json), and [technical evidence](docs/MAPS_UPDATE.md). No new external geometry, cloud generation or uploads were used. Production visual/device acceptance is pending; restricted character-source exclusions remain unchanged.
