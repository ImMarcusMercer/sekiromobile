"""Bake the verified native Godot adapter onto the original local Samurai rig.

Correct for GLTF importer coordinate/root differences using measured node-pose
alignment, then apply pose/rest deformation deltas to Blender's bone frames.
No copied source-rig tracks, vertex/weight changes, cloud or downloaded clips.
"""
from pathlib import Path
import bpy,json,numpy as np
from mathutils import Matrix
ROOT=Path(__file__).resolve().parents[2]
data=json.loads((ROOT/'art_sources/menu_cinematic/samurai_native_bake.json').read_text())
scene=bpy.data.scenes.new('Samurai_Menu_Native_Review'); bpy.context.window.scene=scene
scene['automation_service']='Disposable menu review; original local files preserved'
bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/characters/samurai/samurai_runtime.glb'))
rig=next(o for o in scene.objects if o.type=='ARMATURE')
C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
def mat(arr):return Matrix([arr[i:i+4] for i in range(0,16,4)])
names=[b.name for b in rig.data.bones if b.name in data['rest'] and b.name!='_rootJoint']
g=np.array([tuple((C@mat(data['rest'][n])@C.inverted()).translation) for n in names])
# Blender builds bind bones from inverse-bind matrices, then puts the GLTF
# node pose on top. Godot uses that node pose as its Skeleton3D rest. Using
# Blender's bind heads here would compare different poses and fail alignment.
b=np.array([tuple(rig.pose.bones[n].matrix.translation) for n in names])
gc=g.mean(0);bc=b.mean(0);u,s,vt=np.linalg.svd((g-gc).T@(b-bc));R=vt.T@u.T
if np.linalg.det(R)<0:vt[-1]*=-1;R=vt.T@u.T
t=bc-R@gc
error=float(np.linalg.norm((g@R.T+t)-b,axis=1).max())
assert error < .01, f'Native rest-coordinate alignment failed: {error}'
A=Matrix.Identity(4)
for i in range(3):
    for j in range(3):A[i][j]=R[i,j]
    A[i][3]=t[i]
rest={b.name:b.matrix.copy() for b in rig.pose.bones}
action=bpy.data.actions.new('menu_cinematic_idle__native_samurai')
rig.animation_data_create();rig.animation_data.action=action
weapon=next(o for o in scene.objects if o.type=='MESH' and not o.vertex_groups)
weapon.parent=None
for frame in data['frames']:
    for pb in rig.pose.bones:
        gp=mat(frame['bones'][pb.name]);gr=mat(data['rest'][pb.name])
        deformation=A@C@gp@gr.inverted()@C.inverted()@A.inverted()
        pb.matrix=deformation@rest[pb.name];bpy.context.view_layer.update()
    for pb in rig.pose.bones:
        pb.rotation_mode='QUATERNION';pb.keyframe_insert('location',frame=1+frame['time']*10,group=pb.name);pb.keyframe_insert('rotation_quaternion',frame=1+frame['time']*10,group=pb.name)
    weapon.matrix_world=rig.matrix_world@A@C@mat(frame['weapon'])@C.inverted()
    weapon.rotation_mode='QUATERNION'
    for prop in ['location','rotation_quaternion','scale']:weapon.keyframe_insert(prop,frame=1+frame['time']*10)
for fc in action.fcurves:
    for key in fc.keyframe_points:key.interpolation='LINEAR'
scene.render.fps=10;scene.frame_start=1;scene.frame_end=80;scene.frame_set(1)
for image in bpy.data.images:
    if image.source=='FILE' and not image.packed_file:
        try:image.pack()
        except RuntimeError:pass
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art_sources/menu_cinematic/samurai_menu_cinematic.blend'))
report={'native_bones':len(rig.data.bones),'rest_alignment_max_error_source_units':error,'samples':len(data['frames']),'fps':10,'weighted_meshes':[{'name':o.name,'vertices':len(o.data.vertices),'groups':len(o.vertex_groups)} for o in scene.objects if o.type=='MESH'],'scope':'Local native rig inspection bake; runtime uses the verified existing adapter; source geometry and weights unchanged'}
(ROOT/'art_sources/menu_cinematic/samurai-authoring-report.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report))
