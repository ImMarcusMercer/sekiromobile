"""Stage assigned source geometry unchanged; no polygon reduction or source edits."""
from pathlib import Path
import hashlib, json, shutil, struct

ROOT = Path(__file__).resolve().parents[1]
SOURCES = {
 'warden_orc':'gate_warden_1_low.glb', 'warden_giant':'gate_warden_2_low.glb',
 'storm':'storm_heir_low_quality.glb', 'illusion':'hall_of_echoes_low.glb',
 'colossus':'colossus_low.glb', 'mist':'mist_sentinel_low.glb', 'father':'dusk_father.glb',
 'guardian':'bridge_guardian_low.glb', 'dragon':'sky_dragon_low.glb',
 'veil':'veil_dancer_low.glb', 'wolf_one':'twin_beasts_1.glb',
 'demon':'ash_demon_low.glb',
}
AUTO = {'illusion', 'colossus', 'father'}
records = {}
for role, filename in SOURCES.items():
    path = ROOT/'Downloads/new assets'/filename
    raw = path.read_bytes()
    size = struct.unpack_from('<I',raw,12)[0]
    data = json.loads(raw[20:20+size])
    destination = ROOT/'assets/characters/boss_models'/role
    destination.mkdir(parents=True, exist_ok=True)
    if role not in AUTO:
        if role == 'wolf_one':
            # Model-only prototype; NONE of the 98 unexplained clips is retained.
            data.pop('animations', None)
            data['asset'].setdefault('extras',{})['modifications'] = 'All 98 supplied animations removed. Runtime uses newly authored quadruped motion; original mesh/skin unchanged. Prototype provenance review remains open.'
            used=set()
            for mesh in data['meshes']:
                for primitive in mesh['primitives']:
                    used.update(primitive['attributes'].values())
                    if 'indices' in primitive: used.add(primitive['indices'])
                    for morph in primitive.get('targets',[]):used.update(morph.values())
            for skin in data['skins']:used.add(skin['inverseBindMatrices'])
            remap={old:new for new,old in enumerate(sorted(used))}
            data['accessors']=[data['accessors'][i] for i in sorted(used)]
            for mesh in data['meshes']:
                for primitive in mesh['primitives']:
                    primitive['attributes']={k:remap[v] for k,v in primitive['attributes'].items()}
                    if 'indices' in primitive:primitive['indices']=remap[primitive['indices']]
                    for morph in primitive.get('targets',[]):
                        for key in morph:morph[key]=remap[morph[key]]
            for skin in data['skins']:skin['inverseBindMatrices']=remap[skin['inverseBindMatrices']]
            used_views=sorted({a['bufferView'] for a in data['accessors']}|{i['bufferView'] for i in data.get('images',[])})
            view_map={old:new for new,old in enumerate(used_views)}
            old_binary=raw[28+size:];binary=bytearray();views=[]
            for old in used_views:
                view=dict(data['bufferViews'][old]);start=view.get('byteOffset',0)
                binary.extend(b'\0'*(-len(binary)%4))
                payload=old_binary[start:start+view['byteLength']]
                view.update(buffer=0,byteOffset=len(binary));views.append(view);binary.extend(payload)
            for accessor in data['accessors']:accessor['bufferView']=view_map[accessor['bufferView']]
            for image in data.get('images',[]):image['bufferView']=view_map[image['bufferView']]
            data['bufferViews']=views;data['buffers']=[{'byteLength':len(binary)}]
            encoded = json.dumps(data,separators=(',',':')).encode()
            encoded += b' ' * (-len(encoded)%4)
            binary.extend(b'\0'*(-len(binary)%4))
            chunks = struct.pack('<II',len(encoded),0x4e4f534a)+encoded+struct.pack('<II',len(binary),0x004e4942)+binary
            (destination/'model.glb').write_bytes(struct.pack('<III',0x46546c67,2,12+len(chunks))+chunks)
        else:
            shutil.copy2(path,destination/'model.glb')
    records[role] = {'source_file':filename,'source_sha256':hashlib.sha256(raw).hexdigest(),
                     'attribution':data['asset'].get('extras',{}),'auto_rig_required':role in AUTO,
                     'triangle_policy':'Original full geometry; no decimation. Supplied low texture version where available.',
                     'animation_policy':'Original gameplay clips retargeted; wolf source clips removed, original quadruped motion only.'}
out = ROOT/'art_source/boss_integration_runtime'
out.mkdir(parents=True,exist_ok=True)
(out/'sources.json').write_text(json.dumps(records,indent=2,ensure_ascii=False),encoding='utf-8')
print('Staged',len(SOURCES)-len(AUTO),'native-skinned sources;',len(AUTO),'automatic rigs pending. Blocked Last Oath/Mortal Blade not copied.')
