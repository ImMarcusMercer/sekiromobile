"""Prepare the supplied Samurai for runtime; preserve source and body/skin bytes.

Remove its display ground and duplicate sword; keep one katana for hand mounting. Keep the 96-bone rig,
body topology, UVs and skin weights unchanged; downsize embedded images to 1K.
"""
from pathlib import Path
from PIL import Image
import copy, hashlib, io, json, struct

ROOT = Path(__file__).resolve().parents[1]
source = ROOT / 'samurai.glb'
raw = source.read_bytes()
json_size = struct.unpack_from('<I', raw, 12)[0]
original = json.loads(raw[20:20 + json_size])
binary = raw[28 + json_size:]
data = copy.deepcopy(original)
removed = {index for index, mesh in enumerate(data['meshes'])
           if mesh.get('name', '').startswith('plane_') or mesh.get('name') == 'pCylinder21_initialShadingGroup_0'}
kept = [index for index in range(len(data['meshes'])) if index not in removed]
mesh_map = {old: new for new, old in enumerate(kept)}
data['meshes'] = [data['meshes'][index] for index in kept]
for node in data['nodes']:
    if 'mesh' not in node:
        continue
    if node['mesh'] in removed:
        node.pop('mesh')
        node.pop('skin', None)
    else:
        node['mesh'] = mesh_map[node['mesh']]

materials = sorted({primitive['material'] for mesh in data['meshes'] for primitive in mesh['primitives']})
material_map = {old: new for new, old in enumerate(materials)}
data['materials'] = [data['materials'][index] for index in materials]
for mesh in data['meshes']:
    for primitive in mesh['primitives']:
        primitive['material'] = material_map[primitive['material']]

def texture_infos(value):
    if not isinstance(value, dict):
        return
    for key, child in value.items():
        if key.endswith('Texture') and isinstance(child, dict) and 'index' in child:
            yield child
        elif isinstance(child, dict):
            yield from texture_infos(child)

infos = list(texture_infos({'materials': {str(i): m for i, m in enumerate(data['materials'])}}))
used_textures = sorted({info['index'] for info in infos})
texture_map = {old: new for new, old in enumerate(used_textures)}
data['textures'] = [data['textures'][index] for index in used_textures]
for info in infos:
    info['index'] = texture_map[info['index']]
used_images = sorted({texture['source'] for texture in data['textures']})
image_map = {old: new for new, old in enumerate(used_images)}
for texture in data['textures']:
    texture['source'] = image_map[texture['source']]
data['images'] = [data['images'][index] for index in used_images]

accessors = set()
for mesh in data['meshes']:
    for primitive in mesh['primitives']:
        accessors.update(primitive['attributes'].values())
        accessors.add(primitive['indices'])
        for morph in primitive.get('targets', []):
            accessors.update(morph.values())
for skin in data['skins']:
    accessors.add(skin['inverseBindMatrices'])
accessor_map = {old: new for new, old in enumerate(sorted(accessors))}
for mesh in data['meshes']:
    for primitive in mesh['primitives']:
        primitive['attributes'] = {key: accessor_map[value] for key, value in primitive['attributes'].items()}
        primitive['indices'] = accessor_map[primitive['indices']]
        for morph in primitive.get('targets', []):
            for key in morph:
                morph[key] = accessor_map[morph[key]]
for skin in data['skins']:
    skin['inverseBindMatrices'] = accessor_map[skin['inverseBindMatrices']]

output = bytearray()
views = []
def append_view(payload, target=None):
    output.extend(b'\0' * (-len(output) % 4))
    view = {'buffer': 0, 'byteOffset': len(output), 'byteLength': len(payload)}
    if target is not None:
        view['target'] = target
    views.append(view)
    output.extend(payload)
    return len(views) - 1

new_accessors = []
components = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
sizes = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
geometry_checks = []
for index in sorted(accessors):
    accessor = copy.deepcopy(original['accessors'][index])
    assert 'sparse' not in accessor
    view = original['bufferViews'][accessor['bufferView']]
    width = components[accessor['type']] * sizes[accessor['componentType']]
    start = view.get('byteOffset', 0) + accessor.get('byteOffset', 0)
    stride = view.get('byteStride', width)
    payload = b''.join(binary[start + i * stride:start + i * stride + width] for i in range(accessor['count']))
    accessor['bufferView'] = append_view(payload, view.get('target'))
    accessor['byteOffset'] = 0
    new_accessors.append(accessor)
    geometry_checks.append(hashlib.sha256(payload).hexdigest())
for image in data['images']:
    view = original['bufferViews'][image['bufferView']]
    start = view.get('byteOffset', 0)
    with Image.open(io.BytesIO(binary[start:start + view['byteLength']])) as texture:
        has_alpha = 'A' in texture.getbands() or 'transparency' in texture.info
        texture = texture.convert('RGBA' if has_alpha else 'RGB')
        texture.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
        packed = io.BytesIO()
        texture.save(packed, format='PNG')
    image['bufferView'] = append_view(packed.getvalue())
    image['mimeType'] = 'image/png'
data['accessors'] = new_accessors
data['bufferViews'] = views
data['buffers'] = [{'byteLength': len(output)}]
data['asset'].setdefault('extras', {})['modifications'] = 'Display ground and duplicate sword removed; one supplied katana retained for hand mounting; no separate sheath present; textures resized to 1K; original body/skin accessor bytes preserved.'
encoded = json.dumps(data, separators=(',', ':'), ensure_ascii=True).encode()
encoded += b' ' * (-len(encoded) % 4)
output.extend(b'\0' * (-len(output) % 4))
result = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(encoded) + 8 + len(output))
result += struct.pack('<II', len(encoded), 0x4E4F534A) + encoded
result += struct.pack('<II', len(output), 0x004E4942) + output
destination = ROOT / 'assets/characters/samurai'
destination.mkdir(parents=True, exist_ok=True)
(destination / 'samurai_runtime.glb').write_bytes(result)
manifest = {'source': 'samurai.glb', 'source_sha256': hashlib.sha256(raw).hexdigest(),
            'embedded_attribution': original['asset'].get('extras', {}), 'runtime_bytes': len(result),
            'kept_meshes': len(kept), 'materials': len(materials), 'images_1k': len(used_images),
            'body_and_skin_accessor_sha256': geometry_checks,
            'modifications': data['asset']['extras']['modifications'], 'android_performance': 'Not profiled'}
(destination / 'SOURCE.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding='utf-8')
print('Samurai runtime:', len(raw), '->', len(result), 'bytes;', len(kept), 'meshes including supplied katana; 96-bone rig retained')
