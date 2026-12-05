"""Run in the editable source's Blender Python console to export edited controls.

Does not export native bone rotations. Existing Godot IK/retargeting remains
responsible for each character's proportions and contacts.
"""
from pathlib import Path
import bpy,json
ROOT=Path(__file__).resolve().parents[2]
path=ROOT/'assets/characters/animations/menu/menu_cinematic.json'
data=json.loads(path.read_text())
controls=bpy.data.objects['Menu_Cinematic_Controls']
action=bpy.data.actions['menu_cinematic_idle__controls']
start,end=action.frame_range
fps=30
keys=[]
for frame in range(round(start),round(end)+1):
    key={'t':(frame-start)/fps}
    for name in data['keys'][0]:
        if name=='t':continue
        curves=[action.fcurves.find(f'pose.bones["{name}"].location',index=i) for i in range(3)]
        assert all(curves),f'Missing control curves: {name}'
        key[name]=[float(curve.evaluate(frame)) for curve in curves]
    keys.append(key)
assert len(keys)>1
for name in keys[0]:
    if name!='t':assert max(abs(a-b) for a,b in zip(keys[0][name],keys[-1][name]))<.0001,f'Loop endpoint mismatch: {name}'
data['keys']=keys;data['duration']=(end-start)/fps
path.write_text(json.dumps(data,indent=2)+'\n')
print(f'Exported {len(keys)} edited control samples. Rerun menu_cinematic_smoke and inspect both models in Godot.')
