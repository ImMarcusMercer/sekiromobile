# Production Art Pass 2 ? source and license inventory

> **Owner visual acceptance: 28 November 2026.** The owner stated ?Maps are acceptable now.? Pass 2 is now the normal game default and is included in future Android exports. Baseline visuals remain available for rollback. Physical Android performance and a rebuilt APK remain pending. Earlier review-only/exclusion wording below describes the pre-approval evidence snapshot. The later LAN startup patch changes transport loading behavior, not map collision or combat rules.

Status: opt-in review candidate; excluded from current Android export presets. No new third-party model geometry or animation is used.

| Source | Creator | License / attribution | Files used and modifications |
|---|---|---|---|
| [Wood Planks](https://polyhaven.com/a/wood_planks) | Amal Kumar | CC0 1.0; attribution optional, retained | Existing verified shared diffuse, OpenGL normal, roughness and AO; 512/1024 derivatives under map_kit |
| [Rock Face 03](https://polyhaven.com/a/rock_face_03) | Dario Barresi; Rico Cilliers | CC0 1.0; attribution optional, retained | Existing shared rock PBR maps; material tints and UV scale |
| [Kloofendal 48d Partly Cloudy Pure Sky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) | Greg Zaal; Jarod Guest | CC0 1.0; attribution optional, retained | Original 8K tonemapped JPEG preserved; resampled equirectangular 512/1024 JPEG derivatives |
| [Pine Tree 01 ? maps only](https://polyhaven.com/a/pine_tree_01) | Rico Cilliers; Rob Tuytel | CC0 1.0; attribution optional, retained | Original 1K twig alpha/diffuse/normal/roughness and bark diffuse/normal/roughness/AO preserved. Needle spray cropped from atlas (0,0,240,448), matching alpha composed, then resampled 256/512. Bark resampled 512/1024. The 17M-triangle tree model was not downloaded or integrated. |
| Original project geometry, blossom/maple/susuki cards, thatch/water maps, shaders and layouts | Mortal Blade local project pipeline | Original project work; no third-party model license introduced | 20 editable Blender modules, 60 GLBs, technical derivatives and native Godot layout/batching code |

[Poly Haven license](https://polyhaven.com/license): CC0 assets permit commercial use and modification; attribution is optional. The photographic source author and asset-page links are retained above. Publisher asset pages and API metadata were checked on 28 November 2026. Exact authorized public download URLs, publisher MD5, local SHA-256 and original sizes are in the source receipts; all downloaded originals remain under `asset_staging/maps_pass2/originals/`.

`asset-manifest.json` records exported formats, triangles, material counts, file sizes, hashes, AO color presence, source paths and static/unrigged status for every module. Shader wind/water are original runtime motion; no animation clips or skeletons are included. The source `.blend` files contain packed textures and editable module geometry.

The gallery's external reference photographs were inspected for composition only. They are not runtime textures, are not packaged as licensed game assets, and must not be promoted as source material. No copied Sekiro model, texture or animation; no Tripo generation, credits or external upload occurred. Existing restricted weapon/creature sources and Black Wolf exclusions remain unchanged.

Godot binds shared PBR maps by material identifiers. Opening a raw exported GLB alone does not reproduce the complete runtime materials; use the supplied adapter in the existing project, or the packed Blender source for editing.
