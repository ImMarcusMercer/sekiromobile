# Sekiro-Mobile — Boss Asset Shortlist

**Research date:** 20 November 2026  
**Status:** Selection candidates only. **None has been downloaded, imported, performance-tested, approved, or integrated by this research.**  
**Scope:** 9 story bosses and 4 planned optional Seasonal Hunts from `BOSS_MOVESETS_FILLED.md`. At least two character/model candidates are provided for **every encounter**. This list intentionally recommends **original** or broadly inspired fantasy designs, not models ripped from *Sekiro*.

## How to read this list

- **A** = first asset to inspect; **B** = alternative for side-by-side review. These are **not** production approvals.
- **k tris** = approximate triangles reported by the publisher's Sketchfab listing; not a verified on-device cost. A 2K/1K texture download does **not** reduce the triangle count.
- **Rig status:** “Listed rigged/animated” means the publisher claims it. “Unknown” means we have not inspected the actual skeleton, skin weights or animation clips.
- **License:** The selected source listings display **CC Attribution**. Before release, save the actual download-page license/creator credits, inspect any third-party components, and credit assets in-game. CC BY permits commercial use with conditions; a platform badge is **not proof** the uploader owns every included component.
- **Important:** Keeping Sekiro-Mobile's established 65-bone animation, hitboxes, contact metadata, and deflect timings means **every third-party rig requires a separate retarget/deformation test**. Never replace the combat skeleton or authoritative hit events merely to fit a mesh.

## Main campaign — two candidates per boss

### 1. Gate Warden — Stage 6 (heavy committed blows)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [Low-poly orc — Riltariki](https://sketchfab.com/3d-models/low-poly-orc-62f1637181cb4f6aa38897f5b7ab5edf) | **21.6k tris**; publisher lists a biped rig and **9 animations** including attacks, hit and death; FBX | Best *functional* heavy-warrior prototype. Axe and anatomy are Western fantasy; reskin or alter silhouette to suit the Gate Warden. Downscale 4K maps for Android. |
| **B** | [Lowpoly Giant Warrior (rigged) — luch.pok](https://sketchfab.com/3d-models/lowpoly-giant-warrior-rigged-66588f8fd6f64212abe49c7c6cababa9) | **43.2k tris**; listed rigged | More imposing silhouette; rig import, heavy-weapon hand grip and armor deformation still unverified. |

### 2. Storm Heir — Stage 12 (fast sword pressure, ranged wind)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [Samurai Inspired Character — Thomas Walker](https://sketchfab.com/3d-models/samurai-inspired-character-39e823e109044428b274a5c1aacb49bf) | **38.6k tris**; artist describes a fully textured, rigged game character | Solid humanoid starting point for deflect chains. Need bow/wind-blade equipment and original storm visual identity. |
| **B** | [Shadowflame Samurai — dark_igorek](https://sketchfab.com/3d-models/shadowflame-samurai-03def921ed814b3a9de5c5962b86a45c) | **74k tris**; tagged rigged | Strong fantastical silhouette; remove/replace green fire aesthetic with original wind/storm treatment. Confirm actual bones. |

### 3. Hall of Echoes — Stage 18 (illusion-keeper duel after lantern puzzle)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [PBR Shadowkin Mage (Rigged) — Ferocious Industries](https://sketchfab.com/3d-models/pbr-shadowkin-mage-rigged-7aab96637055455297d158584b1602cd) | **16k tris**; publisher explicitly says humanoid-rigged; PBR maps | Strong Japanese-inspired illusion-keeper base. Requires a sword, attack arcs and non-damaging afterimage VFX. Downscale 3–4K materials. |
| **B** | [Monk — creator424](https://sketchfab.com/3d-models/monk-a37a0ea77f654aee830920ed148ec0f2) | **33.7k tris**; rig/animations **unknown** | More ritual character, less spectral. Needs masked/lantern details and skeletal verification. |

### 4. Marsh Colossus — Stage 24 (large grabs, earth impact)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [TROLL — Robin Mikalsen](https://sketchfab.com/3d-models/troll-a2b22d2fd97e4f63909fcb9fb8cb53d6) | **61.2k tris**; rig unknown; publisher states eyes not included | Best large creature body candidate. Requires eyes, a rig/grab pass and marsh material treatment. |
| **B** | [swamp monster — franklin clodfelter](https://sketchfab.com/3d-models/swamp-monster-09fb5f0c73004aeaa9ab1b119673fa33) | **16.2k tris**; rig unknown | Most directly aligned swamp aesthetic, lighter mesh. Needs a complete animation and deformation inspection. |

### 5. Mist Sentinel — Stage 30 (wide rhythmic long-blade strings)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [Warriror Monk — bigrad1](https://sketchfab.com/3d-models/warriror-monk-e7280e57dd9a4ce08bdcb671d1b66147) | **26.9k tris**; rig unknown | Warrior-monk body suited to deliberate reach combat. Add an original naginata, controlled translucent effects and retarget animations. |
| **B** | [Monk — creator424](https://sketchfab.com/3d-models/monk-a37a0ea77f654aee830920ed148ec0f2) | **33.7k tris**; rig unknown | Alternative robe silhouette; also a candidate for Hall of Echoes. Different mask, cloth and effects needed to avoid duplicate bosses. |

### 6. Dusk Father — Stage 36 (older shinobi, deception)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [Ronin — wowoff93](https://sketchfab.com/3d-models/ronin-fb965c1ce0524ab4bd0a6279ab3af24e) | **10.5k tris**; creator calls it a game-ready character exercise, rig unknown | Easiest optimization target, but needs substantial *visual* refinement and senior-warrior identity. |
| **B** | [RONIN — dj256](https://sketchfab.com/3d-models/ronin-1ba5693b714c4e9fbf5f3689b16909ae) | **340.9k tris**; rig unknown | Better cloth-rich visual direction, **poor Android suitability as-is**; costly retopology/LOD and skeleton work. |

### 7. Bridge Guardian — Stage 42 (polearm combos, narrow bridge)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [Warriror Monk — bigrad1](https://sketchfab.com/3d-models/warriror-monk-e7280e57dd9a4ce08bdcb671d1b66147) | **26.9k tris**; rig unknown | Good monk/guardian foundation if the Mist Sentinel chooses another model. Add a distinct ceremonial polearm. |
| **B** | [Female Warrior — Chenchanchong](https://sketchfab.com/3d-models/female-warrior-4146f2baae544bde97a1cfa2d3c16b28) | **22k tris**; rig unknown | Distinct armored guardian silhouette; replace oversized sword with original naginata and test two-hand grip. |

### 8. Sky Dragon — Stage 48 (wind lanes, lightning)

**Architecture warning:** This boss currently uses a **humanoid gameplay proxy**. Both options below are *future true-dragon visuals* and require new creature skeleton, camera, collision, root motion and attack telegraphs before adoption. They are **not drop-in replacements** for the current fight.

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [Chinese dragon — MAXDESIGN-3D](https://sketchfab.com/3d-models/chinese-dragon-a5ad5ec06f43461f95bb93e95fe7553b) | **50.6k tris**; tagged animated/rigged | Excellent *form* match, promising mesh cost. Validate bone chain and motion quality. |
| **B** | [Eastern Dragon — Chenchanchong](https://sketchfab.com/3d-models/eastern-dragon-1e776a08edf8406386d9e4da86aa717f) | **124.6k tris**; rig unknown | More detail, significant optimization/rig risk. No assumptions about flight or wind animations. |

### 9. The Last Oath — Stage 54 (katana + polearm final exam)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [Samurai Inspired Character — Thomas Walker](https://sketchfab.com/3d-models/samurai-inspired-character-39e823e109044428b274a5c1aacb49bf) | **38.6k tris**; listed rigged | Best technical foundation here, but it must become a visibly original senior, cloth-led swordsman. No bundled ISSHIN move compatibility has been proven. |
| **B** | [RONIN — dj256](https://sketchfab.com/3d-models/ronin-1ba5693b714c4e9fbf5f3689b16909ae) | **340.9k tris**; rig unknown | Stronger cloth silhouette but extremely demanding cleanup; not the easy path for a solo developer. |

## Optional Seasonal Hunts — two candidates per encounter

### 10. Veil Dancer (agile aerial kunai/illusion combat)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [Anime Dancer — infinitymanpk](https://sketchfab.com/3d-models/anime-dancer-fully-rigged-3d-model-7b400503a66f4c9bafd267e9f77b05c1) | **33k tris**, listed **fully rigged** | Good deformation/acrobatics test foundation, but anime styling needs significant art-direction work to fit Sekiro-Mobile. |
| **B** | [Young female samurai Character — Syed's Creation](https://sketchfab.com/3d-models/young-female-samurai-character-c9574316ae6a42ce9edc671111f5fedf) | **167.1k tris**; rig unknown; creator states clothing's hidden faces remain | Closer historical-fantasy clothing; much heavier and requires mesh cleanup, rigging and animated cloth checks. |

### 11. Twin Beasts (two sequential hounds; not simultaneous PvE yet)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [Grey Wolf (Rigged and Animated) — rhcreations](https://sketchfab.com/3d-models/grey-wolf-rigged-and-animated-56de4df672654ed599777d2980bf0f53) | **22.5k tris**; listed rigged and animated | Best first test. Create two visual variants with original fur/scar/material details; preserve two sequential encounters. |
| **B** | [Animated Wolf — emptypen2477](https://sketchfab.com/3d-models/animated-wolf-0d82257ee1454f87a05458980e43f1b2) | **35.3k tris**; animated | Alternative wolf appearance; confirm actual playable skeleton and attacks on import. |

### 12. Memory of the Father (spectral Dusk Father variant)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [Ronin — wowoff93](https://sketchfab.com/3d-models/ronin-fb965c1ce0524ab4bd0a6279ab3af24e) | **10.5k tris**, rig unknown | **Intentional Dusk Father reuse.** Add a distinct aged/spectral costume and kite shadow effects; keep identical base anatomy. |
| **B** | [RONIN — dj256](https://sketchfab.com/3d-models/ronin-1ba5693b714c4e9fbf5f3689b16909ae) | **340.9k tris**, rig unknown | Same reuse logic, but optimization remains a severe blocker. |

### 13. Ash Demon (oversized fire-and-ash brute)

| Choice | Source | Geometry / animation evidence | Fit and work required |
| --- | --- | --- | --- |
| **A** | [Realistic Devil Demon 3D Model — IdeaLK Models](https://sketchfab.com/3d-models/realistic-devil-demon-3d-model-game-ready-2ecf3ab2fd1c4676acda445389728708) | **10k tris**, publisher says fully rigged and skinned | Best practical creature foundation; needs ash, embers, larger-scale punch/slam motions and original appearance. |
| **B** | [Lava Monster (Rigged) — Devaster](https://sketchfab.com/3d-models/lava-monster-rigged-42b6480b0dec45d8b5aa03b41fb2521c) | **388.4k tris**; creator states rigged | Visually obvious molten-brute option, **not suitable as-is on target mobile devices**. Substantial reduction and textures needed. |

## Excluded / hold list

| Source | Why it is *not* an approved candidate |
| --- | --- |
| [Oni Samurai — macksmaddix653](https://sketchfab.com/3d-models/oni-samurai-26c188564e654e30b61f67f55e044c19) | A separately **sold** Oni Samurai by another author has the **same reported 58.8k triangle count**. This is a **provenance red flag**, not definitive proof of infringement; exclude pending direct rights clearance. |
| [Elegant Warrior — Shadow Models 3D](https://sketchfab.com/3d-models/elegant-warrior-7df99baa8ec7465d837c5745ea9b7d09) | Uploader explicitly describes it as a *Shadow Fight Arena* skin. Do not rely on a CC badge for third-party game IP. |
| [Corrupted Monk — willpowaproject](https://sketchfab.com/3d-models/corrupted-monk-0c0df5ea16214f288ce3f638b6be0996) | Showcase directs users to **purchase** on Fab. No verified free downloadable license. |
| [Low Poly Rigged Samurai — Abderrahim_Brs](https://sketchfab.com/3d-models/low-poly-rigged-samurai-character-sword-fc6edbae7cc04d53ade72d2237774edd) | Uploader's usage terms explicitly state **CC BY-NC / noncommercial**; do not treat it as a commercial-safe game asset. |
| Game-franchise replicas | Avoid models ripped from *Sekiro*, *Dark Souls*, *Metal Gear*, *LOTR*, *Shrek*, etc., irrespective of a user-selected Sketchfab CC label. |

## Recommended download / evaluation order

1. **First technical batch:** `Low-poly orc`, `Samurai Inspired Character`, `PBR Shadowkin Mage`, `Grey Wolf`, and `Realistic Devil Demon`. These are publisher-described as rigged or animated with manageable geometry.
2. **Second visual batch:** `Warriror Monk`, `TROLL`, `Female Warrior`, `Chinese dragon`, and the two Ronin options.
3. **Defer heavy models:** 124k dragon, 167k female samurai, 341k RONIN and 388k lava monster until they justify the additional cleanup.

For **every** asset selected for further testing, record: exact download license and attribution; file formats; `Skeleton3D` joints and rest pose; skinned mesh/material counts; required textures; actual animation clips; Grip/Guard/Stride deformation captures; Android render frametimes; and evidence the artist owns or properly licenses included components. Test in a separate Godot 4 GL Compatibility scene first. Only promote after review of the **player + Last Oath + Ember Rooftop** shared art gate.

**Known successful precedent, not a candidate reinspection:** The user-provided `samurai.glb` by 小玉耀 previously inspected in this workspace contains **63,327 triangles, 10 meshes, 9 materials, 25 textures, one 96-joint skeleton, zero animations**. Its 96-joint rig cannot be assumed compatible with the project's 65-bone animation contract. Its maker credits a third-party katana/design inspiration, so rights/provenance still needs review.
