"""Durable deformation and wire evidence from the local MCP review rig."""
from pathlib import Path
import bpy,math
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'docs/combat_polish_evidence/blender'
OUT.mkdir(parents=True,exist_ok=True)
assert bpy.context.scene.get('automation_service')
rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE' and o.name!='Combat_Choreography_Controls')
scene=bpy.context.scene
for obj in list(scene.objects):
 if obj.type=='CAMERA' and obj.name.startswith('Deformation_Review_Camera'):bpy.data.objects.remove(obj,do_unlink=True)
bpy.ops.object.camera_add(location=(2.7,-3.6,2.0))
cam=bpy.context.object;cam.name='Deformation_Review_Camera';cam.rotation_euler=(Vector((0,0,.9))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=2.2;scene.camera=cam
scene.render.engine='BLENDER_WORKBENCH';scene.render.resolution_x=640;scene.render.resolution_y=640;scene.render.resolution_percentage=100
scene.display.shading.light='STUDIO';scene.display.shading.color_type='MATERIAL';scene.display.shading.show_shadows=True;scene.display.shading.show_cavity=True;scene.display.shading.background_type='WORLD';scene.world.color=(.12,.12,.12)
for image in bpy.data.images:
 if image.source=='FILE' and not image.packed_file:
  try:image.pack()
  except RuntimeError:pass
for move,frame in [('one_mind',10),('one_mind',22),('one_mind',100),('mortal_draw',38),('dragon_flash',59),('stomp',6)]:
 rig.animation_data.action=bpy.data.actions[move+'__65bone_preview'];scene.frame_set(frame)
 scene.render.filepath=str(OUT/(move+'-%03d.png'%frame));bpy.ops.render.render(write_still=True)
# A separate wire overlay documents actual skinned geometry; it is not a new
# production mesh and is disabled again before saving the editable source.
overlays=[]
for obj in list(scene.objects):
 if obj.type=='MESH' and any(m.type=='ARMATURE' and m.object==rig for m in obj.modifiers):
  clone=obj.copy();clone.data=obj.data.copy();scene.collection.objects.link(clone)
  mod=clone.modifiers.new('Review wire only','WIREFRAME');mod.thickness=.002;mod.use_replace=True;overlays.append(clone)
scene.render.filepath=str(OUT/'stomp-wire.png');bpy.ops.render.render(write_still=True)
for obj in overlays:bpy.data.objects.remove(obj,do_unlink=True)
rig.animation_data.action=bpy.data.actions['one_mind__65bone_preview'];scene.frame_set(22)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art_sources/combat_polish/combat_choreography.blend'))
print('Saved six Blender deformation frames, wire overlay, camera and packed editable source')
