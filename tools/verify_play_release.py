"""Inspect a signed versioned AAB without creating a redundant universal APK."""
from pathlib import Path
from compression import zstd
import argparse,hashlib,json,os,re,ssl,struct,subprocess,xml.etree.ElementTree as ET,zipfile

ROOT=Path(__file__).resolve().parents[1]
JAVA=Path('C:/Program Files/Java/jdk-23/bin/java.exe')
KEYTOOL=JAVA.with_name('keytool.exe')
OUT=ROOT/'builds/android'
ANDROID='{http://schemas.android.com/apk/res/android}'

def digest(stream):return hashlib.file_digest(stream,'sha256').hexdigest()

def main():
    parser=argparse.ArgumentParser();parser.add_argument('bundle',type=Path);args=parser.parse_args()
    bundle=args.bundle.resolve();prefix=bundle.stem
    info=json.loads(bundle.with_name(prefix+'-build-info.json').read_text(encoding='utf-8-sig'))
    def run(log,*command):
        result=subprocess.run(command,cwd=ROOT,capture_output=True,text=True,encoding='utf-8',errors='replace')
        (OUT/(prefix+'-'+log)).write_text(result.stdout+result.stderr,encoding='utf-8')
        assert result.returncode==0,(log,result.returncode)
        return result.stdout
    jar=OUT/'tools/bundletool-all-1.18.3.jar'
    run('bundletool-validation.txt',str(JAVA),'-jar',str(jar),'validate','--bundle='+str(bundle))
    manifest=run('manifest.xml',str(JAVA),'-jar',str(jar),'dump','manifest','--bundle='+str(bundle),'--module=base')
    xml=ET.fromstring(manifest)
    assert xml.attrib['package']==info['package']=='com.marcus.mortalblade'
    assert int(xml.attrib[ANDROID+'versionCode'])==info['version_code']
    assert xml.attrib[ANDROID+'versionName']==info['version']
    app=xml.find('application');sdk=xml.find('uses-sdk')
    assert app is not None and app.get(ANDROID+'debuggable','false')!='true'
    assert sdk.get(ANDROID+'minSdkVersion')=='24' and sdk.get(ANDROID+'targetSdkVersion')=='36'
    def certificate(path,label):
        data=run(label,str(KEYTOOL),'-printcert','-jarfile',str(path),'-rfc')
        pem=re.search(r'-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----',data,re.S)[0]
        return hashlib.sha256(ssl.PEM_cert_to_DER_cert(pem)).hexdigest()
    signer=certificate(bundle,'certificate.pem')
    previous=OUT/'MortalBlade.aab'
    assert certificate(previous,'previous-certificate.pem')==signer,'Upload certificate changed'
    template=Path(os.environ['APPDATA'])/'Godot/export_templates/4.7.2.stable/android_release.apk'
    libs={}
    with zipfile.ZipFile(bundle) as archive,zipfile.ZipFile(template) as engine:
        assert archive.testzip() is None
        names=archive.namelist();resources={}
        for name in names:
            if '/assets/' not in name or name.endswith('/'):continue
            resource=name.split('/assets/',1)[1]
            assert resource not in resources,resource
            resources[resource]=name
        assert b'boss_asset_testing' not in archive.read(resources['project.binary'])
        for resource in resources:
            assert not resource.startswith(tuple(f+'/' for f in ['todelete','cicd-demo','asset_staging','art_sources','scenes/visual_tests','Downloads','labs','backend','builds','docs','tests','tools']))
            assert not resource.endswith(('.keystore','.jks','.key','.env','.blend','.blend1'))
            assert '/wolf_two/' not in resource
            assert not resource.endswith(('mortal_blade_high.glb','mortal_blade_low.glb','the_last_oath_high.glb','the_last_oath_low.glb'))
        def remap(resource):
            assert resource in resources,resource
            text=archive.read(resources[resource]).decode()
            path=re.search(r'^path="([^"]+)"',text,re.M)[1].removeprefix('res://')
            assert path in resources,(resource,path)
            return resources[path]
        def tokens(script):
            data=archive.read(remap('scripts/'+script+'.gd.remap'));assert data[:4]==b'GDSC'
            return zstd.decompress(data[12:]) if struct.unpack_from('<I',data,8)[0] else data[12:]
        def includes(data,literal):
            return literal.encode() in data or bytes(c^0xb6 for c in literal.encode('utf-32-le')) in data
        assert includes(tokens('network_manager'),info['network_contract'])
        for script,literals in {
            'lightning_state':['lightning_caught','lightning_return','lightning_landed_unreturned','lightning_shock'],
            'fighter':['ENEMY_BLOCK_PROTECTION','oath_hovering','lightning'],
            'oath_equipment':['StormlockSidearm','gun_muzzle'],
            'game_session':['is_debug_build','boss_asset_testing','start_sandbox','demo_mode_available','start_demo','ERR_UNAUTHORIZED'],
            'ui/results/battle_results':['BATTLE ANALYSIS','Battle Details','REWARDS EARNED'],
        }.items():
            data=tokens(script)
            for literal in literals:assert includes(data,literal),(script,literal)
        for resource in ['assets/weapons/oath/stormlock_sidearm.glb.import','assets/sounds/sfx/oath_sidearm.wav.import']:
            remap(resource)
        for resource in ['assets/characters/animations/boss_reference_motion.tres','assets/characters/animations/oath_choreography.tres']:
            assert resource in resources or resource+'.remap' in resources,resource
        profiles=json.loads(archive.read(resources['assets/characters/boss_models/profiles.json']))
        assert 'wolf_two' not in profiles
        excluded=ROOT/'assets/characters/boss_models/wolf_two/model.glb.import'
        if excluded.exists():
            for path in re.findall(r'res://[^"\n]+\.scn',excluded.read_text()):assert path.removeprefix('res://') not in resources
        for name in names:
            if not name.endswith('.so'):continue
            with archive.open(name) as stream:
                header=stream.read(64);assert header[:4]==b'\x7fELF'
                bits=header[4];endian='<' if header[5]==1 else '>'
                offset=struct.unpack_from(endian+('Q' if bits==2 else 'I'),header,32 if bits==2 else 28)[0]
                size,count=struct.unpack_from(endian+'HH',header,54 if bits==2 else 42)
                stream.seek(offset);align=[]
                for index in range(count):
                    segment=stream.read(size)
                    if struct.unpack_from(endian+'I',segment)[0]==1:align.append(struct.unpack_from(endian+('Q' if bits==2 else 'I'),segment,48 if bits==2 else 28)[0])
            assert bits!=2 or min(align)>=16384,name
            with archive.open(name) as stream:current=digest(stream)
            suffix='lib/'+name.split('/lib/',1)[1]
            assert suffix in engine.namelist(),suffix
            with engine.open(suffix) as stream:assert current==digest(stream),'Non-release engine '+name
            libs[name]={'sha256':current,'minimum_load_alignment':min(align),'64_bit':bits==2}
        assert {n.split('/lib/')[1].split('/')[0] for n in libs}=={'arm64-v8a','armeabi-v7a','x86_64'}
    with bundle.open('rb') as stream:sha=digest(stream)
    assert sha==info['sha256'] and bundle.stat().st_size==info['bytes']
    report={**info,'bundletool_validation':'PASS','archive_crc':'PASS','manifest_release':'PASS','upload_certificate_sha256':signer,
            'certificate_continuity':'MATCH previous Play bundle','release_engine_libraries':'MATCH official release template',
            'native_libs':libs,'compiled_latest_combat':'PASS','latest_sidearm_and_audio':'PRESENT',
            'dev_demo_and_free_mode':'UNAVAILABLE by release engine and no test feature; guarded entry points and menu gates retained',
            'excluded_source_research_keys_and_black_wolf':'ABSENT','device_boot':'NOT TESTED','play_upload':'NOT PERFORMED'}
    (OUT/(prefix+'-verification.json')).write_text(json.dumps(report,indent=2),encoding='utf-8')
    paths=[ROOT/'project.godot',ROOT/'export_presets.cfg']+list((ROOT/'scripts').rglob('*.gd'))
    paths += [ROOT/p for p in ['assets/weapons/oath/stormlock_sidearm.glb','assets/sounds/sfx/oath_sidearm.wav','assets/characters/animations/boss_reference_motion.tres','assets/characters/animations/oath_choreography.tres']]
    (OUT/(prefix+'-source-manifest.json')).write_text(json.dumps({p.relative_to(ROOT).as_posix():digest(p.open('rb')) for p in paths},indent=2))
    print('PASS signed Play bundle: package/version, release engine, certificate continuity, 16KB ELF alignment, content and dev/free-mode gates')
    print('Bundle:',bundle,'bytes:',bundle.stat().st_size,'SHA256:',sha)

if __name__=='__main__':main()
