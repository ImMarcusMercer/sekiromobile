"""Original, reproducible overcast panorama. Numeric noise; no AI image service."""
from pathlib import Path
import numpy as np
from PIL import Image

root=Path(__file__).resolve().parents[2]
rng=np.random.default_rng(831);w,h=1024,512
noise=np.zeros((h,w),dtype=float)
for size,weight in [(16,.45),(32,.25),(64,.15),(128,.10),(256,.05)]:
 data=(rng.random((max(2,size//2),size))*255).astype('uint8')
 noise+=np.asarray(Image.fromarray(data).resize((w,h),Image.Resampling.BICUBIC))/255*weight
v=np.linspace(0,1,h)[:,None,None]
base=np.array([61,83,102])[None,None,:]*(1-np.minimum(1,v*2))+np.array([170,184,184])[None,None,:]*np.minimum(1,v*2)
cloud=np.clip((noise-.44)*4,0,1)[...,None]*np.clip(1-np.abs(v-.26)*2,0,1)
color=base*(1-cloud*.65)+np.array([181,188,189])[None,None,:]*cloud*.65
target=root/'asset_staging/ravine_bridge/mountain_overcast.png';target.parent.mkdir(parents=True,exist_ok=True)
Image.fromarray(np.uint8(np.clip(color,0,255))).save(target)
print(target)
