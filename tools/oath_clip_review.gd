extends SceneTree

func _initialize() -> void:
	create_timer(900).timeout.connect(func():quit(1))
	call_deferred("review")

func review() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("rendered_clips")
	root.size = Vector2i(1280,900)
	GamePreferences.current().data.pause_unfocused = false
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	var preview = load("res://tools/AnimationPreview.tscn").instantiate()
	root.add_child(preview)
	assert(preview.actor.base_character.pose_driver != null,"Combat pose driver must compile and initialize")
	preview.playing = false
	preview.set_subject(1)
	var records := []
	var motion_review := "--motion" in OS.get_cmdline_user_args()
	var reviewed := 0
	for clip in preview.actor.anim_player.get_animation_list():
		if not str(clip).begins_with("oath/"): continue
		if "--grip" in OS.get_cmdline_user_args() and clip != "oath/oath_standard_of_ruin_0": continue
		if "--draw" in OS.get_cmdline_user_args() and clip not in ["oath/oath_silent_draw_0","oath/oath_silent_draw_charged_0"]: continue
		if "--critical" in OS.get_cmdline_user_args() and clip not in ["oath/equip","oath/oath_last_breath_reprise_2","oath/oath_storm_spear_verdict_storm_0","oath/oath_standard_of_ruin_0"]: continue
		var animation: Animation = preview.actor.anim_player.get_animation(clip)
		var impact := float(animation.get_meta("impact_time",0))
		preview.select_clip(clip)
		preview.elapsed = impact
		preview.sample()
		for frame in range(6): await process_frame
		var equipment = preview.actor.get_node("OathEquipment")
		var segment: PackedVector3Array = preview.actor.blade_segment()
		assert(segment[0].is_finite() and segment[1].is_finite())
		for view in [0,1]:
			preview.set_view(view)
			preview.camera.position = Vector3(0,2.5,-8.4) if view==0 else Vector3(8.4,2.5,0)
			preview.camera.look_at(Vector3(0,1.85,0))
			if motion_review:
				for speed in [.25,1.0]:
					preview.playback_speed = speed
					preview.select_clip(clip)
					preview.elapsed = 0.0
					while preview.elapsed < animation.length:
						preview.elapsed = minf(animation.length,preview.elapsed+preview.get_process_delta_time()*speed)
						preview.sample()
						await process_frame
				preview.elapsed = impact
				preview.sample()
			await process_frame
			if animation.get_meta("pose","") == "draw":
				preview.elapsed = impact*.5
				preview.sample()
				for frame in range(6): await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://docs/isshin/evidence/charge-"+str(clip).replace("/","-")+"-"+str(view)+".png")
				preview.elapsed = impact
				preview.sample()
				for frame in range(6): await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://docs/isshin/evidence/clip-"+str(clip).replace("/","-")+"-"+str(view)+".png")
		records.append({"clip":clip,"impact_seconds":impact,"frame_at_60fps":roundi(impact*60),"duration":animation.length,
			"weapon":equipment.mode,"blade_length_world":segment[0].distance_to(segment[1]),"blade_base":str(segment[0]),"blade_tip":str(segment[1])})
		reviewed += 1
		print("Reviewed ",reviewed,"/34: ",clip)
	var path := "res://docs/isshin/grip_contact_review.json" if "--grip" in OS.get_cmdline_user_args() else "res://docs/isshin/clip_contact_review.json"
	if "--critical" in OS.get_cmdline_user_args(): path = "res://docs/isshin/critical_contact_review.json"
	if "--draw" in OS.get_cmdline_user_args(): path = "res://docs/isshin/draw_contact_review.json"
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"scope":"AnimationPreview rendered playback and contact poses; authored markers, not footage measurements","slow_motion_playback":motion_review,"speeds":[.25,1.0] if motion_review else [],"views":["front","side"],"clips":records},"\t"))
	file.close()
	print("PASS AnimationPreview: ",records.size()," oath clips, front/side contact captures and finite blade attachments")
	preview.queue_free()
	await process_frame
	quit()
