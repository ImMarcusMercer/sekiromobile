extends SceneTree

func _initialize() -> void:
	create_timer(25).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	GamePreferences.current().data.pause_unfocused = false
	GameSession.current().mode = "test"
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.encounter_mechanics.set_process(false)
	scene.player.set_physics_process(false)
	scene.enemy.set_physics_process(false)
	await physics_frame
	for mode in ["single_player", "test", "classic", "ranked"]:
		GameSession.current().mode = mode
		for actor: Fighter in [scene.player, scene.enemy]:
			for overflow in [0.0, 200.0]:
				actor.reset_for_practice()
				actor.posture = actor.max_posture + overflow
				actor._physics_process(0)
				assert(actor.stagger_left > 0 and actor.posture == actor.max_posture)
				assert(actor.hearts == 3 and actor.hp == actor.health_cap())
				assert(not scene.deathblow_active and not scene.game_over)
				actor._physics_process(0.2)
				assert(actor.hearts == 3)
				actor.reset_for_practice()
				actor.receive_attack({"hp": 0.0, "posture": actor.max_posture + overflow})
				assert(actor.stagger_left > 0 and actor.hearts == 3 and actor.hp == actor.health_cap())
				actor.reset_for_practice()
				actor.posture = actor.max_posture - 1
				actor.begin_guard()
				actor.deflect_left = 0
				actor.receive_attack({"hp": 20.0, "posture": 200.0})
				assert(actor.stagger_left > 0 and actor.hearts == 3 and actor.hp == actor.health_cap())
				actor.reset_for_practice()
	GameSession.current().mode = "test"
	scene.execution_buffer = 0.4
	scene.enemy.begin_stagger()
	assert(scene.execution_buffer == 0)
	scene._process(0.1)
	assert(scene.enemy.hearts == 3 and not scene.deathblow_active)
	scene.enemy._physics_process(3.01)
	assert(scene.enemy.hearts == 3 and scene.enemy.posture == scene.enemy.max_posture * 0.75)
	scene.enemy.begin_stagger()
	scene.player.position = Vector3(0, 0.1, 0)
	scene.enemy.position = Vector3(0, 0.1, -2)
	assert(scene.request_posture_execution())
	assert(scene.enemy.hearts == 2 and scene.deathblow_active)
	scene.queue_free()
	await process_frame
	print("PASS: exact/full/overflow posture causes stagger only for player/enemy across modes; guard breaks preserve hearts; expiry preserves hearts; fresh deathblow input required")
	quit()
