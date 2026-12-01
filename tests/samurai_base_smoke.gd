extends SceneTree

func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("samurai_compatibility")
	var prefs := GamePreferences.current()
	var session := GameSession.current()
	assert(prefs.defaults().base_character_model == "original")
	assert(prefs.set_option("base_character_model", "bad_model") == ERR_INVALID_PARAMETER)
	assert(prefs.set_option("base_character_model", "original") == OK)
	assert(session.base_character_choice == "original")
	prefs.load_settings()
	assert(prefs.data.base_character_model == "original")
	# Existing profiles lack the new key: their other settings must survive.
	var old := ConfigFile.new()
	old.set_value("settings", "camera_distance", 6.3)
	assert(old.save(prefs.save_path) == OK)
	prefs.load_settings()
	session.sync_base_character()
	assert(prefs.data.base_character_model == "original" and is_equal_approx(prefs.data.camera_distance, 6.3))
	var progress := PlayerProgress.current()
	var funded := progress.data.duplicate(true)
	funded.credits = StoreCatalog.CHARACTERS.samurai.price
	assert(progress.commit(funded) == OK)
	assert(progress.purchase_character("samurai") == OK)
	assert(session.base_character_choice == "samurai")
	var preview = load("res://tools/AnimationPreview.tscn").instantiate()
	root.add_child(preview)
	preview.playing = false
	var actor: Fighter = preview.actor
	assert(actor.base_character_model == "samurai")
	var adapter = actor.base_character.get_node("SamuraiSecondBase")
	assert(adapter.source.get_bone_count() == 65 and adapter.target.get_bone_count() == 96)
	assert(adapter.supplied_katana.get_parent() == actor.katana_model)
	assert(adapter.supplied_katana.is_visible_in_tree())
	for child in actor.katana_model.get_children():
		if child is Node3D and child != adapter.supplied_katana: assert(not child.visible, "Old weapon must not double render")
	var grip := actor.katana_model.transform.affine_inverse() * Vector3.ZERO
	assert((adapter.supplied_katana.transform * Vector3(-12, 2, 0)).distance_to(grip) < .001)
	assert(absf((adapter.supplied_katana.transform * Vector3(83.87596893310547, 0, 0)).x - .49) < .001)
	assert(actor.base_character.skeleton.find_child("ScabbardBack", true, false).is_visible_in_tree())
	var hp := actor.hp
	var hearts := actor.hearts
	var maximum := 0.0
	var cases := 0
	var errors := []
	for clip in actor.anim_player.get_animation_list():
		preview.select_clip(clip)
		for fraction in [.0, .5, .99]:
			preview.elapsed = preview.timeline.max_value * fraction
			preview.sample()
			actor.base_character.pose_driver.apply_pose()
			adapter.sync_pose()
			for bone in range(adapter.target.get_bone_count()):
				assert(adapter.target.get_bone_global_pose(bone).is_finite(), clip)
			for side in ["L","R"]:
				var rig:Skeleton3D=adapter.target
				var shoulder:int=adapter.find(side+"_shoulder_")
				var upper:int=adapter.find(side+"_arm_")
				var guard:int=adapter.find(side+"_armojian_")
				var unit_scale:float=rig.global_basis.get_scale().y
				assert(rig.get_bone_pose_position(shoulder).distance_to(rig.get_bone_rest(shoulder).origin)*unit_scale<.0001,"Clavicle must remain attached to chest")
				var expected:float=rig.get_bone_global_rest(guard).origin.distance_to(rig.get_bone_global_rest(upper).origin)*unit_scale
				var actual:float=rig.get_bone_global_pose(guard).origin.distance_to(rig.get_bone_global_pose(upper).origin)*unit_scale
				assert(absf(actual-expected)<.0001,"Shoulder plate must stay on its native sleeve hinge")
			for side in adapter.hand_errors:
				maximum = maxf(maximum, adapter.hand_errors[side])
				if adapter.hand_errors[side] > .1: errors.append(str(clip)+":"+str(side)+"="+str(adapter.hand_errors[side]))
			assert(actor.katana_model.position.is_equal_approx(adapter.sword_local), "Visual adapter must not move authoritative blade away from controls")
			cases += 1
	assert(actor.hp == hp and actor.hearts == hearts)
	print("Samurai samples=", cases, "; max palm error=", maximum, "; unreachable=", errors)
	assert(maximum < .035, "Samurai palm must reach the unchanged grip target")
	# Turning the actor must not accumulate a bind-space correction.
	preview.select_clip("block")
	for heading in [0.0, 1.2, -2.0, 0.0]:
		actor.visual.rotation.y = heading
		actor.base_character.pose_driver.apply_pose()
		adapter.sync_pose()
		assert(adapter.target.get_bone_global_pose(adapter.find("R_hand_")).is_finite())
	actor.base_character.set_coat_tint(Color("#354c72"))
	preview.queue_free()
	await process_frame
	await process_frame
	# Use the actual boss scene and shared Fighter simulation with the new skin.
	session.mode = "reflection"
	session.boss_id = "last_oath"
	session.dev_boss_test = true
	var scene = load("res://scenes/bosses/last_oath.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.player.set_physics_process(false)
	scene.enemy.set_physics_process(false)
	await physics_frame
	var player: Fighter = scene.player
	assert(player.base_character_model == "samurai" and scene.enemy.base_character_model == "original")
	var start := player.position
	player.move_axis = Vector2.RIGHT
	for tick in range(30): player.simulate_step(1.0/60.0)
	assert(player.position.x > start.x + .5)
	player.position = Vector3(0, .2, 1)
	scene.enemy.position = Vector3(0, .2, -.6)
	player.velocity = Vector3.ZERO
	player.move_axis = Vector2.ZERO
	player.visual.rotation.y = 0
	scene.enemy.guarding = false
	var before: float = scene.enemy.hp
	player.start_attack("light")
	for tick in range(45):
		player.anim_player.advance(1.0/60.0)
		player.simulate_step(1.0/60.0)
	assert(scene.enemy.hp < before, "Samurai must retain real melee resolution")
	player.begin_guard()
	var health := player.hp
	assert(player.receive_attack({"hp":50.0,"posture":40.0}, "light", scene.enemy) == "DEFLECT")
	assert(player.hp == health)
	for tick in range(20): player.simulate_step(1.0/60.0)
	assert(player.receive_attack({"hp":50.0,"posture":40.0}, "light", scene.enemy) == "BLOCK")
	assert(not session.permits_rewards() and not session.uses_persistent_inventory())
	scene.queue_free()
	await process_frame
	await process_frame
	CombatAudio.stop_effects()
	await create_timer(.12).timeout
	print("PASS Original default migration, purchased Samurai selection, 96-bone presentation compatibility and unchanged combat state")
	quit()
