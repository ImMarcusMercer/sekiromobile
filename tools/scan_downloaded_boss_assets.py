"""Read-only GLB inspection of Downloads/new assets; no imports or integration."""
from pathlib import Path
import hashlib
import io
import json
import struct
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT/'docs/asset_selection_v2/new_assets_scan.json'
previous = json.loads(OUTPUT.read_text(encoding='utf-8')) if OUTPUT.exists() else {'assets': []}
old = {a['file']: a for a in previous['assets']}
records = []
for path in sorted((ROOT/'Downloads/new assets').rglob('*.glb')):
    raw = path.read_bytes()
    magic, version, length = struct.unpack_from('<4sII', raw)
    assert magic == b'glTF' and version == 2 and length == len(raw), path
    chunks, offset = {}, 12
    while offset < length:
        size, kind = struct.unpack_from('<II', raw, offset)
        offset += 8
        chunks[kind] = raw[offset:offset+size]
        offset += size
    data = json.loads(chunks[0x4e4f534a])
    binary = chunks.get(0x004e4942, b'')
    accessors = data.get('accessors', [])
    triangles = surfaces = skinned = 0
    for mesh in data.get('meshes', []):
        for primitive in mesh['primitives']:
            surfaces += 1
            skinned += int('JOINTS_0' in primitive['attributes'])
            count = accessors[primitive.get('indices', primitive['attributes']['POSITION'])]['count']
            mode = primitive.get('mode', 4)
            triangles += count//3 if mode == 4 else max(0, count-2) if mode in (5, 6) else 0
    images, missing = [], []
    for item in data.get('images', []):
        image = {'name': item.get('name', ''), 'mime': item.get('mimeType', '')}
        if 'bufferView' in item:
            view = data['bufferViews'][item['bufferView']]
            start = view.get('byteOffset', 0)
            try:
                with Image.open(io.BytesIO(binary[start:start+view['byteLength']])) as bitmap:
                    image.update(size=list(bitmap.size), mode=bitmap.mode)
            except Exception as error:
                image['inspection_error'] = str(error)
        else:
            image['uri'] = item.get('uri', '')
        images.append(image)
    for resource in data.get('images', []) + data.get('buffers', []):
        uri = resource.get('uri', '')
        if uri and not uri.startswith('data:') and not (path.parent/uri).exists():
            missing.append(uri)
    slots = {}
    def walk(value):
        if not isinstance(value, dict):
            return
        for key, child in value.items():
            if key.endswith('Texture') and isinstance(child, dict) and 'index' in child:
                slots[key] = slots.get(key, 0)+1
            elif isinstance(child, dict):
                walk(child)
    for material in data.get('materials', []):
        walk(material)
    name = path.relative_to(ROOT/'Downloads/new assets').as_posix()
    entry = dict(file=name, bytes=len(raw), sha256=hashlib.sha256(raw).hexdigest(),
                 triangles_unique_meshes=triangles, meshes=len(data.get('meshes', [])),
                 surfaces=surfaces, materials=len(data.get('materials', [])),
                 skins=[len(s['joints']) for s in data.get('skins', [])], skinned_surfaces=skinned,
                 animations=[a.get('name', 'unnamed') for a in data.get('animations', [])],
                 images=images, texture_slots=slots, asset_metadata=data.get('asset', {}),
                 extensions_required=data.get('extensionsRequired', []), missing_dependencies=missing,
                 observations=old.get(name, {}).get('observations', []),
                 license_status='Embedded publisher claim only; not independent rights verification.')
    entry['change_since_previous_scan'] = 'NEW' if name not in old else 'UNCHANGED' if old[name]['sha256'] == entry['sha256'] else 'CHANGED'
    records.append(entry)
    if entry['change_since_previous_scan'] != 'UNCHANGED':
        print(json.dumps({k: entry[k] for k in ['file', 'change_since_previous_scan', 'bytes', 'triangles_unique_meshes', 'materials', 'skins', 'animations', 'asset_metadata', 'extensions_required', 'missing_dependencies']}, ensure_ascii=True))
        print('Texture sizes:', sorted({tuple(i['size']) for i in images if 'size' in i}), 'slots:', slots)
removed = sorted(set(old)-{a['file'] for a in records})
report = {'scope': 'Static GLB inspection only; source files unchanged. No new Godot import, deformation, licensing clearance or Android profiling performed.',
          'triangle_note': 'Unique mesh primitive triangle count, not runtime instances or draw calls.',
          'assets': records, 'removed_since_previous_scan': removed}
if OUTPUT.exists():
    archive = OUTPUT.with_name('new_assets_scan_before_rescan.json')
    if not archive.exists():
        archive.write_bytes(OUTPUT.read_bytes())
OUTPUT.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding='utf-8')
print('TOTAL', len(records), 'files;', round(sum(a['bytes'] for a in records)/1e9, 3), 'GB;',
      {state: sum(a['change_since_previous_scan'] == state for a in records) for state in ['NEW','CHANGED','UNCHANGED']}, 'removed:', removed)
