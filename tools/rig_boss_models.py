"""Blender: native rest calibration and experimental weighted rigs; full geometry.

Run Blender --background --python tools/rig_boss_models.py.
Sources are never overwritten. Editable .blend output and per-model rig reports
remain under art_source. Automatic weights are prototypes, not hand-polished art.
"""
from pathlib import Path
import bpy, bmesh, json, math, sys, numpy as np
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT/'Downloads/new assets'
OUT = ROOT/'assets/characters/boss_models'
ART = ROOT/'art_source/boss_integration_runtime'
records = json.loads((ART/'sources.json').read_text(encoding='utf-8'))
calibrations = json.loads((OUT/'calibration.json').read_text()) if (OUT/'calibration.json').exists() else {}
only = sys.argv[sys.argv.index('--only')+1] if '--only' in sys.argv else None

def points(meshes):
    chunks=[]
    deps=bpy.context.evaluated_depsgraph_get()
    for obj in meshes:
        evaluated=obj.evaluated_get(deps)
        mesh=evaluated.to_mesh()
        verts=np.empty(len(mesh.vertices)*3,dtype=np.float64)
        mesh.vertices.foreach_get('co',verts)
        verts=verts.reshape(-1,3)
        transform=np.array(obj.matrix_world)
        verts=verts @ transform[:3,:3].T + transform[:3,3]
        chunks.append(verts)
        evaluated.to_mesh_clear()
    return np.concatenate(chunks)

def make_rig(meshes, quad=False, large=False):
    # Bake object placement, keeping UVs, materials, vertex counts and topology.
    for obj in meshes:
        transform=obj.matrix_world.copy()
        obj.parent=None
        obj.data.transform(transform)
        obj.matrix_world=Matrix.Identity(4)
	
    if quad:
        # The supplied black wolf faces Blender -Y; the new anatomy is +Y.
        for obj in meshes: obj.data.transform(Matrix.Rotation(math.pi,4,'Z'))
    cloud=points(meshes)
    lower,upper=cloud.min(axis=0),cloud.max(axis=0)
    extent=upper-lower
    if quad and extent[0]>extent[1]:
        rotation=Matrix.Rotation(math.pi*.5,4,'Z')
        for obj in meshes:obj.data.transform(rotation)
        cloud=points(meshes);lower,upper=cloud.min(axis=0),cloud.max(axis=0);extent=upper-lower
    fit=(2.5/extent[1]) if quad else (2.4/extent[2])
    matrix=Matrix.Scale(fit,4) @ Matrix.Translation(Vector((-(lower[0]+upper[0])*.5,-(lower[1]+upper[1])*.5,-lower[2])))
    for obj in meshes:obj.data.transform(matrix)
    cloud=points(meshes);lo,hi=cloud.min(axis=0),cloud.max(axis=0)
    h=float(hi[2]);w=float(hi[0]-lo[0]);length=float(hi[1]-lo[1])
    definitions=[]
    def bone(name,head,tail,parent=None):definitions.append((name,Vector(head),Vector(tail),parent))
    if quad:
        bone('pelvis',(0,-.2*length,.65*h),(0,0,.7*h))
        bone('spine',(0,0,.7*h),(0,.2*length,.72*h),'pelvis')
        bone('chest',(0,.2*length,.72*h),(0,.3*length,.85*h),'spine')
        bone('neck',(0,.3*length,.85*h),(0,.4*length,.92*h),'chest')
        bone('head',(0,.4*length,.92*h),(0,.48*length,.86*h),'neck')
        for i in range(4):bone('tail_'+str(i),(0,-length*(.2+i*.07),h*(.65-i*.08)),(0,-length*(.27+i*.07),h*(.57-i*.08)),'pelvis' if i==0 else 'tail_'+str(i-1))
        for side,sign in [('l',1),('r',-1)]:
            x=sign*w*.28
            for prefix,y,parent in [('front',.2*length,'chest'),('hind',-.2*length,'pelvis')]:
                root=(x,y,.65*h);knee=(x,y+(.025 if prefix=='front' else .1)*length,.34*h)
                ankle=(x,y+(.025 if prefix=='front' else -.025)*length,.08*h)
                toe=(x,y+.08*length,.03*h)
                bone(prefix+'_upper_'+side,root,knee,parent)
                bone(prefix+'_lower_'+side,knee,ankle,prefix+'_upper_'+side)
                bone(prefix+'_paw_'+side,ankle,toe,prefix+'_lower_'+side)
    else:
        bone('pelvis',(0,0,.49*h),(0,0,.56*h))
        bone('spine_01',(0,0,.56*h),(0,0,.63*h),'pelvis')
        bone('spine_02',(0,0,.63*h),(0,0,.70*h),'spine_01')
        bone('spine_03',(0,0,.70*h),(0,0,.79*h),'spine_02')
        bone('neck_01',(0,0,.79*h),(0,0,.86*h),'spine_03')
        bone('Head',(0,0,.86*h),(0,0,.99*h),'neck_01')
        for side,sign in [('l',1),('r',-1)]:
            shoulder=Vector((sign*(.22 if large else .14)*h,0,(.70 if large else .78)*h))
            region=cloud[(cloud[:,0]*sign>.18*h)&(cloud[:,2]>.40*h)&(cloud[:,2]<.84*h)]
            far=float(np.quantile(region[:,0]*sign,.97)) if len(region)>20 else .21*h
            far=min(far,.48*h)
            if large:
                elbow=Vector((sign*.27*h,0,.48*h));wrist=Vector((sign*.28*h,.02*h,.30*h))
            elif far>.29*h:
                outer=region[region[:,0]*sign>far*.9]
                wrist=Vector((sign*far,float(np.median(outer[:,1])),float(np.median(outer[:,2]))))
                elbow=shoulder.lerp(wrist,.5)
            else:
                elbow=Vector((sign*.19*h,0,.62*h));wrist=Vector((sign*.21*h,0,.46*h))
            bone('clavicle_'+side,(0,0,.78*h),shoulder,'spine_03')
            bone('upperarm_'+side,shoulder,elbow,'clavicle_'+side)
            bone('lowerarm_'+side,elbow,wrist,'upperarm_'+side)
            direction=(wrist-elbow).normalized()
            hand_tip=wrist+direction*.05*h
            bone('hand_'+side,wrist,hand_tip,'lowerarm_'+side)
            for digit,offset in [('thumb',-.025),('index',-.012),('middle',0),('ring',.012),('pinky',.024)]:
                start=hand_tip+Vector((0,offset*h,0))
                for segment in range(1,4):
                    tail=start+direction*.015*h
                    bone(digit+'_0'+str(segment)+'_'+side,start,tail,'hand_'+side if segment==1 else digit+'_0'+str(segment-1)+'_'+side)
                    start=tail
            foot_points=cloud[(cloud[:,2]<.12*h)&(cloud[:,0]*sign>0)]
            fx=float(np.median(foot_points[:,0])) if len(foot_points) else sign*.08*h
            fx=sign*min(max(abs(fx),.055*h),.18*h)
            hip=(fx,0,.49*h);knee=(fx,.015*h,.27*h);ankle=(fx,0,.055*h)
            bone('thigh_'+side,hip,knee,'pelvis')
            bone('calf_'+side,knee,ankle,'thigh_'+side)
            bone('foot_'+side,ankle,(fx,-.075*h,.025*h),'calf_'+side)
    data=bpy.data.armatures.new('ExperimentalWeightedRig')
    arm=bpy.data.objects.new('GameplaySkinRig',data);bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active=arm;arm.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    for name,head,tail,parent in definitions:
        item=data.edit_bones.new(name);item.head=head;item.tail=tail
        if parent:item.parent=data.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    # Four nearest bone capsules, smooth falloff. No rigid mesh-object rotations.
    # Quantized buckets keep assignment practical for the 1.9M-triangle wolf.
    heads=np.array([tuple(d[1]) for d in definitions]);tails=np.array([tuple(d[2]) for d in definitions]);segments=tails-heads
    denominator=np.maximum((segments*segments).sum(axis=1),1e-8)
    for obj in meshes:
        groups=[obj.vertex_groups.new(name=d[0]) for d in definitions]
        verts=np.empty(len(obj.data.vertices)*3,dtype=np.float64);obj.data.vertices.foreach_get('co',verts);verts=verts.reshape(-1,3)
        for start in range(0,len(verts),16384):
            chunk=verts[start:start+16384]
            diff=chunk[:,None,:]-heads[None,:,:]
            projection=np.clip((diff*segments).sum(axis=2)/denominator,0,1)
            distances=np.linalg.norm(diff-projection[:,:,None]*segments,axis=2)
            order=np.argpartition(distances,3,axis=1)[:,:4]
            selected=np.take_along_axis(distances,order,axis=1)
            weights=np.exp(-(selected-selected.min(axis=1,keepdims=True))/max(h*.018,.001))
            weights/=weights.sum(axis=1,keepdims=True)
            quantized=np.maximum(1,np.round(weights*255)).astype(np.int32)
            for index,group in enumerate(groups):
                rows,columns=np.where(order==index)
                for value in np.unique(quantized[rows,columns]):
                    indices=(rows[quantized[rows,columns]==value]+start).tolist()
                    if indices:group.add(indices,float(value)/255,'REPLACE')
        modifier=obj.modifiers.new('Weighted deformation','ARMATURE');modifier.object=arm
        obj.parent=arm
    return arm,definitions

for role,record in records.items():
    if only and role != only: continue
    print('PROCESS',role,flush=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(SOURCE/record['source_file']))
    for obj in bpy.data.objects:
        if obj.animation_data:obj.animation_data_clear()
        if obj.type=='ARMATURE':
            for bone in obj.pose.bones:bone.matrix_basis=Matrix.Identity(4)
    meshes=[obj for obj in bpy.context.scene.objects if obj.type=='MESH' and len(obj.data.materials)>0]
    if role=='father':
        # The supplied RONIN scene has TWO alternative figures side by side.
        # Preserve the pair as editable source; rig one complete figure, rather
        # than binding two different bodies to one torso.
        bpy.ops.wm.save_as_mainfile(filepath=str(ART/'father_supplied_pair.blend'))
        cloud=points(meshes);split=float((cloud[:,0].min()+cloud[:,0].max())*.5)
        kept=[]
        for obj in meshes:
            mesh=bmesh.new();mesh.from_mesh(obj.data)
            remove=[v for v in mesh.verts if (obj.matrix_world@v.co).x>split]
            bmesh.ops.delete(mesh,geom=remove,context='VERTS')
            if len(mesh.faces)==0:
                mesh.free();bpy.data.objects.remove(obj,do_unlink=True);continue
            mesh.to_mesh(obj.data);mesh.free();obj.data.update();kept.append(obj)
        meshes=kept
    hidden=[]
    for obj in meshes:
        label=obj.name.lower()
        if role=='warden_orc' and 'axe' in label:hidden.append(obj)
        if role in ['storm','mist','guardian'] and any('weapon' in m.name.lower() or 'katana' in m.name.lower() or 'initialshadinggroup' in m.name.lower() for m in obj.data.materials if m):hidden.append(obj)
    if record['auto_rig_required']:
        arm,definitions=make_rig(meshes,role=='wolf_two',role=='colossus')
        bpy.ops.object.select_all(action='DESELECT')
        for obj in meshes+[arm]:obj.select_set(True)
        bpy.context.view_layer.objects.active=arm
        bpy.ops.wm.save_as_mainfile(filepath=str(ART/(role+'.blend')))
        bpy.ops.export_scene.gltf(filepath=str(OUT/role/'model.glb'),export_format='GLB',use_selection=True,export_animations=False,export_skins=True,export_yup=True)
        (ART/(role+'_rig.json')).write_text(json.dumps({'method':'Experimental four-capsule smooth weights, full geometry','bones':[d[0] for d in definitions],'vertices':sum(len(o.data.vertices) for o in meshes),'manual_weight_refinement':False},indent=2),encoding='utf-8')
    bpy.context.view_layer.update()
    cloud=points([m for m in meshes if m not in hidden])
    # Blender +Z up -> glTF/Godot +Y up.
    godot=np.column_stack((cloud[:,0],cloud[:,2],-cloud[:,1]))
    lo,hi=godot.min(axis=0),godot.max(axis=0)
    calibrations[role]={'min':lo.tolist(),'max':hi.tolist(),'hidden_meshes':[o.name for o in hidden], 'auto_rig':record['auto_rig_required']}
    (OUT/'calibration.json').write_text(json.dumps(calibrations,indent=2),encoding='utf-8')
    print('DONE',role,'bounds',lo,hi,flush=True)
print('All weighted rigs and native rest calibrations prepared.',flush=True)
