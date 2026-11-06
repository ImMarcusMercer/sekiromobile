"""Extract Godot assets from the supplied Quaternius pack and repair missing URI aliases."""
from pathlib import Path, PurePosixPath
import hashlib, json, zipfile

root = Path(__file__).resolve().parents[1]
archive = root / 'Downloads/Universal Base Characters[Standard].zip'
target = root / 'assets/characters/universal_base'
prefix = 'Universal Base Characters[Standard]/'
groups = {
    'Base Characters/Godot - UE/': 'models',
    'Hairstyles/Origin at 0/glTF (Godot)/': 'hair',
}
copied = []
with zipfile.ZipFile(archive) as pack:
    for info in pack.infolist():
        if info.is_dir(): continue
        relative = info.filename.removeprefix(prefix)
        output = None
        for source, destination in groups.items():
            if relative.startswith(source): output = target / destination / PurePosixPath(relative).name
        if relative in ['License_Standard.txt', 'Preview.png']: output = target / PurePosixPath(relative).name
        if relative in ['Base Characters/Textures/T_Superhero_Male_Ligh.png', 'Base Characters/Textures/T_Superhero_Female_Light_BaseColor.png']:
            output = target / 'models' / PurePosixPath(relative).name
        if output is None: continue
        assert output.resolve().is_relative_to(target.resolve())
        output.parent.mkdir(parents=True, exist_ok=True)
        raw = pack.read(info)
        output.write_bytes(raw)
        copied.append({'source': info.filename, 'file': str(output.relative_to(target)).replace('\\', '/'), 'source_sha256': hashlib.sha256(raw).hexdigest()})

repairs = []
for file in target.rglob('*.gltf'):
    data = json.loads(file.read_text(encoding='utf-8'))
    for item in data.get('images', []):
        original = item.get('uri', '')
        if original and not (file.parent / original).exists():
            repaired = original.replace('_png.png', '.png')
            assert (file.parent / repaired).exists(), f'Missing image: {file}: {original}'
            item['uri'] = repaired
            repairs.append({'file': file.name, 'from': original, 'to': repaired})
    file.write_text(json.dumps(data, indent=2), encoding='utf-8')
    for resource in data.get('buffers', []) + data.get('images', []):
        uri = resource.get('uri', '')
        assert not uri or uri.startswith('data:') or (file.parent / uri).is_file(), uri

(target / 'source_manifest.json').write_text(json.dumps({'archive': archive.name, 'archive_sha256': hashlib.sha256(archive.read_bytes()).hexdigest(), 'license': 'CC0 1.0; see License_Standard.txt', 'files': copied, 'uri_repairs': repairs}, indent=2), encoding='utf-8')
print(f'Extracted {len(copied)} files; repaired {len(repairs)} missing texture aliases.')
for file in [target / 'models/Superhero_Male_FullBody.gltf', target / 'hair/Hair_Buns.gltf']:
    data = json.loads(file.read_text(encoding='utf-8'))
    print(file.name)
    for mesh in data.get('meshes', []):
        for part in mesh['primitives']:
            accessor = data['accessors'][part['attributes']['POSITION']]
            print(mesh.get('name'), accessor.get('min'), accessor.get('max'))
