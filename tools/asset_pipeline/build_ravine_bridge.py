"""Original modular bridge/temple/ravine kit, built locally in disposable Blender.
Coordinates below use Godot metres (Y up). No gameplay collision is exported.
Texture originals: Poly Haven CC0, see texture-receipts.json and map report.
"""
from pathlib import Path
import bpy, bmesh, math, random, json
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
STAGE=ROOT/'asset_staging/ravine_bridge'
OUT=STAGE/'ravine_bridge.glb'
SOURCE=ROOT/'art_sources/blender_work/ravine_bridge/mountain_pass.blend'
assert bpy.context.scene.get('automation_service'), 'Use disposable local worker only'
# Clear only the marked disposable worker, including its hidden editable source.
for obj in list(bpy.data.objects):bpy.data.objects.remove(obj,do_unlink=True)
for mat in list(bpy.data.materials):bpy.data.materials.remove(mat)
for collection in list(bpy.data.collections):bpy.data.collections.remove(collection)
collection=bpy.data.collections.new('Working modules');bpy.context.scene.collection.children.link(collection)
bpy.context.view_layer.active_layer_collection=bpy.context.view_layer.layer_collection.children[collection.name]
random.seed(83217)
BUCKETS={}

def V(p): return Vector((p[0],-p[2],p[1]))

def material(name,color,texture=None,rough=.85,metal=0):
 m=bpy.data.materials.new(name);m.use_nodes=True
 shader=m.node_tree.nodes.get('Principled BSDF');shader.inputs['Base Color'].default_value=(*color,1);shader.inputs['Roughness'].default_value=rough;shader.inputs['Metallic'].default_value=metal
 if texture:
  for suffix,socket in [('diff','Base Color'),('rough','Roughness'),('nor_gl','Normal')]:
   f=STAGE/'textures'/f'{texture}_{suffix}_1k.jpg'
   n=m.node_tree.nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(f),check_existing=True)
   if suffix!='diff':n.image.colorspace_settings.name='Non-Color'
   if suffix=='nor_gl':
    normal=m.node_tree.nodes.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.65;m.node_tree.links.new(n.outputs['Color'],normal.inputs['Color']);m.node_tree.links.new(normal.outputs['Normal'],shader.inputs[socket])
   else:m.node_tree.links.new(n.outputs['Color'],shader.inputs[socket])
 return m

WOOD=material('WeatheredTimber',(.28,.20,.13),'wood_planks')
ROCK=material('RavineStone',(.30,.32,.29),'rock_face_03')
ROOF=material('CharcoalRoofTile',(.055,.075,.083),rough=.88)
IRON=material('DullForgedIron',(.075,.085,.085),rough=.66,metal=.5)
MOSS=material('MossOnLedges',(.14,.20,.12))
NEEDLES=material('PineNeedles',(.055,.12,.095))
PLASTER=material('AgedWarmPlaster',(.52,.48,.38))
PAPER=material('DarkWindowPaper',(.22,.25,.23))
DISTANT=[material('MountainLayer'+str(i),c,'rock_face_03' if i==0 else None) for i,c in enumerate([(.19,.27,.29),(.25,.34,.37),(.36,.44,.46)])]

def finish(obj,mat,bucket,uv=True):
 obj.data.materials.clear();obj.data.materials.append(mat)
 if uv:
  layer=obj.data.uv_layers.active or obj.data.uv_layers.new()
  for poly in obj.data.polygons:
   axis=max(range(3),key=lambda i:abs(poly.normal[i]));a,b=[i for i in range(3) if i!=axis]
   for li in poly.loop_indices:
    co=obj.data.vertices[obj.data.loops[li].vertex_index].co
    layer.data[li].uv=(co[a]/3.0,co[b]/3.0)
 BUCKETS.setdefault((bucket,mat.name),[]).append(obj)
 return obj

def box(name,p,size,mat=WOOD,bucket='Near',bevel=.025,angle=0):
 data=bpy.data.meshes.new(name);bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
 for v in bm.verts:v.co.x*=size[0];v.co.y*=size[2];v.co.z*=size[1]
 if bevel:
  bmesh.ops.bevel(bm,geom=list(bm.edges),offset=bevel,segments=2,affect='EDGES')
 bm.to_mesh(data);bm.free();data.update();o=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(o);o.location=V(p)
 finish(o,mat,bucket);o.rotation_euler.z=angle
 return o

def beam(name,a,b,width=.20,depth=None,mat=WOOD,bucket='Near'):
 a,b=V(a),V(b);middle=(a+b)*.5
 o=box(name,(middle.x,middle.z,-middle.y),(width,(b-a).length,width if depth is None else depth),mat,bucket,bevel=min(.025,width*.1))
 o.rotation_mode='QUATERNION';o.rotation_quaternion=(b-a).to_track_quat('Z','Y')
 return o

def cylinder(name,p,radius,height,mat=IRON,bucket='Near',vertices=10):
 data=bpy.data.meshes.new(name);bm=bmesh.new();bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=True,segments=vertices,radius1=radius,radius2=radius,depth=height);bm.to_mesh(data);bm.free();data.update();o=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(o);o.location=V(p)
 return finish(o,mat,bucket)

def mesh(name,verts,faces,mat,bucket):
 data=bpy.data.meshes.new(name);data.from_pydata([V(p) for p in verts],[],faces);data.update();o=bpy.data.objects.new(name,data);bpy.context.collection.objects.link(o);return finish(o,mat,bucket)

# Deck: staggered joints and individually eased plank edges. Top stays at y=.03.
for row in range(84):
 z=-14.7+row*.35
 seam=random.uniform(-2.4,2.4)
 for lo,hi in [(-5.22,seam-.012),(seam+.012,5.22)]:
  box('Deck plank',((lo+hi)/2,-.02,z),(hi-lo,.10,.332),bucket='Near')
  if row%3==0:
   for x in [lo+.10,hi-.10]: cylinder('Flush nail',(x,.032,z),.018,.004,bucket='MediumTrim',vertices=6)

# Same rail collision envelope, but real open rail joinery replaces slabs.
for side in [-1,1]:
 x=side*5.4
 for z in range(-14,15,4):
  box('Mortised post',(x,.92,z),(.32,1.84,.34))
  box('Carved cap',(x,1.90,z),(.46,.12,.46),bevel=.045)
  box('Post footing',(x,.14,z),(.44,.28,.46),ROCK)
  for h in [.4,1.68]: box('Iron post collar',(x,h,z),(.337,.065,.357),IRON,bevel=.008)
  for direction in [-1,1]:
   beam('Support bracket',(x,.98,z),(x,1.62,z+direction*.58),.12,bucket='MediumTrim')
 for y in [.68,1.48]: box('Interlocking handrail',(x,y,0),(.20,.22,29.8))
 for z in range(-12,14,4):
  beam('Crossed rail brace',(x,.72,z-1.8),(x,1.35,z+1.8),.09,bucket='MediumTrim')
 for z in range(-14,15,2): box('Rail baluster',(x,.95,z),(.075,.66,.075),bucket='MediumTrim',bevel=.01)
 # Main truss/stringers below the original collision surface.
 for y in [-.45,-2.0]:box('Longitudinal stringer',(side*4.7,y,0),(.46,.48,30))
 for z in range(-14,15,4):
  box('Cross bearer',(0,-.65,z),(11.6,.46,.40)) if side==1 else None
  beam('Underdeck truss',(side*4.7,-.65,z),(side*4.7,-2.0,z+3.6),.22)
  beam('Underdeck truss',(side*4.7,-2.0,z),(side*4.7,-.65,z+3.6),.22)
 for z in [-12,12]:
  beam('Ravine support',(side*4.7,-1,z),(side*7.4,-14,z),.62,.70)
  beam('Diagonal abutment',(side*4.7,-1,z),(side*10,-8,z+side*4),.42)

def roof(cx,cz,width,depth,base,bucket):
 # Curved sweeps: high ridge, restrained upturned eaves. Solid volume has
 # underside and rim thickness; overlapping ceramic half-round caps follow it.
 half=depth/2
 def y(t):return base+1.65*(1-t)**1.6+.20*t**8
 for side in [-1,1]:
  verts=[]
  for layer in [0,-.14]:
   for i in range(13):
    t=i/12
    for x in [-width/2,width/2]:verts.append((cx+x,y(t)+layer,cz+side*t*half))
  faces=[]
  for i in range(12):
   a=i*2;faces.extend([(a,a+1,a+3,a+2),(a+26,a+28,a+29,a+27)])
  faces.extend([(0,26,27,1),(24,25,51,50)])
  for i in range(12):
   a=i*2;faces.extend([(a,a+2,a+28,a+26),(a+1,a+27,a+29,a+3)])
  if side>0:faces=[tuple(reversed(f)) for f in faces]
  mesh('Swept tile roof',verts,faces,ROOF,bucket)
  for ix in range(int(width/.28)+1):
   x=cx-width/2+ix*.28; vs=[]; fs=[]
   for i in range(13):
    t=i/12
    for k in range(5):
     angle=k*math.pi/4
     vs.append((x+math.cos(angle)*.065,y(t)+math.sin(angle)*.065,cz+side*t*half))
   for i in range(12):
    for k in range(4):a=i*5+k;fs.append((a,a+1,a+6,a+5))
   if side<0:fs=[tuple(reversed(f)) for f in fs]
   mesh('Round tile cap',vs,fs,ROOF,'MediumTrim' if bucket=='Near' else bucket)
  for t in [.26,.50,.73,.93]:
   box('Tile course lip',(cx,y(t)+.015,cz+side*t*half),(width,.045,.06),ROOF,'HighTrim' if bucket=='Near' else bucket,bevel=.012)
  beam('Eave fascia',(cx-width/2,base+.08,cz+side*half),(cx+width/2,base+.08,cz+side*half),.16,bucket=bucket)
  for x in [-width/2+.3,width/2-.3]:
   for t in [.15,.4,.65,.9]:
    beam('Roof rafter',(cx+x,y(t)-.20,cz+side*t*half),(cx+x,y(min(1,t+.15))-.20,cz+side*min(1,t+.15)*half),.13,bucket=bucket)
 beam('Raised ridge',(cx-width/2-.12,base+1.74,cz),(cx+width/2+.12,base+1.74,cz),.18,mat=ROOF,bucket=bucket)
 for sign in [-1,1]:
  beam('Ridge finial',(cx+sign*width*.5,base+1.7,cz),(cx+sign*(width*.5+.25),base+2.15,cz),.16,mat=ROOF,bucket=bucket)

def temple(cx,cz,gate=False,scale=1,bucket='Near'):
 w=8*scale;d=5.3*scale;h=4*scale
 box('Temple foundation',(cx,-.36,cz),(w,.70,d),ROCK,bucket)
 if not gate:
  box('Plaster hall',(cx,h*.45,cz),(w*.82,h*.90,d*.75),PLASTER,bucket)
  for zside in [-1,1]:
   z=cz+zside*d*.39
   for ix in range(5):
    x=cx+(ix-2)*w*.16
    box('Timber upright',(x,h*.48,z),(.17,h,.19),WOOD,bucket)
    if ix<4:
     box('Paper window',(x+w*.08,h*.6,z+zside*.02),(w*.13,h*.42,.04),PAPER,bucket)
     for k in [-1,0,1]:box('Lattice',(x+w*.08+k*w*.035,h*.6,z+zside*.05),(.025,h*.43,.04),WOOD,'MediumTrim' if bucket=='Near' else bucket,bevel=.005)
   for y in [.6*scale,2.1*scale,3.7*scale]:box('Horizontal framing',(cx,y,z),(w*.85,.14,.18),WOOD,bucket)
 else:
  for x in [-w*.35,w*.35]:
   box('Gate column',(cx+x,h*.5,cz),(.52,h,.52),WOOD,bucket,bevel=.045)
   box('Gate stone shoe',(cx+x,.25,cz),(.78,.50,.78),ROCK,bucket)
  for y in [h-.2,h-.7]:box('Gate lintel',(cx,y,cz),(w*.94,.32,.44),WOOD,bucket)
  box('Temple name tablet',(cx,h-.7,cz-.3),(1.25,.7,.12),ROOF,bucket)
 for x in [-w*.36,w*.36]:
  for z in [-d*.28,d*.28]:
   for offset in [-.22,.22]:beam('Dougong bracket',(cx+x,h-.45,cz+z),(cx+x+offset,h-.05,cz+z),.16,bucket=bucket)
 roof(cx,cz,w+1.5*scale,d+1.8*scale,h,bucket)

temple(0,-19,True)
temple(2,21,False)
for z in [-16,16]:
 box('Stone approach',(0,-.28,z),(11,.56,2),ROCK)
 # These end landmarks are behind existing barriers, never new collisions.
 for x in [-4.35,4.35]:
  box('Lantern base',(x,.2,z),(.8,.4,.8),ROCK)
  box('Lantern stem',(x,.85,z),(.24,1.0,.24),ROCK)
  box('Lantern housing',(x,1.48,z),(.54,.4,.54),ROCK)
  box('Lantern opening',(x,1.48,z-.285),(.26,.20,.025),PAPER)
  roof(x,z,.95,.95,1.75,'MediumTrim')
for z in [-14.5,14.5]:
 # Preserve the visual reading of the original closed end barriers; the
 # larger temple landmarks beyond them are scenery, not a newly opened exit.
 for y in [.40,1.05,1.70]:box('End barrier cross rail',(0,y,z),(10.8,.18,.24))
 for x in [-5,-3,-1,1,3,5]:box('End barrier upright',(x,1.0,z),(.16,2.0,.22))
for x,z,s in [(-24,-42,.8),(23,-39,.7),(-29,35,.8),(22,47,.9)]:temple(x,z,False,s,'MediumLandscape')

# Uneven cliff masses with exposed strata. All sit outside the fighting lane.
for side in [-1,1]:
 for row in range(11):
  z=-42+row*8
  for layer in range(2):
   p=(side*(12+layer*4+random.uniform(-1,1)),-9-layer*12+random.uniform(-2,1),z)
   data=bpy.data.meshes.new('Fractured ravine wall');bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1);bm.to_mesh(data);bm.free();o=bpy.data.objects.new('Fractured ravine wall',data);bpy.context.collection.objects.link(o);o.location=V(p)
   scale=(random.uniform(4.0,6),random.uniform(5,8),random.uniform(7,11))
   for v in o.data.vertices:
    for axis in range(3):v.co[axis]*=scale[axis]
   for v in o.data.vertices:v.co*=random.uniform(.85,1.12)
   finish(o,ROCK,'Landscape')
  if row%2==0:
   box('Strata ledge',(side*12,-2.5,z),(5,.55,6),ROCK,'Landscape',bevel=.16,angle=random.uniform(-.12,.12))
   verts=[(side*12,-2.16,z)]
   for k in range(13):
    a=k*math.tau/12;r=random.uniform(.55,1.0);verts.append((side*12+math.cos(a)*1.9*r,-2.17,z+math.sin(a)*2.2*r))
   mesh('Organic ledge moss',verts,[(0,k,k+1) for k in range(1,13)],MOSS,'MediumLandscape')

def pine(x,y,z,height,bucket='Landscape'):
 beam('Pine trunk',(x,y,z),(x+.15,y+height,z+.1),.14,mat=WOOD,bucket=bucket)
 for level in range(4):
  h=height*(.38+level*.16);spread=height*(.32-level*.055)
  for n in range(4):
   angle=n*math.tau/4+level*.7;dx=math.cos(angle)*spread;dz=math.sin(angle)*spread
   beam('Pine branch',(x,y+h-.18,z),(x+dx,y+h,z+dz),.065,mat=WOOD,bucket=bucket)
   # Layered ragged needle fans, with a thick, irregular silhouette. Opaque
   # geometry avoids transparent canopy cards and their mobile overdraw.
   verts=[];faces=[]
   for twig in range(20):
    a=random.uniform(0,math.tau);r=math.sqrt(random.random());xx=x+dx+math.cos(a)*spread*.8*r;zz=z+dz+math.sin(a)*spread*.55*r
    yy=y+h+random.uniform(-.16,.30)*(1-r*.35);length=spread*random.uniform(.28,.48);width=spread*.14
    off=len(verts)
    verts.extend([(xx-width,yy-.10,zz),(xx+width,yy-.10,zz),(xx+math.cos(a)*length,yy+.15,zz+math.sin(a)*length),(xx,yy+.28,zz-.15),(xx,yy-.18,zz+.12)])
    faces.extend([(off,off+1,off+2),(off,off+3,off+2),(off+1,off+2,off+4)])
   mesh('Pine canopy spray',verts,faces,NEEDLES,bucket)

for side in [-1,1]:
 for z in [-35,-23,-8,9,27,39]:pine(side*random.uniform(12,16),-1.5,z,random.uniform(4,7))
 for z in [-50,-42,-34,34,43,51]:pine(side*random.uniform(22,30),-1,z,random.uniform(5,8),'MediumLandscape')

# Three coherent valley ridge layers. Finite depth rather than a blank wall.
for layer in range(3):
 for side in [-1,1]:
  verts=[];faces=[]
  for row in range(37):
   z=-150+row*9
   for col in range(6):
    x=side*(32+layer*27+col*9)
    height=3+layer*7+math.sin(row*.5+col*.3+layer)*7+math.sin(row*1.18+layer)*3+math.sin(col*.85)*12
    if col==0:height-=5
    verts.append((x,height,z))
  for row in range(36):
   for col in range(5):a=row*6+col;faces.extend([(a,a+1,a+7),(a,a+7,a+6)])
  # Ground the silhouette into the valley instead of leaving an open sheet
  # floating above the ravine. Skirts are decorative, never collision.
  boundary=list(range(6))+[r*6+5 for r in range(1,37)]+list(range(36*6+4,36*6-1,-1))+[r*6 for r in range(35,0,-1)]
  for n in range(len(boundary)):
   a=boundary[n];b=boundary[(n+1)%len(boundary)];off=len(verts)
   verts.extend([(verts[a][0],-65,verts[a][2]),(verts[b][0],-65,verts[b][2])]);faces.append((a,b,off+1,off))
  ridge=mesh('Folded mountain ridge',verts,faces,DISTANT[layer],'Landscape')
  for polygon in ridge.data.polygons:polygon.use_smooth=True

# Join by distance/quality bucket and shared material. Preserve editable module
# names in the .blend via a hidden source collection before making export copies.
source_collection=bpy.context.scene.collection.children[0];source_collection.name='Editable modular source'
export_collection=bpy.data.collections.new('Optimized export');bpy.context.scene.collection.children.link(export_collection)
export_objects=[];stats={}
bpy.context.view_layer.update()
for (bucket,matname),objects in BUCKETS.items():
 vertices=[];triangles=[];uvs=[];smooth=[]
 for original in objects:
  data=original.data;data.calc_loop_triangles();offset=len(vertices);vertices.extend([original.matrix_world@v.co for v in data.vertices]);uv=data.uv_layers.active
  for tri in data.loop_triangles:
   triangles.append(tuple(offset+i for i in tri.vertices));uvs.extend([tuple(uv.data[i].uv) for i in tri.loops]);smooth.append(data.polygons[tri.polygon_index].use_smooth)
 data=bpy.data.meshes.new(bucket+'_'+matname);data.from_pydata(vertices,[],triangles);data.update();uv=data.uv_layers.new()
 for i,coords in enumerate(uvs):uv.data[i].uv=coords
 for i,flag in enumerate(smooth):data.polygons[i].use_smooth=flag
 combined=bpy.data.objects.new(bucket+'_'+matname,data);export_collection.objects.link(combined);data.materials.append(bpy.data.materials[matname])
 stats[combined.name]={'triangles':len(combined.data.polygons),'materials':len(combined.data.materials)}
 export_objects.append(combined)
source_collection.hide_render=True;source_collection.hide_viewport=True
bpy.context.scene['asset_description']='Original mountain temple pass; flat existing 11x30m collision contract; visual kit only'
SOURCE.parent.mkdir(parents=True,exist_ok=True);bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE))
bpy.ops.object.select_all(action='DESELECT')
for o in export_objects:o.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(OUT),export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_cameras=False,export_lights=False)
(STAGE/'geometry-report.json').write_text(json.dumps({'meshes':stats,'triangles':sum(v['triangles'] for v in stats.values()),'materials':len({k[1] for k in BUCKETS}),'source':str(SOURCE),'export':str(OUT)},indent=2))
print('RAVINE_KIT_EXPORTED',len(stats),'meshes',sum(v['triangles'] for v in stats.values()),'triangles',OUT.stat().st_size,'bytes')
