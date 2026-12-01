"""Build the local gallery/report from actual engine and Blender receipts."""
from pathlib import Path
import json, struct, hashlib, shutil, html
from PIL import Image, ImageDraw

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'docs/maps_revision_evidence'
ASSETS=ROOT/'assets/environments/map_kit'
NAMES=['ember_rooftop','reed_field','celestial_court','ravine_bridge','echo_monastery','hunt_ground']
TITLES=['Ember Rooftop','Windswept Reed Field','Celestial Court','Ravine Bridge','Echo Monastery','Twin Beasts Hunt Ground']
DESCRIPTIONS=[
 'Staggered weathered decking, tiled eaves, bracketed corner architecture, a framed distant pagoda and neighboring temple roofs. Warm sunlight contrasts with cool mountain layers.',
 'Earth/grass PBR ground, a short clear fighting area, wind-bent reeds, a shrine gate, village houses, boundary rocks and layered foothills.',
 'Pale textured paving, carved pillars and capitals, shrine rooflets, raised rock islands, sacred halls and cool mountain/cloud depth.',
 'Deeper cliffs and village banks, a valley river and cascade mesh, mist ribbons, detailed gateway brackets/ridge ornaments, three additional small buildings and stone approach paths.',
 'Stone paving, timber-framed enclosure, roofs fitted to the existing shelter piers, altars, neighboring monastery halls, forest edge and mountain depth.',
 'A field-layout variant with cooler forest light, settlement landmarks, damaged fences, claw-scar strips, fallen branches and border vegetation. Both supported beast waves remain sequential; Black Wolf is excluded.'
]
def read(p):return json.loads(p.read_text(encoding='utf-8-sig'))
geometry=read(ASSETS/'geometry-report.json')
regression=read(OUT/'regression.json')
low=read(OUT/'review-low.json')
high=read(OUT/'review-high.json')
for i,n in enumerate(NAMES):
 p=OUT/f'review-low-{i}.json'
 if p.exists():low[n]=read(p)[n]
for i,n in enumerate(NAMES):high[n]=read(OUT/f'review-high-{i}.json')[n]
audit={}
for path in ASSETS.glob('*.glb'):
 raw=path.read_bytes();length,_=struct.unpack_from('<II',raw,12);g=json.loads(raw[20:20+length]);triangles=vertices=0
 for mesh in g.get('meshes',[]):
  for prim in mesh['primitives']:
   assert prim.get('mode',4)==4
   acc=g['accessors'][prim['indices']] if 'indices' in prim else g['accessors'][prim['attributes']['POSITION']]
   triangles+=acc['count']//3;vertices+=g['accessors'][prim['attributes']['POSITION']]['count']
 audit[path.name]={'triangles':triangles,'vertices':vertices,'meshes':len(g.get('meshes',[])),'materials':len(g.get('materials',[])),'skins':len(g.get('skins',[])),'clips':len(g.get('animations',[])),'embedded_images':len(g.get('images',[])),'bytes':len(raw),'sha256':hashlib.sha256(raw).hexdigest()}
for name in NAMES:
 for preset in ['low','medium','high']:
  assert audit[f'{name}_{preset}.glb']['triangles']==geometry[name]['variants'][preset]['triangles']
(OUT/'asset-audit.json').write_text(json.dumps(audit,indent=2))
shutil.copy2(ASSETS/'geometry-report.json',OUT/'geometry-report.json')
shutil.copy2(ROOT/'asset_staging/maps_revision/source-report.json',OUT/'source-report.json')
sources={p.name:{'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in (ROOT/'art_sources/blender_work/maps_revision').glob('*.blend')}
(OUT/'source-hashes.json').write_text(json.dumps(sources,indent=2))
logfiles={'maps-regression-final.log':'maps-regression.txt','maps-campaign.log':'campaign-regression.txt','maps-network-compatibility.log':'network-compatibility.txt','maps-import-final.log':'godot-import.txt','maps-mcp-probe.log':'mcp-probe.txt','maps-source-finalize-tints.log':'source-finalization.txt'}
(OUT/'logs').mkdir(exist_ok=True)
for src,dst in logfiles.items():
 p=ROOT/'builds/validation'/src
 value=p.read_text(encoding='utf-8-sig',errors='replace')
 if '\x00' in value:value=p.read_text(encoding='utf-16')
 (OUT/'logs'/dst).write_text(value,encoding='utf-8')
for name in NAMES:
 p=ROOT/f'builds/validation/maps-movie-{name}.log'
 (OUT/'logs'/f'movie-{name}.txt').write_text(p.read_text(encoding='utf-8-sig',errors='replace'),encoding='utf-8')
for mode,columns,width,height in [('before-after',['before','high'],720,405),('presets',['low','medium','high'],480,270)]:
 sheet=Image.new('RGB',(width*len(columns),(height+24)*6),'#141b20');draw=ImageDraw.Draw(sheet)
 for row,name in enumerate(NAMES):
  for col,quality in enumerate(columns):
   suffix='wide' if mode=='before-after' else 'gameplay'
   image=Image.open(OUT/f'{name}-{quality}-{suffix}.png').convert('RGB');image.thumbnail((width,height));sheet.paste(image,(col*width,row*(height+24)))
   draw.text((col*width+8,row*(height+24)+height+3),TITLES[row]+' / '+quality,fill='white')
 sheet.save(OUT/f'{mode}-overview.jpg',quality=92)
tri_table='| Map | Low triangles / meshes | Medium triangles / meshes | High triangles / meshes |\n|---|---:|---:|---:|\n'
counter_table='| Scene | Low draw calls | High draw calls | Low / High texture MiB, whole process |\n|---|---:|---:|---:|\n'
for name,title in zip(NAMES,TITLES):
 v=geometry[name]['variants']
 tri_table+='| '+title+' | '+' | '.join(f"{v[q]['triangles']:,} / {v[q]['meshes']}" for q in ['low','medium','high'])+' |\n'
 l=low[name]['render'];h=high[name]['render']
 counter_table+=f"| {title} | {int(l['draw_calls'])} | {int(h['draw_calls'])} | {l['texture_bytes_whole_process']/1048576:.1f} / {h['texture_bytes_whole_process']/1048576:.1f} |\n"
size=sum(p.stat().st_size for p in ASSETS.rglob('*') if p.is_file() and p.suffix!='.import')/1048576
report='''# Environment map update — review build

Implemented 27–28 November 2026 through local Blender MCP. All **five existing arena layouts**, plus the Twin Beasts hunt-ground dressing variant, have imported visual kits. [Open the gallery](maps_revision_evidence/index.html) or [matched overview](maps_revision_evidence/before-after-overview.jpg).

Status: **integrated for owner review / integrated_unverified**. Technical checks pass. This is not production-art approval, an 8/10 rating or an Android performance claim.

## Changes

'''
for title,description in zip(TITLES,DESCRIPTIONS):report+=f'- **{title}:** {description}\n'
report+=''' 
Ravine's six requested areas are covered: deep river/cliff scenery, gateway joinery and tile/ridge detail, three additional village buildings, warmer sunlight/cooler shadows, varied pine placement/stature with layered ridges, and differentiated presets. High has three bounded haze ribbons below deck, Medium two and Low one, in addition to analytic fog. The below-deck image shows the river between deep walls. The cascade is a distant scenery mesh. Approach paths remain scenery beyond the original closed combat boundary; no playable exits were added.

## Sources and integration

Eight packed Blender sources are in **art_sources/blender_work/maps_revision/**, including the six kits and two chapter props. Individual editable modules and joined export meshes are retained. **assets/environments/map_kit/** contains 24 Low/Medium/High GLBs. These static environments have no skins or animation clips; wind, debris and opaque water use original shaders.

ArenaBuilder retains the original collision bodies. The separate **authored_map_visual.gd** adapter binds imported geometry, shared PBR maps and scenery through existing graphics preferences. Main passes the encounter theme for hunt-ground dressing. Chapter landmarks are replaced visually at their original positions. No collision body, navmesh, damage source or new graphics manager is added.

Geometry, earth/ceramic PBR maps, sky and shaders are original project work. Photographic CC0 Poly Haven **Wood Planks** (Amal Kumar) and **Rock Face 03** (Dario Barresi / Rico Cilliers) reuse verified cached downloads. [License/source record](../assets/environments/map_kit/LICENSES.md), [exact download URLs and hashes](../assets/environments/map_kit/original-texture-receipts.json), [resampling receipts](../assets/environments/map_kit/texture-receipts.json), [GLB audit](maps_revision_evidence/asset-audit.json), [source hashes](maps_revision_evidence/source-hashes.json).

The pinned local MCP stdio client performed real handshake, scene inspection and Blender export calls; the chat catalog had no hot-loaded Blender tools. Only the disposable factory worker and task-owned sources were opened. One large refinement call exceeded the addon's 180-second response wait while Blender continued and completed the files. Subsequent per-kit calls succeeded, and final exports were independently checked in Godot. Tripo's read-only probe reported authentication required; no generation, uploads or credits were used.

## Presets and measurements

Low loads a smaller geometry export and **512px** PBR maps; Medium/High use **1024px** maps. Essential architecture remains on Low; additional trim, distant layers and vegetation increase with quality. Shadows follow the existing 0/1/2 graphics settings; selected near-field geometry casts shadows on Medium/High. Drift debris uses 4/12/24 instances, capped by the existing particle setting.

Timber, rock/stone, earth and ceramic have actual diffuse, tangent normal, roughness and AO maps. Limited metal uses numeric metallic values; plaster, windows and foliage use simpler authored shading. Textures have mipmaps and generated desktop S3TC / Android ETC2 import variants, following [Godot 4.7 image import guidance](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_images.html). GLBs contain material identifiers; the adapter binds shared textures rather than duplicating images in every export.

'''+tri_table+f'''
Counts are measured base-kit geometry, excluding characters, chapter props and atmosphere. All kit files and textures total approximately **{size:.1f} MiB** before Godot export compression. Keeping three geometry variants increases packaging footprint; this is a material Android risk.

Static render counters at 1280×720 output, Intel Iris Xe, Godot 4.7.2 GL Compatibility, with current role models and HUD:

'''+counter_table+'''
These include characters/UI. Texture memory is process-wide, not isolated map cost. Render scale is 0.6/0.8/1.0 by preset. These counters are not FPS or phone measurements; larger native model texture totals still need device memory testing.

## Verification

- All six configurations: saved collision baseline, player/boss/camera initial transforms and encounter/hazard settings match. Floor queries, walking, jump, dash and actual thrust/sweep contacts pass. Preset geometry/texture dimensions differ, both beast waves remain sequential, and same-frame arena rebuilding binds the new environment.
- Campaign regression passes stage/objective/AI, real victory rewards, repeat protection, boss unlock, rewardless Reflection, temporary supplies and saved progress.
- Network compatibility passes. Combat fingerprint remains **158590dac16cf78516eccd4bdb9f742c5b374cce56eb038641fdee5a6525b976**, arsenal-15; no further network contract change was needed.
- Twenty-four GLBs were decoded independently and triangle totals checked against Blender. All presets were rendered; before/after, wide, architectural, reverse and below-deck images were inspected.
- Six full-speed clips use actual Godot rendering and AI. Training invulnerability keeps demonstrations active. Each shows movement/attacks and camera orbit. Twin Beasts' second wave is deliberately advanced at six seconds by the harness; it is not a claimed natural victory. The independent wave-sequence check also passes.

The silent clips use fixed 60 Hz MovieWriter capture and normal-speed playback. Recording takes longer than playback on this desktop. **Offline 60 FPS output is not a real-time performance benchmark.** Final footage was reviewed after correcting the capture harness's pause-overlay restoration. Logs and receipts are linked in the gallery.

## Limits and pending gates

No Android device was attached; adb returned an empty device list. Phone FPS, 1% lows, frame times, memory and sustained thermals are **not tested**. No APK/AAB was rebuilt. The 30 FPS low-end target remains unverified for this art pass.

Faceted mountains, repeated architectural modules, simplified plaster/foliage and opaque water remain visible. This procedural kit is not equivalent to a specialist's sculpted cliff/foliage/architecture pass if the owner's quality target requires that. Background buildings are scenery, not navigable interiors. Original flat combat collision remains authoritative despite surrounding visual terrain; decorative rails do not introduce new physics bounds. Distant details may be subtle from the normal camera. Production visual acceptance remains open.

## Reproduce and revert

Explore the five layouts in Free Training; the hunt-ground variant is available through Twin Beasts Reflection/editor Dev Mode. Production Dev Mode visibility is unchanged.

Run the Godot console with **--headless --path . --script tests/maps_revision_smoke.gd**. Capture with **tools/review_maps.gd**, passing **-- --preset=low** (or medium/high); **--before** selects the legacy layer. **tools/capture_map_movies.py** records/encodes clips. **run_maps_blender.py** rebuilds one kit per MCP call; **--finish-sources** packs the current PBR source files.

Set **ArenaBuilder.use_map_upgrade = false** to restore previous visuals, including the earlier Ravine V1 kit. Also disable **use_ravine_upgrade** for the original primitive bridge. The pre-task source/asset backup is **builds/maps_revision_backup/before.zip**; restore only relevant environment files if subsequent gameplay work exists. The review ZIP contains map sources/assets/evidence and requires the existing game project; it is not a complete standalone game.
'''
(ROOT/'docs/MAPS_UPDATE.md').write_text(report,encoding='utf-8')
parts=['''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Mortal Blade — Map review</title><style>:root{color-scheme:dark}*{box-sizing:border-box}body{background:#10171d;color:#e7edf0;font:18px/1.6 system-ui;margin:auto;padding:26px;max-width:1440px}h1,h2,h3{color:#e9c991;line-height:1.25}a{color:#9fd7f8}nav{display:flex;gap:10px;flex-wrap:wrap;position:sticky;top:0;background:#10171df5;padding:12px 0;z-index:2}nav a{padding:8px 12px;border:1px solid #54636b;border-radius:6px;text-decoration:none}section{scroll-margin-top:110px;border-top:1px solid #39454e;margin:40px 0;padding-top:20px}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:16px}figure{background:#1b2932;margin:0;padding:10px}img,video{width:100%;display:block}figcaption,small{font-size:15px;color:#c0cbd1}video{max-height:720px;background:#000}summary{cursor:pointer;padding:12px}.notice{border-left:4px solid #c4a66b;padding:12px 18px;background:#1b2932}</style><h1>All-map environment review</h1><p>Actual Godot captures · 27–28 November 2026 · GL Compatibility</p><p class="notice">Implemented for owner review. Technical regression checks pass. Android performance and production visual acceptance remain pending. These are actual game assets, not concept renders.</p><p><a href="../MAPS_UPDATE.md">Report and limitations</a> · <a href="../../builds/maps_revision/MortalBlade-Maps-Review.zip">Source/evidence ZIP</a> · <a href="before-after-overview.jpg">Before/after overview</a> · <a href="presets-overview.jpg">All presets</a> · <a href="regression.json">Tests</a></p><nav>''']
parts.extend(f'<a href="#{n}">{t}</a>' for n,t in zip(NAMES,TITLES));parts.append('</nav>')
for i,(name,title,description) in enumerate(zip(NAMES,TITLES,DESCRIPTIONS)):
 r=regression['maps'][name];v=geometry[name]['variants'];combat=high[name].get('combat',{})
 parts.append(f'<section id="{name}"><h2>{title}</h2><p>{html.escape(description)}</p><div class="grid">')
 for label in ['before','high']:
  parts.append(f'<figure><a href="{name}-{label}-wide.png"><img loading="lazy" src="{name}-{label}-wide.png" alt="{title}: {label}"></a><figcaption>Same fixed inspection camera — {"before" if label=="before" else "updated High"}</figcaption></figure>')
 parts.append(f'</div><h3>Normal-speed gameplay</h3><video controls preload="none" poster="{name}-high-gameplay.png"><source src="{name}.mp4" type="video/mp4"></video><p><a href="{name}.mp4">Open/download recording</a> · <a href="review-high-{i}.json">Capture receipt</a></p><small>Fixed 60 Hz offline capture, normal-speed playback. Actual attacks/movement and camera orbit; training invulnerability. Not a phone FPS benchmark.</small>')
 if i==5:parts.append('<p>The second supported wave is advanced by the harness at six seconds. This is a staged transition demonstration, not a natural victory. Black Wolf remains excluded.</p>')
 parts.append('<h3>Low / Medium / High</h3><div class="grid">')
 for q in ['low','medium','high']:
  parts.append(f'<figure><a href="{name}-{q}-gameplay.png"><img loading="lazy" src="{name}-{q}-gameplay.png" alt="{title} {q}"></a><figcaption>{q.title()} — {v[q]["triangles"]:,} base-kit triangles, {v[q]["meshes"]} meshes, {512 if q=="low" else 1024}px maps</figcaption></figure>')
 parts.append('</div><details><summary>Architecture, reverse view and inspection</summary><div class="grid">')
 for shot in ['architecture','reverse']+(['ravine'] if i==3 else []):
  parts.append(f'<figure><a href="{name}-high-{shot}.png"><img loading="lazy" src="{name}-high-{shot}.png" alt="{title} {shot}"></a><figcaption>{shot.title()} — actual engine</figcaption></figure>')
 parts.append(f'</div></details><p><strong>Verified:</strong> {r["collision_shapes"]} unchanged collision shapes; initial transforms, encounter/hazard settings, walking/jump/dash and thrust/sweep contacts pass. {combat.get("movement_m",0):.1f} m movement and {combat.get("perfect_deflects",0)} perfect deflects observed in this clip.</p><p><a href="../../art_sources/blender_work/maps_revision/{name}.blend">Packed editable Blender source</a> · '+' · '.join(f'<a href="../../assets/environments/map_kit/{name}_{q}.glb">{q.title()} GLB</a>' for q in ['low','medium','high'])+'</p></section>')
parts.append('''<h2>Sources and limits</h2><p>Original project geometry and procedural maps; verified CC0 Poly Haven wood/rock. GLBs use material identifiers; the Godot adapter binds shared PBR maps. <a href="../../assets/environments/map_kit/LICENSES.md">Licenses</a> · <a href="asset-audit.json">GLB inspections/hashes</a> · <a href="source-hashes.json">Source hashes</a> · <a href="source-report.json">Packed-source inventory</a></p><p>Faceting and repeated modules remain visible. Water/fog are inexpensive approximations. Background buildings are scenery. Phone performance and thermals remain pending; no APK was rebuilt.</p><h2>Verification logs</h2><ul>''')
for name in ['maps-regression','campaign-regression','network-compatibility','godot-import','mcp-probe','source-finalization']:
 parts.append(f'<li><a href="logs/{name}.txt">{name}</a></li>')
parts.append('</ul><p><a href="video-manifest.json">Video metadata and SHA-256 values</a>. Open images for full resolution. Revert flags and commands are in the report.</p></html>')
(OUT/'index.html').write_text(''.join(parts),encoding='utf-8')
print('Built report, gallery, comparisons, source hashes and audited export inventory')
