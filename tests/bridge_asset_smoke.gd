extends SceneTree

func _initialize() -> void:
	create_timer(120).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("bridge_asset")
	root.get_node("CombatSound").effects_enabled = false
	var preview = load("res://tools/AnimationPreview.tscn").instantiate()
	root.add_child(preview)
	preview.playing = false
	var actor: Fighter = preview.actor
	actor.is_player = false
	actor.ai_style = "guardian"
	EnemyAppearance.configure(actor, "guardian")
	var adapter = load("res://labs/boss_assets/bridge_guardian/bridge_skin.gd").new()
	actor.base_character.add_child(adapter)
	adapter.setup(actor)
	assert(adapter.target.get_bone_count() == 76)
	assert((adapter.polearm.transform * Vector3(.155,2.04,0)).distance_to(Vector3(.49,.025,0)) < .001, "Visible polearm tip must fit existing contact control")
	var original_weapon := actor.katana_model.transform
	var max_palm_error := 0.0
	var outliers := []
	var samples := 0
	for clip in actor.anim_player.get_animation_list():
		preview.select_clip(clip)
		var duration := actor.anim_player.get_animation(clip).length
		for fraction in [0.0, .25, .5, .75, .99]:
			preview.elapsed = duration*fraction
			preview.sample()
			actor.base_character.pose_driver.apply_pose()
			adapter.sync_pose()
			for bone in range(76): assert(adapter.target.get_bone_global_pose(bone).is_finite())
			assert(actor.katana_model.transform.is_equal_approx(original_weapon))
			assert(actor.anim_player.get_animation(clip).length == duration)
			for side in adapter.hand_errors:
				max_palm_error = maxf(max_palm_error, adapter.hand_errors[side])
				if adapter.hand_errors[side] > .035: outliers.append({"clip":clip, "fraction":fraction, "hand":side, "error_m":adapter.hand_errors[side]})
			samples += 1
	preview.queue_free()
	await process_frame
	var scene = load("res://labs/boss_assets/bridge_guardian/Playable.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.encounter_mechanics.set_process(false)
	var player: Fighter = scene.player
	var enemy: Fighter = scene.enemy
	player.set_physics_process(false)
	enemy.set_physics_process(false)
	var shape: CapsuleShape3D = enemy.hurt_volume.get_child(0).shape
	var shape_before := Vector2(shape.radius, shape.height)
	for preset in ["low", "medium", "high"]:
		assert(GraphicsQuality.set_preset(preset) == OK)
		assert(Vector2(shape.radius, shape.height) == shape_before)
		assert(enemy.base_character.find_child("BridgeGuardianSkin", true, false) != null)
	await physics_frame
	var start := enemy.position
	for tick in range(600):
		player.simulate_step(1.0/60)
		enemy.simulate_step(1.0/60)
		if tick % 60 == 0: await physics_frame
	assert(enemy.position.distance_to(start) > .2, "Normal boss AI must move the skinned actor")
	assert(enemy.attack_serial > 0, "Normal boss AI must attack")
	player.reset_for_practice()
	enemy.reset_for_practice()
	player.position = Vector3(0,.1,1)
	enemy.position = Vector3(0,.1,-1)
	player.visual.rotation.y = 0
	enemy.visual.rotation.y = PI
	await physics_frame
	var hp := enemy.hp
	player.start_attack("heavy")
	player.resolve_attack()
	assert(enemy.hp < hp, "Actual player's normal melee must damage the skinned boss")
	player.clear_actions()
	player.reaction_left = 0
	enemy.clear_actions()
	player.begin_guard()
	hp = player.hp
	assert(player.receive_attack({"hp":40,"posture":60}, "light", enemy) == "DEFLECT")
	assert(player.hp == hp)
	player.end_guard()
	player.reaction_left = 0
	player.begin_guard()
	player.deflect_left = 0
	assert(player.receive_attack({"hp":40,"posture":60}, "light", enemy) == "BLOCK")
	# Every Guardian named combination executes complete contact/recovery order.
	var completed := []
	var duration_observations := []
	for id in BossMoveCatalog.MOVES:
		if BossMoveCatalog.MOVES[id].style != "guardian": continue
		enemy.reset_for_practice()
		player.reset_for_practice()
		enemy.hearts = 1 if int(BossMoveCatalog.MOVES[id].phase) == 2 else 3
		enemy.ai_style = "guardian"
		player.training_invulnerable = true
		enemy.position = Vector3(0,.1,-1)
		player.position = Vector3(0,.1,1)
		enemy.move_sequence.special_ticket = enemy.ai_attack_step
		assert(enemy.move_sequence.begin(id))
		var elapsed := 0.0
		while enemy.move_sequence.active_id != "" and elapsed < 20:
			enemy.simulate_step(1.0/60)
			elapsed += 1.0/60
			await physics_frame
		assert(enemy.move_sequence.active_id == "")
		print("Sequence ",id," elapsed=",elapsed," expected=",BossMoveCatalog.duration(id)," last=",enemy.journal.events.back())
		var last: Dictionary = enemy.journal.events.back()
		assert(last.action == "move_finished" and last.data.reason == "finished")
		duration_observations.append({"id":id,"actual_simulated_seconds":elapsed,"catalog_estimate_seconds":BossMoveCatalog.duration(id)})
		completed.append(id)
	var report := {"scope":"Automated compatibility checks, not visual acceptance or a completed normal encounter", "pose_samples":samples, "max_palm_proxy_error_m":max_palm_error, "grip_outliers":outliers, "guardian_sequences_completed":completed, "normal_ai_movement_attack":true, "actual_player_melee":true, "deflect_and_block":true, "presets_same_hurt_volume":true, "android":"UNTESTED"}
	report["sequence_durations"] = duration_observations
	DirAccess.make_dir_recursive_absolute("res://docs/boss_integration_v2")
	var file := FileAccess.open("res://docs/boss_integration_v2/bridge_checks.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("PASS Bridge skin finite poses=",samples," normal AI/move/hit/deflect/block; sequences=",completed.size(),". Visual grip outliers=",outliers.size()," max=",max_palm_error)
	scene.queue_free()
	await process_frame
	await process_frame
	CombatAudio.stop_effects()
	await create_timer(.12).timeout
	quit()

