extends SceneTree

var output := "user://animation_review/task3"

func _initialize() -> void:
	create_timer(120).timeout.connect(func(): quit(1))
	call_deferred("check")

func capture(label_: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output + "/" + label_ + ".png")

func check() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280,720)
	GamePreferences.current().data.pause_unfocused = false
	var preview = load("res://tools/AnimationPreview.tscn").instantiate()
	root.add_child(preview)
	preview.playing = false
	await process_frame
	var actor: Fighter = preview.actor
	var secondary: SecondaryMotion = actor.base_character.get_meta("secondary_motion")
	assert(actor.base_character.pose_driver.AUTHORED_MOTION.get_animation_list().size() >= 28)
	var rows := ["fps,clip,samples,max_pose_time_usec"]
	for fps in [30,60]:
		Engine.max_fps = fps
		for clip in ["walk","guard_walk","dash","jump","thrust","sweep","art_gale","art_descent","art_flow","art_whirlwind","art_reversal","stagger","stagger_recover","deathblow"]:
			preview.select_clip(clip)
			var max_time := 0
			for frame in range(12):
				preview.elapsed = preview.timeline.max_value * float(frame) / 12.0
				preview.sample()
				var start := Time.get_ticks_usec()
				actor.base_character.pose_driver.apply_pose()
				max_time = maxi(max_time, Time.get_ticks_usec()-start)
				for pose in actor.base_character.pose_driver.last_pose.values(): assert(pose.origin.is_finite() and pose.basis.is_finite())
				await process_frame
			rows.append("%d,%s,12,%d" % [fps,clip,max_time])
			if clip in ["guard_walk","thrust","stagger"]: await capture("%d_%s" % [fps,clip])
	for style in ["warden","storm","illusion","colossus","mist","father","guardian","dragon","oath","veil","memory","demon"]:
		BossWardrobe.apply(actor, style)
		assert(secondary.cloth_rigs.size() == 1)
		assert(secondary.cloth_rigs[0].get_bone_count() == 3)
		for clip in ["block","thrust","sweep","jump","stagger","deathblow"]:
			preview.select_clip(clip)
			preview.elapsed = preview.timeline.max_value * 0.45
			preview.sample()
			await process_frame
			actor.base_character.pose_driver.apply_pose()
			for mesh in actor.base_character.find_children("*", "MeshInstance3D", true, false): assert(mesh.global_transform.is_finite())
		preview.select_clip("block")
		preview.elapsed = 0.3
		preview.sample()
		await process_frame
		if style in ["warden","mist","demon"]: await capture("outfit_"+style)
		if style == "mist":
			preview.set_view(2)
			await capture("mist_mantle_back")
			preview.set_view(0)
	preview.paired = true
	preview.set_view(1)
	preview.partner.show()
	preview.select_clip("deathblow")
	for t in [0.0,0.6,0.9,1.15,1.7,2.4]:
		preview.elapsed = t
		preview.sample()
		await process_frame
		await capture("pair_" + str(t).replace(".","_"))
	if DisplayServer.get_name() != "headless":
		await preview.record_clip()
	secondary.bend = Vector2(0.1,0.1)
	secondary.reset_motion()
	assert(secondary.bend == Vector2.ZERO)
	for preset in ["low","high"]:
		GamePreferences.current().data.graphics_preset = preset
		for frame in range(10): secondary._process(1.0/30)
		assert(secondary.bend.length() <= 0.16)
	var file := FileAccess.open(output + "/pose_samples.csv",FileAccess.WRITE)
	file.store_string("\n".join(rows))
	file.close()
	preview.queue_free()
	await process_frame
	await process_frame
	print("PASS Task3: 30/60 FPS pose samples, twelve outfits, paired playback and secondary-motion reset; review artifacts: ", ProjectSettings.globalize_path(output))
	quit()
