from pathlib import Path
import json

ROOT=Path(__file__).resolve().parents[1]
sources=json.loads((ROOT/'art_source/boss_integration_runtime/sources.json').read_text(encoding='utf-8'))
profiles={}
for role,source in sources.items():
    if role == "wolf_two": continue # Removed from runtime after device performance test.
    bones={}
    if role in ['illusion','colossus','father']:
        for name in ['pelvis','spine_01','spine_02','spine_03','neck_01','Head']:
            bones[name]=name
        for side in ['l','r']:
            for part in ['clavicle','upperarm','lowerarm','hand','thigh','calf','foot']:
                bones[part+'_'+side]=part+'_'+side
            for digit in ['thumb','index','middle','ring','pinky']:
                for segment in range(1,4):bones[f'{digit}_0{segment}_{side}']=f'{digit}_0{segment}_{side}'
    elif role in ['warden_orc','mist']:
        bones.update(pelvis='Bip001 Pelvis_',spine_01='Bip001 Spine_',spine_02='Bip001 Spine1_',spine_03='Bip001 Spine2_' if role=='warden_orc' else 'Bip001 Spine1_',neck_01='Bip001 Neck_',Head='Bip001 Head_')
        for side in ['L','R']:
            for part,native in [('clavicle','Clavicle'),('upperarm','UpperArm'),('lowerarm','Forearm'),('hand','Hand'),('thigh','Thigh'),('calf','Calf'),('foot','Foot')]:bones[part+'_'+side.lower()]='Bip001 '+side+' '+native+'_'
            for digit,number in [('thumb','0'),('index','1'),('middle','2'),('ring','3'),('pinky','4')]:
                for segment in range(1,4):bones[f'{digit}_0{segment}_{side.lower()}']='Bip001 '+side+' Finger'+number+('' if segment==1 else str(segment-1))+'_'
    elif role=='warden_giant':
        bones.update(pelvis='spine_01',spine_01='spine.001_',spine_02='spine.002_',spine_03='spine.003_',neck_01='spine.004_',Head='spine.005_')
        for side in ['L','R']:
            for part,native in [('clavicle','shoulder'),('upperarm','upper_arm'),('lowerarm','forearm'),('hand','hand'),('thigh','thigh'),('calf','shin'),('foot','foot')]:bones[part+'_'+side.lower()]=native+'.'+side+'_'
            for digit in ['thumb','index','middle','ring','pinky']:
                for segment in range(1,4):bones[f'{digit}_0{segment}_{side.lower()}']=('' if digit=='thumb' else 'f_')+digit+'.0'+str(segment)+'.'+side+'_'
    elif role=='storm':
        bones.update(pelvis='CC_Base_Hip_',spine_01='CC_Base_Waist_',spine_02='CC_Base_Spine01_',spine_03='CC_Base_Spine02_',neck_01='CC_Base_NeckTwist01_',Head='CC_Base_Head_')
        for side in ['L','R']:
            for part,native in [('clavicle','Clavicle'),('upperarm','Upperarm'),('lowerarm','Forearm'),('hand','Hand'),('thigh','Thigh'),('calf','Calf'),('foot','Foot')]:bones[part+'_'+side.lower()]='CC_Base_'+side+'_'+native+'_'
            for digit,native in [('thumb','Thumb'),('index','Index'),('middle','Mid'),('ring','Ring'),('pinky','Pinky')]:
                for segment in range(1,4):bones[f'{digit}_0{segment}_{side.lower()}']='CC_Base_'+side+'_'+native+str(segment)+'_'
    elif role=='veil':
        bones.update(pelvis='J_Bip_C_Hips_',spine_01='J_Bip_C_Spine_',spine_02='J_Bip_C_Chest_',spine_03='J_Bip_C_UpperChest_',neck_01='J_Bip_C_Neck_',Head='J_Bip_C_Head_')
        for side in ['L','R']:
            for part,native in [('clavicle','Shoulder'),('upperarm','UpperArm'),('lowerarm','LowerArm'),('hand','Hand'),('thigh','UpperLeg'),('calf','LowerLeg'),('foot','Foot')]:bones[part+'_'+side.lower()]='J_Bip_'+side+'_'+native+'_'
            for digit,native in [('thumb','Thumb'),('index','Index'),('middle','Middle'),('ring','Ring'),('pinky','Little')]:
                for segment in range(1,4):bones[f'{digit}_0{segment}_{side.lower()}']='J_Bip_'+side+'_'+native+str(segment)+'_'
    elif role=='demon':
        bones.update(pelvis='Hips_',spine_01='Spine02_',spine_02='Spine01_',spine_03='Spine_',neck_01='neck_',Head='Head_')
        for side,native in [('l','Left'),('r','Right')]:
            for part,suffix in [('clavicle','Shoulder'),('upperarm','Arm'),('lowerarm','ForeArm'),('hand','Hand'),('thigh','UpLeg'),('calf','Leg'),('foot','Foot')]:bones[part+'_'+side]=native+suffix+'_'
    profiles[role]={'bones':bones,'kind':'quadruped' if role.startswith('wolf') else 'dragon' if role=='dragon' else 'bridge' if role=='guardian' else 'humanoid',
                    'unarmed':role in ['colossus','demon'], 'model':'res://assets/characters/boss_models/'+role+'/model.glb',
                    'source':source['source_file']}
(ROOT/'assets/characters/boss_models/profiles.json').write_text(json.dumps(profiles,indent=2),encoding='utf-8')
print('Generated',len(profiles),'runtime role profiles')
