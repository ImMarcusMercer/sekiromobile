"""Read-only GLB inventory. No Blender, uploads, generation or runtime promotion."""
from pathlib import Path
import hashlib
import io
import json
import struct
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
INTAKE = ROOT/'Downloads/new assets'
OUT = ROOT/'asset_staging/inspections'


def inspect(path):
    raw = path.read_bytes()
    magic, version, length = struct.unpack_from('<4sII', raw)
    assert magic == b'glTF' and version == 2 and length == len(raw), path
    chunks = {}; offset = 12
    while offset < length:
        size, kind = struct.unpack_from('<II',raw,offset); offset += 8
        chunks[kind] = raw[offset:offset+size]; offset += size
    data = json.loads(chunks[0x4E4F534A]); binary = chunks.get(0x004E4942,b'')
    acc = data.get('accessors',[]); nodes = data.get('nodes',[])
    meshes = []; positions = set(); weighted = 0; topology = []
    for index, mesh in enumerate(data.get('meshes',[])):
        count = 0
        for primitive in mesh.get('primitives',[]):
            attrs = primitive['attributes']; positions.add(attrs['POSITION'])
            n = acc[primitive.get('indices',attrs['POSITION'])]['count']; mode = primitive.get('mode',4)
            count += n//3 if mode == 4 else max(0,n-2) if mode in (5,6) else 0
            topology.append(mode)
            weighted += int('JOINTS_0' in attrs and 'WEIGHTS_0' in attrs)
        meshes.append({'name':mesh.get('name',str(index)),'triangles':count,'primitives':len(mesh.get('primitives',[]))})
    textures = []
    for image in data.get('images',[]):
        item = {'name':image.get('name',''),'mime':image.get('mimeType',''),'uri':image.get('uri')}
        if 'bufferView' in image:
            view = data['bufferViews'][image['bufferView']]; start = view.get('byteOffset',0)
            with Image.open(io.BytesIO(binary[start:start+view['byteLength']])) as bitmap:
                item.update(width=bitmap.width,height=bitmap.height,channels=bitmap.mode)
                item['rgba8_with_mips_estimate_bytes'] = bitmap.width*bitmap.height*4*4//3
        textures.append(item)
    missing = []
    for resource in data.get('buffers',[])+data.get('images',[]):
        uri = resource.get('uri','')
        if uri and not uri.startswith('data:') and not (path.parent/uri).exists(): missing.append(uri)
    materials = []
    for material in data.get('materials',[]):
        pbr = material.get('pbrMetallicRoughness',{})
        materials.append({'name':material.get('name',''),'alpha_mode':material.get('alphaMode','OPAQUE'),
            'double_sided':material.get('doubleSided',False),'base_color':pbr.get('baseColorTexture'),
            'metallic_roughness':pbr.get('metallicRoughnessTexture'),'normal':material.get('normalTexture'),
            'occlusion':material.get('occlusionTexture'),'emissive':material.get('emissiveTexture')})
    bounds = [{'min':acc[i].get('min'),'max':acc[i].get('max')} for i in sorted(positions)]
    return {'file':path.relative_to(ROOT).as_posix(),'sha256':hashlib.sha256(raw).hexdigest(),'bytes':len(raw),
        'method':'GLB container/accessor facts; Blender evaluation separately recorded for the pilot',
        'triangles_unique_meshes':sum(m['triangles'] for m in meshes),'vertices_unique_position_accessors':sum(acc[i]['count'] for i in positions),
        'meshes':meshes,'materials':materials,'primitive_modes':sorted(set(topology)),
        'surface_instances_minimum_draw_submissions':sum(meshes[n['mesh']]['primitives'] for n in nodes if 'mesh' in n),
        'skins':[{'joint_count':len(s['joints']),'joint_names':[nodes[j].get('name',str(j)) for j in s['joints']]} for s in data.get('skins',[])],
        'weighted_primitives':weighted,'weights_deformation_verified':False,
        'animations':[a.get('name','unnamed') for a in data.get('animations',[])],
        'textures':textures,'position_accessor_bounds':bounds,'source_axis_convention':'glTF Y-up, meters convention; actual physical scale not independently verified',
        'extensions_required':data.get('extensionsRequired',[]),'missing_dependencies':missing,
        'publisher_metadata':data.get('asset',{}).get('extras',{}),'rights_clearance':'Embedded claim only; no automatic clearance',
        'runtime_instance_draw_calls':'UNMEASURED','android_performance':'UNTESTED'}


def assigned_role(name):
    for prefix, role in [('gate_warden_1','Gate Warden / Orc'),('gate_warden_2','Gate Warden / Giant'),
        ('storm_heir','Storm Heir'),('hall_of_echoes','Hall of Echoes'),('colossus','Marsh Colossus'),
        ('mist_sentinel','Mist Sentinel'),('dusk_father','Dusk Father'),('bridge_guardian','Bridge Guardian'),
        ('sky_dragon','Sky Dragon'),('the_last_oath','The Last Oath'),('veil_dancer','Veil Dancer'),
        ('twin_beasts_1','Twin Beasts 1'),('twin_beast','Removed Black Wolf'),('ash_demon','Ash Demon'),
        ('mortal_blade','Restricted sword / no live role')]:
        if name.startswith(prefix): return role
    return 'Unassigned'


def main():
    OUT.mkdir(parents=True,exist_ok=True)
    records = []
    for path in sorted(INTAKE.glob('*.glb')):
        record = inspect(path); name = path.name; record['assigned_role'] = assigned_role(name)
        record['status'] = 'staged'
        record['blockers'] = ['No fresh Android measurements for this pipeline iteration.','Source animation/mesh rights require per-component evidence before new promotion.']
        if name.startswith('mortal_blade'):
            record['status'] = 'blocked'; record['quarantine'] = 'CC-BY-NC-4.0; excluded from commercial/releasable exports'
        elif 'twin_beast' in name and not name.startswith('twin_beasts_1'):
            record['status'] = 'blocked'; record['quarantine'] = 'Black Wolf removed by owner after 5-18 FPS device result. Do not restore.'
        elif name.startswith('twin_beasts_1'):
            record['quarantine'] = 'Embedded source animation provenance unresolved; do not import or copy these clips. Existing authored runtime clips are separate.'
        if name.startswith('the_last_oath'):
            record['blockers'].append('Source body/rig and downstream rights not cleared; current live original Oath remains unchanged.')
        if not record['skins']: record['blockers'].append('No glTF skin; professional rig/deformation work not verified.')
        records.append(record)
    result = {'scope':'Untouched source files only. No production promotion. Texture byte estimates are RGBA8+mips planning estimates, not measured GPU memory.',
              'assets':records,'memory_of_the_father':'No approved separate model. No substitution.',
              'black_wolf':'Excluded; old sequential second wave must not be restored from this guide.'}
    (OUT/'boss_sources.json').write_text(json.dumps(result,indent=2,ensure_ascii=False),encoding='utf-8')
    lines = ['# Boss asset manifest / automation intake','',
        'Generated from untouched GLB files by `tools/asset_pipeline/inspect_sources.py`. Full bone names, animation names, material-map links, texture dimensions, hashes and blockers are in `asset_staging/inspections/boss_sources.json` (local, excluded from exports).',
        '', 'These are **container facts**, not deformation, legal clearance, Blender evaluation or Android benchmarks. A surface-submission count is not an in-engine draw-call measurement. The pilot gets a separate Blender/Godot report. Existing approved live models are retained; this intake does not revoke or promote their status.', '',
        '| Source / assigned role | SHA-256 | Triangles / mesh surfaces / materials | Skin joints / animations | Texture dimensions | Intake status |',
        '|---|---|---:|---|---|---|']
    for r in records:
        dims=sorted({f'{i["width"]}x{i["height"]}' for i in r['textures'] if 'width' in i})
        surfaces=sum(m['primitives'] for m in r['meshes'])
        lines.append(f'| `{Path(r["file"]).name}` / {r["assigned_role"]} | `{r["sha256"]}` | {r["triangles_unique_meshes"]:,} / {surfaces} / {len(r["materials"])} | {[s["joint_count"] for s in r["skins"]]} / {len(r["animations"])} | {", ".join(dims)} | {r["status"]} |')
    for r in records:
        meta=r['publisher_metadata']; lines += ['',f'## {Path(r["file"]).name}',
            f'- Original: `{r["file"]}` ({r["bytes"]:,} bytes); source remains untouched.',
            f'- Publisher: {meta.get("author","UNKNOWN")}; claimed license: {meta.get("license","UNKNOWN")}.',
            f'- Source URL: {meta.get("source","UNKNOWN")}. Attribution must retain creator/title/source/license and describe modifications.',
            f'- Missing dependencies: {r["missing_dependencies"]}; required glTF extensions: {r["extensions_required"]}.',
            f'- Geometry/skin: {len(r["meshes"])} meshes, {r["weighted_primitives"]} weighted primitives. A skin is not proof of good weights or compatibility.',
            f'- Animations: {len(r["animations"])} source clips; see JSON for exact names. No clips promoted by this audit.',
            f'- Restriction: {r.get("quarantine","Per-component rights, rig and visual gates remain applicable.")}',
            '- Blockers: '+' '.join(r['blockers'])]
    lines += ['', '## Variant policy', '',
        'Bridge Guardian is Low-only: all three graphics settings use the same approved Low geometry. Other filenames containing low/high are not proof of mesh LOD. Compare measured triangle/material/texture differences in the JSON before proposing a variant. Gate Warden Orc and Giant are different appearances, not Low/High variants.', '',
        'Memory of the Father has no separately approved foundation. Last Oath keeps its current original visuals/choreography. Black Wolf remains excluded, overriding the older two-creature mapping in the guide. Existing Twin Beasts runtime clips were authored separately; the intake archive animation names remain quarantined.']
    (ROOT/'docs/BOSS_ASSET_MANIFEST.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
    print(f'Inventoried {len(records)} untouched source GLBs. No uploads or promotions.')


if __name__ == '__main__': main()
