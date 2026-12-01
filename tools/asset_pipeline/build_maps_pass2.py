"""Production Art Pass 2 reusable original modules. Execute in marked Blender MCP worker.
Source photography remains cached CC0 Poly Haven; reference photos are NOT imported.
"""
from pathlib import Path
import math,random,json,bpy,bmesh
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2]
original=ROOT/'tools/asset_pipeline/build_ravine_bridge.py';code=original.read_text(encoding='utf-8')
exec(compile(code[:code.index('# Deck:')],str(original),'exec'),globals())
P2_STAGE=ROOT/'asset_staging/maps_pass2';DEST=P2_STAGE/'modules';DEST.mkdir(parents=True,exist_ok=True)
SOURCES=ROOT/'art_sources/blender_work/maps_pass2';SOURCES.mkdir(parents=True,exist_ok=True)
STONE=material('P2Stone',(.43,.46,.42),'rock_face_03');PLASTER2=material('P2Plaster',(.65,.63,.54));GROUND=material('P2Ground',(.3,.31,.18),'rock_face_03')
BARK=material('P2Bark',(.22,.19,.14),'wood_planks');GOLD=material('P2Gold',(.38,.29,.13),rough=.56,metal=.65)
THATCH=material('P2Thatch',(.30,.25,.15),rough=.97)
LEAVES={}
for tag,color in [('pine',(.15,.22,.14)),('maple',(.6,.24,.07)),('blossom',(.85,.67,.7)),('susuki',(.5,.49,.31))]:
 m=material('P2Foliage_'+tag,color);s=m.node_tree.nodes.get('Principled BSDF');n=m.node_tree.nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(P2_STAGE/'textures/512'/(tag+'_diff.png')),check_existing=True);m.node_tree.links.new(n.outputs['Color'],s.inputs['Base Color']);m.node_tree.links.new(n.outputs['Alpha'],s.inputs['Alpha']);m.surface_render_method='DITHERED';LEAVES[tag]=m
# Pack the actual runtime photographic bark and authored thatch maps in editable sources.
for mat,family in [(BARK,'bark'),(THATCH,'thatch')]:
 shader=mat.node_tree.nodes.get('Principled BSDF')
 for link in list(mat.node_tree.links):
  if link.to_node==shader:mat.node_tree.links.remove(link)
 for tag,socket in [('diff','Base Color'),('rough','Roughness'),('nor_gl','Normal')]:
  n=mat.node_tree.nodes.new('ShaderNodeTexImage');n.image=bpy.data.images.load(str(P2_STAGE/'textures/1024'/(family+'_'+tag+'.jpg')),check_existing=True)
  if tag!='diff':n.image.colorspace_settings.name='Non-Color'
  if tag=='nor_gl':
   normal=mat.node_tree.nodes.new('ShaderNodeNormalMap');mat.node_tree.links.new(n.outputs['Color'],normal.inputs['Color']);mat.node_tree.links.new(normal.outputs['Normal'],shader.inputs[socket])
  else:mat.node_tree.links.new(n.outputs['Color'],shader.inputs[socket])
Q='high';DETAIL=2
bpy.context.preferences.filepaths.save_version=0

def clear():
 global BUCKETS
 for o in list(bpy.data.objects):bpy.data.objects.remove(o,do_unlink=True)
 for c in list(bpy.data.collections):bpy.data.collections.remove(c)
 c=bpy.data.collections.new('Editable original modules');bpy.context.scene.collection.children.link(c);bpy.context.view_layer.active_layer_collection=bpy.context.view_layer.layer_collection.children[c.name]
 BUCKETS={};random.seed(31281)

def B(name,p,size,mat=WOOD):return box(name,p,size,mat,'Module',bevel=0 if Q=='low' else .008 if Q=='medium' else .015)
def line(name,a,b,w=.15,mat=WOOD):
 av,bv=V(a),V(b);p=(av+bv)*.5
 o=B(name,(p.x,p.z,-p.y),(w,(bv-av).length,w),mat)
 o.rotation_mode='QUATERNION';o.rotation_quaternion=(bv-av).to_track_quat('Z','Y');return o
def M(name,v,f,mat,smooth=False,uvs=None):
 o=mesh(name,v,f,mat,'Module')
 if smooth:
  for p in o.data.polygons:p.use_smooth=True
 if uvs is not None:
  layer=o.data.uv_layers.active
  for loop in o.data.loops:layer.data[loop.index].uv=uvs[loop.vertex_index]
 return o

def roof2(w=10,d=7,y=4,damaged=False):
 # Continuous swept roof: gentle curved slopes and lifted corners, no floating slab rows.
 steps=8+DETAIL*4
 for side in [-1,1]:
  v=[];f=[]
  for ix in range(5):
   x=(ix/4-.5)*w
   for j in range(steps+1):
    t=j/steps;z=side*d*.5*t;yy=y+1.75*(1-t)**1.4+.26*t**7+.18*(abs(x)/(w*.5))**6*t*t
    v.append((x,yy,z))
  for ix in range(4):
   for j in range(steps):
    a=ix*(steps+1)+j
    if damaged and ix==1 and j in range(2,5):continue
    f.append((a,a+1,a+steps+2,a+steps+1) if side==1 else (a,a+steps+1,a+steps+2,a+1))
  M('Swept tile roof',v,f,ROOF,True)
  line('Thick layered eave',(-w*.5,y+.26,side*d*.5),(w*.5,y+.26,side*d*.5),.15)
  # Curved tile courses at eaves; high adds secondary barrel ridges.
  spacing=.65 if Q=='low' else .45 if Q=='medium' else .32
  for k in range(int(w/spacing)):
   x=-w*.5+(k+.5)*spacing
   line('Rounded eave tile',(x,y+.33,side*(d*.5-.32)),(x,y+.32,side*(d*.5+.12)),.075,ROOF)
  for x in [-w*.43,0,w*.43]:
   for j in range(2+DETAIL):B('Stacked bearing bracket',(x,y-.23+j*.1,side*(d*.5-.7+j*.07)),(.56-j*.06,.09,.36),WOOD)
 line('Capped ridge',(-w*.52,y+1.82,0),(w*.52,y+1.82,0),.22,ROOF)
 for side in [-1,1]:
  line('Curved ridge ornament',(side*w*.5,y+1.8,0),(side*(w*.5+.25),y+2.25,0),.14,IRON)
  for zside in [-1,1]:
   last=(side*w*.5,y+1.8,0)
   for j in range(1,9):
    t=j/8;new=(side*w*.5,y+1.75*(1-t)**1.4+.26*t**7,zside*d*.5*t);line('Gable verge board',last,new,.14);last=new

def hall(ruin=False,castle=False):
 w=9;d=6;y=3.7
 B('Continuous stone foundation',(0,.1,0),(w+.6,.5,d+.6),STONE)
 B('Raised timber floor',(0,.48,0),(w,.26,d),WOOD)
 for side in [-1,1]:
  B('Weathered plaster wall',(side*w*.5,2.05,0),(.18,3.0,d),PLASTER2)
  for z in [-2.8,0,2.8]:B('Gable wall frame',(side*(w*.5+.03),2.1,z),(.22,3.2,.19))
  for z in [-2.0,1.5]:
   B('Dark side window',(side*(w*.5+.13),2.25,z),(.035,1.2,1.35),PAPER)
   for k in range(5):B('Window lattice',(side*(w*.5+.16),2.25,z-.6+k*.30),(.05,1.26,.04))
 for front in [-1,1]:
  for bay in range(5):
   x=-3.6+bay*1.8
   if ruin and front==1 and bay in [1,2]:continue
   B('Inset framed wall panel',(x,2.03,front*d*.5),(1.73,2.9,.12),PLASTER2)
   if bay in [1,2,3]:
    B('Recessed sliding door',(x,1.78,front*(d*.5+.08)),(1.48,2.25,.04),PAPER)
    for k in range(5):B('Sliding lattice vertical',(x-.62+k*.31,1.78,front*(d*.5+.12)),(.035,2.3,.04))
    for h in [1.05,1.75,2.45]:B('Sliding lattice crossbar',(x,h,front*(d*.5+.13)),(1.52,.035,.04))
  B('Front sill',(0,.64,front*(d*.5+.1)),(w+.15,.18,.24))
  B('Lintel beam',(0,3.50,front*(d*.5+.1)),(w+.45,.22,.26))
  B('Timber veranda',(0,.40,front*3.85),(10,.20,1.6))
  for x in [-4.5,-2.7,-.9,.9,2.7,4.5]:
   B('Veranda support post',(x,2.05,front*4.0),(.20,3.8,.20));B('Post stone shoe',(x,.20,front*4),(.38,.40,.38),STONE)
   line('Knee brace',(x,2.7,front*4),(x,3.5,front*4.7),.14)
  for k in range(3):B('Entrance stair',(0,.10+k*.10,front*(4.7-k*.22)),(3.1,.2,.46),STONE)
 roof2(11.0,9.2,y,ruin)
 if ruin:
  for a,b in [((-4,.1,4),(0,.5,5)),((1,.2,4),(4,.3,6)),((-2,.4,-4),(2,.1,-5))]:line('Collapsed rafter',a,b,.20)
 if castle:
  B('Upper white castle storey',(0,6,0),(6.2,2.0,4),PLASTER2)
  for x in [-2.8,0,2.8]:B('Castle window recess',(x,6.05,2.06),(1.35,1.0,.05),PAPER)
  roof2(7.6,6,6.9)

def minka(ruin=False):
 B('Rubble foundation',(0,.08,0),(7.3,.4,5.7),STONE);B('Raised house sill',(0,.4,0),(7,.25,5.5))
 for side in [-1,1]:
  B('Weathered house side',(side*3.4,1.65,0),(.18,2.5,5.5),PLASTER2)
  M('Loft gable',[(side*3.4,2.9,-2.8),(side*3.4,5.6,0),(side*3.4,2.9,2.8)],[(0,1,2)],PLASTER2)
  for z in [-2.5,0,2.5]:B('Gable frame',(side*3.5,1.7,z),(.18,2.7,.18))
 for side in [-1,1]:
  for bay in [-1,0,1]:
   if ruin and side==1 and bay==1:continue
   x=bay*2.25;B('House facade panel',(x,1.65,side*2.7),(2.18,2.45,.15),PLASTER2 if bay==0 else WOOD)
   B('Dark weathered shutter',(x,1.65,side*2.8),(1.5,1.7,.07),PAPER)
   for k in range(4):B('Shutter slat',(x-.65+k*.43,1.65,side*2.86),(.07,1.76,.06))
  B('House lintel',(0,2.9,side*2.8),(7.2,.25,.22))
  B('Timber porch',(0,.27,side*3.15),(7.5,.24,.9))
 for side in [-1,1]:
  v=[];f=[];steps=10+DETAIL*3
  for i in range(3):
   x=-4.2+i*4.2
   for j in range(steps+1):
    t=j/steps;v.append((x,2.7+3.1*(1-t)**.95+.08*t**8,side*3.9*t))
  for i in range(2):
   for j in range(steps):
    if ruin and i==0 and j in range(3,7):continue
    a=i*(steps+1)+j;f.append((a,a+1,a+steps+2,a+steps+1) if side>0 else (a,a+steps+1,a+steps+2,a+1))
  M('Steep thatched farmhouse roof',v,f,THATCH,True)
  line('Thatch eave binding',(-4.3,2.76,side*3.9),(4.3,2.76,side*3.9),.18)
 line('Ridge thatch binding',(-4.3,5.85,0),(4.3,5.85,0),.20)
 if ruin:
  line('Collapsed roof spar',(-2,.15,4.2),(1,.3,5.3),.16);line('Broken house rail',(2,.2,3),(4,.13,4),.12)

def walk():
 B('Veranda bay',(0,.15,0),(4.0,.3,3.2))
 for x in [-1.9,1.9]:
  for z in [-1.4,1.4]:B('Bay pillar',(x,1.7,z),(.21,3.4,.21));B('Bay stone footing',(x,.1,z),(.45,.25,.45),STONE)
 roof2(4.3,4.0,3.3)

def shrine():
 hall();
 # Small gold transom medallion and restrained sacred rope across entrance.
 for x in [-2.1,2.1]:B('Ceremonial door ornament',(x,2.75,4.15),(.12,.55,.08),GOLD)
 line('Sacred entrance rope',(-2.4,2.9,4.2),(2.4,2.9,4.2),.06,MOSS)

def branch(a,b,r,mat=BARK):
 av,bv=V(a),V(b);o=cylinder('Tapered organic bough',a,r,(bv-av).length,mat,'Module',6 if Q=='low' else 9)
 o.location=(av+bv)*.5;o.rotation_mode='QUATERNION';o.rotation_quaternion=(bv-av).to_track_quat('Z','Y')
 # Taper along native local vertical before its axis rotation.
 for vert in o.data.vertices:
  if vert.co.z>0:vert.co.x*=.60;vert.co.y*=.60

def foliage(center,extent,tag,count):
 for k in range(count):
  a=random.uniform(0,math.tau);r=random.random()**.5;cx=center[0]+math.cos(a)*extent[0]*r;cz=center[2]+math.sin(a)*extent[2]*r;cy=center[1]+random.uniform(-extent[1],extent[1]);w=random.uniform(.75,1.2)*extent[0]*.85;h=w*.70
  angle=random.uniform(0,math.tau);u=Vector((math.cos(angle)*w,0,math.sin(angle)*w));v=Vector((-math.sin(angle)*h*.8,h*.45,math.cos(angle)*h*.8)) if tag=="pine" else Vector((0,h,0));p=Vector((cx,cy,cz))
  M('Cutout '+tag+' spray',[tuple(p-u-v),tuple(p-u+v),tuple(p+u+v),tuple(p+u-v)],[(0,1,2,3)],LEAVES[tag],False,[(0,0),(0,1),(1,1),(1,0)])

def tree(tag='pine',sacred=False):
 height=13 if sacred else 7.5 if tag=='pine' else 5.8
 radius=.65 if sacred else .20
 pts=[(0,0,0),(.18,height*.22,.1),(-.1,height*.5,0),(.32,height*.74,.08),(.12,height,0)]
 for i in range(4):branch(pts[i],pts[i+1],radius*(1-i*.20))
 if sacred:
  for k in range(8):
   a=k*math.tau/8;root=(math.cos(a)*2.5,.05,math.sin(a)*2.5);mid=(math.cos(a)*1.1,.28,math.sin(a)*1.1);shoulder=(math.cos(a)*.4,1.0,math.sin(a)*.4)
   branch(root,mid,.15);branch(mid,shoulder,.23);branch(shoulder,(.12,1.8,.1),.28)
 tiers=6 if tag=='pine' else 3
 for k in range(tiers):
  h=height*(.34+k*(.58/tiers));width=(height*.42)*(1-k/(tiers+1)) if tag=='pine' else height*.44
  for side in range(3 if tag=='pine' else 5):
   angle=k*1.9+side*math.tau/(3 if tag=='pine' else 5);end=(math.cos(angle)*width,h+.5,math.sin(angle)*width)
   branch((0,h,0),end,radius*.30)
   foliage(end,(width*.7,.25 if tag=='pine' else height*.10,width*.55),tag,(4+DETAIL*3) if tag=='pine' else 7+DETAIL*4)

def susuki():
 # One reusable stand, separate green blades and pale feathery head cards.
 for k in range(3+DETAIL):
  angle=k*2.4;w=.45;cx=math.sin(angle)*.12;cz=math.cos(angle)*.12
  u=Vector((math.cos(angle)*w,0,math.sin(angle)*w));p=Vector((cx,0,cz));v=Vector((.12,1.5,0))
  M('Feathered susuki', [tuple(p-u),tuple(p+u),tuple(p+u+v),tuple(p-u+v)],[(0,3,2,1)],LEAVES['susuki'],False,[(0,0),(1,0),(1,1),(0,1)])

def bamboo():
 for k in range(5):
  x=math.sin(k*2.1)*.65;z=math.cos(k*2.1)*.65;h=4+k*.35
  branch((x,0,z),(x+.2,h,z),.05,MOSS)
  for y in [1.2,2.0,2.8,3.6]:
   branch((x,y,z),(x+.6,y+.4,z+.2),.02,BARK)
   foliage((x+.5,y+.2,z),(.55,.15,.5),'pine',2+DETAIL)

def ground():
 n=[40,64,88][DETAIL];extent=110;v=[];f=[]
 for row in range(n+1):
  z=-extent*.5+extent*row/n
  for col in range(n+1):
   x=-extent*.5+extent*col/n;r=math.hypot(x,z);fade=min(1,max(0,(r-23)/13));h=(math.sin(x*.11)*math.cos(z*.085)*2+math.sin(z*.21+x*.05)*.65)*fade-.045
   v.append((x,h,z))
 for row in range(n):
  for col in range(n):
   a=row*(n+1)+col;f.append((a,a+n+1,a+n+2,a+1))
 M('Continuous terrain',v,f,GROUND,True)

def ridges():
 # Connected irregular ridgelines with radial erosion gullies and smooth normals.
 for layer in range(3):
  n=[96,160,256][DETAIL];rows=5+DETAIL;v=[];f=[];radius=78+layer*67;base=-5-layer*7
  for row in range(rows+1):
   t=row/rows
   for k in range(n+1):
    a=k*math.tau/n;crest=18+layer*17+7*math.sin(a*3+layer)+5*math.sin(a*7+.4)+3*math.sin(a*13+2)
    edge=math.sin(t*math.pi)**.85;rr=radius+t*(45+layer*10)+5*math.sin(a*5+t*2);erosion=2*math.sin(a*31+t*11)*edge
    v.append((math.cos(a)*rr,base+crest*edge+erosion-35*(abs(t-.5)*2)**6,math.sin(a)*rr))
  for row in range(rows):
   for k in range(n):
    a=row*(n+1)+k;f.append((a,a+1,a+n+2,a+n+1))
  M('Layered eroded ridge '+str(layer),v,f,DISTANT[layer],True)

def gorge():
 # The bridge crosses Z; the river therefore flows along X beneath its span.
 for side in [-1,1]:
  n=[48,72,96][DETAIL];rows=10+DETAIL*2;v=[];f=[]
  for row in range(rows+1):
   t=row/rows
   for k in range(n+1):
    x=-150+k*300/n;z=side*(16-5*t+2*math.sin(x*.06)+1.1*math.sin(t*math.pi*7+x*.04));v.append((x,-.08-t*62,z))
  for row in range(rows):
   for k in range(n):
    a=row*(n+1)+k;f.append((a,a+1,a+n+2,a+n+1) if side>0 else (a,a+n+1,a+n+2,a+1))
  M('Crossing gorge eroded wall',v,f,ROCK,True)
  v=[];f=[];across=8
  for row in range(across+1):
   for k in range(n+1):
    x=-150+k*300/n;inner=16+2*math.sin(x*.06)+1.1*math.sin(x*.04);z=side*(inner+row*80/across);v.append((x,-.07,z))
  for row in range(across):
   for k in range(n):
    a=row*(n+1)+k;f.append((a,a+n+1,a+n+2,a+1) if side>0 else (a,a+1,a+n+2,a+n+1))
  M('Connected wooded approach bank',v,f,GROUND,True)

def island():
 n=[32,48,64][DETAIL];v=[(0,-.08,0)];f=[]
 for ring in range(5):
  t=ring/4
  for k in range(n+1):
   a=k*math.tau/n;r=(12 if ring<2 else 12*(1-(t-.25)*.85))*(1+.07*math.sin(a*5)+.04*math.sin(a*11))
   y=-.08 if ring==0 else -.8 if ring==1 else -3.5-(ring-2)*4
   v.append((math.cos(a)*r,y,math.sin(a)*r))
 for k in range(n):f.append((0,k+2,k+1))
 for ring in range(4):
  for k in range(n):
   a=1+ring*(n+1)+k;f.append((a,a+1,a+n+2,a+n+1))
 M('Carved floating landform',v,f,ROCK,True)

def broken_fence():
 for x in [-1.7,1.7]:
  post=B('Split fence stake',(x,.55,0),(.13,1.1,.16));post.rotation_euler.y=.12 if x<0 else -.2
 for h in [.45,.82]:
  line('Snapped rail',(-1.8,h,0),(-.12,h-.16,.04),.10)
  line('Fallen rail',(.24,.16,.28),(1.85,h*.7,.04),.10)
 line('Fallen branch',(-.6,.11,.7),(2.1,.18,1.1),.17,BARK)
 for k in range(3):line('Claw gouge',(1.65,.35+k*.1,-.09),(1.73,.60+k*.1,-.09),.014,IRON)

def pedestal():
 B('Stepped pedestal foot',(0,.075,0),(1,.15,1),STONE)
 B('Weathered carved shaft',(0,.49,0),(.82,.70,.82),STONE)
 B('Stone capital',(0,.91,0),(1,.18,1),STONE)
 for side in [-1,1]:
  for k in range(3):B('Inset ceremonial mark',(side*.418,.4+k*.11,0),(.012,.04,.32),GOLD)

def waystone():
 B('Broad weathered plinth',(0,.15,0),(1.16,.3,1.16),STONE)
 B('Bevelled stela shaft',(0,1.62,0),(.78,2.65,.78),STONE)
 for y,w in [(.4,.96),(2.95,.92),(3.1,1.02)]:B('Stepped stone collar',(0,y,0),(w,.14,w),STONE)
 for k in range(4):B('Inset bronze vertical inscription',((k-1.5)*.10,1.9,-.399),(.035,.8,.018),GOLD)

def lantern2():
 B('Footing',(0,.10,0),(.65,.2,.65),STONE);B('Pillar',(0,.48,0),(.28,.7,.28),STONE)
 B('Lamp base',(0,.88,0),(.60,.15,.60),STONE);B('Lamp recess',(0,1.1,0),(.42,.34,.42),PAPER)
 for x in [-.23,.23]:
  for z in [-.23,.23]:B('Lamp frame',(x,1.1,z),(.07,.44,.07))
 B('Stone lantern cap',(0,1.37,0),(.78,.16,.78),STONE)

BUILDERS={'temple_hall':hall,'village_house':minka,'ruined_house':lambda:minka(True),'castle_keep':lambda:hall(False,True),'covered_walk':walk,'shrine_hall':shrine,'pine':tree,'maple':lambda:tree('maple'),'blossom':lambda:tree('blossom'),'sacred_tree':lambda:tree('blossom',True),'susuki':susuki,'bamboo':bamboo,'terrain':ground,'mountain_rings':ridges,'gorge':gorge,'waystone':waystone,'lantern':lantern2,'island':island,'broken_fence':broken_fence,'pedestal':pedestal}
REPORT=json.loads((P2_STAGE/'geometry-report.json').read_text(encoding='utf-8')) if (P2_STAGE/'geometry-report.json').exists() else {}
for name in globals().get('PASS2_MODULES',list(BUILDERS)):
 variants={}
 for detail,quality in enumerate(['low','medium','high']):
  Q=quality;DETAIL=detail;clear();BUILDERS[name]();bpy.context.view_layer.update()
  # Export only a small number of shared material meshes per reusable module.
  originals=list(bpy.data.objects);merged=[]
  for (_,matname),parts in BUCKETS.items():
   vs=[];fs=[];uvs=[];smooth=[]
   for o in parts:
    data=o.data;data.calc_loop_triangles();offset=len(vs);vs.extend([o.matrix_world@vv.co for vv in data.vertices]);uv=data.uv_layers.active
    for tri in data.loop_triangles:fs.append(tuple(offset+i for i in tri.vertices));uvs.extend([tuple(uv.data[i].uv) for i in tri.loops]);smooth.append(data.polygons[tri.polygon_index].use_smooth)
   data=bpy.data.meshes.new(name+'_'+matname);data.from_pydata(vs,[],fs);data.update();uv=data.uv_layers.new()
   for i,coord in enumerate(uvs):uv.data[i].uv=coord
   for i,poly in enumerate(data.polygons):poly.use_smooth=smooth[i]
   data.materials.append(bpy.data.materials[matname]);o=bpy.data.objects.new(matname,data);bpy.context.collection.objects.link(o);merged.append(o)
  if name in ['temple_hall','village_house','ruined_house','castle_keep','covered_walk','shrine_hall','waystone','lantern','pedestal']:
   # Actual offline ambient-occlusion ray bake into vertex colors, no runtime AO pass.
   from mathutils.bvhtree import BVHTree
   verts=[];faces=[]
   for o in merged:
    off=len(verts);verts.extend([v.co.copy() for v in o.data.vertices]);faces.extend([tuple(off+i for i in p.vertices) for p in o.data.polygons])
   tree_=BVHTree.FromPolygons(verts,faces,all_triangles=True)
   for o in merged:
    colors=o.data.color_attributes.new(name='AmbientBake',type='BYTE_COLOR',domain='POINT');o.data.color_attributes.active_color=colors
    for vertex in o.data.vertices:
     normal=vertex.normal.normalized();tangent=normal.cross(Vector((0,0,1)))
     if tangent.length<.01:tangent=normal.cross(Vector((0,1,0)))
     tangent.normalize();bitangent=normal.cross(tangent);hits=0
     for ray in range(8):
      a=ray*2.39996;z=.25+.70*((ray+.5)/8);r=math.sqrt(1-z*z);direction=(normal*z+tangent*math.cos(a)*r+bitangent*math.sin(a)*r).normalized()
      if tree_.ray_cast(vertex.co+normal*.012,direction,1.25)[0] is not None:hits+=1
     ao=1-hits/8*.34;colors.data[vertex.index].color=(ao,ao,ao,1)
  bpy.ops.object.select_all(action='DESELECT')
  for o in merged:o.select_set(True)
  bpy.context.view_layer.objects.active=merged[0]
  if quality=='high':
   for o in originals:o.hide_set(True);o.hide_render=True
   bpy.context.scene['automation_service']=True;bpy.context.scene['pass2_module']=name;bpy.context.scene['visual_only']=True
   bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(SOURCES/(name+'.blend')))
  # Detach texture links only during export; Godot binds shared PBR sources.
  links=[]
  for mat in bpy.data.materials:
   if mat.use_nodes:
    for link in list(mat.node_tree.links):
     if link.to_node.type=='BSDF_PRINCIPLED':links.append((mat,link.from_socket,link.to_socket));mat.node_tree.links.remove(link)
  path=DEST/(name+'_'+quality+'.glb')
  bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_format='GLB',export_apply=True,export_animations=False,export_yup=True,export_extras=True,export_vertex_color="ACTIVE")
  for mat,fr,to in links:mat.node_tree.links.new(fr,to)
  variants[quality]={'triangles':sum(len(o.data.polygons) for o in merged),'materials':len(merged),'bytes':path.stat().st_size}
 REPORT[name]=variants
 (P2_STAGE/'geometry-report.json').write_text(json.dumps(REPORT,indent=2),encoding='utf-8')
 print('PASS2 MODULE',name,variants,flush=True)
