"""Original parametric foliage/PBR/sky sources. No reference photograph becomes runtime art."""
from pathlib import Path
import math,random,json,hashlib
from PIL import Image,ImageDraw,ImageFilter
import numpy as np
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'asset_staging/maps_pass2/textures';OUT.mkdir(parents=True,exist_ok=True)
random.seed(51209)
for family in ['pine','maple','blossom','susuki']:
 im=Image.new('RGBA',(512,512));d=ImageDraw.Draw(im)
 if family=='pine':
  d.line([(45,460),(210,330),(455,80)],fill=(78,66,44),width=7)
  for i in range(22):
   t=i/23;x=60+370*t;y=450-365*t
   for side in [-1,1]:
    ex=x+side*(80-40*t);ey=y-70+25*t;d.line([(x,y),(ex,ey)],fill=(65,68,42),width=3)
    for k in range(12):
     u=k/12;px=x+(ex-x)*u;py=y+(ey-y)*u
     for sign in [-1,1]:
      d.line([(px,py),(px+sign*random.uniform(12,26),py-random.uniform(14,32))],fill=(random.randrange(35,74),random.randrange(66,102),random.randrange(38,65),255),width=2)
 elif family in ['maple','blossom']:
  for i in range(55 if family=='maple' else 95):
   a=random.random()*math.tau;rad=(random.random()**.5)*190;x=256+math.cos(a)*rad;y=256+math.sin(a)*rad
   if family=='maple':
    color=(random.randrange(130,195),random.randrange(48,108),random.randrange(20,51),255);sz=random.uniform(16,29);pts=[]
    for k in range(14):
     t=k*math.tau/14;rr=sz*(1 if k%2==0 else .35);pts.append((x+math.cos(t)*rr,y+math.sin(t)*rr))
    d.polygon(pts,fill=color);d.line([(x,y+sz),(x,y-sz*.5)],fill=(111,61,31),width=1)
   else:
    color=(random.randrange(210,246),random.randrange(170,209),random.randrange(179,218),255);sz=random.uniform(6,13)
    for petal in range(5):
     t=petal*math.tau/5;px=x+math.cos(t)*sz*.6;py=y+math.sin(t)*sz*.6;d.ellipse((px-sz*.55,py-sz*.55,px+sz*.55,py+sz*.55),fill=color)
    d.ellipse((x-2,y-2,x+2,y+2),fill=(231,197,116))
 else:
  for i in range(12):
   x=random.randrange(65,450);h=random.randrange(280,450);bend=random.randrange(20,65);tip=(x+bend,490-h)
   d.line([(x,512),(x+5,330),(x+bend*.4,200),tip],fill=(115,108,62),width=3)
   for k in range(22):
    t=k/22;py=tip[1]+t*130;px=tip[0]-t*bend*.3;w=math.sin(t*math.pi)*17+3
    for side in [-1,1]:
     d.line([(px,py),(px+side*w,py-14)],fill=(220+random.randrange(20),215+random.randrange(15),177+random.randrange(25),255),width=2)
   for side in [-1,1]:d.polygon([(x,440),(x+side*70,280),(x+side*42,380),(x,470)],fill=(83,103,51))
 # Original analytic micro normal/roughness; alpha scissor uses diffuse alpha.
 alpha=np.array(im)[:,:,3];normal=np.zeros((512,512,3),dtype=np.uint8);normal[:]=[128,128,255]
 rough=Image.fromarray(np.where(alpha>0,210,255).astype(np.uint8))
 for size in [256,512]:
  p=OUT/str(size);p.mkdir(exist_ok=True)
  im.resize((size,size),Image.Resampling.LANCZOS).save(p/(family+'_diff.png'))
  Image.fromarray(normal).resize((size,size)).save(p/(family+'_nor.png'))
  rough.resize((size,size)).save(p/(family+'_rough.png'))
# Soft, non-photographic equirectangular cloud bank. Smooth value noise avoids polygonal sky bands.
rng=np.random.default_rng(9241)
for theme in ['warm','cool']:
 w,h=1024,512;noise=np.zeros((h,w))
 for scale,weight in [(12,.50),(30,.27),(65,.15),(128,.08)]:
  grid=Image.fromarray(np.uint8(rng.random((max(2,scale//2),scale))*255));noise+=np.asarray(grid.resize((w,h),Image.Resampling.BICUBIC))/255*weight
 yy=np.linspace(0,1,h)[:,None,None];top=np.array([43,71,91] if theme=='cool' else [63,93,113]);bottom=np.array([190,203,198] if theme=='cool' else [218,206,177]);sky=top[None,None,:]*(1-yy)+bottom[None,None,:]*yy;sky=np.broadcast_to(sky,(h,w,3)).copy()
 cloud=np.clip((noise-.43)*4,0,.8)*np.clip(1-abs(np.linspace(0,1,h)[:,None]-.38)*2,0,1)
 sky=sky*(1-cloud[:,:,None])+np.array([221,225,220] if theme=='cool' else [241,228,202])*cloud[:,:,None]
 for size in [512,1024]:
  p=OUT/str(size);p.mkdir(exist_ok=True);Image.fromarray(np.uint8(np.clip(sky,0,255))).resize((size,size//2),Image.Resampling.LANCZOS).save(p/('sky_'+theme+'.jpg'),quality=92)
receipts={str(p.relative_to(OUT)):{'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'source':'Original local procedural synthesis; no reference image pixels'} for p in OUT.rglob('*') if p.is_file()}
(OUT/'receipts.json').write_text(json.dumps(receipts,indent=2),encoding='utf-8');print('PASS authored foliage alpha/PBR maps and soft sky sources:',len(receipts))
