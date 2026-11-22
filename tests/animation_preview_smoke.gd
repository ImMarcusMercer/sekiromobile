extends SceneTree

func _initialize() -> void:
	create_timer(45).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("animation_preview")
	var preview = load("res://tools/AnimationPreview.tscn").instantiate()
	root.add_child(preview)
	preview.playing = false
	await process_frame
	var actor: Fighter = preview.actor
	var pose := actor.base_character.pose_driver
	var original_hp := actor.hp
	var pelvis_heights := {}
	for clip in actor.anim_player.get_animation_list():
		preview.select_clip(clip)
		for fraction in [0.0, 0.25, 0.5, 0.75, 0.99]:
			preview.elapsed = preview.timeline.max_value * fraction
			preview.sample()
			pose.apply_pose()
			for bone in pose.last_pose.values():
				assert(bone.origin.is_finite() and bone.basis.is_finite(), clip)
		pelvis_heights[clip] = actor.visual.get_node("UpperBody").position.y
		assert(not actor.is_physics_processing())
	assert(actor.hp == original_hp)
	assert(absf(float(pelvis_heights.stagger) - float(pelvis_heights.idle)) > 0.2, "Scrubbing must apply real animation tracks")
	pose.previous_velocity = Vector3(100, 0, 100)
	pose.lean = Vector3.ONE
	pose.reset_blend()
	assert(pose.previous_velocity == Vector3.ZERO and pose.lean == Vector3.ZERO)
	assert(pose.limb_bend_axes.is_empty() and pose.contact_points.is_empty())
	# Exercise a collinear pole along the former fallback axis.
	var origin := pose.rig.get_bone_global_pose(pose.bone_ids.upperarm_r).origin
	pose.solve_limb("upperarm_r", "lowerarm_r", "hand_r", origin + Vector3.RIGHT, origin + Vector3.RIGHT * 2, Basis.IDENTITY)
	assert(pose.limb_bend_axes.upperarm_r.is_finite())
	assert(pose.limb_bend_axes.upperarm_r.length() > 0.9)
	preview.set_subject(1)
	actor = preview.actor
	pose = actor.base_character.pose_driver
	var oath_clips := 0
	var grip_failures := []
	var maximum_grip_error := 0.0
	for clip in actor.anim_player.get_animation_list():
		if not str(clip).begins_with("oath/"): continue
		preview.select_clip(clip)
		var animation := actor.anim_player.get_animation(clip)
		preview.elapsed = float(animation.get_meta("impact_time"))
		preview.sample()
		pose.apply_pose()
		var hand: Transform3D = pose.last_pose.hand_r
		var palm := pose.rig.to_global(hand.origin+hand.basis*BaseCharacterPose.PALM)
		var expected: Vector3 = actor.visual.get_node("OathWeaponControl").global_position
		if palm.distance_to(expected)>=.06: grip_failures.append(str(clip)+" error="+str(palm.distance_to(expected)))
		maximum_grip_error = maxf(maximum_grip_error,palm.distance_to(expected))
		for bone in pose.last_pose.values(): assert(bone.origin.is_finite() and bone.basis.is_finite())
		oath_clips += 1
	assert(oath_clips==34)
	assert(grip_failures.is_empty(),"Oath grip targets must remain reachable: "+str(grip_failures))
	preview.set_subject(0)
	await process_frame
	assert(not preview.actor.has_node("OathEquipment"),"Switching the preview back restores an independent player")
	print("PASS oath preview: 34 authored contact poses, reachable palm targets and player/boss subject switching; maximum palm-target error=%.4fm"%maximum_grip_error)
	preview.queue_free()
	await process_frame
	await process_frame
	print("PASS animation preview: all clips finite, no combat simulation, reset and collinear IK")
	quit()
