"""Isolated automated reduction experiment, not production model promotion."""
from pathlib import Path
import bpy, json

root = Path(__file__).resolve().parent
results = []
for name in ['ninja-rigged', 'samurai-rigged']:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(root / 'originals' / (name + '.glb')))
    for obj in list(bpy.context.scene.objects):
        if obj.type != 'MESH' or not any(mod.type == 'ARMATURE' for mod in obj.modifiers):
            continue
        bpy.context.view_layer.objects.active = obj
        before = sum(len(face.vertices) - 2 for face in obj.data.polygons)
        modifier = obj.modifiers.new('Research reduction - preserve source separately', 'DECIMATE')
        modifier.ratio = .15
        modifier.use_collapse_triangulate = True
		# Reduce rest geometry before the armature deforms it.
        while obj.modifiers.find(modifier.name) > 0:
            bpy.ops.object.modifier_move_up(modifier=modifier.name)
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        after = sum(len(face.vertices) - 2 for face in obj.data.polygons)
        results.append(dict(asset=name, before_triangles=before, after_triangles=after,
                            vertex_groups=len(obj.vertex_groups), uv_layers=len(obj.data.uv_layers)))
    bpy.ops.wm.save_as_mainfile(filepath=str(root / (name + '-reduction-study.blend')))
    for obj in bpy.context.scene.objects:
        obj.select_set(obj.type == 'ARMATURE' or (obj.type == 'MESH' and any(mod.type == 'ARMATURE' for mod in obj.modifiers)))
    bpy.ops.export_scene.gltf(filepath=str(root / 'godot_lab' / 'models' / (name + '-reduced.glb')),
                             export_format='GLB', export_animations=True, use_selection=True)
(root / 'reduction_report.json').write_text(json.dumps(results, indent=2))
print('RESEARCH reduction complete; no production files touched')
