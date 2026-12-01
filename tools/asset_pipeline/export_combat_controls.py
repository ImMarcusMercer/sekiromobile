"""Export artist-edited control Action keys without replacing the source rig.

Run through the local Blender MCP after saving an edited task-owned .blend.
Set CONTROL_EXPORT_VALIDATE_ONLY=True to inspect without changing runtime data.
Runtime deliberately uses bounded smoothstep between pose keys; Bezier handles
are not exported. Changes to key times and values are preserved.
"""
from pathlib import Path
import bpy,json,math
ROOT=Path(__file__).resolve().parents[2]
assert bpy.context.scene.get('automation_service'),'Use the task-owned review source'
control=bpy.data.objects.get('Combat_Choreography_Controls')
assert control and control.type=='ARMATURE'
channels=[b.name for b in control.data.bones]
clips={}
for action in bpy.data.actions:
 if not action.name.endswith('__controls'):continue
 name=action.name.removesuffix('__controls')
 frames=sorted({float(p.co.x) for f in action.fcurves for p in f.keyframe_points})
 curves={(f.data_path,f.array_index):f for f in action.fcurves}
 keys=[]
 for frame in frames:
  key={'t':round((frame-1)/60.0,6)}
  for channel in channels:
   path='pose.bones['+json.dumps(channel)+'].location'
   key[channel]=[float(curves[(path,axis)].evaluate(frame)) for axis in range(3)]
   assert all(math.isfinite(v) for v in key[channel])
  keys.append(key)
 clips[name]=keys
assert len(clips)==13
payload={'schema':1,'fps':60,'frame':'existing visual, metres, Y up, -Z forward','clips':clips,'source':'Edited original local Blender control Actions; bounded pose-key interpolation; native adapters retained.'}
path=ROOT/'assets/characters/animations/combat_polish.json'
if globals().get('CONTROL_EXPORT_VALIDATE_ONLY',False):
 current=json.loads(path.read_text(encoding='utf-8'))['clips'];error=0.0
 for name,keys in clips.items():
  assert len(keys)==len(current[name])
  for a,b in zip(keys,current[name]):
   error=max(error,abs(a['t']-b['t']))
   for channel in channels:error=max(error,max(abs(x-y) for x,y in zip(a[channel],b[channel])))
 print('CONTROL EXPORT READ-ONLY VALIDATION:',len(clips),'editable Actions; maximum key deviation',error)
 assert error<.00001
else:
 path.write_text(json.dumps(payload,separators=(',',':')),encoding='utf-8')
 print('Exported edited control keys; run build_combat_polish.gd and all clearance/combat checks before use')
bpy.app.driver_namespace['mortal_blade_edited_control_keys']=clips
