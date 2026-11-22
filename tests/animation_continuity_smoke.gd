extends SceneTree

func _initialize() -> void:
	create_timer(40).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("animation_continuity")
	var preview = load("res://tools/AnimationPreview.tscn").instantiate()
	root.add_child(preview)
	preview.set_process(false)
	preview.playing = false
	await process_frame
	var actor: Fighter = preview.actor
	var pose := actor.base_character.pose_driver
	preview.select_clip("light")
	actor.attack_left = 0.12
	actor.attack_done = true
	actor.queued_attack = "heavy"
	actor.queue_left = 0.25
	actor.attack_serial = 100
	actor.anim_player.seek(0.22, true)
	for frame in range(20):
		pose.apply_pose()
		await process_frame
	await capture("combo-held")
	var held := pose.rig.get_bone_global_pose(pose.bone_ids.hand_r)
	actor.anim_player.seek(actor.anim_player.current_animation_length * 0.99, true)
	for frame in range(20):
		pose.apply_pose()
		await process_frame
	await capture("combo-recovery")
	var late := pose.rig.get_bone_global_pose(pose.bone_ids.hand_r)
	assert(held.origin.distance_to(late.origin) < 0.05, "Queued recovery must retain its upper-body contact pose")
	assert(actor.attack_left == 0.12 and actor.queue_left == 0.25, "Pose blending must not advance combat timers")
	actor.queued_attack = ""
	actor.attack_serial += 1
	preview.select_clip("heavy")
	actor.anim_player.seek(0.4, true)
	for frame in range(20):
		pose.apply_pose()
		await process_frame
	assert(pose.combo_hold.is_empty(), "New attack releases the held pose")
	assert(pose.rig.get_bone_global_pose(pose.bone_ids.hand_r).origin.distance_to(late.origin) > 0.05)
	preview.select_clip("mikiri")
	actor.anim_player.seek(actor.anim_player.current_animation_length * 0.45, true)
	for frame in range(12):
		pose.apply_pose()
		await process_frame
	preview.set_view(1)
	await capture("mikiri-step")
	assert(pose.last_pose.foot_l.origin.distance_to(pose.last_pose.foot_r.origin) > 0.25)
	actor.hp = 100
	actor.posture = 700
	for frame in range(24):
		pose.apply_pose()
		await process_frame
	assert(pose.ready_blend > 0.8 and pose.fatigue_blend > 0.5)
	pose.notify_hit("sweep", 60)
	assert(pose.hit_kind == "sweep" and pose.damage_strength > 0.6)
	pose.reset_blend()
	assert(pose.damage_strength == 0 and pose.counter_recoil_left == 0 and pose.combo_hold.is_empty())
	var secondary: SecondaryMotion = actor.base_character.get_meta("secondary_motion")
	BossWardrobe.apply(actor, "mist")
	assert(secondary.cloth_rigs.size() == 1)
	preview.select_clip("deathblow_victim")
	actor.anim_player.seek(1.7, true)
	for frame in range(12):
		pose.apply_pose()
		secondary._process(1.0/60)
		await process_frame
	var cloth := secondary.cloth_rigs[0]
	for index in [1,2]:
		var rest := cloth.get_bone_rest(index).origin
		assert(cloth.get_bone_pose_position(index).distance_to(rest) <= rest.length() * 0.801)
		assert(cloth.get_bone_global_pose(index).is_finite())
	preview.queue_free()
	await process_frame
	await process_frame
	print("PASS animation continuity: queued pose hold/release, unchanged timers, Mikiri step, reaction reset, bounded mantle compression")
	quit()

func capture(label_: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var preview := root.get_node("AnimationPreview")
	var actor := preview.get("actor") as Fighter
	var readout := preview.get("readout") as Label
	var timeline := preview.get("timeline") as HSlider
	var markers := preview.get("markers") as Label
	readout.text = "%s: sampled %.3f / %.3f s" % [actor.anim_player.assigned_animation, actor.anim_player.current_animation_position, actor.anim_player.current_animation_length]
	timeline.set_value_no_signal(actor.anim_player.current_animation_position)
	markers.text = "Automated pose review; combat simulation disabled."
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://animation_review/continuity")
	root.get_texture().get_image().save_png("user://animation_review/continuity/"+label_+".png")
