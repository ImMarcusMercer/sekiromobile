"""Authorized public CC0 downloads + technical derivatives; no gallery image pixels.
Run after prepare_maps_pass2_textures.py. Publisher MD5 and local SHA-256 retained.
"""
from pathlib import Path
import urllib.request,json,hashlib
from PIL import Image
import numpy as np
ROOT=Path(__file__).resolve().parents[2];D=ROOT/'asset_staging/maps_pass2/originals';D.mkdir(parents=True,exist_ok=True)
def request(url):return urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'MortalBlade-AssetResearch/1.0'}),timeout=60).read()
def metadata(asset):
 p=D/(asset+'-files.json')
 if not p.exists():p.write_bytes(request('https://api.polyhaven.com/files/'+asset))
 return json.loads(p.read_text(encoding='utf-8'))
def download(data,name):
 p=D/name
 if not p.exists():p.write_bytes(request(data['url']))
 assert hashlib.md5(p.read_bytes()).hexdigest()==data['md5']
 return p
sky=metadata('kloofendal_48d_partly_cloudy_puresky')['tonemapped'];sky_source=download(sky,'kloofendal_48d_partly_cloudy_puresky.jpg')
files=metadata('pine_tree_01')
for key in ['twig_alpha','twig_diff','twig_nor_gl','twig_rough','bark_diff','bark_nor_gl','bark_rough','bark_ao']:
 kind='png' if key in ['twig_alpha','twig_diff'] else 'jpg';download(files[key]['1k'][kind],key+'.'+kind)
im=Image.open(D/'twig_diff.png').convert('RGBA');im.putalpha(Image.open(D/'twig_alpha.png').convert('L'))
for size in [256,512]:
 for base in [ROOT/'asset_staging/maps_pass2/textures',ROOT/'assets/environments/map_pass2/textures']:
  folder=base/str(size);folder.mkdir(parents=True,exist_ok=True)
  im.crop((0,0,240,448)).resize((size,size),Image.Resampling.LANCZOS).save(folder/'pine_diff.png')
  for tag,suffix in [('nor_gl','nor'),('rough','rough')]:Image.open(D/('twig_'+tag+'.jpg')).crop((0,0,240,448)).resize((size,size),Image.Resampling.LANCZOS).save(folder/('pine_'+suffix+'.png'))
rng=np.random.default_rng(222);n=1024;y,x=np.mgrid[:n,:n];grain=np.sin(x*.43+np.sin(y*.026)*2)*.17+np.sin(x*1.73+y*.013)*.09+rng.random((n,n))*.11;bands=.08*np.sin(y*.045+x*.002);height=np.clip(.5+grain+bands,0,1);gy,gx=np.gradient(height);normal=np.stack((-gx*2,-gy*2,np.ones_like(gx)),axis=-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True);normal=np.uint8((normal*.5+.5)*255)
base_color=np.array([129,111,77])[None,None,:]*(.72+height[:,:,None]*.55);maps={'diff':np.uint8(np.clip(base_color,0,255)),'nor_gl':normal,'rough':np.uint8(208+height*35),'ao':np.uint8(180+height*75)}
for size in [512,1024]:
 for base in [ROOT/'asset_staging/maps_pass2/textures',ROOT/'assets/environments/map_pass2/textures']:
  folder=base/str(size);folder.mkdir(parents=True,exist_ok=True)
  Image.open(sky_source).resize((size,size//2),Image.Resampling.LANCZOS).save(folder/'sky_puresky.jpg',quality=92)
  for tag in ['diff','nor_gl','rough','ao']:Image.open(D/('bark_'+tag+'.jpg')).resize((size,size),Image.Resampling.LANCZOS).save(folder/('bark_'+tag+'.jpg'),quality=90)
  for tag,data in maps.items():Image.fromarray(data).resize((size,size),Image.Resampling.LANCZOS).save(folder/('thatch_'+tag+'.jpg'),quality=92)
# Original tiling ripple normals for the opaque GL Compatibility water shader.
for size in [512,1024]:
 y,x=np.mgrid[:size,:size];u=x/size;v=y/size;h=np.sin(u*np.pi*12+np.sin(v*np.pi*6))*.08+np.sin(v*np.pi*28+u*np.pi*4)*.04;gy,gx=np.gradient(h);normal=np.stack((-gx*size*.08,-gy*size*.08,np.ones_like(gx)),axis=-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True);image=Image.fromarray(np.uint8((normal*.5+.5)*255))
 for base in [ROOT/'asset_staging/maps_pass2/textures',ROOT/'assets/environments/map_pass2/textures']:image.save(base/str(size)/'water_nor.jpg',quality=94)
receipt={str(p.relative_to(ROOT/'assets/environments/map_pass2')):{'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'bytes':p.stat().st_size} for p in (ROOT/'assets/environments/map_pass2/textures').rglob('*') if p.is_file() and p.suffix in ['.jpg','.png']}
(ROOT/'asset_staging/maps_pass2/final-texture-receipts.json').write_text(json.dumps(receipt,indent=2),encoding='utf-8')
print('PASS original thatch + verified CC0 technical derivatives; photographic sources unchanged')
