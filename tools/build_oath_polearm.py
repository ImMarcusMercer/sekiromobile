"""Original Last Oath polearm: editable Blender source, portable GLB.
Godot +Y is blade direction; origin is the rear-hand grip. No external inputs.
"""
from pathlib import Path
import bpy
import math
import json

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT/'assets/weapons/oath'
SRC = ROOT/'art_source/oath'
OUT.mkdir(parents=True,exist_ok=True)
SRC.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def material(name,color,metal,rough):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*color,1)
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    return m

wood=material('Oath lacquered ash',(.065,.027,.017),.05,.55)
steel=material('Oath forged steel',(.31,.36,.39),.82,.28)
edge=material('Oath honed edge',(.64,.69,.73),.88,.21)
cord=material('Oath charcoal binding',(.055,.067,.065),0,.87)
brass=material('Oath engraved brass',(.31,.22,.09),.70,.38)

def cylinder(name,y,depth,radius,mat,vertices=12):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=radius,depth=depth,location=(0,0,y))
    obj=bpy.context.object
    obj.name=name
    obj.data.materials.append(mat)
    bevel=obj.modifiers.new('Soft manufactured edges','BEVEL')
    bevel.width=.002
    bevel.segments=1
    return obj

cylinder('Octagonal_ash_shaft',.03,2.30,.027,wood)
for y in [-1.08,-.75,-.34,.32,.74,1.10]:
    cylinder('Brass_ferrule',y,.028,.032,brass)
for i in range(20):
    y=-.30+i*.025
    bpy.ops.mesh.primitive_torus_add(major_segments=12,minor_segments=4,location=(0,0,y),major_radius=.029,minor_radius=.003)
    obj=bpy.context.object
    obj.name='Raised_grip_wrap'
    obj.data.materials.append(cord)
cylinder('Steel_socket',1.10,.23,.036,steel)
cylinder('Counterweight',-1.10,.11,.041,steel)
# Asymmetric curved single edge, with a central ridge and a thin cutting bevel.
stations=[(1.12,-.030,.040),(1.29,-.028,.100),(1.49,-.010,.147),
          (1.69,.035,.155),(1.88,.102,.124),(2.04,.155,.155)]
verts=[]
for y,back,front in stations:
    for x,thickness in [(back,0),(back+(front-back)*.35,.015),(front,0)]:
        verts.extend([(x,-thickness,y),(x,thickness,y)])
faces=[]
for row in range(len(stations)-1):
    for side in [0,1]:
        for col in range(2):
            a=row*6+col*2+side
            faces.append((a,a+2,a+8,a+6))
    faces.append((row*6,row*6+1,row*6+7,row*6+6))
    faces.append((row*6+4,row*6+10,row*6+11,row*6+5))
faces.extend([(0,2,4,5,3,1),(30,31,33,35,34,32)])
mesh=bpy.data.meshes.new('Forged curved blade')
mesh.from_pydata(verts,[],faces)
mesh.update()
blade=bpy.data.objects.new('Curved_blade_with_honed_bevel',mesh)
bpy.context.collection.objects.link(blade)
mesh.materials.append(steel)
mesh.materials.append(edge)
for p in mesh.polygons:
    if p.index%6 in [1,3]:p.material_index=1
for i in range(3):
    # Separate decorative collars give a readable weapon identity at phone size.
    cylinder('Ceremonial_socket_ring',.98+i*.055,.012,.044,brass)
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=blade
bpy.ops.wm.save_as_mainfile(filepath=str(SRC/'last_oath_polearm.blend'))
for obj in list(bpy.context.scene.objects):
    bpy.context.view_layer.objects.active=obj
    for modifier in list(obj.modifiers):bpy.ops.object.modifier_apply(modifier=modifier.name)
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=blade
bpy.ops.object.join()
obj=bpy.context.object
obj.name='LastOathPolearm'
# Blender Z-up -> glTF/Godot Y-up is handled by the exporter.
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.uv.smart_project(island_margin=.02)
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.export_scene.gltf(filepath=str(OUT/'last_oath_polearm.glb'),export_format='GLB',use_selection=True,export_yup=True)
(OUT/'SOURCE.json').write_text(json.dumps({'authoring':'Original project artwork; no third-party inputs',
    'source':'art_source/oath/last_oath_polearm.blend','builder':'tools/build_oath_polearm.py',
    'triangles':sum(len(p.vertices)-2 for p in obj.data.polygons),'materials':len(obj.data.materials),
    'grip_origin':'Godot (0,0,0); blade toward +Y','status':'Integrated weapon, not a claim of reference-image graphics quality'},indent=2))
