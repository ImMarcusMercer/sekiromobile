"""Locally authored map kit. Run through the disposable Blender MCP worker.
Uses the prior original bridge modules and cached CC0 PBR source images.
Exports genuinely separate quality meshes; runtime binds shared 512/1024 maps.
"""
from pathlib import Path
import math, random, json, bpy, bmesh
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
original=ROOT/'tools/asset_pipeline/build_ravine_bridge.py'
code=original.read_text(encoding='utf-8')
# Reuse inspected original local functions, not the old build/export side effects.
exec(compile(code[:code.index('# Deck:')],str(original),'exec'),globals())
exec(compile(code[code.index('def roof('):code.index('\ntemple(0,-19')],str(original),'exec'),globals())
exec(compile(code[code.index('def pine('):code.index('\nfor side in [-1,1]:\n for z in [-35')],str(original),'exec'),globals())
DEST=ROOT/'asset_staging/maps_revision';DEST.mkdir(parents=True,exist_ok=True)
SOURCES=ROOT/'art_sources/blender_work/maps_revision';SOURCES.mkdir(parents=True,exist_ok=True)
EARTH=material('EarthAndGrass',(.30,.32,.20),'rock_face_03')
STONE=material('CourtStone',(.52,.52,.45),'rock_face_03')
REED=material('ReedGold',(.40,.38,.18))
RED=material('FadedLacquer',(.25,.09,.055),'wood_planks')
WATER=material('RiverWater',(.08,.20,.22),rough=.3)
FALL=material('Waterfall',(.50,.67,.67),rough=.5)
TILE=material('WarmTileVariation',(.11,.13,.13),rough=.87)
SNOW=material('SacredPaleStone',(.59,.64,.61),'rock_face_03')
ALL_REPORTS=json.loads((DEST/"geometry-report.json").read_text()) if globals().get("MAP_BUILD_FILTER") and (DEST/"geometry-report.json").exists() else {}

def reset():
 global BUCKETS
 for obj in list(bpy.data.objects):bpy.data.objects.remove(obj,do_unlink=True)
 for col in list(bpy.data.collections):bpy.data.collections.remove(col)
 col=bpy.data.collections.new('Editable authored modules');bpy.context.scene.collection.children.link(col)
 bpy.context.view_layer.active_layer_collection=bpy.context.view_layer.layer_collection.children[col.name]
 BUCKETS={};random.seed(91408)

def rock(x,y,z,sx,sy,sz,bucket='Landscape',mat=ROCK):
 data=bpy.data.meshes.new('Stratified rock');bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1);bm.to_mesh(data);bm.free();data.update()
 obj=bpy.data.objects.new('Fractured exposed rock',data);bpy.context.collection.objects.link(obj);obj.location=V((x,y,z))
 for v in data.vertices:
  r=random.uniform(.85,1.12);v.co.x*=sx*r;v.co.y*=sz*r;v.co.z*=sy*r
 return finish(obj,mat,bucket)

def terrain(radius=75,y=-.08,mat=EARTH,bucket='Landscape'):
 verts=[(0,y,0)];faces=[]
 for ring in range(1,9):
  r=radius*ring/8
  for k in range(72):
   a=math.tau*k/72;x=math.cos(a)*r;z=math.sin(a)*r
   h=y if r<22 else y+max(0,r-23)*.08+math.sin(a*5)*min(2,max(0,r-22)*.1)
   verts.append((x,h,z))
 for k in range(72):faces.append((0,1+k,1+(k+1)%72))
 for ring in range(7):
  for k in range(72):
   a=1+ring*72+k;b=1+ring*72+(k+1)%72;c=a+72;d=b+72
   faces.extend([(a,b,d),(a,d,c)])
 o=mesh('Continuous terrain',verts,[tuple(reversed(f)) for f in faces],mat,bucket)
 for p in o.data.polygons:p.use_smooth=True

def ridges(base=0):
 for layer in range(3):
  bucket='Landscape' if layer==0 else 'MediumLandscape' if layer==1 else 'HighLandscape'
  verts=[];faces=[]
  for radial in range(4):
   r=62+layer*45+radial*15
   for k in range(97):
    a=math.tau*k/96;h=base+7+layer*8+radial*5+(math.sin(a*7+layer)*6+math.sin(a*13+.4)*3)*(radial+1)/3
    verts.append((r*math.cos(a),h,r*math.sin(a)))
  for r in range(3):
   for k in range(96):
    a=r*97+k;faces.extend([(a,a+97,a+98),(a,a+98,a+1)])
  # Close the silhouette below the scenery; no hovering terrain sheets.
  for k in range(96):
   a=k;b=k+1;off=len(verts);verts.extend([(verts[a][0],base-65,verts[a][2]),(verts[b][0],base-65,verts[b][2])]);faces.append((a,b,off+1,off))
  mesh('Broken mountain skyline',verts,faces,DISTANT[layer],bucket)
 for i in range(16):
  a=random.uniform(0,math.tau);r=random.uniform(52,72)
  rock(math.cos(a)*r,base+1,math.sin(a)*r,random.uniform(5,10),random.uniform(4,9),random.uniform(5,9),'MediumLandscape')

def path(z0,z1,width=3.8,x=0,bucket='Landscape',y=0):
 for row in range(int(abs(z1-z0)/.9)):
  z=z0+(z1-z0)*row/max(1,int(abs(z1-z0)/.9))
  for side in [-1,1]:
   box('Worn path setts',(x+side*width*.24+random.uniform(-.08,.08),y-.055,z),(width*.47,.12,.84),STONE,bucket,bevel=.035,angle=random.uniform(-.035,.035))

def lantern(x,z,y=0,bucket='Near'):
 for p,s in [((x,y+.14,z),(.8,.28,.8)),((x,y+.65,z),(.23,.85,.23)),((x,y+1.18,z),(.55,.42,.55))]:box('Carved stone lantern',p,s,STONE,bucket)
 for side in [-1,1]:box('Lantern inset',(x,y+1.2,z+side*.285),(.32,.25,.025),PAPER,bucket,bevel=.005)
 roof(x,z,.95,.95,y+1.45,bucket)

def ornaments(cx,cz,w=9,base=4,bucket='MediumTrim'):
 for sign in [-1,1]:
  last=(cx+sign*w*.48,base+1.75,cz)
  for k in range(5):
   nxt=(cx+sign*(w*.48+.14*k),base+1.78+.14*k+.04*k*k,cz)
   beam('Curved ridge horn',last,nxt,.13,mat=TILE,bucket=bucket);last=nxt
 for i in range(9):
  x=cx+(i-4)*w/10
  box('Stepped ridge cap',(x,base+1.78,cz),(.75,.18,.29),ROOF,bucket,bevel=.045)
 # Exposed stacked bearing blocks beneath eaves, with pegs and struts.
 for x in [cx-w*.34,cx+w*.34]:
  for side in [-1,1]:
   z=cz+side*1.4
   for level in range(3):
    box('Weathered bracket bearing',(x,base-.55+level*.14,z+side*.10*level),(.65-level*.12,.13,.55),WOOD,bucket,bevel=.015)
   beam('Angled knee bracket',(x,base-1,z-side*.3),(x,base-.22,z+side*.45),.16,bucket=bucket)

def house(x,z,scale=1,bucket='Landscape',gate=False):
 temple(x,z,gate,scale,bucket)
 ornaments(x,z,9.5*scale,4*scale,'MediumTrim' if bucket in ['Near','Landscape'] else bucket)
 if not gate:
  box('Raised veranda',(x,.13,z-2.5*scale),(8.2*scale,.28,1.1*scale),WOOD,bucket)
  for k in range(3):box('Approach steps',(x,-.02-k*.08,z-3.1*scale-k*.3),(3.3*scale,.25,.45),STONE,bucket)

def forest(radius=28,count=12,y=0):
 for i in range(count):
  a=i*math.tau/count+random.uniform(-.12,.12);r=radius+random.uniform(-3,8)
  x,z=math.cos(a)*r,math.sin(a)*r
  # Different stature, asymmetric branch fans, wind-swept trunk axes.
  pine(x,y,z,random.uniform(3.5,8),'Landscape' if i%3==0 else 'MediumLandscape')
 for i in range(count//2):
  a=random.uniform(0,math.tau);r=radius+random.uniform(12,24)
  pine(math.cos(a)*r,y,math.sin(a)*r,random.uniform(4,9),'HighLandscape')

def reed_tuft(x,z,height,bucket):
 verts=[];faces=[]
 for k in range(16):
  a=random.uniform(0,math.tau);r=random.uniform(0,.28);px=x+math.cos(a)*r;pz=z+math.sin(a)*r;h=height*random.uniform(.55,1.1);w=.025+random.random()*.025
  tip=(px+math.cos(a)*h*.22,h,pz+math.sin(a)*h*.2);off=len(verts)
  verts.extend([(px-w,-.01,pz),(px+w,-.01,pz),(tip[0]+w*.35,h*.65,tip[2]),tip]);faces.extend([(off,off+2,off+1),(off+1,off+2,off+3)])
  # Solid seed head. No transparent crossed cards.
  if k%4==0:
   off=len(verts);verts.extend([(tip[0]-.04,h*.88,tip[2]),(tip[0]+.04,h*.88,tip[2]),(tip[0],h+.12,tip[2])]);faces.append((off,off+1,off+2))
 mesh('Wind bent reed clump',verts,faces,REED,bucket)

def floor_tiles(size,material_=STONE,y=0):
 for ix in range(int(size/1.5)):
  for iz in range(int(size/1.5)):
   x=-size/2+.75+ix*1.5;z=-size/2+.75+iz*1.5
   box('Worn paving slab',(x,y-.065,z),(1.48,.13,1.48),material_,'Near',bevel=.018)

def rail(x,z,width,along_x=True):
 for h in [.35,.85]:box('Timber balustrade',(x,h,z),(width,.15,.18) if along_x else (.18,.15,width),WOOD,'Near')
 for n in range(int(width/2)+1):
  d=-width*.5+n*2
  box('Balustrade post',(x+d if along_x else x,.53,z if along_x else z+d),(.22,1.05,.22),RED,'Near')

def rooftop():
 for row in range(48):
  for part in range(3):
   box('Staggered rooftop deck',(-11.75+row*.5,-.035,-8+part*8),(.485,.10,7.98),WOOD,'Near',bevel=.012)
 for side in [-1,1]:
  rail(0,side*10.9,24);rail(side*10.9,0,24,False)
  # Roof skirts below the parapets, with roof eaves and visible structural support.
  roof(0,side*15,28,7,-2.2,'Landscape')
  for x in [-9.5,9.5]:
   box('Lacquered corner column',(x,2.3,side*9.5),(.70,4.6,.70),RED,'Near')
   box('Corner stone shoe',(x,.25,side*9.5),(1.1,.5,1.1),STONE,'Near')
  roof(0,side*11.7,24,3.5,5,'Near');ornaments(0,side*11.7,24,5)
  for x in range(-9,10,3):beam('Interlocking eave frame',(x,4.1,side*9.5),(x,5.1,side*11.6),.20,bucket='Near')
 for x,z,s in [(-28,-34,1.6),(24,-30,1.25),(-30,30,1.2),(30,29,1.7)]:house(x,z,s)
 house(-36,-52,1.45,'MediumLandscape')
 for tier in [1,2]:
  base=7+tier*4;bottom=6.4 if tier==1 else 11.9;w=8.6-tier*2;d=7.8-tier*1.8
  box('Pagoda upper storey',(-36,(bottom+base)/2,-52),(w,base-bottom,d),PLASTER,'MediumLandscape')
  for sx in [-1,1]:
   for sz in [-1,1]:box('Pagoda continuous corner frame',(-36+sx*w*.49,(bottom+base)/2,-52+sz*d*.49),(.21,base-bottom,.21),WOOD,'MediumLandscape')
  for h in [bottom+.2,base-.15]:box('Pagoda storey beam',(-36,h,-52),(w+.2,.2,d+.2),WOOD,'MediumLandscape')
  roof(-36,-52,14-tier*3,12-tier*2,base,'MediumLandscape')
 terrain(100,-15,ROCK);ridges(-3);forest(43,12,-5)

def field(hunt=False):
 terrain(100,-.025);ridges();forest(30,20 if hunt else 12)
 path(-21,-60,3.4,bucket='Landscape',y=.05)
 for i in range(1600):
  x=random.uniform(-28,28);z=random.uniform(-28,28);r=math.hypot(x,z)
  if r<7 or abs(x)<2 and z<-5:continue
  bucket='Landscape' if i<220 else 'MediumLandscape' if i<700 else 'HighLandscape'
  reed_tuft(x,z,random.uniform(.35,1.4) if r>13 else random.uniform(.15,.4),bucket)
 for x,z in [(-17,-13),(17,12),(-26,20),(26,-23)]:rock(x,.3,z,random.uniform(1,2),1.1,2)
 house(-18,-28,.75);house(19,-40,.85,'MediumLandscape');house(35,30,.8,'HighLandscape')
 house(0,-25,.65,'Landscape',True)
 for side in [-1,1]:
  lantern(side*6,-20)
  for i in range(7):
   x=side*(13+i*.7);z=23+i*.35
   beam('Abandoned fence rail',(x,.7,z),(x+side*1.6,.5 if hunt and i%2 else .9,z),.11,bucket='Landscape')
   box('Weathered fence stake',(x,.5,z),(.12,1.0,.13),WOOD,'Landscape')
 if hunt:
  for k in range(9):
   x=-14+k*.5
   beam('Claw scar in broken fence',(x,.2,19),(x+.1,1.0,19.05),.022,mat=IRON,bucket='Near')
  for x,z in [(12,-12),(-14,15)]:beam('Broken fallen limb',(x,.15,z),(x+3,.2,z+1),.18,bucket='Landscape')

def court():
 floor_tiles(25,SNOW)
 rock(0,-7,0,17,7,17,"Landscape",SNOW)
 for x,z in [(-25,-30),(25,-30),(0,30)]:rock(x,-7,z,11,7,9,"Landscape",SNOW)
 for side in [-1,1]:
  rail(0,side*12,25);rail(side*12,0,25,False)
 for x in [-9,9]:
  for z in [-9,9]:
   cylinder('Fluted sacred pillar',(x,2.1,z),.38,4.2,SNOW,'Near',16)
   for h,r in [(.18,.62),(.42,.50),(4.05,.50),(4.28,.62)]:cylinder('Carved pillar collar',(x,h,z),r,.16,STONE,'Near',12)
   roof(x,z,2.1,2.1,4.4,'Near')
 for side in [-1,1]:
  house(side*25,-30,1.1);lantern(side*7,-16);lantern(side*7,16)
 house(0,-22,1.2,'Landscape',True);path(-13,-43,4.0)
 house(0,30,1.7,'MediumLandscape')
 for x,z,s in [(-36,-36,12),(35,30,15),(40,-27,10),(-29,29,9)]:rock(x,-7,z,s,8,s,'Landscape',SNOW)
 ridges(-14);forest(32,9,-2)

def monastery():
 floor_tiles(26,STONE)
 # Exactly match existing opaque walls/pillars/altars; all visual only.
 for side in [-1,1]:
  box('Mossy enclosure wall',(side*12,1.5,0),(.7,3,26),PLASTER,'Near')
  box('Mossy enclosure wall',(0,1.5,side*12),(26,3,.7),PLASTER,'Near')
  roof(0,side*12,28,2.5,3,'Near');ornaments(0,side*12,28,3)
  for z in [-8,-4,0,4,8]:box('Wall timber pilaster',(side*11.55,1.5,z),(.18,3,.20),WOOD,'Near')
  roof(side*12,0,3,27,3,'Landscape')
 for x in [-7,7]:
  for z in [-6,6]:
   box('Existing shelter pier',(x,1.8,z),(1.2,3.6,1.2),WOOD,'Near',bevel=.035)
   box('Existing shelter footing',(x,.2,z),(1.32,.4,1.32),STONE,'Near')
   roof(x,z,3.2,3.2,3.7,'Near');ornaments(x,z,3.2,3.7)
 for z in [-10,10]:
  box('Carved existing altar',(0,.8,z),(2,1.6,.7),STONE,'Near')
  box('Existing altar steps',(0,.12,z),(5,.24,2),STONE,'Near')
 for side in [-1,1]:house(side*26,-22,1.45);house(side*27,24,1.0,'MediumLandscape')
 house(0,-29,1.4);path(-13,-45,4);lantern(-5,-10);lantern(5,10)
 terrain(100,-.1,EARTH);ridges();forest(34,16)

def bridge():
 # Rebuild the existing approved bridge, retaining its editable modules, then
 # extend below/beyond it. Execute only geometry statements before old export.
 start=code.index('# Deck:');end=code.index('# Join by distance/')
 exec(compile(code[start:end],str(original),'exec'),globals())
 # Deep banks run down to a visible valley floor, avoiding pale empty underflow.
 for side in [-1,1]:
  for row in range(15):
   z=-88+row*13
   for level in range(3):rock(side*(10+level*3),-22-level*14,z,7,10,9,'Landscape' if level<2 else 'MediumLandscape')
   if row%3==0:pine(side*random.uniform(12,20),-5,z,random.uniform(3,7),'Landscape')
 terrain(220,-64,ROCK)
 verts=[];faces=[]
 for k in range(49):
  z=-175+k*7.5;cx=math.sin(k*.16)*4
  verts.extend([(cx-4.3,-52,z),(cx+4.3,-52,z)])
 for k in range(48):a=k*2;faces.append((a,a+2,a+3,a+1))
 mesh('Valley river',verts,faces,WATER,'Landscape')
 # Cascading fall on a remote wall, never in combat space.
 mesh('Distant cascade',[(-10,-8,-76),(-6,-8,-76),(-5,-51,-74),(-9,-51,-74)],[(0,1,2,3)],FALL,'Landscape')
 for k in range(4):rock(-8,-15-k*10,-75,3,1,2,'MediumLandscape')
 # Actual banks under the approach path and village foundations.
 def plateau(cx,cz,sx,sz,depth):
  verts=[(cx,-.04,cz)];faces=[]
  for ring in range(3):
   for k in range(25):
    a=math.tau*k/24;r=1+ring*.12+.06*math.sin(a*5)
    verts.append((cx+math.cos(a)*sx*r,-.04-depth*ring*.5,cz+math.sin(a)*sz*r))
  for k in range(24):faces.append((0,k+2,k+1))
  for ring in range(2):
   for k in range(24):a=1+ring*25+k;faces.append((a,a+1,a+26,a+25))
  mesh('Grounded fractured village bank',verts,faces,ROCK,'Landscape')
 for z in [-30,33]:plateau(0,z,21,18,45)
 for x,z in [(-24,-42),(23,-39),(-29,35),(22,47),(-11,-31),(12,-42),(17,34)]:plateau(x,z,8,7,30)
 ornaments(0,-19,9.5,4,'Near')
 for x,z,s in [(-11,-31,.85),(12,-42,.72),(17,34,.8)]:house(x,z,s,'Landscape')
 path(-21,-46,3.8);path(25,47,3.5,x=2)
 for x in [-4,4]:
  for z in [-23,-26]:rock(x,-.25,z,.8,.4,1,'Near')
 for row in range(16):
  x=-4.5+row*.60
  for side in [-1,1]:box('Varied weathered tile',(x,4.4+random.uniform(-.03,.03),-19+side*2.7),(.5,.06,.30),TILE,'HighTrim',bevel=.015)

def export(name):
 bpy.context.view_layer.update()
 src=bpy.context.scene.collection.children[0]
 joined=bpy.data.collections.new('Quality export meshes');bpy.context.scene.collection.children.link(joined)
 objects=[];stats={}
 for (bucket,matname),parts in BUCKETS.items():
  verts=[];tris=[];uvs=[]
  for obj in parts:
   data=obj.data;data.calc_loop_triangles();offset=len(verts);verts.extend([obj.matrix_world@v.co for v in data.vertices]);uv=data.uv_layers.active
   for tri in data.loop_triangles:
    tris.append(tuple(offset+i for i in tri.vertices));uvs.extend([tuple(uv.data[i].uv) for i in tri.loops])
  data=bpy.data.meshes.new(bucket+'_'+matname);data.from_pydata(verts,[],tris);data.update();uv=data.uv_layers.new()
  for i,p in enumerate(uvs):uv.data[i].uv=p
  data.materials.append(bpy.data.materials[matname]);obj=bpy.data.objects.new(bucket+'_'+matname,data);joined.objects.link(obj);objects.append(obj)
  stats[obj.name]={'triangles':len(tris),'material':matname}
 src.hide_render=True;src.hide_viewport=True
 bpy.context.scene['map_id']=name;bpy.context.scene['visual_only']=True
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(SOURCES/(name+'.blend')))
 # Keep PBR sources packed in editable file; runtime exports use shared maps
 # bound by Godot. Avoid embedding identical textures in eighteen GLBs.
 links=[]
 for mat in bpy.data.materials:
  if mat.use_nodes:
   for link in list(mat.node_tree.links):
    if link.to_node.type=='BSDF_PRINCIPLED':links.append((mat,link.from_socket,link.to_socket));mat.node_tree.links.remove(link)
 variants={}
 for quality in ['low','medium','high']:
  bpy.ops.object.select_all(action='DESELECT')
  chosen=[o for o in objects if not (quality=='low' and o.name.startswith(('Medium','High'))) and not (quality=='medium' and o.name.startswith('High'))]
  for o in chosen:o.select_set(True)
  dest=DEST/f'{name}_{quality}.glb'
  bpy.ops.export_scene.gltf(filepath=str(dest),export_format='GLB',use_selection=True,export_animations=False,export_yup=True,export_cameras=False,export_lights=False)
  variants[quality]={'triangles':sum(stats[o.name]['triangles'] for o in chosen),'meshes':len(chosen),'materials':len(set(stats[o.name]['material'] for o in chosen)),'bytes':dest.stat().st_size}
 for mat,a,b in links:mat.node_tree.links.new(a,b)
 ALL_REPORTS[name]={'variants':variants,'meshes':stats,'source':str(SOURCES/(name+'.blend'))}
 (DEST/'geometry-report.json').write_text(json.dumps(ALL_REPORTS,indent=2))
 print('MAP_EXPORTED',name,variants,flush=True)

def chapter_pier():
 box('Existing collision pier',(0,1.6,0),(.6,3.2,.6),WOOD,'Near',bevel=.035)
 for h in [.14,.4,2.9,3.15]:box('Stone or timber collar',(0,h,0),(.72,.16,.72),STONE if h<.5 else WOOD,'Near')
 for side in [-1,1]:beam('Pier support knee',(0,2.5,0),(side*.30,3.15,0),.12,bucket='MediumTrim')

def boundary_rocks():
 for x,s in [(-1.0,.65),(0,.72),(1.0,.65)]:rock(x,.48,0,s,.60,.48,'Near')
 for x in [-.8,.7]:box('Weathered coping ledge',(x,.42,.1),(.8,.11,.5),STONE,'MediumTrim',bevel=.03)

def boundary_wall():
 for row in range(3):
  for col in range(5):
   box('Dressed boundary masonry',(-1.2+col*.6+(.1 if row%2 else 0),.16+row*.30,0),(.58,.29,.56),STONE,'Near',bevel=.025)
 box('Continuous stone coping',(0,.98,0),(3.15,.16,.72),STONE,'Near',bevel=.04)

for name,build in [('ember_rooftop',rooftop),('reed_field',field),('celestial_court',court),('ravine_bridge',bridge),('echo_monastery',monastery),('hunt_ground',lambda:field(True)),('chapter_lantern',lambda:lantern(0,0)),('chapter_pier',chapter_pier),('boundary_rocks',boundary_rocks),('boundary_wall',boundary_wall)]:
 if globals().get("MAP_BUILD_FILTER") and name not in MAP_BUILD_FILTER:continue
 reset();build();export(name)
