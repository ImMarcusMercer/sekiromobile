from pathlib import Path
import json,struct,hashlib,shutil,wave,re
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'docs/oath_storm_gun_evidence';STAGE=ROOT/'asset_staging/oath_storm_gun'
OUT.mkdir(parents=True,exist_ok=True)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
model=ROOT/'assets/weapons/oath/stormlock_sidearm.glb';b=model.read_bytes();length,kind=struct.unpack_from('<II',b,12);g=json.loads(b[20:20+length])
stats={'bytes':len(b),'triangles':sum(g['accessors'][p['indices']]['count']//3 for m in g['meshes'] for p in m['primitives']),
       'meshes':len(g['meshes']),'material_surfaces':sum(len(m['primitives']) for m in g['meshes']),'materials':len(g['materials']),
       'image_textures':len(g.get('textures',[])),'skins':len(g.get('skins',[])),'animations':len(g.get('animations',[]))}
assert stats['triangles']==4916 and stats['materials']==4 and stats['skins']==0
files=['tools/asset_pipeline/build_oath_sidearm.py','art_sources/oath_sidearm/stormlock_sidearm.blend','assets/weapons/oath/stormlock_sidearm.glb','assets/sounds/sfx/oath_sidearm.wav',
       'scripts/lightning_state.gd','scripts/oath_move_data.gd','scripts/oath_timeline.gd','scripts/oath_equipment.gd','scripts/oath_animations.gd','scripts/fighter.gd','scripts/boss_move_effects.gd',
       'assets/characters/animations/boss_reference_motion.tres','assets/characters/animations/oath_choreography.tres']
manifest={'date':'2026-11-29','scope':'Last Oath storm and sidearm, existing player counter controls',
          'authorship':'Original local rigid sidearm, synthesized shot and authored controls. No third-party geometry, texture or animation input; footage studied locally only.',
          'blender_mcp':'exposed; localhost:9876 connection failed','blender_cli':'4.2.3 LTS, local background execution','tripo_operations':0,
          'model':stats,'sha256':{p:sha(ROOT/p) for p in files},
          'build':'mortal-blade-storm-return-24','fingerprint':re.search(r'COMPATIBILITY_FINGERPRINT ([0-9a-f]{64})',(STAGE/'network.log').read_text()).group(1),
          'backup':'asset_staging/oath_storm_gun/source-before.zip',
          'device_testing':'PENDING named physical Android frame time, memory and thermal evidence',
          'capture':'Scripted Godot 4.7.2 GL Compatibility / Intel Iris Xe / 60Hz offline MovieWriter, normal-speed playback; not an Android benchmark'}
if (OUT/'demo.mp4').exists():manifest['movie']={'sha256':sha(OUT/'demo.mp4'),'bytes':(OUT/'demo.mp4').stat().st_size}
(OUT/'manifest.json').write_text(json.dumps(manifest,indent=2))
logs=OUT/'logs';logs.mkdir(exist_ok=True)
for name in ['smoke-complete-final.log','catalog.log','network.log','anti-spam.log','one-mind.log','deformation.log','authority.log','delivery-recording.log']:
    if (STAGE/name).exists():shutil.copy2(STAGE/name,logs/name)
checks=json.loads((OUT/'checks.json').read_text());live=checks[-1]
shots=json.loads((OUT/'capture.json').read_text())
headings=['Sidearm: held gun and bullet volley','Jump, airborne capture and return','Missed return: landing and three-second shock','Grounded lightning hit through guard']
cards=''.join(f'<article><h2>{title}</h2><div class="grid">'+''.join(f'<img loading="lazy" src="demo-{i}-{frame}.png" alt="Actual Godot segment {i}, frame {frame}">' for frame in ([70,130] if i==0 else [105,130,145,190]))+'</div></article>' for i,title in enumerate(headings))
page='''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Mortal Blade — Storm return and sidearm</title>
<style>body{background:#10161b;color:#e6edf0;font:16px/1.6 system-ui;margin:0}main{max-width:1200px;margin:auto;padding:28px}h1,h2{color:#eed5a2;line-height:1.2}a{color:#a9d7fc}.grid{display:grid;grid-template-columns:1fr 1fr;gap:18px}video,img{width:100%;background:#080b0e}button{padding:10px 16px;background:#304654;color:#fff;border:1px solid #7795a8;margin:4px;border-radius:4px}article{margin:32px 0}.notice{border-left:4px solid #d5ad6a;background:#24333d;padding:16px}td,th{padding:8px;border-bottom:1px solid #43535e;text-align:left}table{border-collapse:collapse;width:100%}@media(max-width:720px){.grid{grid-template-columns:1fr}main{padding:16px}}</style>
<main><h1>Last Oath — lightning return &amp; sidearm</h1><p>Jump into the lightning, catch it while airborne, then press Attack before landing. Miss the return and the stored strike deals 550–650 HP plus three seconds of shock.</p>
<div class="notice">Actual Godot GL Compatibility evidence. The movie is a scripted demonstration with state/health assertions. Offline 60Hz capture plays at normal simulation speed; it is not a physical Android benchmark. Existing character meshes are retained.</div>
<h2>26-second gameplay demonstration</h2><button onclick="seek(0)">Gun volley</button><button onclick="seek(6.5)">Successful return</button><button onclick="seek(13)">Missed return</button><button onclick="seek(19.5)">Ground hit</button>
<video id="movie" src="demo.mp4" poster="demo-0-70.png" controls preload="metadata"></video><p>Includes the original synthesized shot and existing game SFX.</p>
<h2>Verified behavior</h2><ul><li>30/60/120Hz: capture, one return, landing punishment, three-second stun, posture recovery, heart cleanup and five-shot gun volleys.</li><li>Real collision-world walls block returned damage.</li><li>Live final-phase AI: CASTS lightning casts during 60 simulated seconds, on existing legal special-choice tickets.</li><li>Phase two carries katana, spear and a holstered sidearm; volley uses the gun and its mixed follow-up returns to the spear.</li></ul>
<table><tr><th>Setting</th><th>Current value</th></tr><tr><td>Incoming lightning</td><td>550–650 HP / 120 posture</td></tr><tr><td>Player shock</td><td>3 seconds</td></tr><tr><td>Successful return</td><td>650 HP / 300 posture, caster shock 2 seconds</td></tr><tr><td>Lightning cooldown</td><td>7.5 seconds; priority on available final-phase special tickets</td></tr><tr><td>Bullets</td><td>5 × 35 HP / 45 posture, .17s spacing, 26 units/s</td></tr><tr><td>New sidearm</td><td>4,916 triangles, 1 mesh, 4 material surfaces, no image textures</td></tr></table>
CARDS
<h2>Sources and limitations</h2><p>The rigid sidearm has an editable Blender source and a Godot GLB export. No third-party models, samples or animation clips were copied. Materials use albedo/metallic/roughness parameters, not baked texture maps. Finger/cloth perfection and physical-device frame time, memory and thermal acceptance remain unverified. No production-art milestone or APK build is claimed.</p>
<p><a href="../OATH_STORM_AND_SIDEARM.md">Implementation and controls</a> · <a href="checks.json">Measured checks and live AI decisions</a> · <a href="capture.json">Demonstration event logs</a> · <a href="manifest.json">Source hashes and asset statistics</a></p></main>
<script>function seek(t){const v=document.getElementById('movie');v.currentTime=t;v.playbackRate=1;v.play()}</script></html>'''
(OUT/'index.html').write_text(page.replace('CASTS',str(live['lightning_casts'])).replace('CARDS',cards),encoding='utf-8')
missing=[u for u in re.findall(r'(?:src|href)="([^"]+)"',(OUT/'index.html').read_text()) if not (OUT/u).exists()]
assert not missing,missing
print('PASS evidence gallery and original-source manifest;',stats,'live casts:',live['lightning_casts'])
