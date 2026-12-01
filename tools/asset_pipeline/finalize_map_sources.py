"""Pack the same PBR sets/tints used by Godot into our editable Blender files.
Only opens explicitly named files created by this map task, never user scenes.
"""
from pathlib import Path
import bpy,json
ROOT=Path(__file__).resolve().parents[2]
SOURCES=ROOT/'art_sources/blender_work/maps_revision'
names=['ember_rooftop','reed_field','celestial_court','ravine_bridge','echo_monastery','hunt_ground','chapter_lantern','chapter_pier']
mapping={'WeatheredTimber':('wood_planks',(.67,.58,.46)), 'FadedLacquer':('wood_planks',(.55,.20,.12)), 'RavineStone':('rock_face_03',(.58,.67,.67)), 'CourtStone':('rock_face_03',(.76,.75,.66)), 'SacredPaleStone':('rock_face_03',(.92,.98,.94)), 'EarthAndGrass':('earth',(.88,.91,.78)), 'CharcoalRoofTile':('ceramic',(.58,.65,.68)), 'WarmTileVariation':('ceramic',(.78,.70,.61))}
reports=[]
for name in names:
 source=SOURCES/(name+'.blend');assert source.resolve().is_relative_to(SOURCES.resolve())
 bpy.ops.wm.open_mainfile(filepath=str(source));assert bpy.context.scene.get('automation_service')
 for mat in bpy.data.materials:
  if mat.name not in mapping or not mat.use_nodes:continue
  family,tint=mapping[mat.name];nodes=mat.node_tree.nodes;links=mat.node_tree.links;shader=nodes.get('Principled BSDF')
  for node in list(nodes):
   if node.type not in ['BSDF_PRINCIPLED','OUTPUT_MATERIAL']:nodes.remove(node)
  shader.inputs['Base Color'].default_value=(*tint,1)
  for suffix,socket in [('diff','Base Color'),('rough','Roughness'),('nor_gl','Normal'),('ao',None)]:
   node=nodes.new('ShaderNodeTexImage');node.image=bpy.data.images.load(str(ROOT/'assets/environments/map_kit/1024'/f'{family}_{suffix}.jpg'),check_existing=True)
   if suffix!='diff':node.image.colorspace_settings.name='Non-Color'
   if suffix=='nor_gl':
    normal=nodes.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.7;links.new(node.outputs['Color'],normal.inputs['Color']);links.new(normal.outputs['Normal'],shader.inputs['Normal'])
   elif suffix=='diff':
    tint_node=nodes.new('ShaderNodeMixRGB');tint_node.blend_type='MULTIPLY';tint_node.inputs[0].default_value=1;tint_node.inputs[2].default_value=(*tint,1)
    links.new(node.outputs['Color'],tint_node.inputs[1]);links.new(tint_node.outputs['Color'],shader.inputs['Base Color'])
   elif socket:links.new(node.outputs['Color'],shader.inputs[socket])
   else:node.label='Ambient occlusion — bound by Godot adapter'
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(source))
 reports.append({'map':name,'path':str(source),'packed_images':sum(bool(image.packed_file) for image in bpy.data.images),'editable_mesh_objects':sum(o.type=='MESH' for o in bpy.data.objects),'status':'PBR packed; Godot lighting/water/wind remain authoritative presentation'})
(ROOT/'asset_staging/maps_revision/source-report.json').write_text(json.dumps(reports,indent=2))
print('FINALIZED_MAP_SOURCES',len(reports))
