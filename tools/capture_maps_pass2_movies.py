"""Sequential real-Godot reviews, normal-speed encode; not a device benchmark."""
from pathlib import Path
import subprocess,json,hashlib,sys
import imageio_ffmpeg

ROOT=Path(__file__).resolve().parents[1]
ENGINE=Path.home()/'AppData/Local/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe'
OUT=ROOT/'docs/maps_pass2_evidence'
FFMPEG=imageio_ffmpeg.get_ffmpeg_exe()
names=['ember_rooftop','reed_field','celestial_court','ravine_bridge','echo_monastery','hunt_ground']
manifest=json.loads((OUT/'video-manifest.json').read_text(encoding='utf-8')) if (OUT/'video-manifest.json').exists() else {}
selected=next((int(arg.split('=',1)[1]) for arg in sys.argv if arg.startswith('--only=')),None)
for index,name in enumerate(names):
 if selected is not None and index!=selected:continue
 avi=OUT/(name+'.avi');mp4=OUT/(name+'.mp4')
 with (ROOT/f'builds/validation/maps-pass2-movie-{name}.log').open('w',encoding='utf-8') as log:
  result=subprocess.run([str(ENGINE),'--path',str(ROOT),'--script','tools/review_maps_pass2.gd','--write-movie',str(avi),'--fixed-fps','60','--',f'--map={index}','--record','--pass2'],cwd=ROOT,stdout=log,stderr=subprocess.STDOUT)
 assert result.returncode==0,name
 content=(ROOT/f'builds/validation/maps-pass2-movie-{name}.log').read_text(encoding='utf-8');assert 'PASS' in content and 'SCRIPT ERROR' not in content and 'ERROR:' not in content,content[-1500:]
 subprocess.run([FFMPEG,'-y','-i',str(avi),'-an','-c:v','libx264','-preset','fast','-crf','21','-pix_fmt','yuv420p','-movflags','+faststart',str(mp4)],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,check=True)
 reader=imageio_ffmpeg.read_frames(str(mp4));meta=next(reader);reader.close()
 manifest[name]={'bytes':mp4.stat().st_size,'sha256':hashlib.sha256(mp4.read_bytes()).hexdigest(),'video':meta,'scope':'Actual Godot MovieWriter, fixed 60 Hz, normal-speed playback, not Android performance'}
 (OUT/'video-manifest.json').write_text(json.dumps(manifest,indent=2))
 # Only delete this script's own transient AVI after successful encoding/probe.
 assert avi.resolve().is_relative_to(OUT.resolve()) and mp4.stat().st_size>10000
 avi.unlink()
 print('PASS2_RECORDED_AND_ENCODED',name,meta['duration'],flush=True)
