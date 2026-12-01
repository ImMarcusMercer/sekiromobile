extends SceneTree

func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/animations/boss_reference_motion.json"))
	var library := AnimationLibrary.new()
	for name_: String in data.clips:
		var keys: Array = data.clips[name_]
		var animation := Animation.new(); animation.length = float(keys.back().t)
		for channel: String in keys[0]:
			if channel=="t": continue
			var track := animation.add_track(Animation.TYPE_VALUE)
			animation.track_set_path(track,NodePath("Pose:"+channel))
			for key: Dictionary in keys:
				var v: Array = key[channel]
				animation.track_insert_key(track,float(key.t),Vector3(v[0],v[1],v[2]))
		library.add_animation(name_,animation)
	assert(ResourceSaver.save(library,"res://assets/characters/animations/boss_reference_motion.tres")==OK)
	var oath := preload("res://scripts/oath_animations.gd").build()
	assert(ResourceSaver.save(oath,"res://assets/characters/animations/oath_choreography.tres")==OK)
	print("PASS built original reference control library and Oath clips; contact markers retained")
	quit()
