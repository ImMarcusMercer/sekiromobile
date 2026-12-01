"""Original full-body choreography, executed in the disposable Blender through MCP.

Author control keys in the existing game's metre/Y-up frame. Bake the inspected
65-bone CC0 rig for deformation review. Export those SAME control curves for
the existing Godot IK adapter; never copy rotations to a mismatched native rig.
No cloud, downloaded animation, combat callbacks or source geometry changes.
"""
from pathlib import Path
import bpy,json,math,hashlib
from mathutils import Vector,Matrix,Quaternion
ROOT=Path(__file__).resolve().parents[2]
WORK=ROOT/'art_sources/combat_polish'
STAGE=ROOT/'asset_staging/combat_polish'
RUNTIME=ROOT/'assets/characters/animations/combat_polish.json'
for p in [WORK,STAGE,RUNTIME.parent]:p.mkdir(parents=True,exist_ok=True)
assert bpy.context.scene.get('automation_service'),'Use the disposable local MCP worker'
rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
assert len(rig.data.bones)==65
old_controls=bpy.data.objects.get('Combat_Choreography_Controls')
if old_controls:bpy.data.objects.remove(old_controls,do_unlink=True)
rig.animation_data_clear()
for action in list(bpy.data.actions):bpy.data.actions.remove(action)
FPS=60
# Control channels: pelvis translation/rotation, chest rotation, two foot offsets,
# hilt, blade direction, supporting hand and toe pitch. Keyed, not sine overlays.
DEFAULT=dict(hip=[0,0,0],hips=[0,0,0],chest=[0,0,0],left=[0,0,0],right=[0,0,0],
             grip=[.43,1.22,.02],blade=[0,-.35,-.94],support=[-.46,1.35,-.30],toes=[0,0,0],twohand=[0,0,0])
def key(t,**kw):return dict(t=t,**{k:list(v) for k,v in (DEFAULT|kw).items()})
def pose(t,lower=0,twist=0,lean=0,hips=0,lf=(0,0,0),rf=(0,0,0),grip=(.30,1.8,-.55),blade=(0,1,0),**kw):
 return key(t,hip=[0,lower,lean*.22],hips=[lean*.35,hips,0],chest=[lean,twist,-twist*.06],left=lf,right=rf,grip=grip,blade=blade,**kw)
clips={}
# An asymmetric, folded iaido stance with a supported rear leg and living recovery.
hold=pose(0,-.24,-.48,-.23,-.26,lf=(-.06,0,-.24),rf=(.09,0,.24),grip=(-.10,1.50,-.50),blade=(.1,-.15,1))
clips['one_mind_hold']=[hold,dict(hold,t=.9,hip=[0,-.245,-.05]),dict(hold,t=1.8)]
clips['one_mind']=[dict(hold,t=0),pose(.17,-.29,-.62,-.28,-.35,lf=(-.08,0,-.28),rf=(.10,.06,.28),grip=(.17,1.40,-.60),blade=(.65,-.6,-.4)),
 pose(.35,-.16,.65,.05,.28,lf=(-.08,0,-.36),rf=(.11,0,.20),grip=(.36,2.13,-.48),blade=(-.1,.88,-.45)),
 pose(.52,-.13,.36,.02,.18,lf=(-.08,0,-.36),rf=(.11,0,.20),grip=(.30,2.05,-.48),blade=(-.3,.92,-.2)),
 pose(1.45,-.13,.34,-.01,.18,lf=(-.08,0,-.36),rf=(.11,0,.20),grip=(.30,2.03,-.48),blade=(-.3,.92,-.2)),
 pose(1.58,-.24,-.55,-.13,-.30,lf=(-.10,0,-.34),rf=(.10,0,.24),grip=(.48,1.93,-.46),blade=(.8,.35,-.4))]
for i,t in enumerate([1.65,1.75,1.85,1.95,2.05,2.15]):
 s=1 if i%2==0 else -1
 clips['one_mind'].append(pose(t,-.20,s*.50,-.10,s*.22,lf=(-.10,0,-.34),rf=(.10,.025 if i%2 else 0,.24),grip=(.30+s*.12,1.85+s*.10,-.62),blade=(-s*.8,-s*.25,-.6)))
clips['one_mind'] += [pose(2.33,-.18,.35,-.05,.18,lf=(-.10,0,-.34),rf=(.10,0,.24),grip=(.43,1.7,-.48),blade=(.7,-.2,-.7)),pose(2.65,-.08,.12,0,.06,lf=(-.04,0,-.12),rf=(.04,0,.12),grip=(.43,1.35,-.10),blade=(.15,-.35,-.94)),key(3.8)]
clips['one_mind_finish']=[pose(0,-.23,-.65,-.14,-.34,lf=(-.08,0,-.28),rf=(.10,0,.26),grip=(.48,1.95,-.43),blade=(.9,.12,-.4)),pose(.15,-.26,-.52,-.10,-.24,lf=(-.08,0,-.36),rf=(.1,.07,.3),grip=(.46,1.88,-.58),blade=(.7,.1,-.7)),pose(.24,-.18,.72,.10,.38,lf=(-.10,0,-.40),rf=(.12,0,.20),grip=(.18,1.80,-.68),blade=(-.94,.08,-.3)),pose(.39,-.15,.80,.06,.40,lf=(-.10,0,-.40),rf=(.12,0,.20),grip=(.10,1.80,-.56),blade=(-.96,.1,.1)),pose(.58,-.10,.35,0,.16,lf=(-.04,.04,-.15),rf=(.06,0,.12),grip=(.34,1.56,-.3),blade=(-.6,.3,-.75)),key(.76)]
clips['mortal_draw']=[pose(0,-.12,-.35,-.08,-.18,lf=(-.04,0,-.14),rf=(.07,0,.14),grip=(.36,2.12,.04),blade=(-.3,.4,.85)),pose(.36,-.26,-.70,-.16,-.32,lf=(-.08,0,-.28),rf=(.12,.03,.25),grip=(.47,2.24,-.15),blade=(.15,.98,.15)),pose(.51,-.24,-.48,-.12,-.20,lf=(-.10,0,-.36),rf=(.12,0,.22),grip=(.45,2.02,-.50),blade=(.80,.25,-.55)),pose(.62,-.21,.64,.12,.30,lf=(-.10,0,-.40),rf=(.12,0,.22),grip=(.15,1.72,-.66),blade=(-.85,-.25,-.45)),pose(.80,-.20,.72,.10,.34,lf=(-.10,0,-.40),rf=(.12,0,.22),grip=(.12,1.66,-.52),blade=(-.95,-.28,.10)),pose(1.06,-.25,.58,-.12,.25,lf=(-.10,0,-.32),rf=(.15,.03,.20),grip=(.15,2.16,-.36),blade=(-.3,.95,-.1)),pose(1.25,-.19,-.65,.10,-.30,lf=(-.10,0,-.28),rf=(.15,0,-.12),grip=(.46,1.68,-.68),blade=(.85,-.35,-.40)),pose(1.48,-.18,-.72,.06,-.34,lf=(-.10,0,-.28),rf=(.15,0,-.12),grip=(.50,1.62,-.45),blade=(.90,-.40,.10)),pose(1.8,-.12,-.28,-.04,-.12,lf=(-.04,0,-.12),rf=(.06,.03,.12),grip=(.40,1.75,-.32),blade=(.3,.6,-.74)),key(2.12)]
clips['dragon_flash']=[pose(0,-.12,-.22,-.05,-.10,lf=(-.05,0,-.14),rf=(.08,0,.15),grip=(.25,2.05,-.30),blade=(.1,.98,.12),twohand=[1,0,0]),pose(.48,-.28,-.60,-.18,-.30,lf=(-.08,0,-.28),rf=(.10,0,.24),grip=(.36,2.28,-.14),blade=(.05,.55,.83),twohand=[1,0,0]),pose(.80,-.30,-.66,-.22,-.34,lf=(-.10,0,-.30),rf=(.10,.05,.28),grip=(.40,2.26,-.20),blade=(.1,.70,.70),twohand=[1,0,0]),pose(.96,-.25,.65,.30,.32,lf=(-.12,0,-.42),rf=(.12,0,.22),grip=(.20,1.70,-.72),blade=(-.50,-.60,-.62),twohand=[1,0,0]),pose(1.10,-.25,.72,.32,.38,lf=(-.12,0,-.42),rf=(.12,0,.22),grip=(.12,1.53,-.56),blade=(-.65,-.65,-.40),twohand=[1,0,0]),pose(1.20,-.23,.60,.24,.32,lf=(-.12,0,-.42),rf=(.12,0,.22),grip=(.20,1.60,-.58),blade=(-.3,-.45,-.84),twohand=[1,0,0]),pose(1.52,-.20,.42,.12,.22,lf=(-.12,0,-.42),rf=(.12,0,.22),grip=(.27,1.75,-.58),blade=(-.2,.6,-.77),twohand=[1,0,0]),pose(1.82,-.15,.24,.06,.12,lf=(-.06,0,-.22),rf=(.08,0,.15),grip=(.30,1.74,-.42),blade=(-.25,.8,-.5),twohand=[1,0,0]),key(3.0)]
# Guard variants use the existing side selector/grip IK. These keys supply the
# missing weight absorption, recovery step and counter-rotation below the arms.
clips['block']=[pose(0,-.09,-.26,.06,-.10,lf=(-.05,0,-.20),rf=(.08,0,.16)),pose(.6,-.10,-.28,.065,-.10,lf=(-.05,0,-.20),rf=(.08,0,.16)),pose(1.2,-.09,-.26,.06,-.10,lf=(-.05,0,-.20),rf=(.08,0,.16))]
clips['parry']=[pose(0,-.10,-.26,.06,-.10,lf=(-.05,0,-.20),rf=(.08,0,.16)),pose(.045,-.18,.18,-.12,.12,lf=(-.08,0,-.23),rf=(.10,0,.18)),pose(.10,-.13,.10,-.04,.06,lf=(-.08,0,-.23),rf=(.10,0,.18)),pose(.26,-.10,-.26,.06,-.10,lf=(-.05,0,-.20),rf=(.08,0,.16))]
clips['block_hit']=[dict(clips['block'][0]),pose(.065,-.23,-.48,-.18,-.25,lf=(-.07,0,-.16),rf=(.12,.035,.27)),pose(.16,-.18,-.38,-.08,-.18,lf=(-.07,0,-.16),rf=(.12,0,.27)),dict(clips['block'][0],t=.26)]
# Standard strikes share the same editable production approach. Impact is
# normalized to the actual clip's original startup, never an authoring constant.
for name,impact,duration,side in [('light',.30,.58,1),('light_reverse',.30,.58,-1),('heavy',.65,1.13,1),('thrust',.32,.60,1)]:
 low=.12 if name=='heavy' else .07
 clips[name]=[key(0),pose(impact*.64,-low,-side*.40,-.08,-side*.20,lf=(-.04,0,-.16),rf=(.06,.025,.17)),pose(impact*.85,-low,-side*.45,-.06,-side*.22,lf=(-.04,0,-.20),rf=(.06,0,.17)),pose(impact,-low*.8,side*.42,.13,side*.22,lf=(-.06,0,-.28),rf=(.08,0,.12)),pose(impact+.09,-low*.65,side*.48,.10,side*.24,lf=(-.06,0,-.28),rf=(.08,0,.12)),key(duration)]
clips['stomp']=[pose(0,-.08,-.12,-.14,-.06,lf=(-.06,.48,.20),rf=(.06,-.12,-.18)),pose(.07,-.22,.10,.20,.08,lf=(-.08,.48,.22),rf=(.08,-.20,-.18)),pose(.16,-.08,.14,-.08,.04,lf=(-.07,.28,.16),rf=(.07,.20,-.04)),pose(.35,0,0,-.08,0,lf=(-.06,.34,.14),rf=(.06,.30,-.08))]
if globals().get('AUTHORED_CLIPS_OVERRIDE'):
 clips=globals()['AUTHORED_CLIPS_OVERRIDE'] # Exported artist edits, captured before rebuilding the task scene.

# Empties are easy to edit in the Dope Sheet. One Action per move on a control
# armature keeps all channels together; no animation is hidden in driver code.
bpy.ops.object.armature_add()
controls=bpy.context.object; controls.name='Combat_Choreography_Controls'
controls.show_in_front=True
bpy.ops.object.mode_set(mode='EDIT')
controls.data.edit_bones.remove(controls.data.edit_bones[0])
for i,name in enumerate(DEFAULT):
 b=controls.data.edit_bones.new(name);b.head=(0,i*.15,0);b.tail=(0,i*.15,.1)
bpy.ops.object.mode_set(mode='OBJECT'); controls.hide_render=True
G=Matrix(((-1,0,0),(0,0,1),(0,1,0))) # game frame -> the inspected source's Blender frame
S=1.0/(2.4/1.77)
rest={b.name:b.matrix_local.copy() for b in rig.data.bones}
def set_global(name,mat):rig.pose.bones[name].matrix=mat; bpy.context.view_layer.update()
def solve(upper,lower,end,target,pole):
 a=rig.pose.bones[upper].matrix.translation.copy();b=rest[lower].translation;c=rest[end].translation
 la=(rest[upper].translation-b).length;lb=(b-c).length
 d=target-a;dist=min(max(d.length,abs(la-lb)+.001),la+lb-.002);d.normalize()
 bend=pole-a; bend-=d*bend.dot(d)
 if bend.length<.001:bend=Vector((0,-1,0))
 bend.normalize(); along=(la*la-lb*lb+dist*dist)/(2*dist)
 elbow=a+d*along+bend*math.sqrt(max(0,la*la-along*along))
 for bone,nextbone,goal in [(upper,lower,elbow),(lower,end,a+d*dist)]:
  pb=rig.pose.bones[bone];m=pb.matrix.copy();old=rig.pose.bones[nextbone].matrix.translation-m.translation
  q=old.rotation_difference(goal-m.translation);m=Matrix.Translation(m.translation)@q.to_matrix().to_4x4()@Matrix.Translation(-m.translation)@m;set_global(bone,m)
def preview(p):
 for pb in rig.pose.bones:pb.matrix_basis.identity()
 bpy.context.view_layer.update()
 for bone,rotation,shift in [('pelvis',p['hips'],p['hip']),('spine_01',[x*.62 for x in p['chest']],[0,0,0]),('spine_03',[x*.38 for x in p['chest']],[0,0,0]),('Head',[-p['chest'][0]*.25,-p['chest'][1]*.35,0],[0,0,0])]:
  pb=rig.pose.bones[bone];m=pb.matrix.copy();r=G@__import__('mathutils').Euler(rotation,'YXZ').to_matrix()@G.inverted();m=Matrix.Translation(m.translation+G@Vector(shift)*S)@r.to_4x4()@Matrix.Translation(-m.translation)@m;set_global(bone,m)
 grip=Vector(p['grip']);blade=Vector(p['blade']).normalized()
 for side in ['l','r']:
  foot=rest['foot_'+side].translation+G@Vector(p['left' if side=='l' else 'right'])*S
  solve('thigh_'+side,'calf_'+side,'foot_'+side,foot,G@Vector([-.22 if side=='l' else .22,.6,-1])*S)
  hand=grip if side=='r' else (grip-blade*.17 if p['twohand'][0]>.5 else Vector(p['support']))
  solve('upperarm_'+side,'lowerarm_'+side,'hand_'+side,G@hand*S,G@Vector([-1 if side=='l' else 1,1.65,-.35])*S)
 for pb in rig.pose.bones:
  if any(f in pb.name for f in ['index','middle','ring','pinky','thumb']):
   pb.rotation_mode='QUATERNION';pb.rotation_quaternion=Quaternion((1,0,0),-.38 if 'thumb' in pb.name else -.65)
def sample(keys,t):
 for a,b in zip(keys,keys[1:]):
  if t<=b['t']:
   u=max(0,min(1,(t-a['t'])/(b['t']-a['t'])));u=u*u*(3-2*u)
   return {k:[x+(y-x)*u for x,y in zip(a[k],b[k])] for k in DEFAULT}
 return {k:keys[-1][k] for k in DEFAULT}
for name,keys in clips.items():
 ca=bpy.data.actions.new(name+'__controls');ca.use_fake_user=True
 controls.animation_data_create();controls.animation_data.action=ca
 for k in keys:
  for channel in DEFAULT:
   pb=controls.pose.bones[channel]
   pb.location=k[channel];pb.keyframe_insert('location',frame=1+k['t']*FPS,group=channel)
 for fc in ca.fcurves:
  for kp in fc.keyframe_points:kp.interpolation='BEZIER';kp.handle_left_type='AUTO_CLAMPED';kp.handle_right_type='AUTO_CLAMPED'
 ba=bpy.data.actions.new(name+'__65bone_preview');ba.use_fake_user=True
 rig.animation_data_create();rig.animation_data.action=ba
 for frame in range(1,round(keys[-1]['t']*FPS)+2,2):
  preview(sample(keys,(frame-1)/FPS))
  for pb in rig.pose.bones:
   pb.rotation_mode='QUATERNION';pb.keyframe_insert('location',frame=frame,group=pb.name);pb.keyframe_insert('rotation_quaternion',frame=frame,group=pb.name)

payload={'schema':1,'fps':FPS,'frame':'existing visual, metres, Y up, -Z forward','clips':clips,'source':'Original local keyframes authored in Blender; existing CC0 65-bone review rig; native adapters retained.'}
RUNTIME.write_text(json.dumps(payload,separators=(',',':')))
scene=bpy.context.scene;scene.render.fps=FPS;scene.frame_start=1;scene.frame_end=229
rig.animation_data.action=bpy.data.actions['one_mind__65bone_preview'];controls.animation_data.action=bpy.data.actions['one_mind__controls'];scene.frame_set(22)
bpy.ops.wm.save_as_mainfile(filepath=str(WORK/'combat_choreography.blend'))
# Bone animations are staged for inspection only; runtime uses exported controls
# through the existing retargeter to preserve the Samurai's rest proportions.
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True)
for obj in bpy.context.scene.objects:
 if obj.type=='MESH' and any(m.type=='ARMATURE' and m.object==rig for m in obj.modifiers):obj.select_set(True)
bpy.context.view_layer.objects.active=rig
# The Blender exporter otherwise broadcasts control-only Armature Actions onto
# the review body as empty duplicate clips. Keep those editable Actions in the
# saved source, export only the thirteen real bone bakes, then reload controls.
control_names=[a.name for a in bpy.data.actions if a.name.endswith('__controls')]
for name in control_names:bpy.data.actions.remove(bpy.data.actions[name])
bpy.ops.export_scene.gltf(filepath=str(STAGE/'combat_choreography_preview.glb'),use_selection=True,export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_materials='NONE')
report={'blender':bpy.app.version_string,'rig_bones':len(rig.data.bones),'clips':{k:{'keys':len(v),'duration':v[-1]['t']} for k,v in clips.items()},'runtime_sha256':hashlib.sha256(RUNTIME.read_bytes()).hexdigest(),'preview_only':'Exported skeletal clips are for inspection, not native-bone track copying','rights':'Existing CC0 Universal Base review rig; original authored motion; no source clip imports or cloud operations'}
(STAGE/'blender-authoring-report.json').write_text(json.dumps(report,indent=2))
print(json.dumps(report,indent=2))
# Reload the saved task-owned source as a whole. Loading removed Actions back
# into the current dependency graph caused a Blender 4.2 native crash. A normal
# file reopen safely restores all editable controls and keeps the MCP timer.
bpy.ops.wm.open_mainfile(filepath=str(WORK/'combat_choreography.blend'))
