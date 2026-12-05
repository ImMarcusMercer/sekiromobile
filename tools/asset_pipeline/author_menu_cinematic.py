"""Original menu-only control choreography and 65-bone deformation bake.

Execute through the disposable Blender MCP worker. Existing gameplay clips and
downloaded meshes are never overwritten. Runtime retargets metre-space goals,
not these source-rig rotations, onto each model's existing adapter.
"""
import bpy, json, math, hashlib
from pathlib import Path
from mathutils import Vector, Matrix, Euler, Quaternion

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'art_sources/menu_cinematic'
OUT.mkdir(parents=True, exist_ok=True)
rig = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE' and len(o.data.bones) == 65)
assert bpy.context.scene.get('automation_service'), 'Disposable worker required'
for obj in list(bpy.context.scene.objects):
    if obj.type == 'ARMATURE' and obj != rig:
        bpy.data.objects.remove(obj, do_unlink=True)
rig.animation_data_clear()
for action in list(bpy.data.actions):
    bpy.data.actions.remove(action)

# Artist-editable goals in the existing game's metre/Y-up/-Z-forward frame.
base = dict(hip=[0,-.18,.015], hips=[.035,-.22,.015], chest=[.09,-.50,-.015],
            head=[-.055,.48,0], left=[-.16,0,-.26], right=[.14,0,.23],
            grip=[.23,2.01,-.14], blade=[-.88,.46,-.12],
            pole_l=[-.40,1.69,-.62], pole_r=[.88,1.96,-.12])
keys=[]
for t,breath,weight,wrist,head in [(0,0,0,0,0),(1,.45,.25,.15,.2),(2,1,.5,.3,.5),
                                 (3,.45,.25,.15,.2),(4,0,0,0,0),(5,-.35,-.25,-.15,-.2),
                                 (6,-.60,-.4,-.25,-.4),(7,-.35,-.25,-.15,-.2),(8,0,0,0,0)]:
    p={k:list(v) for k,v in base.items()}; p['t']=t
    p['hip'][0]+=weight*.012; p['hip'][1]+=breath*.006
    p['chest'][0]+=breath*.008; p['chest'][2]+=weight*.006
    p['grip'][1]+=breath*.006; p['grip'][2]+=wrist*.006
    p['blade'][1]+=wrist*.009; p['head'][1]+=head*.012
    keys.append(p)
payload={'schema':1,'duration':8.0,'fps':30,'frame':'metres; Y up; -Z forward; existing visual frame',
         'keys':keys,'corrections':{'original':{'grip':[0,0,0]},'samurai':{'grip':[-.025,-.025,-.015]}},
         'source':'Original local Blender control keys; existing CC0 Universal Base review rig; native Samurai retargeting retained',
         'entrance':'Optional draw sequence omitted; pose is available immediately without blocking input'}
runtime=ROOT/'assets/characters/animations/menu/menu_cinematic.json'
runtime.parent.mkdir(parents=True,exist_ok=True)
runtime.write_text(json.dumps(payload,indent=2)+'\n')

bpy.ops.object.armature_add()
controls=bpy.context.object; controls.name='Menu_Cinematic_Controls'; controls.show_in_front=True
bpy.ops.object.mode_set(mode='EDIT'); controls.data.edit_bones.remove(controls.data.edit_bones[0])
for i,name in enumerate(base):
    bone=controls.data.edit_bones.new(name); bone.head=(0,i*.15,0); bone.tail=(0,i*.15,.1)
bpy.ops.object.mode_set(mode='OBJECT')
action=bpy.data.actions.new('menu_cinematic_idle__controls')
controls.animation_data_create(); controls.animation_data.action=action
for p in keys:
    for name in base:
        pb=controls.pose.bones[name]; pb.location=p[name]
        pb.keyframe_insert('location',frame=1+p['t']*30,group=name)
for fc in action.fcurves:
    for k in fc.keyframe_points: k.interpolation='BEZIER'; k.handle_left_type='AUTO_CLAMPED'; k.handle_right_type='AUTO_CLAMPED'

G=Matrix(((-1,0,0),(0,0,1),(0,1,0))); S=1.77/2.4
rest={b.name:b.matrix_local.copy() for b in rig.data.bones}
def set_global(name,m):
    rig.pose.bones[name].matrix=m; bpy.context.view_layer.update()
def solve(upper,lower,end,target,pole,basis):
    a=rig.pose.bones[upper].matrix.translation.copy()
    la=(rest[upper].translation-rest[lower].translation).length
    lb=(rest[lower].translation-rest[end].translation).length
    d=target-a; length=min(max(d.length,abs(la-lb)+.001),la+lb-.002); d.normalize()
    bend=pole-a; bend-=d*bend.dot(d); bend.normalize()
    along=(la*la-lb*lb+length*length)/(2*length)
    elbow=a+d*along+bend*math.sqrt(max(0,la*la-along*along))
    for bone,nextbone,goal in [(upper,lower,elbow),(lower,end,a+d*length)]:
        m=rig.pose.bones[bone].matrix.copy(); old=rig.pose.bones[nextbone].matrix.translation-m.translation
        q=old.rotation_difference(goal-m.translation)
        set_global(bone,Matrix.Translation(m.translation)@q.to_matrix().to_4x4()@Matrix.Translation(-m.translation)@m)
    m=rig.pose.bones[end].matrix.copy(); m=Matrix.Translation(m.translation)@basis.to_4x4(); set_global(end,m)
def sample(t):
    for a,b in zip(keys,keys[1:]):
        if t<=b['t']:
            w=(t-a['t'])/(b['t']-a['t']); w=w*w*(3-2*w)
            return {n:Vector(a[n]).lerp(Vector(b[n]),w) for n in base}
    return {n:Vector(keys[-1][n]) for n in base}
def pose(p):
    for pb in rig.pose.bones: pb.matrix_basis.identity()
    bpy.context.view_layer.update()
    for name,rotation,shift in [('pelvis',p['hips'],p['hip']),('spine_01',p['chest']*.62,Vector()),('spine_03',p['chest']*.38,Vector()),('Head',p['head'],Vector())]:
        m=rig.pose.bones[name].matrix.copy(); r=G@Euler(rotation,'YXZ').to_matrix()@G.inverted()
        set_global(name,Matrix.Translation(m.translation+G@shift*S)@r.to_4x4()@Matrix.Translation(-m.translation)@m)
    blade=p['blade'].normalized(); across=blade.cross(Vector((0,0,1))).normalized()
    weapon=Matrix((across,blade,across.cross(blade))).transposed()
    for side in ['l','r']:
        target=rest['foot_'+side].translation+G@p['left' if side=='l' else 'right']*S
        solve('thigh_'+side,'calf_'+side,'foot_'+side,target,G@Vector((-.4 if side=='l' else .4,.65,-1))*S,rest['foot_'+side].to_3x3())
        grip=p['grip'] if side=='r' else p['grip']-blade*.17
        hand_grip=Matrix(((0,0,-1),(-1,0,0),(0,1,0))).transposed() if side=='r' else Matrix(((0,0,1),(1,0,0),(0,1,0))).transposed()
        wrist=G@weapon@hand_grip
        solve('upperarm_'+side,'lowerarm_'+side,'hand_'+side,G@grip*S-wrist@Vector((0,.06*S,0)),G@p['pole_'+side]*S,wrist)
    for pb in rig.pose.bones:
        if any(s in pb.name for s in ['index','middle','ring','pinky','thumb']):
            segment=int(pb.name.split('_')[1])
            if segment not in [1,2,3]:continue
            curl=-.38 if 'thumb' in pb.name else [-.65,-.90,-.65][segment-1]*(-1 if pb.name.endswith('_l') else 1)
            pb.rotation_mode='QUATERNION'; pb.rotation_quaternion=Quaternion((1,0,0),curl)
    bpy.context.view_layer.update()

bake=bpy.data.actions.new('menu_cinematic_idle__65bone_review'); rig.animation_data_create(); rig.animation_data.action=bake
for frame in range(1,242,2):
    pose(sample((frame-1)/30))
    for pb in rig.pose.bones:
        pb.rotation_mode='QUATERNION'; pb.keyframe_insert('location',frame=frame,group=pb.name); pb.keyframe_insert('rotation_quaternion',frame=frame,group=pb.name)
for fc in bake.fcurves:
    for k in fc.keyframe_points:k.interpolation='LINEAR'
scene=bpy.context.scene; scene['automation_service']='Disposable menu cinematic authoring scene; local only'
scene.render.fps=30; scene.frame_start=1; scene.frame_end=240; scene.frame_set(1)
for image in bpy.data.images:
    if image.source=='FILE' and not image.packed_file:
        try:image.pack()
        except RuntimeError:pass
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'menu_cinematic.blend'))
bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True)
for obj in scene.objects:
    if obj.type=='MESH' and any(m.type=='ARMATURE' and m.object==rig for m in obj.modifiers):obj.select_set(True)
bpy.context.view_layer.objects.active=rig
controls.animation_data_clear()
bpy.ops.export_scene.gltf(filepath=str(OUT/'menu_cinematic_review.glb'),use_selection=True,export_animations=True,export_animation_mode='ACTIVE_ACTIONS',export_materials='NONE')
report={'blender':bpy.app.version_string,'source_bones':len(rig.data.bones),'weighted_meshes':[{ 'name':o.name,'vertices':len(o.data.vertices),'groups':len(o.vertex_groups)} for o in scene.objects if o.type=='MESH' and o.vertex_groups],
        'runtime_sha256':hashlib.sha256(runtime.read_bytes()).hexdigest(),'loop_seconds':8,'native_samurai':'Runtime retargeter; no mismatched bone-track copying','rights':'Original authored animation on existing CC0 review body; no cloud operations'}
(OUT/'authoring-report.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report))
