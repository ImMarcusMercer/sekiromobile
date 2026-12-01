"""Reviewed local Blender task: editable Low-only pilot, no runtime promotion."""
from pathlib import Path
import bpy
import hashlib
import json
import math
import shutil
from mathutils import Vector, Matrix

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT/'Downloads/new assets/bridge_guardian_low.glb'
WORK = ROOT/'art_sources/blender_work/bridge_guardian'
OUT = ROOT/'asset_staging/bridge_guardian'
PREVIEW = ROOT/'asset_staging/previews/bridge_guardian'
RUNTIME_TEST = ROOT/'scenes/visual_tests/generated'


def stats():
    # glTF imports can create an unmaterialed custom bone-shape helper mesh.
    # It is editor decoration, not source character geometry or a runtime export.
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH' and len(o.data.materials) > 0]
    tris = 0; max_weights = 0; unweighted = 0
    for obj in meshes:
        obj.data.calc_loop_triangles(); tris += len(obj.data.loop_triangles)
        if any(mod.type == 'ARMATURE' for mod in obj.modifiers):
            for vertex in obj.data.vertices:
                influences = sum(g.weight > .0001 for g in vertex.groups)
                max_weights = max(max_weights,influences); unweighted += int(influences == 0)
    return {'triangles':tris,'vertices':sum(len(o.data.vertices) for o in meshes),
            'mesh_objects':len(meshes),'material_slots':sum(len(o.material_slots) for o in meshes),
            'unique_materials':len({m.name for o in meshes for m in o.data.materials if m}),
            'armatures':{o.name:len(o.data.bones) for o in bpy.context.scene.objects if o.type == 'ARMATURE'},
            'max_nonzero_weights':max_weights,'unweighted_skinned_vertices':unweighted,
            'images':[{'name':i.name,'size':list(i.size),'packed':bool(i.packed_file)} for i in bpy.data.images if i.type != 'RENDER_RESULT']}


def bounds(meshes):
    points = [o.matrix_world@Vector(corner) for o in meshes for corner in o.bound_box]
    lo = Vector([min(p[i] for p in points) for i in range(3)])
    hi = Vector([max(p[i] for p in points) for i in range(3)])
    return lo,hi


def main():
    assert bpy.app.background or bpy.context.scene.get('automation_service'), 'Use a disposable pipeline process only'
    original_hash = hashlib.sha256(SOURCE.read_bytes()).hexdigest()
    for folder in [WORK,OUT,PREVIEW,RUNTIME_TEST,ROOT/'art_sources/imported_originals/bridge_guardian']:
        folder.mkdir(parents=True,exist_ok=True)
    copy = ROOT/'art_sources/imported_originals/bridge_guardian'/SOURCE.name
    if not copy.exists(): shutil.copy2(SOURCE,copy)
    assert hashlib.sha256(copy.read_bytes()).hexdigest() == original_hash
    for obj in list(bpy.context.scene.objects): bpy.data.objects.remove(obj,do_unlink=True)
    bpy.data.orphans_purge(do_recursive=True)
    bpy.ops.import_scene.gltf(filepath=str(copy))
    scene = bpy.context.scene
    scene['source_sha256'] = original_hash
    scene['asset_author'] = 'Chenchanchong'
    scene['asset_source'] = 'https://sketchfab.com/3d-models/female-warrior-4146f2baae544bde97a1cfa2d3c16b28'
    scene['asset_license'] = 'CC-BY-4.0; attribution and modification notice required'
    source_stats = stats()
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK/'guardian_imported_original.blend'),compress=True)
    removed = []
    for obj in list(scene.objects):
        if obj.type == 'MESH' and obj.data.materials and all(m and m.name == 'arin_weapon' for m in obj.data.materials):
            removed.append(obj.name); bpy.data.objects.remove(obj,do_unlink=True)
    # Source already meets the Low geometry/texture target. Preserve joints,
    # weights and silhouette; remove only the unused original weapon mesh.
    low_stats = stats()
    assert low_stats['triangles'] < source_stats['triangles']
    assert low_stats['unweighted_skinned_vertices'] == 0
    meshes = [o for o in scene.objects if o.type == 'MESH' and len(o.data.materials) > 0]
    arms = [o for o in scene.objects if o.type == 'ARMATURE']
    assert len(arms) == 1 and len(arms[0].data.bones) >= 76
    bpy.ops.object.select_all(action='DESELECT')
    for obj in meshes+arms: obj.select_set(True)
    bpy.context.view_layer.objects.active = arms[0]
    bpy.ops.export_scene.gltf(filepath=str(OUT/'bridge_guardian_low.glb'),export_format='GLB',
        use_selection=True,export_skins=True,export_animations=False,export_yup=True,export_extras=True)
    shutil.copy2(OUT/'bridge_guardian_low.glb',RUNTIME_TEST/'bridge_guardian_low.glb')
    lo,hi = bounds(meshes); center=(lo+hi)*.5; height=hi.z-lo.z
    scene.render.engine = 'BLENDER_EEVEE_NEXT'
    scene.eevee.taa_render_samples = 16
    scene.render.resolution_x = 600; scene.render.resolution_y = 800; scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = 'PNG'
    scene.world.color = (.09,.09,.09)
    camera_data = bpy.data.cameras.new('PilotReviewCamera'); camera = bpy.data.objects.new('PilotReviewCamera',camera_data); scene.collection.objects.link(camera)
    camera_data.type = 'ORTHO'; camera_data.ortho_scale = height*1.18; camera_data.clip_end = height*10
    scene.camera = camera
    for name,offset,power in [('Key',Vector((1,-2,2.5)),950),('Fill',Vector((-1,-1,1)),450),('Rim',Vector((0,2,2)),700)]:
        data=bpy.data.lights.new(name,'AREA'); data.energy=power*(height/2.4)**2; data.shape='DISK'; data.size=height
        light=bpy.data.objects.new(name,data); scene.collection.objects.link(light); light.location=center+offset*height
        light.rotation_euler=(center-light.location).to_track_quat('-Z','Y').to_euler()
    def render(name, direction):
        camera.location=center+Vector(direction)*height*2
        camera.rotation_euler=(center-camera.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(PREVIEW/(name+'.png')); bpy.ops.render.render(write_still=True)
    for name,direction in [('front',(0,-1,0)),('back',(0,1,0)),('side',(1,0,0))]: render(name,direction)
    wire_nodes = []
    dark=bpy.data.materials.new('ReviewWire');dark.diffuse_color=(.7,.85,1,1);dark.use_nodes=True
    dark.node_tree.nodes.clear()
    emission=dark.node_tree.nodes.new('ShaderNodeEmission');emission.inputs['Color'].default_value=(.7,.85,1,1);emission.inputs['Strength'].default_value=.8
    output=dark.node_tree.nodes.new('ShaderNodeOutputMaterial');dark.node_tree.links.new(emission.outputs[0],output.inputs['Surface'])
    neutral=bpy.data.materials.new('TopologyNeutral');neutral.diffuse_color=(.65,.65,.65,1)
    original_materials={obj:list(obj.data.materials) for obj in meshes}
    for original in meshes:
        evaluated=original.evaluated_get(bpy.context.evaluated_depsgraph_get())
        wire_mesh=bpy.data.meshes.new_from_object(evaluated)
        wire_mesh.transform(original.matrix_world)
        wire=bpy.data.objects.new('Topology_'+original.name,wire_mesh);scene.collection.objects.link(wire)
        wire.data.materials.clear();wire.data.materials.append(dark)
        mod=wire.modifiers.new('Topology review only','WIREFRAME');mod.thickness=height*.0009;mod.use_replace=True;mod.offset=1.0
        wire_nodes.append(wire)
    for obj in meshes:
        for index in range(len(obj.data.materials)): obj.data.materials[index]=neutral
        obj.hide_render=True
    render('wireframe',(0,-1,0))
    for obj in wire_nodes: bpy.data.objects.remove(obj,do_unlink=True)
    for obj in meshes:
        obj.hide_render=False
        for index,mat in enumerate(original_materials[obj]): obj.data.materials[index]=mat
    bent = []
    for bone in arms[0].pose.bones:
        if any(part in bone.name for part in ['Forearm','Calf']):
            bone.rotation_mode='XYZ';bone.rotation_euler.x=math.radians(35);bent.append(bone.name)
    bpy.context.view_layer.update(); render('deformation-stress',(0,-1,0))
    for bone in arms[0].pose.bones: bone.matrix_basis=Matrix.Identity(4)
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK/'guardian_low_review.blend'),compress=True)
    assert hashlib.sha256(SOURCE.read_bytes()).hexdigest() == original_hash
    report={'blender':bpy.app.version_string,'source_file':str(SOURCE.relative_to(ROOT)),'source_sha256':original_hash,
        'source':source_stats,'low':low_stats,'removed_meshes':removed,
        'low_glb_bytes':(OUT/'bridge_guardian_low.glb').stat().st_size,
        'low_glb_sha256':hashlib.sha256((OUT/'bridge_guardian_low.glb').read_bytes()).hexdigest(),
        'high':'NOT CREATED; Medium/High use the same Low-only pilot',
        'modifications':'Removed unused original weapon; preserved body geometry, native rig, weights, original PBR materials and <=1024px images; no decimation or invented animation clips.',
        'deformation_stress_bones':bent,'source_animations':0,'runtime_animation':'Existing Fighter controls + BridgeGuardian adapter; validated separately in Godot',
        'godot':'PENDING','android':'UNTESTED','production_promotion':False}
    (OUT/'blender-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    (OUT/'LICENSE.md').write_text('Female Warrior by Chenchanchong. CC BY 4.0.\nSource: '+scene['asset_source']+'\nLicense: https://creativecommons.org/licenses/by/4.0/\nModifications: removed unused original weapon mesh; Blender round-trip export. Native body, rig and maps preserved. Original project polearm is a separate asset.\n',encoding='utf-8')
    print('PILOT_BUILT',source_stats['triangles'],'->',low_stats['triangles'],'triangles; no runtime promotion',flush=True)


if __name__ == '__main__': main()
