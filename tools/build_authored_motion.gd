extends SceneTree

# Authored additive skeletal motion in game-space radians. These curves are
# independent of hit timing; the pose driver samples normalized clip progress.
func _initialize() -> void:
	if FileAccess.file_exists("res://assets/characters/animations/authored_motion.tres") and "--replace-authored" not in OS.get_cmdline_user_args():
		push_error("Existing authored library preserved. Use expand_authored_motion.gd to add missing clips; --replace-authored explicitly replaces the library.")
		quit(1)
		return
	var library := AnimationLibrary.new()
	var poses := {
		"walk": [[0,0,0], [0.025,0.045,-0.025], [0,0,0], [0.025,-0.045,0.025], [0,0,0]],
		"guard_walk": [[0,0,0], [0.015,0.025,-0.015], [0,0,0], [0.015,-0.025,0.015], [0,0,0]],
		"dash": [[-0.05,0,0], [0.12,0,0], [0.08,0,0], [-0.025,0,0], [0,0,0]],
		"light": [[0,0,0], [-0.04,-0.06,-0.03], [0.06,0.07,0.025], [0.025,0.03,0], [0,0,0]],
		"light_reverse": [[0,0,0], [-0.035,0.06,0.03], [0.055,-0.07,-0.025], [0.02,-0.03,0], [0,0,0]],
		"heavy": [[0,0,0], [-0.08,-0.03,0], [0.10,0.035,0], [0.04,0.02,0], [0,0,0]],
		"thrust": [[0,0,0], [-0.055,-0.035,0], [0.085,0.025,0], [0.025,0,0], [0,0,0]],
		"sweep": [[0,0,0], [0.025,-0.07,-0.05], [0.075,0.09,0.035], [0.02,0.04,0.02], [0,0,0]],
		"mikiri": [[0,0,0], [-0.035,0,-0.035], [0.07,0,0.02], [0.02,0,0], [0,0,0]],
		"deflect": [[0,0,0], [-0.025,-0.025,0], [-0.05,0.025,0.02], [0.015,0,0], [0,0,0]],
		"deathblow": [[0,0,0], [-0.04,-0.04,-0.03], [0.07,0.06,0.02], [0.03,0.03,0], [0,0,0]],
		"deathblow_victim": [[0,0,0], [0.035,0,-0.025], [0.08,0.025,0], [0.02,0.02,0], [0,0,0]],
	}
	for name_ in poses:
		var clip := Animation.new()
		clip.length = 1.0
		clip.resource_name = name_
		if name_ in ["walk", "guard_walk"]: clip.loop_mode = Animation.LOOP_LINEAR
		for bone in ["pelvis", "spine_03", "Head"]:
			var track := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track, NodePath("Skeleton3D:" + bone))
			var influence := 0.45 if bone == "pelvis" else (-0.25 if bone == "Head" else 1.0)
			for i in range(5):
				var pose: Array = poses[name_][i]
				clip.rotation_track_insert_key(track, float(i) / 4, Quaternion.from_euler(Vector3(pose[0],pose[1],pose[2]) * influence))
		library.add_animation(name_, clip)
	assert(ResourceSaver.save(library, "res://assets/characters/animations/authored_motion.tres") == OK)
	print("Saved twelve editable additive skeletal clips")
	quit()
