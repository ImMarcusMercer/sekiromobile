"""Original two-boss control choreography, editable in Blender; no imported clips.

Run with installed Blender --background --factory-startup --python this_file.
Godot keeps the native skeleton, IK, collision and combat event clocks.
"""
from pathlib import Path
import json, bpy
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'art_sources/boss_reference'; OUT.mkdir(parents=True,exist_ok=True)
RUNTIME=ROOT/'assets/characters/animations'; RUNTIME.mkdir(parents=True,exist_ok=True)
# Each pose: chest anticipation/follow-through, hand anticipation/contact,
# blade anticipation/contact. Coordinates are existing Godot visual space.
POSES={
 'diagonal':([-.08,-.45,-.04],[.16,.46,.03],[.42,1.93,-.22],[.13,1.65,-.64],[.5,.8,-.3],[-.75,-.15,-.65]),
 'reverse':([.05,.40,.03],[.10,-.40,-.03],[-.22,1.65,-.44],[.25,1.69,-.58],[-.7,.4,-.5],[.8,.1,-.55]),
 'overhead':([-.13,-.16,-.02],[.23,.15,.02],[.13,2.08,-.08],[.12,1.66,-.62],[.05,.95,.2],[.1,-.7,-.7]),
 'broad':([-.06,-.55,-.04],[.14,.55,.05],[.34,1.63,-.26],[.13,1.58,-.65],[-.9,.05,-.4],[.9,.02,-.4]),
 'rising':([.15,.28,.02],[-.10,-.3,-.02],[.30,1.23,-.43],[.14,1.94,-.52],[.6,-.55,-.5],[-.4,.8,-.4]),
 'thrust':([-.04,-.30,-.02],[.13,.12,.02],[.37,1.54,-.30],[.12,1.62,-.70],[.1,.03,-1],[.05,.02,-1]),
 'draw':([.09,-.30,.03],[.13,-.48,-.03],[-.16,1.35,-.38],[.16,1.76,-.58],[.2,-.2,-.95],[.85,.1,-.5]),
 'palm':([-.04,-.20,0],[.13,.2,0],[.33,1.46,-.28],[.22,1.53,-.66],[.2,.8,-.4],[.3,.6,-.7]),
 'low_sweep':([.15,-.58,-.06],[.18,.60,.08],[.31,1.0,-.30],[.12,1.13,-.55],[-.9,.05,-.4],[.9,.03,-.4]),
 'wind':([-.13,-.14,0],[.22,.13,0],[.12,2.10,-.08],[.12,1.70,-.60],[.05,.98,.1],[.1,-.7,-.7]),
 'volley':([-.03,-.18,0],[.07,-.11,0],[.30,1.63,-.32],[.30,1.66,-.28],[0,.15,-1],[0,.15,-1]),
 'lightning':([-.16,-.22,-.03],[.25,.30,.05],[.16,2.06,-.12],[.12,1.70,-.61],[.1,.98,.05],[.15,-.7,-.7]),
 'leap':([-.15,-.10,0],[.23,.12,.02],[.12,2.08,-.12],[.12,1.67,-.62],[.1,.97,.05],[.1,-.7,-.7]),
}
BASE={'hip':[0,0,0],'hips':[0,0,0],'chest':[0,0,0],'left':[0,0,0],'right':[0,0,0],
      'toes':[0,0,0],'grip':[.37,1.55,-.35],'blade':[0,.7,-.7],'support':[.2,1.48,-.40]}
def blend(a,b,t):return list(Vector(a).lerp(Vector(b),t))
clips={}
for name,(coil,finish,hand0,hand1,blade0,blade1) in POSES.items():
    sign=-1 if name in ['reverse','rising'] else 1
    crouch=.13 if name=='low_sweep' else (.14 if name=='overhead' else (.10 if name in ['draw','leap'] else .055))
    keys=[]
    # Distinct preparation, held load, explosive release, overshoot and recovery.
    for t,load,release,settle in [(0,0,0,0),(.30,1,0,0),(.78,1,0,0),(1,0,1,0),(1.12,0,1,.12),(1.45,0,0,1)]:
        k={c:list(v) for c,v in BASE.items()};k['t']=t
        if t<1:
            k['chest']=blend([0,0,0],coil,load)
            k['hips']=[-.02*load,coil[1]*.36*load,coil[2]*.25*load]
            k['hip']=[-.018*sign*load,-crouch*load,.035*load]
            k['left']=[-.025*load,0,.07*load]
            k['right']=[.025*load,.08*load if t==.30 else 0,-.10*load]
            k['toes']=[-.07*load,.12*load,0]
            k['grip']=blend(BASE['grip'],hand0,load);k['blade']=blend(BASE['blade'],blade0,load)
        else:
            weight=1-settle
            k['chest']=blend([0,0,0],finish,weight)
            k['hips']=[.02*weight,finish[1]*.42*weight,finish[2]*.25*weight]
            k['hip']=[.025*sign*weight,-crouch*.65*weight,-.045*weight]
            k['left']=[-.02*weight,0,.10*weight];k['right']=[.02*weight,0,-.13*weight]
            k['toes']=[.10*weight,-.08*weight,0]
            k['grip']=blend(BASE['grip'],hand1,weight);k['blade']=blend(BASE['blade'],blade1,weight)
        k['support']=list(Vector(k['grip'])-Vector(k['blade']).normalized()*.17)
        if name=='lightning':
            k['left'][1]=.40*(load if t<1 else (1-settle)*.45)
            k['right'][1]=.28*(load if t<1 else (1-settle)*.60)
            k['left'][2]+=.18*(load if t<1 else (1-settle)*.45)
        keys.append(k)
    clips[name]=keys
data={'provenance':'Original control actions authored locally; reference footage studied, no source animation extracted.',
      'space':'Godot visual frame, Y up, metres; normalized contact at t=1; no root displacement or damage tracks.', 'clips':clips}
(RUNTIME/'boss_reference_motion.json').write_text(json.dumps(data,indent=2))

bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.ops.object.armature_add();rig=bpy.context.object;rig.name='BossReference_EditableControls'
bpy.ops.object.mode_set(mode='EDIT');rig.data.edit_bones.remove(rig.data.edit_bones[0])
for channel,position in BASE.items():
    bone=rig.data.edit_bones.new(channel);bone.head=(position[0],-position[2],position[1]) if channel in ['grip','support'] else (0,0,0)
    bone.tail=bone.head+Vector((0,0,.2))
bpy.ops.object.mode_set(mode='OBJECT')
for name,keys in clips.items():
    action=bpy.data.actions.new('reference_'+name);rig.animation_data_create();rig.animation_data.action=action
    for key in keys:
        for channel in BASE:
            bone=rig.pose.bones[channel];v=key[channel]
            if channel in ['hips','chest','toes']:
                bone.rotation_mode='XYZ';bone.rotation_euler=v;bone.keyframe_insert('rotation_euler',frame=key['t']*60)
            else:
                bone.location=v;bone.keyframe_insert('location',frame=key['t']*60)
    action.use_fake_user=True
    action['contact_frame']=60
    action['purpose']='Editable Godot-space control values; existing native humanoid IK consumes these channels.'
bpy.context.scene.render.fps=60;bpy.context.scene.frame_end=87
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'boss_reference_controls.blend'))
print('Authored',len(clips),'original control actions; saved editable Blender source and runtime JSON')
