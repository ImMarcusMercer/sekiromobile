extends RefCounted

# Runtime binding uses the target rig's rest transforms, not Blender's joint axes.
# This keeps artist exports compatible with the existing 65 named combat bones.
static var cache := {}

static func apply(visual: BaseCharacterVisual, variant: String, outfit: Node3D) -> void:
	if not cache.has(variant):
		var scene := load("res://assets/characters/clothing/iron_reed/travel_coat_" + variant + ".glb").instantiate() as Node3D
		var source_rig := scene.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var modules: Array[Dictionary] = []
		for source in scene.find_children("*", "MeshInstance3D", true, false):
			var source_to_rig: Transform3D = source_rig.transform.affine_inverse() * source.transform
			assert(source_to_rig.is_equal_approx(Transform3D.IDENTITY), "Apply garment object transforms before export")
			var skin := source.skin.duplicate() as Skin
			for index in range(skin.get_bind_count()):
				var label := skin.get_bind_name(index)
				var bone := visual.skeleton.find_bone(label)
				assert(bone >= 0, "Unknown garment bone: " + label)
				skin.set_bind_pose(index, visual.skeleton.get_bone_global_rest(bone).affine_inverse())
			modules.append({"name": source.name, "mesh": source.mesh, "skin": skin})
		cache[variant] = modules
		scene.free()
	var retained := ArrayMesh.new()
	for surface in range(visual.garments.mesh.get_surface_count()):
		var label: String = visual.garments.mesh.surface_get_name(surface)
		if label in ["Coat", "Sleeves", "SplitCoatTails", "Trousers", "Boots", "Scarf"]: continue
		var flags: int = visual.garments.mesh.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		retained.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, visual.garments.mesh.surface_get_arrays(surface), [], {}, flags)
		var index := retained.get_surface_count() - 1
		retained.surface_set_name(index, label)
		retained.surface_set_material(index, visual.garments.get_active_material(surface))
	visual.garments.mesh = retained
	for module in cache[variant]:
		var garment := MeshInstance3D.new()
		garment.name = module.name
		garment.mesh = module.mesh
		garment.skin = module.skin
		outfit.add_child(garment)
		garment.global_transform = visual.skeleton.global_transform
		garment.skeleton = garment.get_path_to(visual.skeleton)
	hide_covered_body(visual.skeleton)

static func hide_covered_body(rig: Skeleton3D) -> void:
	# Equipment occlusion mask: enclosed anatomy must not poke through clothing.
	# Work on actor-local copies so removing an outfit restores the source body.
	for body in rig.find_children("*", "MeshInstance3D", true, false):
		if not "superhero" in str(body.name).to_lower(): continue
		var masked := ArrayMesh.new()
		for surface in range(body.mesh.get_surface_count()):
			var arrays: Array = body.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var visible := PackedInt32Array()
			for face in range(0, indices.size(), 3):
				var center := (vertices[indices[face]] + vertices[indices[face+1]] + vertices[indices[face+2]]) / 3.0
				var covered := center.y < 1.10 or (center.y < 1.535 and absf(center.x) < .50)
				if not covered: visible.append_array(indices.slice(face, face+3))
			if visible.is_empty(): continue
			arrays[Mesh.ARRAY_INDEX] = visible
			# Preserve custom channel encodings as well as 8-weight skin flags.
			# The female source carries channels absent from the male source.
			var flags: int = body.mesh.surface_get_format(surface)
			masked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
			masked.surface_set_material(masked.get_surface_count()-1, body.get_active_material(surface))
		assert(masked.get_surface_count() > 0, "Body mask must retain head and hands")
		body.mesh = masked
