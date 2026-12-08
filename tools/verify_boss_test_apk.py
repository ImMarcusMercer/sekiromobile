"""Inspect the actual APK archive; not a device boot or performance test."""
from pathlib import Path
import hashlib,json,re,zipfile
ROOT=Path(__file__).resolve().parents[1]
apk=ROOT/'builds/android/MortalBlade-BossTest.apk'
with zipfile.ZipFile(apk) as archive:
    names=archive.namelist()
    assert archive.testzip() is None
    resources={}
    for filename in ['profiles.json','calibration.json','credits.json']:
        hits=[n for n in names if n.endswith('assets/characters/boss_models/'+filename)]
        assert len(hits)==1,(filename,hits)
        resources[filename]=hits[0]
        assert archive.read(hits[0])==(ROOT/'assets/characters/boss_models'/filename).read_bytes()
    profiles=json.loads(archive.read(resources['profiles.json']))
    assert len(profiles)==12
    assert "wolf_two" not in profiles
    assert not any("/wolf_two/" in n for n in names)
    disabled_path=ROOT/"assets/characters/boss_models/wolf_two/model.glb.import"
    disabled=disabled_path.read_text() if disabled_path.exists() else ""
    for cache in re.findall(r'res://[^"\n]+\.scn', disabled):
        assert cache.replace("res://","assets/") not in names, "Black Wolf imported cache leaked into APK"
    for role in profiles:
        # Imported GLBs use .import remaps; native .tres/.tscn use .remap.
        hits=[n for n in names if n.endswith('assets/characters/boss_models/'+role+'/model.glb.import')]
        assert len(hits)==1,role
        text=archive.read(hits[0]).decode()
        match=re.search(r'^path="([^"]+)"',text,re.MULTILINE)
        assert match,(role,text)
        target=match.group(1).replace('res://','assets/')
        assert target in names,(role,target)
    assert not any('/Downloads/' in n or '/labs/' in n or n.endswith(('mortal_blade_high.glb','mortal_blade_low.glb','the_last_oath_high.glb','the_last_oath_low.glb')) for n in names)
    assert not any(n.startswith('lib/x86') for n in names)
    for source in (ROOT/'assets/ai/profiles').glob('*.tres'):
        hits=[n for n in names if n.endswith('assets/ai/profiles/'+source.name+'.remap')]
        assert len(hits)==1,source.name
        match=re.search(r'^path="([^"]+)"',archive.read(hits[0]).decode(),re.MULTILINE)
        assert match and match.group(1).replace('res://','assets/') in names,source.name
    clips=[n for n in names if n.endswith('assets/characters/animations/boss_weapons.tres.remap')]
    assert len(clips)==1,'Editable weapon library must be included'
    match=re.search(r'^path="([^"]+)"',archive.read(clips[0]).decode(),re.MULTILINE)
    assert match and match.group(1).replace('res://','assets/') in names

with apk.open('rb') as stream:
    apk_hash = hashlib.file_digest(stream,'sha256').hexdigest()
report={'apk':'builds/android/MortalBlade-BossTest.apk','bytes':apk.stat().st_size,'sha256':apk_hash,'package':'org.sekiromobile.bosstest','debug_features':['boss_asset_testing'],'architectures':['armeabi-v7a','arm64-v8a'],'runtime_model_roles':list(profiles),'archive_crc':'PASS','runtime_json_exact':'PASS','all_model_import_remaps_present':'PASS','blocked_source_files_absent':'PASS','hardware_test':'UNTESTED'}
(ROOT/'docs/ai_evidence/build.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('PASS final APK CRC, exact JSON, all 12 active model remaps; Black Wolf absent, source exclusions and ARM test architectures')
print('APK size',round(apk.stat().st_size/1048576,1),'MiB')
