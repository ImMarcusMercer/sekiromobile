"""Validate and package actual engine/Blender evidence. Never fabricate captures."""
from pathlib import Path
import json,hashlib,struct,zipfile,re,shutil,subprocess,sys
import imageio_ffmpeg
from PIL import Image,ImageOps,ImageDraw,ImageFont
ROOT=Path(__file__).resolve().parents[1]
STAGE=ROOT/'asset_staging/combat_polish'
OUT=ROOT/'docs/combat_polish_evidence'
FFMPEG=imageio_ffmpeg.get_ffmpeg_exe()
def digest(p):
 with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def read(p):
 b=p.read_bytes();return b.decode('utf-16' if b.startswith((b'\xff\xfe',b'\xfe\xff')) else 'utf-8-sig')
def ffmpeg(*args):
 subprocess.run([FFMPEG,'-hide_banner','-loglevel','error','-y',*map(str,args)],check=True)
def inspect_export():
 p=STAGE/'android-resource-check.zip'
 with zipfile.ZipFile(p) as z:
  names=z.namelist()
  for script in ['combat_choreography','combat_contact_pool','combat_stroke']:
   assert 'scripts/'+script+'.gd.remap' in names,script
  for shader in ['combat_energy','contact_sparks','contact_flash']:
   name='assets/shaders/'+shader+'.gdshader'
   assert z.read(name)==(ROOT/name).read_bytes(),name
  remap='assets/characters/animations/combat_polish.tres.remap'
  assert remap in names
  target=re.search('path="([^"]+)"',z.read(remap).decode())[1].removeprefix('res://')
  assert target in names
  banned=['asset_staging/','art_sources/','docs/','tests/','tools/','Downloads/','scenes/visual_tests/','assets/characters/boss_models/wolf_two/']
  assert not any(n.startswith(tuple(banned)) or n.endswith(('.blend','.blend1')) for n in names)
  assert not any('mortal_blade_high.glb' in n or 'black_wolf' in n.lower() for n in names)
  return {'files':len(names),'bytes':p.stat().st_size,'sha256':digest(p),'new_animation_and_three_shaders':'present; shader bytes verified','staged_sources_tests_docs_black_wolf':'excluded','scope':'Android preset resource export; not APK install or device test'}
def inspect_glb():
 p=STAGE/'combat_choreography_preview.glb';raw=p.read_bytes();length=struct.unpack_from('<I',raw,12)[0];g=json.loads(raw[20:20+length])
 tris=verts=0
 for mesh in g['meshes']:
  for prim in mesh['primitives']:
   verts+=g['accessors'][prim['attributes']['POSITION']]['count']
   assert prim.get('mode',4)==4
   tris+=g['accessors'][prim['indices']]['count']//3
 return {'file':p.name,'bytes':len(raw),'sha256':digest(p),'triangles':tris,'vertices':verts,'skins':[len(s['joints']) for s in g.get('skins',[])],'animations':[a.get('name','') for a in g.get('animations',[])],'materials':len(g.get('materials',[])),'scope':'CC0 rig deformation review only; runtime uses existing clothed native models and exported control library'}
def tests():
 names=['pose','guard','followup','network-arts','boss-sequences','special-skills','network','reference-arts','peril','invariants-final','choreography-export','rig-repair','gait']
 logs=OUT/'logs';logs.mkdir(exist_ok=True)
 results={}
 for name in names:
  p=ROOT/('builds/validation/combat-polish-'+name+'.log');s=read(p)
  assert 'PASS' in s and not re.search(r'SCRIPT ERROR|^ERROR:|^FAIL',s,re.M),name
  dest=logs/(name+'.log');dest.write_text(s)
  results[name]=[line for line in s.splitlines() if line.startswith(('PASS','COMPATIBILITY_FINGERPRINT'))]
 return results
def rules():
 a=json.loads((OUT/'rules-before.json').read_text());b=json.loads((OUT/'rules-after.json').read_text())
 old=a['rules'].pop('sweep_revision');new=b['rules'].pop('sweep_revision');assert a['rules']==b['rules']
 return {'before':a['fingerprint'],'after':b['fingerprint'],'unchanged_except':'sweep_revision','rpc_contract':a['rules']['build'],'sweep_before':old,'sweep_after':new}
def capture_receipts():
 logs=OUT/'logs';logs.mkdir(exist_ok=True);receipts={}
 for model in ['original','samurai']:
  for phase in ['before','after','gameplay']:
   name=model+'-'+phase;p=ROOT/('builds/validation/combat-polish-'+name+'.log');s=read(p)
   assert 'PASS' in s and 'Done recording movie' in s and not re.search(r'SCRIPT ERROR|^ERROR:|^FAIL',s,re.M),name
   (logs/('capture-'+name+'.log')).write_text(s,encoding='utf-8')
   receipts[name]=[line for line in s.splitlines() if 'frames at 60 FPS' in line or line.startswith('PASS')]
 for preset in ['low','medium']:
  name='samurai-'+preset+'-gameplay';s=read(ROOT/('builds/validation/combat-polish-'+name+'.log'))
  assert 'PASS' in s and 'Done recording movie' in s and 'SCRIPT ERROR' not in s,name
  (logs/('capture-'+name+'.log')).write_text(s,encoding='utf-8')
  receipts[name]=[line for line in s.splitlines() if 'frames at 60 FPS' in line or line.startswith('PASS')]
 return receipts
def convert(model,phase):
 source=STAGE/(model+'-'+phase+'.avi');target=OUT/(phase+'/'+model+'.mp4')
 target.parent.mkdir(exist_ok=True)
 if not target.exists() or target.stat().st_mtime<source.stat().st_mtime:
  ffmpeg('-i',source,'-c:v','libx264','-preset','fast','-crf','19','-pix_fmt','yuv420p','-c:a','aac','-movflags','+faststart',target)
 reader=imageio_ffmpeg.read_frames(str(target));metadata=next(reader);reader.close()
 assert metadata['fps']==60 and metadata['size']==(1280,720),metadata
 return {'file':str(target.relative_to(OUT)),'bytes':target.stat().st_size,'sha256':digest(target),'metadata':metadata,'playback':'1x; fixed-frame Godot MovieWriter; not real-time Android performance'}
def sheet(model):
 frames=[60,160,300,361,452,484,610,647,830,854,1112,1419]
 im=Image.new('RGB',(960,294*len(frames)),(15,20,24));d=ImageDraw.Draw(im)
 for row,frame in enumerate(frames):
  for col,phase in enumerate(['before','after']):
   p=OUT/phase/(model+'-%04d.png'%frame)
   pic=Image.open(p).convert('RGB').resize((480,270));im.paste(pic,(col*480,row*294))
   d.text((col*480+10,row*294+273),f'{phase.upper()} / frame {frame} / {frame/60:.2f}s',fill=(240,230,200))
 im.save(OUT/(model+'-comparison.jpg'),quality=88)
def gallery():
 blocks=['<section><h2>Graphics preset checks</h2><p>Actual GL gameplay-camera captures: <a href="gameplay/samurai-low.mp4">Low</a> · <a href="gameplay/samurai-medium.mp4">Medium</a> · <a href="gameplay/samurai.mp4">High</a>. Identical core block, deflect and two-jump counter inputs; these are fixed-frame visual checks, not device benchmarks.</p></section>']
 for model in ['original','samurai']:
  blocks.append(f'''<section><h2>{model.title()} — matched 1× gameplay</h2><div class="pair"><figure><figcaption>Before: preserved source snapshot</figcaption><video controls preload="metadata" src="before/{model}.mp4"></video></figure><figure><figcaption>After: authored full-body pass</figcaption><video controls preload="metadata" src="after/{model}.mp4"></video></figure></div><button onclick="pair(this)">Restart and play pair</button> <a href="{model}-side-by-side.mp4">Side-by-side video</a> · <a href="{model}-comparison.jpg">Matched close-up frames</a><p><a href="gameplay/{model}.mp4">Gameplay camera: movement, combo, block/deflect and exactly two sweep-jump inputs</a></p></section>''')
 (OUT/'index.html').write_text('''<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Mortal Blade — combat polish review</title><style>body{max-width:1500px;margin:35px auto;padding:0 24px;background:#10171b;color:#e4e4dd;font:17px/1.6 system-ui}h1,h2{color:#e7c991}a{color:#aacddd}.pair{display:grid;grid-template-columns:1fr 1fr;gap:16px}figure{margin:0}video{width:100%;background:#000}section{padding:24px 0;border-top:1px solid #495456}button{font:inherit;padding:8px 14px;background:#d4ba88;color:#172127;border:0;border-radius:4px}.note{color:#bac6cd}img{max-width:100%}@media(max-width:700px){.pair{grid-template-columns:1fr}}</style><h1>Mortal Blade · combat animation and VFX review</h1><p>Actual Godot 4.7.2 GL Compatibility footage in the upgraded Ember Rooftop. Both rigs use the same scripted input frames, seed pair (2345 / 5432), camera paths, 1280×720 resolution and 60 Hz simulation before and after. The before build runs in an isolated copy of the preserved source snapshot.</p><p class="note">Owner visual approval remains pending. Fixed-frame recording at normal playback speed is not an Android benchmark. The explicit sweep change produces intentional differences in jump trajectories and posture rewards. Comparison clips are silent; gameplay-camera clips retain existing combat audio.</p><p><a href="../COMBAT_POLISH_UPDATE.md">Implementation, validation and limitations</a> · <a href="verification.json">Machine-readable evidence</a> · <a href="source-manifest.json">Source hashes</a></p>'''+''.join(blocks)+'''<section><h2>Editable source and deformation review</h2><p>The Blender images below show the existing CC0 65-bone review body. They are deformation evidence, not replacement player art. Godot applies model-specific grip fitting through the existing adapters.</p><div class="pair"><img src="blender/one_mind-022.png"><img src="blender/stomp-wire.png"></div><p><a href="../../art_sources/combat_polish/combat_choreography.blend">Editable Blender source</a> · <a href="../../asset_staging/combat_polish/combat_choreography_preview.glb">Staged animated GLB review export</a></p></section><script>function pair(b){const v=[...b.parentElement.querySelectorAll('video')];for(const x of v){x.currentTime=0;x.playbackRate=1;x.play();}v[0].ontimeupdate=()=>{if(Math.abs(v[1].currentTime-v[0].currentTime)>.10)v[1].currentTime=v[0].currentTime;};v[0].onpause=()=>v[1].pause();}</script>''',encoding='utf-8')
def main():
 OUT.mkdir(exist_ok=True)
 verification={'scope':'Original authored combat presentation plus explicitly authorized sweep correction','tests':tests(),'rules':rules(),'captures':capture_receipts(),'android_resource_export':inspect_export(),'blender_export':inspect_glb(),'physical_android':'PENDING: named device, frame times, memory and thermal measurements','visual_quality_gate':'OWNER REVIEW PENDING; not a production-art completion claim'}
 if '--verify-only' in sys.argv:
  print(json.dumps(verification,indent=2));return
 videos=[]
 header=Image.new('RGB',(1920,44),(16,23,27));draw=ImageDraw.Draw(header);font=ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf',28)
 draw.text((24,5),'BEFORE — preserved source',font=font,fill=(235,220,190));draw.text((984,5),'AFTER — authored combat polish',font=font,fill=(235,220,190));header_path=OUT/'comparison-header.png';header.save(header_path)
 for model in ['original','samurai']:
  for phase in ['before','after','gameplay']:videos.append(convert(model,phase))
  side=OUT/(model+'-side-by-side.mp4')
  side_stale=not side.exists() or side.stat().st_mtime<max((OUT/('before/'+model+'.mp4')).stat().st_mtime,(OUT/('after/'+model+'.mp4')).stat().st_mtime)
  if '--refresh-package' not in sys.argv or side_stale:
   ffmpeg('-i',OUT/('before/'+model+'.mp4'),'-i',OUT/('after/'+model+'.mp4'),'-i',header_path,'-filter_complex','[0:v]scale=960:540[a];[1:v]scale=960:540[b];[a][b]hstack=inputs=2,pad=1920:584:0:44[base];[base][2:v]overlay=0:0[v]','-map','[v]','-an','-c:v','libx264','-preset','fast','-crf','20','-pix_fmt','yuv420p','-movflags','+faststart',side)
  sheet(model)
 for preset in ['low','medium']:videos.append(convert('samurai-'+preset,'gameplay'))
 verification['videos']=videos
 (OUT/'verification.json').write_text(json.dumps(verification,indent=2))
 paths=[ROOT/'art_sources/combat_polish/combat_choreography.blend',STAGE/'combat_choreography_preview.glb',ROOT/'assets/characters/animations/combat_polish.json',ROOT/'assets/characters/animations/combat_polish.tres',ROOT/'scripts/combat_choreography.gd',ROOT/'scripts/combat_contact_pool.gd',ROOT/'scripts/combat_stroke.gd',ROOT/'scripts/base_character_pose.gd',ROOT/'scripts/fighter.gd',ROOT/'scripts/network_manager.gd',ROOT/'scripts/boss_move_effects.gd',ROOT/'scripts/combat_effects.gd',ROOT/'scripts/weapon_trail.gd',ROOT/'scripts/combat_rules.gd']
 paths+=list((ROOT/'assets/shaders').glob('contact_*.gdshader'))+[ROOT/'assets/shaders/combat_energy.gdshader',ROOT/'tools/review_combat_polish.gd',ROOT/'tools/review_combat_polish_gameplay.gd',ROOT/'tools/asset_pipeline/author_combat_polish.py',ROOT/'tools/asset_pipeline/export_combat_controls.py']
 paths+=[ROOT/'tests'/name for name in ['reference_pose_clearance_smoke.gd','player_guard_clearance_smoke.gd','combat_followup_smoke.gd','arsenal_network_smoke.gd','boss_move_sequence_smoke.gd','special_skills_smoke.gd','network_compatibility_smoke.gd','reference_arts_smoke.gd','peril_windup_smoke.gd','combat_polish_smoke.gd','combat_choreography_export_smoke.gd','player_rig_repair_smoke.gd','player_gait_smoke.gd','oath_test_fixture.gd']]
 paths+=[ROOT/'tools'/name for name in ['build_combat_polish.gd','package_combat_polish.py','prepare_combat_baseline.py','dump_combat_polish_rules.gd','check_combat_gallery.mjs']]
 manifest={'date':'2026-11-29','new_motion':'Original locally authored full-body controls and baked review actions; no third-party animation extraction','review_rig':'Quaternius Universal Base Characters Standard; existing local CC0 license and source_manifest.json; no supplied animation clips','game_models':'Existing approved runtime models retained; no geometry/texture/rig replacement','cloud_processing':'None; Tripo and asset-library integrations disabled','files':{str(p.relative_to(ROOT)):{'sha256':digest(p),'bytes':p.stat().st_size} for p in paths}}
 manifest['baseline_archive_sha256']=digest(STAGE/'source-before.zip')
 manifest['capture_parameters']={'rng_seeds':[2345,5432],'resolution':[1280,720],'simulation_hz':60,'camera_and_input_frames':'identical matched harness; source hash recorded above'}
 (OUT/'source-manifest.json').write_text(json.dumps(manifest,indent=2))
 gallery()
 html=(OUT/'index.html').read_text(encoding='utf-8')
 for model in ['original','samurai']:
  for phase in ['before','after']:html=html.replace(f'src="{phase}/{model}.mp4"',f'poster="{phase}/{model}-0361.png" src="{phase}/{model}.mp4"')
 (OUT/'index.html').write_text(html,encoding='utf-8')
 package=ROOT/'builds/reviews/MortalBlade-Combat-Polish-Review.zip';package.parent.mkdir(parents=True,exist_ok=True)
 with zipfile.ZipFile(package,'w',zipfile.ZIP_DEFLATED,compresslevel=4) as z:
  for p in OUT.rglob('*'):
   if p.is_file() and p.suffix!='.import':z.write(p,p.relative_to(ROOT))
  for p in paths:z.write(p,p.relative_to(ROOT))
  for p in [ROOT/'docs/COMBAT_POLISH_UPDATE.md',ROOT/'COMBAT_POLISH_UPDATE.md',ROOT/'ANIMATION_INTEGRATION.md',ROOT/'tools/asset_pipeline/author_combat_polish.py',ROOT/'tools/build_combat_polish.gd',STAGE/'source-before.zip',ROOT/'assets/characters/universal_base/License_Standard.txt',ROOT/'assets/characters/universal_base/source_manifest.json',ROOT/'assets/characters/universal_base/README.md']:
   if p.exists() and str(p.relative_to(ROOT)).replace('\\','/') not in z.NameToInfo:z.write(p,p.relative_to(ROOT))
 print('PASS packaged matched engine footage, editable source and validation:',package,'bytes',package.stat().st_size)
if __name__=='__main__':main()
