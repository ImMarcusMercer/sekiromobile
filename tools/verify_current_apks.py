"""Inspect current APKs, compiled code and signing receipts; no device boot claim."""
from pathlib import Path
from compression import zstd
import hashlib
import json
import os
import re
import struct
import zipfile

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'builds/android'


def log(name):
    data = (OUT / name).read_bytes()
    return data.decode('utf-16' if data.startswith((b'\xff\xfe', b'\xfe\xff')) else 'utf-8-sig')


def digest_stream(stream):
    return hashlib.file_digest(stream, 'sha256').hexdigest()


def verify(flavor):
    test = flavor == 'test'
    meta = json.loads((OUT / ('boss-test-build-info.json' if test else 'build-info.json')).read_text(encoding='utf-8-sig'))
    package = 'org.sekiromobile.bosstest' if test else 'com.marcus.mortalblade'
    filename = 'MortalBlade-BossTest.apk' if test else 'MortalBlade.apk'
    assert meta['file'] == filename and meta['package'] == package
    assert meta['version'] == '1.8.2' and meta['version_code'] == 13
    prefix = 'boss-test-' if test else ''
    badging = log(prefix + ('package.txt' if test else 'package-verification.txt'))
    assert f"name='{package}' versionCode='{meta['version_code']}' versionName='{meta['version']}'" in badging
    assert "sdkVersion:'24'" in badging and "targetSdkVersion:'36'" in badging
    assert ('application-debuggable' in badging) == test
    for permission in ['android.permission.INTERNET', 'android.permission.ACCESS_NETWORK_STATE']:
        assert permission in badging
    signature = log('boss-test-signature.txt' if test else 'signature-verification.txt')
    previous = log('boss-test-previous-certificate.txt' if test else 'previous-playtest-certificate.txt')
    certificate = r'certificate SHA-256 digest:\s*([a-f0-9]{64})'
    assert re.search(certificate,signature)[1] == re.search(certificate,previous)[1]
    assert 'Verified using v2 scheme (APK Signature Scheme v2): true' in signature
    assert 'Verification successful' in log('boss-test-alignment.txt' if test else 'apk-alignment.txt')
    path = OUT / filename
    with path.open('rb') as stream:
        sha = digest_stream(stream)
    assert sha == meta['sha256'] and path.stat().st_size == meta['bytes']
    template = Path(os.environ['APPDATA'])/'Godot/export_templates/4.7.2.stable'/('android_debug.apk' if test else 'android_release.apk')
    with zipfile.ZipFile(path) as apk, zipfile.ZipFile(template) as engine:
        names = set(apk.namelist())
        assert apk.testzip() is None
        for abi in meta['architectures']:
            lib = f'lib/{abi}/libgodot_android.so'
            with apk.open(lib) as actual, engine.open(lib) as expected:
                assert digest_stream(actual) == digest_stream(expected), abi
            # Both 64-bit ABIs must retain 16KB-capable ELF LOAD segments.
            if abi in ['arm64-v8a','x86_64']:
                with apk.open(lib) as stream:
                    header = stream.read(64)
                    assert header[:5] == b'\x7fELF\x02'
                    offset = struct.unpack_from('<Q',header,32)[0]
                    size,count = struct.unpack_from('<HH',header,54)
                    stream.seek(offset)
                    for i in range(count):
                        segment = stream.read(size)
                        if struct.unpack_from('<I',segment)[0] == 1:
                            assert struct.unpack_from('<Q',segment,48)[0] >= 16384
        if test: assert not any(n.startswith('lib/x86') for n in names)
        assert (b'boss_asset_testing' in apk.read('assets/project.binary')) == test
        assert not any(n.startswith(tuple('assets/'+p+'/' for p in ['asset_staging','art_sources','scenes/visual_tests','Downloads','labs','backend','builds','docs','tests','tools'])) for n in names)
        assert not any(n.endswith(('.keystore','.jks','.key','.env','.blend','.blend1')) for n in names)
        assert not any(n.endswith(('mortal_blade_high.glb','mortal_blade_low.glb','the_last_oath_high.glb','the_last_oath_low.glb')) for n in names)

        def remap(resource):
            name = 'assets/'+resource
            assert name in names, name
            match = re.search(r'^path="([^"]+)"',apk.read(name).decode(),re.M)
            assert match, name
            target = match[1].replace('res://','assets/')
            assert target in names, target
            return target

        def tokens(script):
            data = apk.read(remap('scripts/'+script+'.gd.remap'))
            assert data[:4] == b'GDSC'
            decoded_size = struct.unpack_from('<I',data,8)[0]
            return zstd.decompress(data[12:]) if decoded_size else data[12:]

        code = tokens('network_manager')
        assert meta['network_contract'].encode() in code
        for script, literals in {
            'fighter': ['posture_reset_pending','head_stomp','counter_approach_left'],
            'fighter_animations': ['align_sweep_windup'],
            'reference_combat_motion': ['mortal_draw','dragon_flash'],
            'ai/boss_read_counter': ['father_backstab_commit','mikiri_captor'],
            'skill_catalog': ['mortal_draw','6.5m'],
            'game_session': ['boss_asset_testing','start_sandbox'],
            'combat_camera': ['fall_protection'],
        }.items():
            data = tokens(script)
            for literal in literals:
                # GDSC constants contain plain strings; identifiers use XOR'd
                # UTF-32. Check either representation in the decoded tokens.
                identifier = bytes(value ^ 0xb6 for value in literal.encode('utf-32-le'))
                assert literal.encode() in data or identifier in data,(script,literal)
        shader = 'assets/assets/shaders/wind_wave.gdshader'
        assert apk.read(shader) == (ROOT/'assets/shaders/wind_wave.gdshader').read_bytes()
        remap('assets/ui/icons/mortal_draw.svg.import')
        profiles = json.loads(apk.read('assets/assets/characters/boss_models/profiles.json'))
        assert len(profiles) == 12 and 'wolf_two' not in profiles
        for name in ['profiles.json','calibration.json','credits.json']:
            resource = 'assets/characters/boss_models/'+name
            assert apk.read('assets/'+resource) == (ROOT/resource).read_bytes()
        for role in profiles: remap(f'assets/characters/boss_models/{role}/model.glb.import')
        assert not any('/wolf_two/' in n for n in names)
        disabled = ROOT/'assets/characters/boss_models/wolf_two/model.glb.import'
        if disabled.exists():
            for cache in re.findall(r'res://[^"\n]+\.scn',disabled.read_text()): assert cache.replace('res://','assets/') not in names
        maps = list((ROOT/'assets/environments/map_pass2').rglob('*.glb.import'))
        assert len(maps) == 60
        for source in maps: remap(source.relative_to(ROOT).as_posix())
    report = {**meta,'archive_crc':'PASS','signature_continuity':'MATCH previous '+('Test APK' if test else 'official PlayTest APK'),
        'engine_libraries':'MATCH official '+('debug' if test else 'release')+' template',
        'zip_alignment_16kb':'PASS','elf_64bit_load_alignment_16kb':'PASS',
        'compiled_current_combat_code':'PASS; decoded GDSC tokens checked',
        'dev_and_free_mode':'ENABLED by debug engine + boss_asset_testing' if test else 'HIDDEN by release engine + no test feature',
        'map_models':len(maps),'active_model_roles':list(profiles),'black_wolf_and_restricted_sources':'ABSENT',
        'source_research_private_keys':'ABSENT','device_install_and_boot':'NOT TESTED'}
    (OUT/('boss-test-verification.json' if test else 'release-verification.json')).write_text(json.dumps(report,indent=2)+'\n')
    print('PASS',filename,meta['version'],meta['version_code'],f'{path.stat().st_size/1048576:.1f} MiB',report['dev_and_free_mode'])
    return report


if __name__ == '__main__':
    verify('production')
    verify('test')
