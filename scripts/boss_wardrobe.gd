class_name BossWardrobe
extends RefCounted

static func apply(fighter: Fighter, style: String) -> void:
	var visual := fighter.base_character
	if not is_instance_valid(visual): return
	var rig := visual.skeleton
	var motion: SecondaryMotion = visual.get_meta("secondary_motion", null)
	if motion != null:
		motion.fabrics.clear()
		motion.cloth_rigs.clear()
	for child in rig.get_children():
		if child.has_meta("boss_outfit"):
			child.hide()
			child.queue_free()
	var path := "res://assets/characters/clothing/bosses/" + style + ".tscn"
	if not ResourceLoader.exists(path): return
	var outfit := load(path).instantiate() as Node3D
	visual.set_coat_tint(outfit.get_meta("coat_tint"))
	for part in outfit.get_children():
		var bone: String = part.get_meta("bone")
		var index := rig.find_bone(bone)
		if index < 0: continue
		var attachment := visual.socket("BossOutfit", bone)
		attachment.set_meta("boss_outfit", true)
		for node in part.find_children("*", "Node", true, false): node.owner = null
		part.owner = null
		outfit.remove_child(part)
		attachment.add_child(part)
		var rest_world := rig.global_transform * rig.get_bone_global_rest(index)
		var target := fighter.visual.global_transform * Transform3D(Basis.IDENTITY, part.get_meta("mount_position"))
		part.transform = rest_world.affine_inverse() * target
		# Shoulder plates follow the upper arm rather than cutting through it
		# when the guard is raised. Keep their authored rest-space placement.
		if str(part.name) == "Mantle":
			for plate in part.get_children():
				if not plate is MeshInstance3D or str(plate.name) == "SplitMantle": continue
				var arm := "upperarm_l" if plate.position.x < 0 else "upperarm_r"
				var arm_index := rig.find_bone(arm)
				if arm_index < 0: continue
				var plate_target: Transform3D = target * plate.transform
				var plate_socket := visual.socket("BossShoulder", arm)
				plate_socket.set_meta("boss_outfit", true)
				part.remove_child(plate)
				plate_socket.add_child(plate)
				plate.transform = (rig.global_transform * rig.get_bone_global_rest(arm_index)).affine_inverse() * plate_target
		var secondary: SecondaryMotion = visual.get_meta("secondary_motion", null)
		if secondary != null:
			for mesh in part.find_children("SplitMantle", "MeshInstance3D", true, false): secondary.add_cloth(mesh)
	outfit.free()
