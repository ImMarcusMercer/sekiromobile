extends SceneTree

func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("levels")
	root.get_node("CombatSound").effects_enabled = false
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	GamePreferences.current().data.pause_unfocused = false
	GameSession.current().mode = "campaign"
	var failures: Array[String] = []
	for id in range(1, 55):
		GameSession.current().stage_id = id
		var scene = load("res://scenes/Main.tscn").instantiate()
		root.add_child(scene)
		scene.set_process(false)
		scene.encounter_mechanics.set_process(false)
		var player: Fighter = scene.player
		var enemy: Fighter = scene.enemy
		player.set_physics_process(false)
		enemy.set_physics_process(false)
		player.max_hp = 1000000
		player.hp = player.max_hp
		player.max_posture = 1000000
		await physics_frame
		await physics_frame
		if scene.encounter.get("objective", "duel") == "lanterns":
			assert(enemy.seal_protected and scene.encounter_mechanics.seal_aura.visible)
			player.position = enemy.position + Vector3(0, 0, 2)
			player.visual.rotation.y = 0
			player.start_attack("heavy")
			var sealed_hp := enemy.hp
			player.resolve_attack()
			assert(enemy.hp == sealed_hp and scene.status.text.contains("SEALED"))
			player.clear_actions()
			scene.encounter_mechanics._process(0)
			if id == 9 and DisplayServer.get_name() != "headless":
				scene.update_camera(0)
				scene.update_combat_panels(0)
				await process_frame
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-level9-sealed.png")
			for lantern in [scene.encounter_mechanics.lanterns[2], scene.encounter_mechanics.lanterns[0], scene.encounter_mechanics.lanterns[1]]:
				player.global_position = lantern.global_position
				scene.encounter_mechanics._process(0)
			if enemy.combat_locked: failures.append("Stage %d remains sealed" % id)
			assert(not enemy.seal_protected and not scene.encounter_mechanics.seal_aura.visible)
			player.position = Vector3(0, 0.2, 4)
		# The player is not running physics in this manual simulation. Synchronize
		# its teleported capsule before advancing the enemy around it.
		player.velocity = Vector3.ZERO
		player.move_and_slide()
		await process_frame
		await physics_frame
		var start := enemy.position
		for frame in range(720):
			enemy._physics_process(1.0 / 60)
			if is_instance_valid(enemy.move_sequence.effects): enemy.move_sequence.effects._physics_process(1.0 / 60)
		if enemy.attack_serial == 0: failures.append("Stage %d no attack, style %s distance %.2f position %s" % [id, enemy.ai_style, enemy.position.distance_to(player.position), enemy.position])
		if enemy.position.distance_to(start) < 0.2: failures.append("Stage %d no movement" % id)
		# Test the actual attack geometry at both body sizes and after the objective.
		enemy.clear_actions()
		enemy.end_guard()
		enemy.reaction_left = 0
		enemy.stagger_left = 0
		player.clear_actions()
		player.reaction_left = 0
		player.stagger_left = 0
		player.position = Vector3(0, 0.1, 1)
		enemy.position = Vector3(0, 0.1, -1)
		player.visual.rotation.y = 0
		await physics_frame
		var hp := enemy.hp
		player.start_attack("heavy")
		player.resolve_attack()
		if enemy.hp >= hp: failures.append("Stage %d cannot hit %s" % [id, enemy.ai_style])
		scene.queue_free()
		await process_frame
	for failure in failures: print("FAIL: ", failure)
	assert(failures.is_empty(), "%d level combat failures" % failures.size())
	print("PASS: all 54 live stage enemies approach/attack and take actual weapon hits after objective completion")
	quit()
