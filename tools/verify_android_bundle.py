"""Validate the Play bundle and generate a separately named signed phone-test APK."""
import hashlib
import json
from pathlib import Path
import re
import struct
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'builds/android'
JAVA = Path('C:/Program Files/Java/jdk-23/bin/java.exe')
BUNDLETOOL = OUT / 'tools/bundletool-all-1.18.3.jar'
BUNDLE = OUT / 'MortalBlade.aab'
SIGNING = Path.home() / '.android/mortal-blade-upload'


def bundletool(log, *args):
    result = subprocess.run([str(JAVA), '-jar', str(BUNDLETOOL), *args], cwd=ROOT,
                            capture_output=True, text=True, encoding='utf-8', errors='replace')
    (OUT / log).write_text(result.stdout + result.stderr, encoding='utf-8')
    assert result.returncode == 0, f'Validation failed: {log}'
    return result.stdout


def main():
    bundletool('bundletool-validation.txt', 'validate', '--bundle='+str(BUNDLE))
    manifest = bundletool('bundle-manifest.xml', 'dump', 'manifest', '--bundle='+str(BUNDLE), '--module=base')
    assert 'package="com.marcus.mortalblade"' in manifest
    assert 'android:versionCode="11"' in manifest and 'android:versionName="1.8.0"' in manifest
    assert 'android:debuggable="true"' not in manifest
    libs = {}
    with zipfile.ZipFile(BUNDLE) as archive:
        assert archive.testzip() is None
        names = archive.namelist()
        assert not any('/wolf_two/' in n or n.endswith('mortal_blade_high.glb') for n in names)
        for folder in ['backend','art_sources','tests','tools','Downloads','labs','docs','builds']:
            assert not any('/assets/'+folder+'/' in n for n in names), folder
        project = next(n for n in names if n.endswith('/project.binary'))
        assert b'boss_asset_testing' not in archive.read(project)
        for script in ['scripts/player_arsenal.gd.remap','scripts/ai/boss_read_counter.gd.remap']:
            assert any(n.endswith('/assets/'+script) for n in names), script
        for name in names:
            if not name.endswith('.so'):
                continue
            data = archive.read(name)
            bits = data[4]
            endian = '<' if data[5] == 1 else '>'
            offset = struct.unpack_from(endian+('Q' if bits == 2 else 'I'), data, 32 if bits == 2 else 28)[0]
            size, count = struct.unpack_from(endian+'HH', data, 54 if bits == 2 else 42)
            alignments = [struct.unpack_from(endian+('Q' if bits == 2 else 'I'), data, offset+i*size+(48 if bits == 2 else 28))[0]
                          for i in range(count) if struct.unpack_from(endian+'I', data, offset+i*size)[0] == 1]
            assert bits == 1 or min(alignments) >= 16384, name
            libs[name] = {'minimum_load_alignment': min(alignments), '64_bit': bits == 2,
                          'sha256': hashlib.sha256(data).hexdigest()}
    bundletool('bundle-apks-build.log', 'build-apks', '--bundle='+str(BUNDLE),
               '--output='+str(OUT/'MortalBlade-playtest.apks'), '--mode=universal', '--overwrite',
               '--ks='+str(SIGNING/'mortalblade-upload.keystore'), '--ks-key-alias=mortalblade-upload',
               '--ks-pass=file:'+str(SIGNING/'upload-password.txt'), '--key-pass=file:'+str(SIGNING/'upload-password.txt'))
    apk = OUT/'MortalBlade-PlayTest.apk'
    with zipfile.ZipFile(OUT/'MortalBlade-playtest.apks') as archive:
        apk.write_bytes(archive.read('universal.apk'))
    with zipfile.ZipFile(BUNDLE) as bundle, zipfile.ZipFile(apk) as installable:
        for name in bundle.namelist():
            if '/assets/' not in name or name.endswith('/'):
                continue
            target = 'assets/'+name.split('/assets/',1)[1]
            assert bundle.read(name) == installable.read(target), target
    receipt = {'package':'com.marcus.mortalblade','version':'1.8.0','version_code':11,
               'bundle_sha256':hashlib.file_digest(BUNDLE.open('rb'),'sha256').hexdigest(),
               'apk_sha256':hashlib.file_digest(apk.open('rb'),'sha256').hexdigest(),
               'bundle_bytes':BUNDLE.stat().st_size,'apk_bytes':apk.stat().st_size,
               'native_libs':libs,'forbidden_assets_absent':True,'no_dev_feature':True,
               'bundletool_validation':'PASS','device_test':'UNTESTED'}
    (OUT/'bundle-content-verification.json').write_text(json.dumps(receipt,indent=2),encoding='utf-8')
    source_paths = {ROOT/'project.godot', ROOT/'export_presets.cfg'}
    for directory, pattern in [('scripts','*.gd'),('scenes','*.tscn'),('assets/weapons/player','*.tscn'),('assets/ui/painted_icons','*.png')]:
        source_paths.update((ROOT/directory).rglob(pattern))
    source_hashes = {path.relative_to(ROOT).as_posix():hashlib.sha256(path.read_bytes()).hexdigest()
                     for path in sorted(source_paths)}
    (OUT/'bundle-source-manifest.json').write_text(json.dumps(source_hashes,indent=2),encoding='utf-8')
    doc = ROOT/'docs/PLAY_BUNDLE.md'
    text = doc.read_text(encoding='utf-8')
    text = re.sub(r'\| Bundle size \|[^\n]+',f'| Bundle size | {BUNDLE.stat().st_size:,} bytes / {BUNDLE.stat().st_size/1048576:.1f} MiB |',text)
    text = re.sub(r'\| SHA-256 \|[^\n]+',f'| SHA-256 | `{receipt["bundle_sha256"]}` |',text)
    doc.write_text(text,encoding='utf-8')
    print('PASS Play bundle validation, manifest, release features, exclusions, 64-bit ELF alignment and signed APK generation')
    print('Bundle SHA-256:',receipt['bundle_sha256'])


if __name__ == '__main__':
    main()
