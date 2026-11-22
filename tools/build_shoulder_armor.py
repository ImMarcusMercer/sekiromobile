"""Build original editable shoulder armor. Run with Blender 4.2 --background --python.

Coordinates are authored in the outfit's normalized Godot rest space (1.82m).
This is an art candidate, not a substitute for deformation/device review.
"""
from pathlib import Path
import bpy
import math
import json
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/characters/equipment/iron_reed'
SOURCE = ROOT / 'art_source/iron_reed'
OUT.mkdir(parents=True, exist_ok=True)
SOURCE.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def xyz(p):
    return (p[0], -p[2], p[1])

def material(name, color, metallic, roughness):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color, 1)
    bsdf.inputs['Metallic'].default_value = metallic
    bsdf.inputs['Roughness'].default_value = roughness
    return mat

iron = material('Blued iron', (.055, .085, .105), .78, .36)
edge = material('Burnished iron edges', (.24, .28, .29), .83, .28)
cord = material('Oxide red silk cord', (.28, .065, .035), 0, .83)
brass = material('Aged brass fasteners', (.32, .22, .095), .72, .42)

def mesh(name, points, faces, mat):
    data = bpy.data.meshes.new(name)
    data.from_pydata([xyz(p) for p in points], [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj

def tube(name, points, radius, mat, sides=4):
    # Explicit tube topology exports without runtime curve tessellation.
    verts, faces = [], []
    for i, point in enumerate(points):
        tangent = Vector(points[min(i+1, len(points)-1)]) - Vector(points[max(0, i-1)])
        tangent.normalize()
        u = tangent.cross(Vector((1, 0, 0)))
        if u.length < .01:
            u = tangent.cross(Vector((0, 1, 0)))
        u.normalize()
        v = tangent.cross(u).normalized()
        for k in range(sides):
            a = k * math.tau / sides
            verts.append(Vector(point) + radius * (u*math.cos(a) + v*math.sin(a)))
        if i:
            for k in range(sides):
                a = (i-1)*sides+k
                b = (i-1)*sides+(k+1)%sides
                faces.append((a,b,b+sides,a+sides))
    faces.extend([tuple(reversed(range(sides))), tuple((len(points)-1)*sides+k for k in range(sides))])
    return mesh(name, verts, faces, mat)

def arc(x, radius, theta):
    return (x, 1.455 + radius*math.cos(theta), -.045 + radius*math.sin(theta))

for plate in range(4):
    x0 = .225 + plate*.047
    width = .064
    # Clear the tailored sleeve (137mm radius at its shoulder), including folds.
    radius = .170 - plate*.013
    angles = [math.radians(-103 + k*206/12) for k in range(13)]
    verts = []
    for row in range(4):
        t = row/3
        for a in angles:
            # Flared ends and crowned center give each lamella a formed profile.
            r = radius + .005*math.sin(t*math.pi) + .003*abs(math.sin(a))
            verts.append(arc(x0+t*width, r, a))
    faces = [(r*13+k,r*13+k+1,(r+1)*13+k+1,(r+1)*13+k) for r in range(3) for k in range(12)]
    obj = mesh(f'Lamella_{plate+1:02}', verts, faces, iron)
    solid = obj.modifiers.new('Forged plate thickness 2mm', 'SOLIDIFY')
    solid.thickness = .002
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    for x in [x0+.002, x0+width-.002]:
        tube(f'Rolled_rim_{plate}_{x:.3f}', [arc(x,radius+.001,a) for a in angles], .0015, edge)
    for theta in [-72, 72]:
        a = math.radians(theta)
        center = Vector(arc(x0+width*.65,radius+.003,a))
        bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=4, radius=.0035, location=xyz(center))
        rivet = bpy.context.object
        rivet.name = f'Peened_rivet_{plate}_{theta}'
        rivet.data.materials.append(brass)
    if plate < 3:
        for theta in [-48, 48]:
            a = math.radians(theta)
            for cross in [-1, 1]:
                points = []
                for k in range(9):
                    t = k/8
                    angle = a + cross*(t-.5)*.18
                    points.append(arc(x0+.044+t*.034, radius+.005+.005*math.sin(t*math.pi),angle))
                tube(f'Cross_lace_{plate}_{theta}_{cross}',points,.002,cord)

# Consolidate by material for four draw surfaces, retaining named source parts
# in the editable blend and applying modifiers only in an export copy.
asset_objects = list(bpy.context.scene.objects)
for obj in asset_objects:
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/'shoulder_armor.blend'))
for obj in asset_objects:
    bpy.context.view_layer.objects.active = obj
    for modifier in list(obj.modifiers):
        bpy.ops.object.modifier_apply(modifier=modifier.name)
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active = asset_objects[0]
bpy.ops.object.join()
asset = bpy.context.object
asset.name = 'IronReedShoulder'
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.uv.smart_project(island_margin=.02)
bpy.ops.object.mode_set(mode='OBJECT')
bpy.ops.export_scene.gltf(filepath=str(OUT/'shoulder_armor.glb'), export_format='GLB', use_selection=True, export_yup=True, export_cameras=False, export_lights=False)
triangles = sum(len(p.vertices)-2 for p in asset.data.polygons)
(OUT/'build_manifest.json').write_text(json.dumps({
    'asset': 'Iron Reed shoulder lamellae', 'status': 'art candidate',
    'source': 'art_source/iron_reed/shoulder_armor.blend',
    'generator': 'tools/build_shoulder_armor.py', 'license': 'original project artwork; no third-party inputs',
    'triangles_per_shoulder': triangles, 'materials': len(asset.data.materials),
    'coordinates': 'normalized outfit rest space, 1.82m, Godot Y-up',
    'limitations': ['No baked texture maps or LODs yet', 'Rigid upper-arm attachment; not cloth simulation', 'Android profiling required']
}, indent=2))
print('ARMOR_EXPORT', triangles, 'triangles')
