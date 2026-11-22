extends SceneTree

func _initialize() -> void:
	call_deferred("record")

func record() -> void:
	root.size = Vector2i(960, 540)
	root.get_node("CombatSound").effects_enabled = false # Evidence MP4 is silent.
	var scene = load("res://labs/boss_assets/bridge_guardian/Playable.tscn").instantiate()
	root.add_child(scene)
	seed(4217)
	scene.enemy.rng.seed = 4217
	scene.player.rng.seed = 4218
	Engine.max_fps = 0
	scene.player.position = Vector3(0,.1,1)
	scene.enemy.position = Vector3(0,.1,-1)
	var initial_profile := PlayerProgress.current().data.duplicate(true)
	var clips := {}
	var heart_history := []
	var max_error := 0.0
	var adapter = scene.enemy.base_character.get_node("BridgeSkinStudy")
	DirAccess.make_dir_recursive_absolute("res://docs/boss_integration_v2/evidence/bridge")
	for frame in range(1200):
		await physics_frame
		var player: Fighter = scene.player
		var enemy: Fighter = scene.enemy
		clips[enemy.anim_player.assigned_animation] = true
		if heart_history.is_empty() or heart_history.back() != Vector2i(player.hearts, enemy.hearts): heart_history.append(Vector2i(player.hearts,enemy.hearts))
		for side in adapter.hand_errors: max_error = maxf(max_error, adapter.hand_errors[side])
		var incoming := enemy.attack_left > 0 and enemy.attack_impact_left > 0 and enemy.attack_impact_left < .13
		if frame in range(400,500): scene.set_guard_source("lab", true)
		elif incoming:
			if CombatRules.warning_type(enemy.attack_kind) == "SWEEP": player.request_jump()
			elif CombatRules.warning_type(enemy.attack_kind) == "THRUST": player.start_dash()
			else: scene.set_guard_source("lab", true)
		elif enemy.attack_left <= 0 or enemy.attack_impact_left < -.08: scene.set_guard_source("lab", false)
		if enemy.deathblow_available(): scene.try_posture_execution()
		if frame in [190,230,270] and not incoming and not player.guarding:
			scene.begin_player_light("lab")
		if frame in [193,233,273]: scene.release_player_light("lab")
		# Normal camera-relative touch movement for approach and lateral testing.
		if frame < 150: scene.joystick.value = Vector2(.25*sin(frame*.05), .15*cos(frame*.05))
		else: scene.joystick.value = Vector2.ZERO
		if frame in [300, 600, 900] and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://docs/boss_integration_v2/evidence/bridge/gameplay-"+str(frame)+".png")
	var report := {"scope":"20s actual encounter, scripted public player inputs vs unchanged boss AI, fixed 60Hz MovieWriter; not real-time FPS measurement", "completed":scene.game_over,"player_hearts":scene.player.hearts,"boss_hearts":scene.enemy.hearts,"heart_history":heart_history,"clips_observed":clips.keys(),"max_palm_proxy_error_m":max_error,"successful_deflect":scene.player.has_meta("last_successful_deflect_at"),"profile_unchanged":initial_profile==PlayerProgress.current().data,"player_events":scene.player.journal.events,"boss_events":scene.enemy.journal.events}
	var file := FileAccess.open("res://docs/boss_integration_v2/bridge_gameplay.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("Bridge live review: complete=",scene.game_over," deflect=",report.successful_deflect," hearts=",report.heart_history)
	scene.queue_free()
	await process_frame
	await process_frame
	CombatAudio.stop_effects()
	await create_timer(.12).timeout
	quit()
