from pathlib import Path
from PIL import Image
import struct, json, io

root = Path(__file__).resolve().parent
reports = []
for file in (root / 'originals').glob('*.glb'):
    data = file.read_bytes()
    length = struct.unpack_from('<I', data, 12)[0]
    gltf = json.loads(data[20:20 + length])
    offset = 20 + length
    bin_length = struct.unpack_from('<I', data, offset)[0]
    binary = data[offset + 8:offset + 8 + bin_length]
    images = []
    for index, image in enumerate(gltf.get('images', [])):
        if 'bufferView' not in image:
            images.append({'uri': image.get('uri'), 'decode': 'external: not decoded'})
            continue
        view = gltf['bufferViews'][image['bufferView']]
        start = view.get('byteOffset', 0)
        with Image.open(io.BytesIO(binary[start:start + view['byteLength']])) as texture:
            size = list(texture.size)
            texture.verify()
        images.append({'name': image.get('name', str(index)), 'size': size, 'decode': 'PASS'})
    report = {
        'file': file.name,
        'triangles': sum(gltf['accessors'][primitive['indices']]['count'] // 3
                         for mesh in gltf.get('meshes', []) for primitive in mesh['primitives'] if 'indices' in primitive),
        'materials': len(gltf.get('materials', [])),
        'mesh_count': len(gltf.get('meshes', [])),
        'primitives': sum(len(mesh['primitives']) for mesh in gltf.get('meshes', [])),
        'skins': [{'joints': len(skin['joints']), 'names': [gltf['nodes'][joint].get('name', '') for joint in skin['joints']]}
                  for skin in gltf.get('skins', [])],
        'animations': [animation.get('name') for animation in gltf.get('animations', [])],
        'images': images,
        'material_definitions': gltf.get('materials', []),
        'extensions_required': gltf.get('extensionsRequired', []),
        'external_files': [item['uri'] for item in gltf.get('buffers', []) + gltf.get('images', [])
                           if 'uri' in item and not item['uri'].startswith('data:')],
    }
    reports.append(report)
    print(file.name, report['triangles'], 'triangles,', report['materials'], 'materials,',
          [skin['joints'] for skin in report['skins']], 'bones, images', [image.get('size') for image in images])
(root / 'file_inspection.json').write_text(json.dumps(reports, indent=2), encoding='utf-8')
