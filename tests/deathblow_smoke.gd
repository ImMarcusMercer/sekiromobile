# Run: godot --headless --path . --script res://tests/deathblow_smoke.gd
extends SceneTree

func _initialize() -> void:
	create_timer(15).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.enemy.set_physics_process(false)
	await process_frame
	# An ordinary lost heart should reset the round without a finisher.
	scene.enemy.hp = 1
	scene.enemy.receive_attack({"hp": 20.0, "posture": 20.0}, "light", scene.player)
	assert(scene.enemy.hearts == 2 and not scene.deathblow_active)
	# A surviving posture victim must leave the corpse animation completely.
	scene.player.position = Vector3(0, 0.1, 0)
	scene.enemy.position = Vector3(0, 0.1, -2)
	scene.enemy.begin_stagger()
	assert(scene.try_posture_execution())
	await create_timer(2.65).timeout
	assert(scene.enemy.hearts == 1 and not scene.game_over)
	assert(is_zero_approx(scene.enemy.visual.rotation.x))
	assert(scene.enemy.visual.position.is_equal_approx(Vector3.ZERO))
	await create_timer(0.35).timeout
	assert(is_zero_approx(scene.enemy.visual.rotation.x))
	assert(scene.enemy.visual.position.is_equal_approx(Vector3.ZERO))
	assert(scene.enemy.anim_player.current_animation == "idle")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-deathblow-standing.png")
	# Final-heart depletion automatically begins the paired sequence.
	scene.enemy.hearts = 1
	scene.enemy.hp = 1
	scene.enemy.receive_attack({"hp": 20.0, "posture": 20.0}, "light", scene.player)
	assert(scene.enemy.hearts == 0 and scene.deathblow_active)
	assert(scene.status.text == "DEATHBLOW")
	assert(scene.player.combat_locked and scene.enemy.combat_locked)
	assert(scene.player.anim_player.current_animation == "deathblow")
	assert(scene.enemy.anim_player.current_animation == "deathblow_victim")
	scene.player.start_attack("heavy")
	scene.player.begin_guard()
	scene.player.begin_light_input()
	assert(not scene.player.start_dash())
	scene.player.cancel_light_input()
	scene.player.end_guard()
	assert(scene.player.anim_player.current_animation == "deathblow")
	assert(scene.player.attack_left == 0.0 and not scene.player.guarding)
	assert(scene.player.receive_attack({"hp": 9999.0, "posture": 1.0}) == "")
	await create_timer(1.05).timeout
	assert(scene.deathblow_active and scene.deathblow_impact_done)
	assert(scene.status.text == "DEATHBLOW")
	assert(scene.camera.fov < 58)
	await create_timer(1.6).timeout
	assert(scene.deathblow_finished and not scene.deathblow_active)
	assert(scene.status.text.begins_with("VICTORY"))
	assert(is_equal_approx(scene.enemy.visual.rotation.x, PI * 0.5))
	var corpse_pose: Transform3D = scene.enemy.visual.transform
	await create_timer(0.2).timeout
	assert(scene.enemy.visual.transform.is_equal_approx(corpse_pose))
	scene.switch_arena()
	assert(not scene.game_over and not scene.deathblow_finished)
	assert(not scene.player.combat_locked and not scene.enemy.combat_locked)
	assert(scene.enemy.visual.rotation.x == 0 and scene.enemy.visual.position == Vector3.ZERO)
	assert(scene.enemy.hearts == CombatRules.STARTING_HEARTS and scene.camera.fov == 58)
	await create_timer(0.2).timeout
	assert(is_zero_approx(scene.enemy.visual.rotation.x) and scene.enemy.visual.position.is_equal_approx(Vector3.ZERO))
	# Arena switching mid-finisher cancels every pending cinematic callback.
	scene.enemy.hearts = 1
	scene.enemy.hp = 1
	scene.enemy.receive_attack({"hp": 20.0, "posture": 20.0}, "light", scene.player)
	assert(scene.deathblow_active)
	await create_timer(0.1).timeout
	scene.switch_arena()
	await create_timer(2.5).timeout
	assert(not scene.game_over and not scene.deathblow_active and not scene.deathblow_finished)
	assert(not scene.status.text.begins_with("VICTORY"))
	# Player elimination still produces defeat rather than an enemy deathblow.
	scene.player.hearts = 1
	scene.player.hp = 1
	scene.player.receive_attack({"hp": 20.0, "posture": 20.0}, "light", scene.enemy)
	assert(scene.status.text.begins_with("DEFEAT") and not scene.deathblow_active)
	print("PASS: final-heart finisher, paired clips, combat lock, delayed victory, persistent corpse, reset/cancellation, player defeat")
	CombatAudio.stop_effects()
	scene.queue_free()
	await process_frame
	await create_timer(0.12).timeout
	quit()
