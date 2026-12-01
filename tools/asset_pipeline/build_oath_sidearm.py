"""Original sidearm and synthesized shot. Local Blender; no external asset input."""
from pathlib import Path
import bpy, math, wave, struct, random
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'art_sources/oath_sidearm'; SOURCE.mkdir(parents=True,exist_ok=True)
OUT=ROOT/'assets/weapons/oath'; OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def mat(name,color,metal,rough):
 m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*color,1);p.inputs['Metallic'].default_value=metal;p.inputs['Roughness'].default_value=rough
 return m
steel=mat('Stormlock blued steel',(.075,.10,.13),.85,.3)
wood=mat('Oiled walnut grip',(.18,.065,.025),0,.55)
brass=mat('Worn brass fittings',(.48,.30,.09),.78,.4)
dark=mat('Muzzle bore',(.008,.01,.014),.3,.8)
def finish(o,name,material):
 o.name=name;o.data.materials.append(material)
 bevel=o.modifiers.new('Machined edge bevel','BEVEL');bevel.width=.004;bevel.segments=2
 bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier=bevel.name)
 return o
def box(name,point,size,material):
 bpy.ops.mesh.primitive_cube_add(size=1,location=point);o=bpy.context.object;o.dimensions=size
 bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return finish(o,name,material)
def cylinder(name,point,radius,length,material,vertices=12):
 bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=radius,depth=length,location=point)
 return finish(bpy.context.object,name,material)
# Blender Z becomes Godot +Y: muzzle at (0,.66,0), palm at origin.
box('Breech housing',(0,0,.20),(.105,.095,.19),steel)
cylinder('Octagonal forged barrel',(0,0,.44),.047,.42,steel,8)
cylinder('Recessed dark bore',(0,0,.654),.031,.006,dark,12)
for at in [.26,.44,.62]:cylinder('Brass barrel binding',(0,0,at),.050,.018,brass,12)
box('Front sight',(0,.051,.61),(.015,.018,.035),brass)
box('Rear notch',(0,.054,.27),(.06,.018,.015),steel)
# Curved, fitted grip extruded through five shaped sections.
verts=[]
for z,back,width in [(.14,-.015,.050),(.07,-.055,.048),(-.02,-.10,.044),(-.11,-.125,.038),(-.16,-.12,.033)]:
 for x,y in [(-width,back-.035),(width,back-.035),(width,back+.035),(-width,back+.035)]:verts.append((x,y,z))
faces=[(3,2,1,0)]
for ring in range(4):
 for j in range(4):faces.append((ring*4+j,ring*4+(j+1)%4,(ring+1)*4+(j+1)%4,(ring+1)*4+j))
faces.append((16,17,18,19));mesh=bpy.data.meshes.new('Curved walnut stock');mesh.from_pydata(verts,[],faces);mesh.update()
o=bpy.data.objects.new('Curved walnut stock',mesh);bpy.context.collection.objects.link(o);finish(o,o.name,wood)
box('Brass butt cap',(0,-.12,-.15),(.077,.08,.025),brass)
for x in [-.055,.055]:
 box('Lock side plate',(x,-.006,.16),(.012,.077,.14),brass)
 for z in [.12,.20]:
  bpy.ops.mesh.primitive_uv_sphere_add(segments=8,ring_count=4,radius=.009,location=(x*1.12,-.006,z));finish(bpy.context.object,'Lock screw',steel)
# Trigger and a faceted curved guard beneath the breech.
for angle in range(0,181,20):
 a=math.radians(angle);b=math.radians(angle+20)
 p=Vector((0,-.01-math.sin(a)*.07,.06+math.cos(a)*.075));q=Vector((0,-.01-math.sin(b)*.07,.06+math.cos(b)*.075))
 o=box('Trigger guard',list((p+q)*.5),(.012,.012,(q-p).length),brass);o.rotation_mode='QUATERNION';o.rotation_quaternion=Vector((0,0,1)).rotation_difference(q-p)
box('Trigger',(0,-.027,.075),(.012,.025,.04),steel)
box('Cocked hammer',(.067,.015,.21),(.025,.038,.065),steel)
for i in range(5):box('Grip chequering',(.050-i*.003,-.058-i*.015,.06-i*.034),(.004,.055,.005),brass)
bpy.ops.object.select_all(action='SELECT');bpy.context.view_layer.objects.active=bpy.context.selected_objects[0];bpy.ops.object.join()
bpy.context.object.name='StormlockSidearm'
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/'stormlock_sidearm.blend'))
bpy.ops.export_scene.gltf(filepath=str(OUT/'stormlock_sidearm.glb'),export_format='GLB',export_yup=True,export_apply=True)
# Deterministic original noise transient, no downloaded samples.
rng=random.Random(391);rate=22050;audio=[];low=0
for i in range(int(rate*.22)):
 t=i/rate;n=rng.uniform(-1,1);low=low*.84+n*.16
 sample=(n-low)*math.exp(-t*65)*.65+low*math.exp(-t*20)*.7+math.sin(2*math.pi*(110*t-100*t*t))*math.exp(-t*28)*.3
 audio.append(struct.pack('<h',int(max(-.94,min(.94,sample))*32767)))
audio_path=ROOT/'assets/sounds/sfx/oath_sidearm.wav'
with wave.open(str(audio_path),'wb') as w:w.setnchannels(1);w.setsampwidth(2);w.setframerate(rate);w.writeframes(b''.join(audio))
print('Original Stormlock sidearm and synthesized shot exported; editable source retained')
