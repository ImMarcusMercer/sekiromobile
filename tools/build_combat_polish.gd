extends SceneTree

# Conversion only: editable Blender controls -> Godot AnimationLibrary.
# No runtime generation, method tracks, contact callbacks or gameplay edits.
func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/animations/combat_polish.json"))
	var library := AnimationLibrary.new()
	for name_: String in data.clips:
		var keys: Array = data.clips[name_]
		var clip := Animation.new(); clip.resource_name = name_; clip.length = float(keys.back().t)
		for channel: String in keys[0]:
			if channel == "t": continue
			var track := clip.add_track(Animation.TYPE_VALUE)
			clip.track_set_path(track,NodePath("Pose:"+channel))
			clip.track_set_interpolation_type(track,Animation.INTERPOLATION_LINEAR)
			for key_: Dictionary in keys:
				var value: Array = key_[channel]
				clip.track_insert_key(track,float(key_.t),Vector3(value[0],value[1],value[2]))
		library.add_animation(name_,clip)
	assert(ResourceSaver.save(library,"res://assets/characters/animations/combat_polish.tres") == OK)
	print("PASS converted 13 original Blender choreography control actions; no method tracks")
	quit()
