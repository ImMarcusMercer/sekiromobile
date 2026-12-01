"""Audit task-owned sources; three wire overlays are Blender QA, not in-engine evidence."""
from pathlib import Path
import bpy,json,math
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2];DIR=ROOT/'art_sources/blender_work/maps_pass2';OUT=ROOT/'docs/maps_pass2_evidence';assert bpy.context.scene.get('automation_service')
report={}
for path in sorted(DIR.glob('*.blend')):
 bpy.ops.wm.open_mainfile(filepath=str(path));scene=bpy.context.scene
 assert scene.get('automation_service') and scene.get('pass2_module')==path.stem
 visible=[o for o in scene.objects if o.type=='MESH' and not o.hide_render]
 colors=[o.data.color_attributes.get('AmbientBake') for o in visible];colors=[c for c in colors if c]
 report[path.stem]={'visible_meshes':len(visible),'triangles':sum(len(o.data.polygons) for o in visible),'packed_images':sum(im.packed_file is not None for im in bpy.data.images),'baked_ao_meshes':len(colors),'ambient_bake_range':[min((v.color[0] for c in colors for v in c.data),default=1),max((v.color[0] for c in colors for v in c.data),default=1)],'rig':'N/A: static scenery'}
 if path.stem not in ['temple_hall','sacred_tree','gorge']:continue
 bounds=[o.matrix_world@Vector(v) for o in visible for v in o.bound_box];lo=Vector([min(v[i] for v in bounds) for i in range(3)]);hi=Vector([max(v[i] for v in bounds) for i in range(3)]);center=(lo+hi)*.5;size=max(hi-lo)
 material=bpy.data.materials.new('QA wire');material.diffuse_color=(.9,.92,.94,1)
 for original in visible:
  obj=original.copy();obj.data=original.data.copy();scene.collection.objects.link(obj);obj.data.materials.clear();obj.data.materials.append(material);mod=obj.modifiers.new('QA edge overlay','WIREFRAME');mod.thickness=size*.00065;mod.use_replace=True
 camera_data=bpy.data.cameras.new('Source QA');camera=bpy.data.objects.new('Source QA',camera_data);scene.collection.objects.link(camera);camera.location=center+Vector((1.1,-1.4,.8))*size;camera.rotation_euler=(center-camera.location).to_track_quat('-Z','Y').to_euler();camera_data.type='ORTHO';camera_data.ortho_scale=size*1.4;scene.camera=camera
 scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='MATERIAL';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.background_type='WORLD';scene.world.color=(.035,.045,.055)
 scene.render.resolution_x=960;scene.render.resolution_y=640;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.render.filepath=str(OUT/('source-wire-'+path.stem+'.png'));bpy.ops.render.render(write_still=True)
(OUT/'blender-source-audit.json').write_text(json.dumps(report,indent=2),encoding='utf-8');print('PASS 20 editable source audits and three Blender wire QA renders; files not modified')
