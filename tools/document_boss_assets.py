"""Build factual source inventory/credits; does not promote any asset."""
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[1]
if (ROOT/'docs/boss_integration_runtime/checks.json').exists():
    import runpy
    runpy.run_path(str(ROOT/'tools/document_runtime_bosses.py'),run_name='__main__')
    raise SystemExit(0)
scan = json.loads((ROOT/'docs/asset_selection_v2/new_assets_scan.json').read_text(encoding='utf-8'))
assignments = {'gate_warden_1':'Gate Warden - Orc variant', 'gate_warden_2':'Gate Warden - Giant variant', 'dusk_father':'Dusk Father', 'ash_demon':'Ash Demon', 'bridge_guardian':'Bridge Guardian', 'colossus':'Marsh Colossus',
               'hall_of_echoes':'Hall of Echoes', 'mist_sentinel':'Mist Sentinel', 'mortal_blade':'Restricted weapon',
               'sky_dragon':'Sky Dragon', 'storm_heir':'Storm Heir', 'the_last_oath':'The Last Oath',
               'twin_beasts_1':'Twin Beasts 1', 'twin_beasts_2':'Twin Beasts 2', 'twin_beast_2':'Twin Beasts 2',
               'veil_dancer':'Veil Dancer', 'veil_dancere':'Veil Dancer'}

lines = ['# Boss asset manifest', '', 'Updated 20 November 2026. New downloaded-asset status only; existing working bosses remain intact.', '',
         'Facts below come from the actual GLBs and preserved publisher API responses. A publisher license is not independent ownership clearance. No source file was modified.', '',
         '## Exact supplied files', '', '| File | Assignment | Triangles | Materials | Texture dimensions | Skin joints | Clips |', '|---|---|---:|---:|---|---|---:|']
credits = ['# Asset credits and restrictions', '', 'Local sources are preserved under `Downloads/new assets/`. Full SHA-256, embedded metadata and texture inventory: [scan](docs/asset_selection_v2/new_assets_scan.json).', '',
           'Publisher API snapshots: `art_source/boss_integration_v2/<model-id>.json`. Retrieved 20 November 2026 using the public API. No private credentials or extracted animation downloads were used.', '',
           '## Supplied asset credits', '', '| File | Creator | Original source | Publisher license |', '|---|---|---|---|']
for a in scan['assets']:
    name = a['file']
    assigned = next((boss for prefix,boss in sorted(assignments.items(), key=lambda x:-len(x[0])) if name.startswith(prefix)), 'Unassigned')
    sizes = ', '.join(f'{w}x{h}' for w,h in sorted({tuple(i['size']) for i in a['images'] if 'size' in i}))
    lines.append(f'| `{name}` | {assigned} | {a["triangles_unique_meshes"]:,} | {a["materials"]} | {sizes} | {a["skins"] or "None"} | {len(a["animations"])} |')
    m = a['asset_metadata'].get('extras',{})
    credits.append(f'| `{name}` | {m.get("author", "Unknown")} | [{m.get("title", "Source")}]({m.get("source", "")}) | {m.get("license", "Unverified")} |')
lines += ['', 'Triangle counts are unique mesh geometry, not runtime draw calls. Every supplied high/low pair has the same triangle count. Low variants are texture-optimized only. Automatic Godot LOD does not change that designation.', '',
          '## Missing or held assignments', '',
          '- Gate Warden: both approved variants are now supplied (high/low pairs). Orc has a 97-joint skin and nine clips, but requires specular/glossiness material conversion testing. Giant has a 105-joint skin and Walking/StaticPose clips; combat clips and retargeting remain untested. Neither is imported or integrated.',
          '- Dusk Father: RONIN is now supplied as dusk_father.glb. It has 340,877 triangles, 37 materials, no skin and no clips. Requires substantial optimization, rigging, skinning and animation testing.',
          '- Memory of the Father: assignment unconfirmed; existing encounter retained.',
          '- Last Oath: publisher explicitly identifies the supplied Shogun as a Fortnite model posed for printing. BLOCKED before rigging. Removing its weapon does not clear the body.',
          '- Mortal Blade: complete standalone high/low weapon GLBs are CC BY-NC 4.0; BLOCKED from distribution.',
          '- Twin Beasts 1: 98 clips include `SKM_Wolf` / `DireWolf_Boss` identifiers. Publisher description is empty; animation origin remains unresolved. All clips held; no model/animation copied into the lab or production.',
          '- Twin Beasts 2: actual GLB has no skin, despite publisher description claiming a rig. Both files retain 1,909,436 triangles. Major mesh reduction and quadruped rigging required.', '',
          '## Import and gameplay evidence', '',
          '- Bridge Guardian low imported in an isolated scene; 76 native joints and existing 65-bone control rig. The source has no clips. Existing game clips and contact events drive the native skin via a presentation adapter.',
          '- Mist Sentinel low imported only for static material testing. Godot reports approximate specular/glossiness conversion; imported map/channel report and actual GL screenshots retained.',
          '- All other downloaded models remain unimported/unintegrated. Their structural inventory is not gameplay acceptance.',
          '- Raw data: [Bridge automated checks](docs/boss_integration_v2/bridge_checks.json), [skin/component audit](docs/boss_integration_v2/component_and_skin_audit.json), [Mist materials](docs/boss_integration_v2/mist_materials.json).',
          '- Android hardware, APK contents and multiplayer device validation: UNTESTED.', '',
          '## Status of new downloaded assets', '',
          '| Boss | Import | Rig | Movement | Combat | Low | High | QA |', '|---|---|---|---|---|---|---|---|',
          '| Gate Warden variants | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED |',
          '| Bridge Guardian | PASS | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |',
          '| Storm Heir | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED |',
          '| Hall of Echoes | UNTESTED | BLOCKED | BLOCKED | BLOCKED | UNTESTED | UNTESTED | BLOCKED |',
          '| Marsh Colossus | UNTESTED | BLOCKED | BLOCKED | BLOCKED | UNTESTED | UNTESTED | BLOCKED |',
          '| Mist Sentinel | PARTIAL | UNTESTED | UNTESTED | UNTESTED | PARTIAL | UNTESTED | PARTIAL |',
          '| Dusk Father | UNTESTED | BLOCKED | BLOCKED | BLOCKED | BLOCKED | UNTESTED | BLOCKED |',
          '| Sky Dragon | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED |',
          '| Last Oath | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED |',
          '| Veil Dancer | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED | UNTESTED |',
          '| Twin Beasts 1 | BLOCKED | UNTESTED | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED |',
          '| Twin Beasts 2 | UNTESTED | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED | BLOCKED |',
          '| Ash Demon | UNTESTED | UNTESTED | UNTESTED | UNTESTED | BLOCKED | UNTESTED | BLOCKED |',
          '| Memory of the Father | BLOCKED | UNTESTED | UNTESTED | UNTESTED | BLOCKED | BLOCKED | BLOCKED |', '',
          'PARTIAL is not promotion approval. Bridge uses the same low asset in all three rendering presets. No high asset is approved. Rig PARTIAL distinguishes a valid native skin from full deformation acceptance.', '',
          '## Contract inspection', '',
          'Read `docs/CREATION.md`, `docs/CORE.md`, `docs/NETWORKING.md`, `ISSHIN.md`, current animation scripts/libraries and runtime move metadata. `BOSS_MOVESETS_FILLED.md` is absent; current `scripts/boss_move_catalog.gd`, `scripts/boss_movesets.gd`, `docs/runtime_movesets.md` and Oath implementation evidence were used instead. Existing conflicting historical prose was not used to override live authority rules.']
credits += ['', '## Quarantine scope', '',
            '- Mortal Blade high/low: every mesh, material and embedded image in both files is restricted. Exact identifiers, image buffer views and filenames are in `docs/boss_integration_v2/component_and_skin_audit.json`. They are standalone weapon assets; no separately verified body component exists to salvage. No dependency from the imported Bridge or Mist GLBs points to them.',
            '- Last Oath high/low: complete affected model held because the publisher identifies Fortnite provenance. No rigging, re-export or campaign promotion performed. A suitable original replacement or documented permission is needed first.',
            '- Animated Wolf: source metadata and all 98 animation names retained as evidence only. No clips propagated, retargeted or exported; separate model ownership has not been established.',
            '- `Downloads/.gdignore` prevents automatic imports. Android export excludes `Downloads/*` and `labs/*`. Static boundary checks confirm no production scene/script points to either candidate folder and no blocked source hash was copied into production assets. APK archive inspection remains untested.', '',
            '## Modification and use notices', '',
            '- Bridge Guardian: original low GLB copied byte-for-byte into an excluded lab. Existing native skin/weights retained. Original attached sword hidden; original project polearm mounted on unchanged gameplay weapon control. A pose adapter, support-hand slide and floor normalization added. Source geometry and textures unchanged.',
            '- Mist Sentinel: original low GLB copied byte-for-byte into an excluded lab. Godot generated an approximate metallic/roughness conversion. No source texture repaint, destructive mesh change or campaign use.',
            '- CC BY 4.0 requires author credit, source/license links, and indication of modifications. The tables above and source records must accompany any candidate evidence distribution. No creator endorsement is implied.',
            '- Existing Samurai default and its separately credited included katana remain documented in `ASSET_LICENSES.md` and Options > Asset Credits. This package does not certify independent ownership of that existing selection.']
(ROOT/'BOSS_ASSET_MANIFEST.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
(ROOT/'ASSET_CREDITS.md').write_text('\n'.join(credits)+'\n',encoding='utf-8')
print('Wrote BOSS_ASSET_MANIFEST.md and ASSET_CREDITS.md from inspected files.')
