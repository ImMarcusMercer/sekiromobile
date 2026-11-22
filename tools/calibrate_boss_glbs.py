"""Exact glTF rest-skin bounds, excluding Blender's helper bone-shape objects."""
from pathlib import Path
import json,struct,numpy as np
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/characters/boss_models'
profiles=json.loads((OUT/'profiles.json').read_text())
results={}
for role in profiles:
 raw=(OUT/role/'model.glb').read_bytes();size=struct.unpack_from('<I',raw,12)[0]
 data=json.loads(raw[20:20+size]);binary=raw[28+size:]
 def accessor(index):
  a=data['accessors'][index];view=data['bufferViews'][a['bufferView']]
  count={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
  dtype=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
  arr=np.ndarray((a['count'],count),dtype=dtype,buffer=binary,offset=view.get('byteOffset',0)+a.get('byteOffset',0),strides=(view.get('byteStride',count*dtype.itemsize),dtype.itemsize)).copy()
  if a.get('normalized') and dtype.kind=='u':arr=arr/np.iinfo(dtype).max
  return arr
 parents={child:i for i,n in enumerate(data['nodes']) for child in n.get('children',[])}
 cache={}
 def world(i):
  if i in cache:return cache[i]
  n=data['nodes'][i]
  if 'matrix' in n:matrix=np.array(n['matrix']).reshape(4,4).T
  else:
   x,y,z,w=n.get('rotation',[0,0,0,1]);matrix=np.eye(4)
   matrix[:3,:3]=np.array([[1-2*y*y-2*z*z,2*x*y-2*z*w,2*x*z+2*y*w],[2*x*y+2*z*w,1-2*x*x-2*z*z,2*y*z-2*x*w],[2*x*z-2*y*w,2*y*z+2*x*w,1-2*x*x-2*y*y]]) @ np.diag(n.get('scale',[1,1,1]))
   matrix[:3,3]=n.get('translation',[0,0,0])
  cache[i]=(world(parents[i])@matrix) if i in parents else matrix
  return cache[i]
 chunks=[];hidden=[]
 for index,node in enumerate(data['nodes']):
  if 'mesh' not in node:continue
  mesh=data['meshes'][node['mesh']]
  for primitive in mesh['primitives']:
   label=(mesh.get('name','')+' '+data.get('materials',[{}])[primitive.get('material',0)].get('name','')).lower()
   if (role=='warden_orc' and 'axe' in label) or (role in ['storm','mist','guardian'] and any(x in label for x in ['weapon','katana','initialshadinggroup'])):hidden.append(mesh.get('name'));continue
   points=accessor(primitive['attributes']['POSITION'])
   if 'skin' in node:
    skin=data['skins'][node['skin']];inverse=accessor(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    matrices=np.array([world(j) for j in skin['joints']])@inverse
    joints=accessor(primitive['attributes']['JOINTS_0']);weights=accessor(primitive['attributes']['WEIGHTS_0'])
    transformed=np.zeros_like(points,dtype=np.float64)
    for influence in range(joints.shape[1]):
     selected=matrices[joints[:,influence]]
     transformed+=(np.einsum('nij,nj->ni',selected[:,:3,:3],points)+selected[:,:3,3])*weights[:,influence,None]
   else:
    matrix=world(index);transformed=points@matrix[:3,:3].T+matrix[:3,3]
   chunks.append(transformed)
 cloud=np.concatenate(chunks);lo=cloud.min(axis=0);hi=cloud.max(axis=0)
 results[role]={'min':lo.tolist(),'max':hi.tolist(),'hidden_meshes':hidden,'method':'glTF worldJoint * inverseBind * weightedPosition rest bounds'}
 print(role,lo.round(3),hi.round(3))
(OUT/'calibration.json').write_text(json.dumps(results,indent=2),encoding='utf-8')
