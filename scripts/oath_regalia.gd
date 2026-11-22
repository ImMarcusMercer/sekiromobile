extends RefCounted

# Explicit art candidate only. Apply after EnemyAppearance.configure so legacy
# wardrobe overlays can be removed while weapons and all combat state survive.
static func apply(fighter: Fighter) -> void:
	if fighter.ai_style != "oath" or fighter.has_meta("oath_regalia_applied"): return
	fighter.set_meta("oath_regalia_applied", true)
	var visual := fighter.base_character
	var rig := visual.skeleton
	visual.garments.hide()
	var underrobe := visual.find_child("InnerRobe", true, false) as Node3D
	if underrobe != null: underrobe.hide()
	for child in rig.get_children():
		if child is Node3D and (child.has_meta("boss_outfit") or str(child.name).begins_with("Outfit")):
			child.hide()
	var outfit := Node3D.new()
	outfit.name = "OathRegaliaCandidate"
	visual.add_child(outfit)
	var source := load("res://assets/characters/clothing/oath_regalia/travel_coat_male.glb").instantiate() as Node3D
	var source_rig := source.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for mesh in source.find_children("*", "MeshInstance3D", true, false):
		assert((source_rig.transform.affine_inverse() * mesh.transform).is_equal_approx(Transform3D.IDENTITY))
		var skin := mesh.skin.duplicate() as Skin
		for index in range(skin.get_bind_count()):
			var bone := rig.find_bone(skin.get_bind_name(index))
			assert(bone >= 0)
			skin.set_bind_pose(index, rig.get_bone_global_rest(bone).affine_inverse())
		var garment := MeshInstance3D.new()
		garment.name = mesh.name
		garment.mesh = mesh.mesh
		garment.skin = skin
		outfit.add_child(garment)
		garment.global_transform = rig.global_transform
		garment.skeleton = garment.get_path_to(rig)
	preload("res://scripts/iron_reed_outfit.gd").hide_covered_body(rig)
	source.free()
