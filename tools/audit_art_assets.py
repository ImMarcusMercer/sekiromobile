"""Read-only glTF/GLB inventory. Re-run before replacing licensed source assets."""
import hashlib
import json
from pathlib import Path
import struct

ROOT = Path(__file__).resolve().parents[1]

def read_gltf(path):
    if path.suffix == '.gltf':
        return json.loads(path.read_text(encoding='utf-8'))
    data = path.read_bytes()
    magic, version, length = struct.unpack_from('<4sII', data)
    if magic != b'glTF' or version != 2 or length != len(data):
        raise ValueError(f'Invalid GLB header: {path}')
    offset = 12
    while offset < length:
        size, kind = struct.unpack_from('<II', data, offset)
        offset += 8
        if kind == 0x4e4f534a:
            return json.loads(data[offset:offset+size].decode('utf-8'))
        offset += size
    raise ValueError(f'Missing GLB JSON: {path}')

def inventory():
    entries = []
    for path in sorted((ROOT/'assets').rglob('*')):
        if path.suffix not in ['.gltf', '.glb']:
            continue
        data = read_gltf(path)
        accessors = data.get('accessors', [])
        triangles = vertices = surfaces = 0
        unskinned = []
        for mesh in data.get('meshes', []):
            for primitive in mesh.get('primitives', []):
                surfaces += 1
                count = accessors[primitive['attributes']['POSITION']]['count']
                vertices += count
                indices = accessors[primitive['indices']]['count'] if 'indices' in primitive else count
                mode = primitive.get('mode', 4)
                triangles += indices//3 if mode == 4 else max(0, indices-2) if mode in [5,6] else 0
                if 'JOINTS_0' not in primitive['attributes']:
                    unskinned.append(mesh.get('name', 'unnamed'))
        missing = []
        for resource in data.get('images', []) + data.get('buffers', []):
            uri = resource.get('uri', '')
            if uri and not uri.startswith('data:') and not (path.parent/uri).exists():
                missing.append(uri)
        entries.append({
            'file': path.relative_to(ROOT).as_posix(),
            'sha256': hashlib.sha256(path.read_bytes()).hexdigest(),
            'file_bytes': path.stat().st_size,
            'triangles_unique_meshes': triangles, 'vertices': vertices,
            'surfaces': surfaces, 'materials': len(data.get('materials', [])),
            'skins_joint_counts': [len(s['joints']) for s in data.get('skins', [])],
            'embedded_animations': [a.get('name', '') for a in data.get('animations', [])],
            'images': len(data.get('images', [])),
            'unskinned_meshes': sorted(set(unskinned)), 'missing_dependencies': missing,
        })
    report = {
        'scope': 'Static imported mesh inventory, not runtime profiling or visual approval',
        'triangle_count_note': 'Unique primitive geometry; excludes instance multiplicity and generated runtime meshes',
        'assets': entries,
    }
    output = ROOT/'docs/art_overhaul/asset_inventory.json'
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(report, indent=2), encoding='utf-8')
    print(f'{len(entries)} imported assets inventoried; {sum(bool(e["missing_dependencies"]) for e in entries)} with missing dependencies')
    if any(e['missing_dependencies'] for e in entries):
        raise SystemExit(1)

if __name__ == '__main__':
    inventory()
