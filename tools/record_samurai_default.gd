extends SceneTree

# Scripted public input against normal boss AI. MovieWriter renders every frame
# at 60Hz simulation, even when encoding is slower than real time. Not an FPS test.
func _initialize() -> void:
	call_deferred("record_review")

func record_review() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("fullspeed_review")
	root.size = Vector2i(960, 540)
	GamePreferences.current().data.pause_unfocused = false
	GamePreferences.current().data.controls_tutorial_dismissed = true
	var session := GameSession.current()
	session.mode = "reflection"
	session.boss_id = "last_oath"
	session.dev_boss_test = true
	session.dev_art_candidates = false
	session.base_character_choice = "samurai"
	seed(54819)
	var scene = load("res://scenes/bosses/last_oath.tscn").instantiate()
	root.add_child(scene)
	scene.player.position = Vector3(0, .2, 1)
	scene.enemy.position = Vector3(0, .2, -1)
	var max_movement := 0.0
	var initial: Vector3 = scene.player.position
	for frame in range(840):
		await physics_frame
		# Short lateral and forward/back input: actual acceleration/turning/feet.
		if frame < 180:
			scene.joystick.value = Vector2(.35 * sin(frame * .05), .25 * cos(frame * .05))
		else: scene.joystick.value = Vector2.ZERO
		if frame in [190, 230, 270]: scene.begin_player_light("review")
		if frame in [193, 233, 273]: scene.release_player_light("review")
		if frame > 310:
			var incoming: bool = scene.enemy.attack_left > 0 and scene.enemy.attack_impact_left > 0 and scene.enemy.attack_impact_left < .13
			if incoming: scene.player.begin_guard()
			elif scene.enemy.attack_left <= 0 or scene.enemy.attack_impact_left < -.08: scene.player.end_guard()
		max_movement = maxf(max_movement, initial.distance_to(scene.player.position))
	var report := {"scope": "60Hz offline MovieWriter, normal-speed playback; scripted public movement/light/guard inputs vs normal boss AI; NOT real-time desktop or Android performance",
		"simulation_seconds": 14, "requested_fps": 60, "simulation_ticks": 840,
		"movement_distance_from_start_max": max_movement,
		"successful_deflect": scene.player.has_meta("last_successful_deflect_at"),
		"player_events": scene.player.journal.events, "boss_events": scene.enemy.journal.events}
	var file := FileAccess.open("res://docs/visual_rebuild/samurai_default_review.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("Recorded full-speed review; actual deflect=", report.successful_deflect)
	scene.queue_free()
	await process_frame
	await process_frame
	CombatAudio.stop_effects()
	await create_timer(.12).timeout
	quit()
