extends SceneTree

# Add missing clips only; never overwrite artist edits. Existing twelve clips stay intact.
func _initialize() -> void:
	var library := load("res://assets/characters/animations/authored_motion.tres") as AnimationLibrary
	var definitions := {
		"cross_cut": [Vector3(-0.04,-0.12,-0.03), Vector3(0.05,0.12,0.04)],
		"rising_cut": [Vector3(0.08,-0.09,-0.05), Vector3(-0.06,0.10,0.02)],
		"overhead_cut": [Vector3(-0.13,-0.03,0), Vector3(0.16,0.04,0)],
		"double_cut": [Vector3(-0.03,-0.12,-0.04), Vector3(0.05,0.13,0.04)],
		"advancing": [Vector3(-0.035,-0.09,0), Vector3(0.11,0.08,0.02)],
		"retreat": [Vector3(0.04,0.08,0), Vector3(-0.06,-0.1,-0.03)],
		"spin": [Vector3(0.05,-0.12,-0.07), Vector3(0.08,0.12,0.06)],
		"grab": [Vector3(-0.11,0,-0.02), Vector3(0.16,0,0.02)],
		"art_gale": [Vector3(-0.09,-0.13,-0.05), Vector3(0.14,0.07,0.03)],
		"art_descent": [Vector3(-0.16,-0.04,0), Vector3(0.19,0.05,0)],
		"art_flow": [Vector3(-0.05,-0.14,-0.06), Vector3(0.07,0.14,0.05)],
		"art_whirlwind": [Vector3(0.07,-0.14,-0.08), Vector3(0.10,0.15,0.07)],
		"art_reversal": [Vector3(-0.07,-0.08,-0.02), Vector3(0.045,0.10,0.035)],
		"block_hit": [Vector3(-0.08,0,-0.025), Vector3(0.035,0,0.01)],
		"hit": [Vector3(-0.09,0.035,-0.04), Vector3(0.04,-0.02,0.015)],
		"heal": [Vector3(-0.025,0.035,0), Vector3(-0.04,0.04,0)],
	}
	for name_ in definitions:
		if library.has_animation(name_): continue
		var clip := Animation.new()
		clip.length = 1.0
		clip.resource_name = name_
		for bone in ["pelvis", "spine_01", "spine_03", "Head"]:
			var track := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track, NodePath("Skeleton3D:" + bone))
			var influence := 0.35 if bone == "pelvis" else (-0.25 if bone == "Head" else 0.65)
			var values: Array = [Vector3.ZERO, definitions[name_][0], definitions[name_][1], definitions[name_][1] * 0.35, Vector3.ZERO]
			for i in range(5): clip.rotation_track_insert_key(track, float(i)/4, Quaternion.from_euler(values[i] * influence))
		library.add_animation(name_, clip)
	assert(ResourceSaver.save(library, "res://assets/characters/animations/authored_motion.tres") == OK)
	print("Authored library: ", library.get_animation_list().size(), " clips; existing curves preserved")
	quit()
