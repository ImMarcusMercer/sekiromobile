"""Static production-boundary checks; not an APK archive inspection."""
from pathlib import Path
import fnmatch
import hashlib
import json

root = Path(__file__).resolve().parents[1]
scan = json.loads((root/'docs/asset_selection_v2/new_assets_scan.json').read_text(encoding='utf-8'))
source = root/'Downloads/new assets'
assert all(hashlib.sha256((source/a['file']).read_bytes()).hexdigest() == a['sha256'] for a in scan['assets'])
filters = next(line.split('=',1)[1].strip().strip('"') for line in (root/'export_presets.cfg').read_text().splitlines() if line.startswith('exclude_filter=')).split(',')
for path in ['Downloads/new assets/mortal_blade_low.glb', 'Downloads/new assets/the_last_oath_low.glb',
             'Downloads/new assets/twin_beasts_1.glb', 'labs/boss_assets/bridge_guardian/bridge_guardian_low.glb']:
    assert any(fnmatch.fnmatchcase(path,f) for f in filters), path
for folder in ['scripts', 'scenes']:
    for path in (root/folder).rglob('*'):
        if path.suffix not in ['.gd', '.tscn', '.tres']:
            continue
        text = path.read_text(encoding='utf-8-sig')
        assert 'res://labs/boss_assets/' not in text and 'res://Downloads/new assets/' not in text, str(path)
restricted = {a['sha256'] for a in scan['assets'] if a['file'].startswith(('mortal_blade', 'the_last_oath', 'twin_beasts_1'))}
for path in (root/'assets').rglob('*.glb'):
    assert hashlib.sha256(path.read_bytes()).hexdigest() not in restricted, str(path)
wolf = root/'assets/characters/boss_models/wolf_one/model.glb'
if wolf.exists():
    import struct
    raw = wolf.read_bytes()
    size = struct.unpack_from('<I',raw,12)[0]
    data = json.loads(raw[20:20+size])
    assert not data.get('animations'), 'Unverified wolf source clips must stay absent'
    used = {a for mesh in data['meshes'] for primitive in mesh['primitives'] for a in list(primitive['attributes'].values())+[primitive['indices']]}
    used.update(s['inverseBindMatrices'] for s in data['skins'])
    assert len(used) == len(data['accessors']), 'Unused source animation accessors must be removed'
report = {'source_files_unchanged':len(scan['assets']), 'restricted_assets_no_production_copy':True,
          'production_scripts_and_scenes_no_lab_references':True, 'download_and_lab_export_exclusions':True, 'apk_contents_tested':False}
(root/'docs/boss_integration_v2/boundary_checks.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print(f'PASS {len(scan["assets"])} source hashes preserved; restricted assets absent from production; lab and export boundaries')
