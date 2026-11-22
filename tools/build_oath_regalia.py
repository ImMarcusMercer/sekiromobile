"""Original Last Oath regalia candidate; derived from the project garment foundation, editable Blender source and shared-rig GLBs.

Run Blender 4.2 --background --python tools/build_oath_regalia.py.
Uses only the project's licensed CC0 body as a fitting/weight-transfer reference.
Keeps that reference inside the source .blend, excludes it from runtime export.
"""
from pathlib import Path
import bpy
import math
import json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT/'assets/characters/clothing/oath_regalia'
SRC = ROOT/'art_source/oath_regalia'
OUT.mkdir(parents=True, exist_ok=True)
SRC.mkdir(parents=True, exist_ok=True)

def point(p):
    return (p[0], -p[2], p[1])

def plain(name, color, roughness=.85):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    node = mat.node_tree.nodes.get('Principled BSDF')
    node.inputs['Base Color'].default_value = (*color, 1)
    node.inputs['Roughness'].default_value = roughness
    mat.diffuse_color = (*color, 1)
    return mat

def bake_textile():
    """Bake original woven cloth to portable glTF PBR maps, no runtime noise."""
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.ops.mesh.primitive_plane_add(size=2)
    plane = bpy.context.object
    mat = plain('Woven indigo - bake source', (.05,.10,.13))
    plane.data.materials.append(mat)
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    bsdf = nodes.get('Principled BSDF')
    uv = nodes.new('ShaderNodeTexCoord')
    waves = []
    for axis in ['X', 'Y']:
        wave = nodes.new('ShaderNodeTexWave')
        wave.bands_direction = axis
        wave.inputs['Scale'].default_value = 64
        wave.inputs['Distortion'].default_value = .7
        wave.inputs['Detail Scale'].default_value = 2
        links.new(uv.outputs['UV'],wave.inputs['Vector'])
        waves.append(wave)
    weave = nodes.new('ShaderNodeMath')
    weave.operation = 'MULTIPLY'
    links.new(waves[0].outputs['Fac'],weave.inputs[0])
    links.new(waves[1].outputs['Fac'],weave.inputs[1])
    noise = nodes.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value = 11
    noise.inputs['Detail'].default_value = 3
    links.new(uv.outputs['UV'],noise.inputs['Vector'])
    ramp = nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].color = (.052,.012,.021,1)
    ramp.color_ramp.elements[1].color = (.135,.037,.051,1)
    links.new(noise.outputs['Fac'],ramp.inputs[0])
    bump = nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value = .35
    bump.inputs['Distance'].default_value = .0003
    links.new(weave.outputs[0],bump.inputs['Height'])
    links.new(bump.outputs[0],bsdf.inputs['Normal'])
    rough = nodes.new('ShaderNodeMapRange')
    rough.inputs['To Min'].default_value = .72
    rough.inputs['To Max'].default_value = .94
    links.new(noise.outputs['Fac'],rough.inputs['Value'])
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 8
    scene.render.bake.margin = 8
    emission = nodes.new('ShaderNodeEmission')
    output = nodes.get('Material Output')
    baked = {}
    for kind in ['albedo','roughness','normal']:
        image = bpy.data.images.new('oath_regalia_'+kind, width=512,height=512,alpha=False)
        image.colorspace_settings.name = 'sRGB' if kind == 'albedo' else 'Non-Color'
        target = nodes.new('ShaderNodeTexImage')
        target.image = image
        nodes.active = target
        if kind == 'normal':
            links.new(bsdf.outputs[0],output.inputs['Surface'])
            bpy.ops.object.bake(type='NORMAL')
        else:
            links.new(ramp.outputs[0] if kind == 'albedo' else rough.outputs[0],emission.inputs['Color'])
            links.new(emission.outputs[0],output.inputs['Surface'])
            bpy.ops.object.bake(type='EMIT')
        image.filepath_raw = str(OUT/('textile_'+kind+'.png'))
        image.file_format = 'PNG'
        image.save()
        baked[kind] = image
    bpy.data.objects.remove(plane,do_unlink=True)
    return baked

images = bake_textile()
manifest = []
for variant in ['male']:
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/f'assets/characters/universal_base/models/Superhero_{variant.title()}_FullBody.gltf'))
    rig = next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
    body = next(o for o in bpy.context.scene.objects if o.type=='MESH' and 'superhero' in o.name.lower())
    body.data.calc_loop_triangles()
    source_verts = [v.co.copy() for v in body.data.vertices]
    source_tris = [tuple(t.vertices) for t in body.data.loop_triangles]
    tree = BVHTree.FromPolygons(source_verts, source_tris, all_triangles=True)
    names = {g.index:g.name for g in body.vertex_groups}
    materials = {}
    cloth = plain('Last Oath regalia candidate - baked indigo', (.06,.1,.13))
    nodes, links = cloth.node_tree.nodes, cloth.node_tree.links
    bsdf = nodes.get('Principled BSDF')
    for kind in images:
        texture = nodes.new('ShaderNodeTexImage')
        texture.image = images[kind]
        if kind == 'normal':
            normal = nodes.new('ShaderNodeNormalMap')
            links.new(texture.outputs['Color'],normal.inputs['Color'])
            links.new(normal.outputs[0],bsdf.inputs['Normal'])
        else:
            links.new(texture.outputs['Color'],bsdf.inputs['Base Color' if kind=='albedo' else 'Roughness'])
    materials['cloth'] = cloth
    materials['lacquer'] = plain('Oath - worn blue-black lacquer', (.026,.037,.043), .36)
    materials['lacquer'].node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value = .48
    materials['brass'] = plain('Oath - aged bronze trim', (.30,.19,.075), .45)
    materials['brass'].node_tree.nodes.get('Principled BSDF').inputs['Metallic'].default_value = .72
    materials['binding'] = plain('Last Oath regalia candidate - bound linen', (.32,.27,.18))
    materials['stitch'] = plain('Last Oath regalia candidate - waxed thread', (.47,.38,.23))
    materials['leather'] = plain('Last Oath regalia candidate - oiled leather', (.065,.043,.026), .64)
    materials['trouser'] = plain('Last Oath regalia candidate - charcoal trousers', (.045,.055,.049), .92)
    parts = []
    # Female base uses narrower torso but the same named rig and export contract.
    width_scale = .91 if variant=='female' else 1

    def mesh(name, coords, faces, uvs, material='cloth', shell=True):
        data = bpy.data.meshes.new(name)
        data.from_pydata([point(p) for p in coords],[],faces)
        data.update()
        obj = bpy.data.objects.new(name,data)
        bpy.context.collection.objects.link(obj)
        data.materials.append(materials[material])
        uv = data.uv_layers.new(name='Textile UV')
        for polygon in data.polygons:
            polygon.use_smooth = True
            for loop in polygon.loop_indices:
                uv.data[loop].uv = uvs[data.loops[loop].vertex_index]
        # Surface interpolation avoids borrowing weights across a whole limb.
        for group in body.vertex_groups:
            obj.vertex_groups.new(name=group.name)
        for vertex in data.vertices:
            hit, normal, triangle, distance = tree.find_nearest(vertex.co)
            ids = source_tris[triangle]
            bary = barycentric_transform(hit,*[source_verts[i] for i in ids],Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1)))
            weights = {}
            for vi, share in zip(ids,bary):
                for group in body.data.vertices[vi].groups:
                    weights[names[group.group]] = weights.get(names[group.group],0) + max(0,share)*group.weight
            top = sorted(weights.items(),key=lambda x:x[1],reverse=True)[:4]
            total = sum(w for _,w in top)
            for bone, weight in top:
                if weight>0 and total>0:
                    obj.vertex_groups[bone].add([vertex.index],weight/total,'REPLACE')
            if name in ['Split_panel', 'Turned_panel_hem']:
                # Skirt panels hang from the belt; nearest leg weights alone
                # pull their top corners away from the waist in raised stances.
                for group in obj.vertex_groups:
                    group.remove([vertex.index])
                down = max(0,min(1,(1.035-vertex.co.z)/.43))
                thigh = 'thigh_l' if vertex.co.x>0 else 'thigh_r'
                obj.vertex_groups['pelvis'].add([vertex.index],1-down*.25,'REPLACE')
                obj.vertex_groups[thigh].add([vertex.index],down*.25,'REPLACE')
        if shell:
            solid = obj.modifiers.new('Sewn cloth thickness 3mm','SOLIDIFY')
            solid.thickness = .003
            solid.offset = 0
        modifier = obj.modifiers.new('Shared humanoid skeleton','ARMATURE')
        modifier.object = rig
        obj.parent = rig
        parts.append(obj)
        return obj

    def strip(name, path, width, material='binding'):
        coords = []
        for x,y,z in path:
            coords.extend([(x-width/2,y,z),(x+width/2,y,z)])
        faces = [(r*2,r*2+1,r*2+3,r*2+2) for r in range(len(path)-1)]
        uv = [(k%2,k//2/max(1,len(path)-1)) for k in range(len(coords))]
        result = mesh(name,coords,faces,uv,material)
        if name == 'Folded_front_facing':
            verts, stitch_faces, stitch_uv = [],[],[]
            for start,end in zip(path,path[1:]):
                start,end = Vector(start),Vector(end)
                for i in range(5):
                    center = start.lerp(end,(i+.5)/5)
                    tangent = (end-start).normalized()*.003
                    offset = Vector((width*.27,0,.0025))
                    across = Vector((.0008,0,0))
                    first = len(verts)
                    verts.extend([center+offset-tangent-across,center+offset-tangent+across,
                                  center+offset+tangent+across,center+offset+tangent-across])
                    stitch_faces.append((first,first+1,first+2,first+3))
                    stitch_uv.extend([(0,0),(1,0),(1,1),(0,1)])
            mesh('Facing_saddle_stitches',verts,stitch_faces,stitch_uv,'stitch')
        return result

    # Open wrap-front jacket with dedicated armhole cuts, not a body extrusion.
    rings = [(1.0,.235,.169),(1.06,.229,.166),(1.16,.226,.169),
             (1.27,.244,.180),(1.37,.253,.170),(1.46,.249,.147),
             (1.515,.224,.119),(1.565,.103,.096)]
    segments = 40
    coords, uv, faces = [],[],[]
    for row,(y,rx,rz) in enumerate(rings):
        for k in range(segments+1):
            a = math.radians(12+336*k/segments)
            fold = .004*math.sin(a*11+row*.65)*math.sin(math.pi*row/(len(rings)-1))
            coords.append((math.sin(a)*(rx+fold)*width_scale,y,math.cos(a)*(rz+fold)-.025))
            uv.append((k/segments*2,row/(len(rings)-1)*2))
    for row in range(len(rings)-1):
        for k in range(segments):
            angle = 12+336*(k+.5)/segments
            # Real armholes: the sleeve occupies this volume. A continuous torso
            # shell here folds into raised arms and creates triangular fins.
            if row in [4,5] and (57 < angle < 123 or 237 < angle < 303):
                continue
            n = row*(segments+1)+k
            faces.append((n,n+1,n+segments+2,n+segments+1))
    mesh('TravelCoat_Body',coords,faces,uv)
    # Independent close-fitting inner vest supports the open front and collar.
    coords,uv,faces = [],[],[]
    vest_rings = [(1.02,.217,.149),(1.18,.217,.157),(1.36,.244,.163),(1.47,.239,.140),(1.545,.103,.091)]
    for row,(y,rx,rz) in enumerate(vest_rings):
        for k in range(33):
            a = k/32*math.tau
            coords.append((math.sin(a)*rx*width_scale,y,math.cos(a)*rz-.025))
            uv.append((k/32,row/(len(vest_rings)-1)))
    for row in range(len(vest_rings)-1):
        for k in range(32):
            n = row*33+k
            faces.append((n,n+1,n+34,n+33))
    mesh('Inner_vest',coords,faces,uv,'trouser')
    # Folded front facings follow the chest and leave the inner robe visible.
    for side in [-1,1]:
        strip('Folded_front_facing',[(side*.075,1.55,.083),(side*.123,1.48,.127),
            (side*.11,1.37,.166),(side*.083,1.24,.173),(side*.06,1.10,.158),
            (side*.049,1.0,.149)],.027)
        coords,uv,faces = [],[],[]
        for row in range(11):
            t = row/10
            x = .201+.30*t
            radius = .145*(1-t)+.092*t
            # Deliberate shallow gathered folds concentrated near the elbow.
            gather = .006*math.sin(t*math.pi*6)*math.sin(t*math.pi)**2
            for k in range(25):
                a = k/24*math.tau
                r = radius+gather*(.6+.4*math.sin(a))
                coords.append((side*x,1.455+math.sin(a)*r,-.065+math.cos(a)*r))
                uv.append((k/24*2,t*2))
        for row in range(10):
            for k in range(24):
                n = row*25+k
                faces.append((n,n+1,n+26,n+25))
        mesh('Sleeve_Left' if side>0 else 'Sleeve_Right',coords,faces,uv)
        # A turned cuff, with its own continuous welt and actual shell thickness.
        coords,uv,faces = [],[],[]
        for row,x in enumerate([.482,.506]):
            for k in range(25):
                a = k/24*math.tau
                coords.append((side*x,1.455+math.sin(a)*.096,-.065+math.cos(a)*.096))
                uv.append((k/24,row))
        faces = [(k,k+1,k+26,k+25) for k in range(24)]
        mesh('Turned_cuff',coords,faces,uv,'binding')
    # Four split panels: relief at the thighs and curved, turned hems.
    for side in [-1,1]:
        for front in [-1,1]:
            coords,uv,faces = [],[],[]
            for row in range(11):
                t = row/10
                for k in range(13):
                    u = k/12
                    angle = math.radians(12+76*u)
                    # Hanging panels flare from the belt while longitudinal
                    # folds deepen towards the hem. Keep centre/side slits.
                    drape = .012*math.sin(u*math.pi*5)*math.sin(t*math.pi*.8)
                    x = side*math.sin(angle)*(.235+.045*t+drape)
                    y = 1.035-t*(.43-.035*math.sin(u*math.pi))
                    z = front*(math.cos(angle)*(.169+.055*t+drape)+.009*math.sin(u*math.pi*4)*t)-.025
                    coords.append((x*width_scale,y,z))
                    uv.append((u,t*1.7))
            for row in range(10):
                for k in range(12):
                    n = row*13+k
                    faces.append((n,n+1,n+14,n+13))
            mesh('Split_panel',coords,faces,uv)
            hem = [coords[10*13+k] for k in range(13)]
            # Two-row welt across the curved bottom edge, 8mm fabric fold.
            verts = [(x,y+dy,z+front*.002) for x,y,z in hem for dy in [0,.008]]
            mesh('Turned_panel_hem',verts,[(2*k,2*k+1,2*k+3,2*k+2) for k in range(12)],
                 [(i//2/12,i%2) for i in range(len(verts))],'binding')

    for side in [-1,1]:
        # Trousers have knee gathers and thigh volume independent of anatomy.
        rings = [(.275,.084,.080),(.33,.091,.085),(.42,.100,.092),(.50,.113,.105),
                 (.56,.108,.102),(.62,.116,.112),(.72,.133,.123),(.85,.139,.125),(.98,.122,.122)]
        coords,uv,faces = [],[],[]
        for row,(y,rx,rz) in enumerate(rings):
            for k in range(25):
                a = k/24*math.tau
                crease = .004*math.sin(6*a+row*.8)*math.sin(row/(len(rings)-1)*math.pi)
                coords.append((side*.114+math.sin(a)*(rx+crease)*width_scale,y,-.042+math.cos(a)*(rz+crease)))
                uv.append((k/24,row/(len(rings)-1)*2))
        for row in range(len(rings)-1):
            for k in range(24):
                n = row*25+k
                faces.append((n,n+1,n+26,n+25))
        mesh('Gathered_trouser_leg',coords,faces,uv,'trouser')

        # Last-shaped boots with a projecting toe box, raised sole and ankle cuff.
        rings = [(-.012,.086,.181,.030),(.025,.088,.184,.030),(.074,.086,.170,.030),
                 (.115,.081,.130,.004),(.16,.080,.095,-.024),(.22,.082,.090,-.040),(.30,.086,.092,-.043)]
        coords,uv,faces = [],[],[]
        for row,(y,rx,rz,center) in enumerate(rings):
            for k in range(25):
                a = k/24*math.tau
                coords.append((side*.114+math.sin(a)*rx,y,center+math.cos(a)*rz))
                uv.append((k/24,row/(len(rings)-1)))
        for row in range(len(rings)-1):
            for k in range(24):
                n = row*25+k
                faces.append((n,n+1,n+26,n+25))
        faces.append(tuple(reversed(range(24))))
        mesh('Leather_boot',coords,faces,uv,'leather')
        # Distinct welt at the sole rather than painted foot/toe geometry.
        coords,uv,faces = [],[],[]
        for row,y in enumerate([-.003,.026]):
            for k in range(25):
                a = k/24*math.tau
                coords.append((side*.114+math.sin(a)*.090,y,.030+math.cos(a)*.186))
                uv.append((k/24,row))
        mesh('Boot_sole_welt',coords,[(k,k+1,k+26,k+25) for k in range(24)],uv,'binding')


    # Curved overlapping lames, individually editable and explicitly bone bound.
    # Their silhouette is built over the garment surface, never cut from anatomy.
    def rigid(name, coords, faces, material, bone):
        uvs=[((i%9)/8,(i//9)/max(1,len(coords)//9-1)) for i in range(len(coords))]
        obj=mesh(name,coords,faces,uvs,material,False)
        for group in obj.vertex_groups: group.remove(list(range(len(coords))))
        obj.vertex_groups[bone].add(list(range(len(coords))),1.0,'REPLACE')
        solid=obj.modifiers.new('Forged plate wall 3mm','SOLIDIFY'); solid.thickness=.003
        bevel=obj.modifiers.new('Rolled light-catching edges','BEVEL');bevel.width=.0018;bevel.segments=2
        return obj

    # Nine contoured horizontal chest lames: blackened steel with bronze rims.
    for row in range(9):
        y=1.095+row*.039
        half=.214+math.sin(row/8*math.pi)*.030
        verts=[]
        for v in range(3):
            for u in range(9):
                x=(u/8*2-1)*half
                z=.208*math.sqrt(max(.1,1-(x/.30)**2))-.009
                verts.append((x,y+v*.023,z+(.003 if v==0 else 0)))
        faces=[(v*9+u,v*9+u+1,(v+1)*9+u+1,(v+1)*9+u) for v in range(2) for u in range(8)]
        rigid('Cuirass_lame_%02d'%row,verts,faces,'lacquer','spine_01' if row<4 else 'spine_02')
        rim=[(x,yy+.003,zz+.003) for x,yy,zz in verts[:9]]+[(x,yy+.008,zz+.003) for x,yy,zz in verts[:9]]
        rigid('Bronze_cuirass_rim_%02d'%row,rim,[(u,u+1,10+u,9+u) for u in range(8)],'brass','spine_01' if row<4 else 'spine_02')

    # Six separate side tassets overlap like suspended armor; they retain hip bind.
    for side in [-1,1]:
        for row in range(4):
            verts=[]
            for v in range(2):
                for u in range(9):
                    a=math.radians(47+u/8*65)
                    radius=.290+(3-row)*.008
                    verts.append((side*math.sin(a)*radius,.72+row*.075+v*.09,math.cos(a)*radius))
            rigid('Hip_tasset_%s_%s'%(side,row),verts,[(u,u+1,u+10,u+9) for u in range(8)],'lacquer','pelvis')

    # Contoured shoulder armor over the actual shoulder/sleeve clearance.
    for side in [-1,1]:
        for row in range(4 if side<0 else 3):
            verts=[]
            for v in range(2):
                for u in range(9):
                    angle=math.radians(-75+u/8*150)
                    verts.append((side*(.24+row*.052+v*.067),1.46+math.cos(angle)*(.171-row*.008),-.065+math.sin(angle)*(.171-row*.008)))
            rigid('Shoulder_lame_%s_%s'%(side,row),verts,[(u,u+1,u+10,u+9) for u in range(8)],'lacquer','upperarm_l' if side>0 else 'upperarm_r')
            rim=[(x,y+.002,z) for x,y,z in verts[9:]]+[(x+side*.006,y+.002,z) for x,y,z in verts[9:]]
            rigid('Shoulder_bronze_edge_%s_%s'%(side,row),rim,[(u,u+1,u+10,u+9) for u in range(8)],'brass','upperarm_l' if side>0 else 'upperarm_r')

    # Knotted cord fasteners, kept as efficient small geometric straps.
    for side in [-1,1]:
        for y in [1.14,1.26,1.38]:
            x=side*.17
            strip('Cuirass_lacing',[(x-.009,y-.015,.172),(x+.009,y+.015,.176)],.004,'binding')
    # Ceremonial sun disk: raised relief geometry, no copied heraldry.
    verts=[(0,1.33,.227)]
    for i in range(33):
        a=i/32*math.tau;verts.append((math.cos(a)*.027,1.33+math.sin(a)*.027,.221))
    rigid('Oath_sun_relief',verts,[(0,i+1,i+2) for i in range(32)],'brass','spine_02')

    # Save the complete, non-destructive garment scene with CC0 body reference.
    for obj in bpy.context.scene.objects:
        obj.select_set(False)
        if obj not in parts and obj != rig:
            obj.hide_render = True
            obj.hide_set(True)
    for obj in parts+[rig]:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(SRC/f'travel_coat_{variant}.blend'))
    # glTF needs explicit shell geometry, not Blender-only modifiers.
    for obj in parts:
        bpy.context.view_layer.objects.active = obj
        for modifier in list(obj.modifiers):
            if modifier.type!='ARMATURE':
                bpy.ops.object.modifier_apply(modifier=modifier.name)
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode='OBJECT')
    # Keep independently swappable modules, consolidating only within modules.
    modules = {}
    for obj in parts:
        category = 'OathTrousers' if obj.name.startswith('Gathered_trouser') else 'OathFootwear' if obj.name.startswith(('Leather_boot','Boot_sole_welt')) else 'OathTravelCoat'
        modules.setdefault(category,[]).append(obj)
    garments = []
    for category,objects in modules.items():
        bpy.ops.object.select_all(action='DESELECT')
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = objects[0]
        bpy.ops.object.join()
        garment = bpy.context.object
        garment.name = category
        garments.append(garment)
    bpy.ops.object.select_all(action='DESELECT')
    for garment in garments:
        garment.select_set(True)
    rig.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/f'travel_coat_{variant}.glb'),export_format='GLB',
        use_selection=True,export_yup=True,export_cameras=False,export_lights=False,
        export_animations=False,export_def_bones=False,export_all_influences=False)
    manifest.append({'variant':variant,'triangles':sum(sum(len(p.vertices)-2 for p in g.data.polygons) for g in garments),
        'editable_pieces':len(parts),'runtime_surfaces':sum(len(g.data.materials) for g in garments),
        'modules':[g.name for g in garments],'joints':len(rig.data.bones)})

(OUT/'source_manifest.json').write_text(json.dumps({'status':'garment candidate; visual review required',
    'artwork':'Original project garment foundation plus newly modeled curved armor lames, rims, tassets, shoulder assemblies and ceremonial relief; candidate, not finished hero asset',
    'reference':'CC0 Quaternius Universal Base Characters; assets/characters/universal_base/License_Standard.txt',
    'sources':'art_source/oath_regalia/travel_coat_male.blend',
    'builder':'tools/build_oath_regalia.py','variants':manifest,
    'limitations':['Not a completed character overhaul','No Android performance approval','No LODs yet']},indent=2))
print('COAT_EXPORT',json.dumps(manifest))

