"""Assemble actual Godot evidence, source/license inventory and honest acceptance report."""
from pathlib import Path
import json,re,hashlib,subprocess,html,shutil
import imageio_ffmpeg
from PIL import Image,ImageDraw
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'docs/maps_pass2_evidence'
IDS=['ember_rooftop','reed_field','celestial_court','ravine_bridge','echo_monastery','hunt_ground']
TITLES=['Ember Rooftop','Windswept Reed Field','Celestial Court','Ravine Bridge','Echo Monastery','Twin Beasts Hunt Ground']
CHANGES=[
 'Fortress stories and stone mass beneath the deck, raised neighboring keeps, curved eaves, framed castle walls and a lower settlement.',
 'Clustered feathery silvergrass, a short central fighting area, mixed earth/mud variation, layered foothills, needle-card pines, thatched farmhouses and a shrine.',
 'One large flowering sacred tree, pale ceremonial halls, blossom trees with grounded floating foundations, restrained gold and carved chapter pedestals.',
 'A continuous gorge crossing beneath the span, connected woodland banks and temple approach, autumn maples, river/cascade ripple normals, foam and bounded mist cards. Side cliffs remain open.',
 'A large main hall, side halls, verandas and covered walks, weathered plaster, autumn maple layers and existing physical walls/pillars retained.',
 'Ruined thatched houses, broken fences and fallen branches, a cooler muddy forest edge and a clear pounce area. The existing two waves remain sequential.'
]
def read_log(name):
 b=(ROOT/'builds/validation'/name).read_bytes();return b.decode('utf-16' if b.startswith(b'\xff\xfe') else 'utf-8-sig',errors='replace')

videos=json.loads((OUT/'video-manifest.json').read_text(encoding='utf-8'));assert set(videos)==set(IDS)
assert read_log('maps-pass2-final-batched-movies.log').count('PASS2_RECORDED_AND_ENCODED')==6,'Final video batch still running'
for name,item in videos.items():assert hashlib.sha256((OUT/(name+'.mp4')).read_bytes()).hexdigest()==item['sha256']
reg=json.loads((OUT/'regression.json').read_text(encoding='utf-8'));assert len(reg['maps'])==6
renders={};baselines={}
for q in ['low','medium','high']:
 data=json.loads((OUT/('pass2-'+q+'.json')).read_text(encoding='utf-8'))
 if q=='high':
  for i,name in enumerate(IDS):data[name]=json.loads((OUT/(f'pass2-high-{i}.json')).read_text(encoding='utf-8'))[name]
 renders[q]=data;baselines[q]=json.loads((OUT/('baseline-'+q+'.json')).read_text(encoding='utf-8'))
 (OUT/('final-render-'+q+'.json')).write_text(json.dumps(data,indent=2),encoding='utf-8')
 for name in IDS:
  for view in ['gameplay','architecture','wide','reverse']:
   for mode in ['baseline','pass2']:assert (OUT/(f'{name}-{mode}-{q}-{view}.png')).is_file()
logs=['maps-pass2-batched-regression.log','maps-pass2-settings-migration.log','maps-pass2-campaign.log','maps-pass2-network.log','maps-pass2-safety.log','maps-pass2-source-audit.log','maps-pass2-final-batched-low.log','maps-pass2-final-batched-medium.log']+[f'maps-pass2-movie-{name}.log' for name in IDS]
(OUT/'logs').mkdir(exist_ok=True)
for name in logs:
 text=read_log(name);assert 'PASS' in text and 'SCRIPT ERROR' not in text and 'ERROR:' not in text,name;(OUT/'logs'/name).write_text(text,encoding='utf-8')
# Actual exported video frames, assembled without altering the captured scene.
frames=ROOT/'builds/validation/maps_pass2_frames';frames.mkdir(exist_ok=True)
sheet=Image.new('RGB',(1200,1500),(21,30,36));draw=ImageDraw.Draw(sheet)
for row,name in enumerate(IDS):
 for col,at in enumerate([2.0,6.5,11.0]):
  target=frames/(name+'-'+str(at)+'.png');subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-y','-ss',str(at),'-i',str(OUT/(name+'.mp4')),'-frames:v','1',str(target)],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,check=True)
  image=Image.open(target).convert('RGB');image.thumbnail((400,225));sheet.paste(image,(col*400,row*250));draw.text((col*400+8,row*250+228),name+' / '+str(at)+'s',fill=(235,225,200))
sheet.save(OUT/'gameplay-contact.jpg',quality=93)
kit=ROOT/'assets/environments/map_pass2';kit_bytes=sum(p.stat().st_size for p in kit.rglob('*') if p.suffix in ['.glb','.jpg','.png']);source_bytes=sum(p.stat().st_size for p in (ROOT/'art_sources/blender_work/maps_pass2').glob('*.blend'))
metrics={'scope':'Godot GL Compatibility, stationary full-scene counters including characters/UI; geometry only visual adapter including chapter props/atmosphere. Safety siblings and actors excluded from environment triangles. No Android benchmark.','maps':{},'kit_raw_bytes':kit_bytes,'editable_source_bytes':source_bytes,'android':'NOT TESTED','apk':'NOT REBUILT','fingerprint':reg['fingerprint']}
for name in IDS:
 metrics['maps'][name]={}
 for q in ['low','medium','high']:
  metrics['maps'][name][q]={'geometry':reg['maps'][name]['presets'][q],'scene':renders[q][name]['render'],'baseline_scene':baselines[q][name]['render']}
 text=read_log('maps-pass2-movie-'+name+'.log')
 metrics['maps'][name]['offline_recording_times_ms']={key:float(re.search(label+r' render time:.*?average: ([0-9.]+) ms/frame',text).group(1)) for key,label in [('cpu','CPU'),('gpu','GPU')]}
 metrics['maps'][name]['offline_recording_times_ms']['scope']='MovieWriter render timings, not real-time frame pacing or device performance'
(OUT/'metrics.json').write_text(json.dumps(metrics,indent=2),encoding='utf-8')
tri_rows=[];scene_rows=[]
for name,title in zip(IDS,TITLES):
 p=reg['maps'][name]['presets'];tri_rows.append(f"| {title} | {p['low']['triangles']:,} | {p['medium']['triangles']:,} | {p['high']['triangles']:,} |")
 lo=renders['low'][name]['render'];hi=renders['high'][name]['render'];oldlo=baselines['low'][name]['render'];oldhi=baselines['high'][name]['render'];scene_rows.append(f"| {title} | {int(oldlo['draw_calls'])} / {int(lo['draw_calls'])} | {int(oldhi['draw_calls'])} / {int(hi['draw_calls'])} | {lo['texture_bytes_whole_process']/2**20:.1f} / {hi['texture_bytes_whole_process']/2**20:.1f} |")
report='''# Production Art Pass 2 — owner review candidate

28 November 2026. [Open matched Godot evidence and six combat recordings](maps_pass2_evidence/index.html). [Source/license inventory](../assets/environments/map_pass2/LICENSES.md). [Reproduction and rollback](../tools/asset_pipeline/MAPS_PASS_2_README.md).

**Implemented as an opt-in reversible preview. Production visual acceptance remains pending.** The normal campaign still uses the established baseline, and current Android export presets exclude the preview asset directory. `AGENTS.md` requires owner approval of a concrete art comparison before promotion; this package supplies that comparison. No 7–8/10 score or production-ready claim is inferred from importing assets or passing tests.

Launch the actual preview game with `powershell -ExecutionPolicy Bypass -File tools/Run-Art-Pass-2.ps1`. This opens the existing main menu with `--map-art-pass2`; use the existing arena selection, Reflection or Free Training. Closing this session restores normal baseline behavior; preview selection is not stored in saves.

## Implemented visual work

'''
for title,change in zip(TITLES,CHANGES):report+=f'- **{title}:** {change}\n'
report+='''
20 locally authored reusable modules provide complete architecture, natural scenery, carved props and real Low/Medium/High mesh variants. Buildings have doors, lattice windows, verandas, stairs, connected foundations, curved roof shells, eave courses and bracket details. Villages use distinct steep thatched houses instead of duplicating the temple hall. Architecture has an offline eight-ray ambient-occlusion vertex bake; source audit records actual nonconstant baked values.

Static architecture is consolidated by shared material and spatial region. Repeated chapter props and vegetation use MultiMesh batches. Lower-detail distant buildings reuse the same source modules. Foliage uses compressed, mipmapped alpha-scissor cards and bounded shader wind. Shared PBR maps, original plaster/terrain variation, photographic needle/bark detail and a CC0 pure sky provide surface and atmospheric variation without desktop-only volumetrics or bloom.

Custom graphics no longer silently selects High scenery. Environment Detail, Vegetation Density, Shadow Quality and Environment Effects persist independently in the existing settings system. Legacy Custom profiles migrate to Medium detail; named presets migrate consistently. Scenery rebuilds while paused or on entering another arena. A missing module variant safely falls back to Low.

## Measured technical results

Environment triangles below include the visual adapter, chapter dressing and atmosphere, excluding actors, UI and sibling safety geometry. They are independently checked against exported module triangles and instantiated scene counts; they are not whole-scene or phone performance totals.

| Arena | Low | Medium | High |
|---|---:|---:|---:|
'''+ '\n'.join(tri_rows)+f'''

New candidate runtime files total **{kit_bytes/2**20:.2f} MiB** before export compression; 20 packed editable sources total **{source_bytes/2**20:.1f} MiB**. Sixty GLBs were decoded independently and match the Blender triangle report. Existing baseline assets remain for rollback; the candidate size is not the full project/APK size or a claimed APK reduction.

Stationary scene counters from Intel Iris Xe / Godot 4.7.2 GL Compatibility, same capture cameras and resolution:

| Arena | Low draw calls: baseline / Pass 2 | High draw calls: baseline / Pass 2 | Pass 2 texture MiB: Low / High |
|---|---:|---:|---:|
'''+ '\n'.join(scene_rows)+'''

These include characters and UI. Texture memory is process-wide, not isolated environment cost. Total draw calls still exceed the proposed 100–180 Low target; do not infer low-end phone suitability from geometry reductions. CPU/GPU render timing from offline capture is retained in `metrics.json` with its limited scope. It is not real-time frame pacing. No physical Android device was connected in the SDK device listing; sustained FPS, p95/p99 frame times, peak phone memory and thermals remain **NOT TESTED**. No APK/AAB was rebuilt, so actual candidate APK footprint is pending a future authorized preview/device build.

## Verified preservation

All six configurations passed: original collision bodies, dimensions, spawns, initial camera transforms and encounter/hazard definitions; real floor queries, walk, jump, dash and thrust/sweep contacts; two sequential supported beast waves; same-frame arena rebuilding; unchanged player progress and combat fingerprint. Existing high fall-prevention walls remain and Ravine Bridge side cliffs stay open.

Campaign stage/objective/AI selection, actual victory rewards, repeat protection, boss unlock, rewardless Reflection, temporary supplies and saved progress passed independently. Settings validation, migration, persistence and UI passed. Network compatibility passed. Gameplay source hashes (Fighter, rules, authority, network, arena builder/safety, main, progression and boss scenes) match the pre-task snapshot. The fingerprint remains `'''+reg['fingerprint']+'''` (`mortal-blade-arsenal-17`); no network contract or server deployment changed.

Six normal-speed recordings show real Godot gameplay and camera motion. They use fixed 60 Hz MovieWriter playback and are silent; they are not measured 60 FPS phone sessions. Training invulnerability keeps fights active. The Hunt Ground harness deliberately stages its second wave at six seconds; it does not claim a natural victory. A separate gameplay regression verifies wave sequencing. Blender wire QA is labeled source inspection and is not presented as completed in-engine art.

## Sources, tools and open art gates

Blender 4.2.3 and the pinned local MCP 2.3.3 worker were actually exercised through stdio MCP. Original/source files, hashes and publisher MD5 receipts are preserved. Tripo tools initialized but reported authentication required; no generation, billable operation or third-party upload occurred. External gallery photos were composition references only; two external image endpoints refused downloads, and no gallery photo pixels entered runtime assets.

New licensed sources are [Kloofendal Pure Sky](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky) by Greg Zaal/Jarod Guest and [Pine Tree 01 texture maps](https://polyhaven.com/a/pine_tree_01) by Rico Cilliers/Rob Tuytel, under [Poly Haven CC0](https://polyhaven.com/license). Existing verified Wood Planks and Rock Face 03 maps remain shared. Original thatch/ripple maps and geometry are project-authored. See the inventory for exact download URLs, formats, counts, maps/resolutions and hashes. No ripped Sekiro resources or restricted Mortal Blade weapon source was used; Black Wolf remains excluded.

The subjective 7–8/10 art gate is **not passed**. Canopy cards can still look flat or alias at oblique/distant views, repeated cliff strata and ground textures remain apparent, and the architecture is a reusable procedural kit rather than a specialist-authored landmark sculpt. Village buildings are background scenery without navigable interiors. No aggressive world culling, baked directional lightmap pipeline or exhaustive camera-intersection/phone thermal certification is claimed. The highest-impact next craft step is a locally authored/scanned cliff kit with sculpted erosion and baked normals, plus dedicated hero pine/maple/sacred-tree canopies with art-directed branch silhouettes; retain the same collision-free adapter and mobile LOD/material budgets. These need visual refinement, not merely more triangles. Owner review of the actual gallery is required before campaign promotion.

Targeted rollback sources: `builds/maps_pass2_backup/before.zip`; original working map assets remain. Preview exports are excluded by `export_presets.cfg`. No commit or push was made. The disposable Blender worker was stopped after source QA.
'''
(ROOT/'docs/MAPS_PASS_2_REPORT.md').write_text(report,encoding='utf-8')
# Live document points at the new concrete evidence while preserving historical notes.
live=ROOT/'docs/MAPS_UPDATE.md';prior=live.read_text(encoding='utf-8')
if not prior.startswith('# Production Art Pass 2'):
 summary='''# Production Art Pass 2 — staged owner review

28 November 2026. [Actual before/after gallery and six normal-speed combat recordings](maps_pass2_evidence/index.html). [Implementation, exact counts, licenses and open gates](MAPS_PASS_2_REPORT.md).

All six configurations have a reversible opt-in environment candidate: complete modular buildings, distinct village houses, new foliage and mountain layers, sacred-tree court, fortress massing, connected gorge and weathered surfaces. Twenty editable Blender sources and sixty GLBs were produced through the local Blender MCP workflow. Static architecture/chapter props are batched; independent environment controls and safe Custom migration are implemented.

Gameplay/collision, campaign, settings and network regressions pass. Existing fall protection is preserved, including open Ravine Bridge side cliffs. The normal campaign baseline remains active pending owner art approval, and preview assets are excluded from current Android exports. Launch review with `tools/Run-Art-Pass-2.ps1`.

Production visual approval, the subjective 7–8/10 target, physical Android FPS/memory/thermals and a candidate APK build remain pending. No paid Tripo operation occurred; authentication was unavailable. No commit, push or server deployment.

---

The following is the historical first-pass report. Its older timing, collision and compatibility notes should be read alongside the later player/safety and combat revisions linked below.

'''
 live.write_text(summary+prior,encoding='utf-8')
# Comparison gallery; all images are actual Godot screenshots.
parts=['''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Mortal Blade — Production Art Pass 2 review</title><style>:root{color-scheme:dark}body{background:#151d22;color:#e6e3d9;font:17px/1.6 system-ui;margin:0 auto;padding:24px;max-width:1400px}a{color:#e8ca89}h1,h2{line-height:1.2;color:#f1d9a8}section{padding:32px 0;border-top:1px solid #4b545a}.pair,.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:16px}img,video{width:100%;height:auto;display:block;background:#253139;border-radius:6px}figure{margin:0}figcaption{padding:8px;color:#c5d0d4}label{display:inline-block;margin:8px 20px 18px 0}select,button{font:inherit;padding:8px;border:1px solid #71808a;border-radius:4px;background:#263139;color:#eee}table{width:100%;border-collapse:collapse}th,td{text-align:left;border-bottom:1px solid #465159;padding:8px}.status{padding:18px;background:#302c22;border-left:4px solid #dfbd70}nav{display:flex;flex-wrap:wrap;gap:18px;margin:24px 0}code{overflow-wrap:anywhere}details{margin:20px 0}@media(max-width:760px){.pair,.grid{grid-template-columns:1fr}body{padding:16px}table{font-size:14px}}</style><h1>Mortal Blade — Production Art Pass 2</h1><p>Actual Godot GL Compatibility evidence · 28 November 2026</p><p class="status"><strong>Opt-in review candidate. Production art approval remains open.</strong> No 7–8/10 rating or phone performance claim. Normal campaign visuals remain the fallback; preview assets are excluded from current Android exports.</p><p><a href="../MAPS_PASS_2_REPORT.md">Full technical report</a> · <a href="../../assets/environments/map_pass2/LICENSES.md">Sources and licenses</a> · <a href="../../tools/asset_pipeline/MAPS_PASS_2_README.md">Launch, reproduce and revert</a> · <a href="../Map%20Next%20Steps/REFERENCE_GALLERY.html">Original reference gallery</a></p><p>Preview launcher: <code>powershell -ExecutionPolicy Bypass -File tools/Run-Art-Pass-2.ps1</code></p><nav>''']
for name,title in zip(IDS,TITLES):parts.append(f'<a href="#{name}">{title}</a>')
parts.append('</nav>')
for name,title,change in zip(IDS,TITLES,CHANGES):
 p=reg['maps'][name]['presets'];parts.append(f'<section id="{name}" class="comparison" data-map="{name}"><h2>{title}</h2><p>{change}</p><label>Detail <select class="quality"><option>low</option><option>medium</option><option selected>high</option></select></label><label>Camera <select class="view"><option value="gameplay">Gameplay</option><option value="wide">Wide</option><option value="architecture">Architecture</option><option value="reverse">Reverse</option>')
 if name=='ravine_bridge':parts.append('<option value="ravine">Below deck / bank</option>')
 parts.append(f'</select></label><div class="pair"><figure><img class="before" loading="lazy" src="{name}-baseline-high-gameplay.png" alt="{title} working baseline"><figcaption>Working baseline · matched preset and camera</figcaption></figure><figure><img class="after" loading="lazy" src="{name}-pass2-high-gameplay.png" alt="{title} Pass 2 candidate"><figcaption>Pass 2 candidate · actual Godot rendering</figcaption></figure></div>')
 if name=='ravine_bridge':parts.append('<details><summary>Corrected cross-gorge course — matched High views</summary><div class="pair"><img loading="lazy" src="ravine_bridge-baseline-high-gorge-course.png" alt="Baseline gorge course"><img loading="lazy" src="ravine_bridge-pass2-high-gorge-course.png" alt="Pass 2 cross-gorge course"></div></details>')
 parts.append(f'<p>Environment triangles: Low <strong>{p["low"]["triangles"]:,}</strong> · Medium <strong>{p["medium"]["triangles"]:,}</strong> · High <strong>{p["high"]["triangles"]:,}</strong>. These exclude actors/UI/sibling safety geometry.</p><video controls preload="metadata" poster="{name}-pass2-high-gameplay.png" src="{name}.mp4"></video><p>Normal-speed gameplay and camera motion, silent fixed-60-Hz capture. Not measured device FPS.</p></section>')
parts.append('<section><h2>Measured scene counters and open performance gate</h2><p>Full-scene draw calls include characters and UI. Baseline / Pass 2, stationary same-camera captures. Proposed mobile draw-call budgets are still exceeded. Texture and render-timing scope is explained in the report.</p><table><thead><tr><th>Arena</th><th>Low draws, before / after</th><th>High draws, before / after</th></tr></thead><tbody>')
for name,title in zip(IDS,TITLES):parts.append(f'<tr><td>{title}</td><td>{int(baselines["low"][name]["render"]["draw_calls"])} / {int(renders["low"][name]["render"]["draw_calls"])}</td><td>{int(baselines["high"][name]["render"]["draw_calls"])} / {int(renders["high"][name]["render"]["draw_calls"])}</td></tr>')
parts.append('</tbody></table><p>Android FPS, frame pacing, memory and thermals: <strong>not tested</strong>. APK/AAB: <strong>not rebuilt</strong>. See <a href="metrics.json">metrics and scopes</a>, <a href="regression.json">six-map gameplay regression</a>, <a href="source-invariants.json">unchanged gameplay hashes</a> and <a href="video-manifest.json">video hashes</a>.</p></section><section><h2>Editable source QA — Blender, not in-engine screenshots</h2><p>20 packed editable sources / 60 verified GLBs. These wire overlays show source construction; the map comparisons and videos above are the actual Godot evidence. Static scenery has no character rig or animation clips.</p><div class="grid">')
for source in ['temple_hall','sacred_tree','gorge']:parts.append(f'<figure><img loading="lazy" src="source-wire-{source}.png" alt="Blender source wire QA {source}"><figcaption>Blender source inspection: {source.replace("_"," ")}</figcaption></figure>')
parts.append('</div><p><a href="asset-manifest.json">Formats, triangle/material counts and source/export hashes</a> · <a href="blender-source-audit.json">Source and baked AO audit</a> · <a href="texture-receipts.json">Texture derivative receipts</a> · <a href="sky-license-receipt.json">Sky provenance</a> · <a href="pine-license-receipt.json">Needle/bark provenance</a></p><details><summary>Validation logs</summary><ul>')
for name in logs:parts.append(f'<li><a href="logs/{name}">{name}</a></li>')
parts.append('</ul></details></section><section><h2>Known visual limits</h2><p>Foliage cards can look flat and alias at oblique angles; repeated cliff strata and texture scale remain visible. Buildings are background scenery. The highest-impact next craft work is sculpted/scanned erosion and art-directed hero canopies, with the current LOD/material budgets preserved. No production acceptance is inferred from successful imports or passing smoke tests.</p><p>Tripo authentication was unavailable; no paid generation or upload occurred. Actual Blender MCP was used locally. The Hunt Ground clip stages its second wave at six seconds; a separate regression verifies sequential waves.</p><a href="gameplay-contact.jpg">Contact sheet of actual video frames</a></section><script>document.querySelectorAll(".comparison").forEach(section=>{let update=()=>{let id=section.dataset.map,q=section.querySelector(".quality").value,v=section.querySelector(".view").value;section.querySelector(".before").src=`${id}-baseline-${q}-${v}.png`;section.querySelector(".after").src=`${id}-pass2-${q}-${v}.png`};section.querySelectorAll("select").forEach(select=>select.addEventListener("change",update))});</script></html>')
(OUT/'index.html').write_text('\n'.join(parts),encoding='utf-8')
# Preserve the later explicit owner acceptance when regenerating historical evidence.
for path in [ROOT/'docs/MAPS_PASS_2_REPORT.md',ROOT/'docs/MAPS_UPDATE.md']:
 text=path.read_text(encoding='utf-8');lines=text.splitlines(keepends=True)
 if not any('Owner visual acceptance' in line for line in lines[:5]):
  lines.insert(1,'\n> **Owner visual acceptance: 28 November 2026.** Pass 2 is now the normal default and included in future Android exports. Device measurements remain pending. Earlier review status below describes the evidence snapshot.\n');path.write_text(''.join(lines),encoding='utf-8')
path=OUT/'index.html';text=path.read_text(encoding='utf-8');text=text.replace('Opt-in review candidate. Production art approval remains open.','Owner accepted map visuals on 28 November 2026; Pass 2 is now the normal default.').replace('Normal campaign visuals remain the fallback; preview assets are excluded from current Android exports.','Baseline visuals remain available for rollback; accepted assets are included in future exports.');path.write_text(text,encoding='utf-8')

for target in re.findall(r'(?:src|href)="([^"]+)"',(OUT/'index.html').read_text(encoding='utf-8')):
 if target.startswith('#'):continue
 from urllib.parse import unquote
 assert (OUT/unquote(target)).is_file(),target
print('PASS final evidence, 6 video hashes, all comparison links, metrics/scopes, live report and gallery')
