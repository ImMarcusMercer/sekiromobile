"""Shared CC0 derivatives and original procedural earth/ceramic PBR maps."""
from pathlib import Path
import numpy as np
from PIL import Image
import json,hashlib
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'assets/environments/map_kit'
OUT.mkdir(parents=True,exist_ok=True)
stage=ROOT/'asset_staging/ravine_bridge/textures'
receipt=[]
for size in [512,1024]:
 folder=OUT/str(size);folder.mkdir(exist_ok=True)
 for family in ['wood_planks','rock_face_03']:
  for channel in ['diff','nor_gl','rough','ao']:
   src=stage/f'{family}_{channel}_1k.jpg';dest=folder/f'{family}_{channel}.jpg'
   Image.open(src).resize((size,size),Image.Resampling.LANCZOS).save(dest,quality=92)
   receipt.append({'file':str(dest.relative_to(ROOT)),'source':str(src.relative_to(ROOT)),'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'resolution':size,'modification':'Resampled JPEG, no external processing'})
 # Periodic multi-scale noise gives original height/roughness/albedo information.
 rng=np.random.default_rng(9073);n=1024
 def noise(seed):
  total=np.zeros((n,n))
  r=np.random.default_rng(seed)
  for cells,weight in [(8,.5),(32,.25),(128,.15),(512,.1)]:
   a=np.uint8(r.random((cells,cells))*255)
   total+=np.asarray(Image.fromarray(a).resize((n,n),Image.Resampling.BICUBIC))/255*weight
  return total
 a=noise(12);b=noise(93);y,x=np.mgrid[0:n,0:n]/n
 for family in ['earth','ceramic']:
  if family=='earth':
   moss=np.clip((a-.35)*2.6,0,1)
   color=np.array([101,84,57])[None,None,:]*(1-moss[...,None])+np.array([78,89,51])[None,None,:]*moss[...,None]
   color*=.78+b[...,None]*.42;height=a*.11+b*.07;rough=np.clip(.8+b*.18,0,1);ao=np.clip(.7+a*.4,0,1)
  else:
   stripes=np.sin(x*2*np.pi*8)*.5+.5;course=np.exp(-((y*8%1-.04)/.035)**2)
   color=np.array([67,79,83])[None,None,:]*(.65+stripes[...,None]*.22+b[...,None]*.35)*(1-course[...,None]*.24)
   height=stripes*.04+course*.02+b*.01;rough=np.clip(.68+b*.25,0,1);ao=np.clip(.82-course*.15,0,1)
  dy,dx=np.gradient(height);normal=np.stack([-dx*90,-dy*90,np.ones_like(a)],axis=-1);normal/=np.linalg.norm(normal,axis=-1)[...,None]
  maps={'diff':np.uint8(np.clip(color,0,255)),'nor_gl':np.uint8((normal*.5+.5)*255),'rough':np.uint8(rough*255),'ao':np.uint8(ao*255)}
  for channel,pixels in maps.items():Image.fromarray(pixels).resize((size,size),Image.Resampling.LANCZOS).save(folder/f'{family}_{channel}.jpg',quality=94)
 # Original cloud panorama, no downloaded sky or image-generation service.
 for mood in ['warm','cool']:
  w,h=1024,512;v=np.linspace(0,1,h)[:,None,None]
  top=np.array([58,91,117] if mood=='cool' else [75,103,124]);horizon=np.array([171,188,190] if mood=='cool' else [186,199,205])
  gradient=top[None,None,:]*(1-np.minimum(v*2,1))+horizon[None,None,:]*np.minimum(v*2,1)
  clouds=np.asarray(Image.fromarray(np.uint8(a*255)).resize((w,h)))/255
  cloud=np.clip((clouds-.39)*3,0,1)[...,None]*np.clip(1-np.abs(v-.27)*2,0,1)
  sky=gradient*(1-cloud*.50)+np.array([207,213,211])[None,None,:]*cloud*.50
  Image.fromarray(np.uint8(np.clip(sky,0,255))).resize((size,size//2),Image.Resampling.LANCZOS).save(folder/f'sky_{mood}.jpg',quality=94)
(OUT/'texture-receipts.json').write_text(json.dumps(receipt,indent=2))
print('Prepared shared 512/1024 PBR maps and original skies')
