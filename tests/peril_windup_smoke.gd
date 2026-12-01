extends SceneTree

func _initialize() -> void:
	create_timer(15).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("peril_windup_current")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	root.get_node("CombatSound").effects_enabled = false
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	var player: Fighter = scene.player
	var enemy: Fighter = scene.enemy
	player.set_physics_process(false)
	enemy.set_physics_process(false)
	await physics_frame
	await process_frame
	for kind in ["thrust", "spin", "sweep", "grab", "art_gale"]:
		player.reset_for_practice()
		enemy.reset_for_practice()
		player.position = Vector3(0, 0.1, 0)
		enemy.position = Vector3(0, 0.1, -1.4)
		player.visual.rotation.y = 0
		enemy.visual.rotation.y = PI
		enemy.ai_clock = 100
		enemy.move_axis = Vector2(1, 0)
		enemy.start_attack(kind)
		var rate := 0.55 if kind == "thrust" else 1.0
		var expected_impact: float = CombatRules.peril_windup(kind) + CombatRules.attack_profile(kind).startup / rate
		assert(is_equal_approx(enemy.attack_impact_left, expected_impact))
		assert(is_equal_approx(enemy.peril_windup_left, CombatRules.peril_windup(kind)))
		assert(enemy.anim_player.current_animation == "peril_" + kind)
		assert(is_equal_approx(enemy.anim_player.current_animation_length, enemy.attack_left),"%s animation %.4f action %.4f" % [kind,enemy.anim_player.current_animation_length,enemy.attack_left])
		assert(scene.peril_indicator.visible and scene.threat_label.text.begins_with("PREPARING"))
		# The starting pose becomes visible quickly and is held during preparation.
		for frame in range(12): enemy.anim_player.advance(1.0 / 60.0)
		var torso := enemy.visual.get_node("UpperBody") as Node3D
		var ready_pose := torso.transform
		assert(torso.rotation.length() > 0.1, "%s ready pose %s at %s" % [kind, torso.rotation, enemy.anim_player.current_animation_position])
		if kind == "thrust" and DisplayServer.get_name() != "headless":
			scene.update_camera(1.0)
			scene.update_peril_warning(0)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-peril-windup.png")
		enemy.anim_player.advance(0.05)
		assert(torso.transform.is_equal_approx(ready_pose))
		var start_position := enemy.position
		enemy._physics_process(CombatRules.peril_windup(kind) - 0.01)
		assert(player.hp == 1000 and not enemy.attack_done and enemy.peril_windup_left > 0)
		assert(is_equal_approx(enemy.position.x, start_position.x) and is_equal_approx(enemy.position.z, start_position.z))
		enemy._physics_process(0.02)
		assert(player.hp == 1000 and enemy.peril_windup_left == 0)
		# Moving aside after the cue must not cause the enemy to rotate and track us.
		var committed_facing := enemy.visual.rotation.y
		player.position.x = 5
		enemy._physics_process(enemy.attack_impact_left + 0.01)
		assert(enemy.attack_done and player.hp == 1000)
		assert(is_equal_approx(enemy.visual.rotation.y, committed_facing))
		# Repeated hits apply damage without cancelling setup or its warning.
		enemy.reset_for_practice()
		enemy.start_attack(kind)
		var attack_time := enemy.attack_left
		var impact_time := enemy.attack_impact_left
		var clip := enemy.anim_player.current_animation
		for hit in range(8): enemy.receive_attack({"hp": 5.0, "posture": 3.0}, "light", player)
		scene.update_peril_warning(0)
		assert(enemy.hp == 960 and enemy.posture == 24)
		assert(enemy.attack_left == attack_time and enemy.attack_impact_left == impact_time)
		assert(enemy.reaction_left == 0 and enemy.anim_player.current_animation == clip and enemy.has_peril_armor())
		assert(enemy.peril_windup_left > 0)
		assert(not enemy.start_dash() and not enemy.request_jump())
		# The strike and recovery also resist hit-stun and manual dash cancels.
		enemy._physics_process(enemy.attack_impact_left + 0.01)
		assert(enemy.attack_done and enemy.has_peril_armor())
		assert(not enemy.start_dash())
		enemy.receive_attack({"hp": 5.0, "posture": 3.0}, "light", player)
		assert(enemy.attack_left > 0 and enemy.reaction_left == 0 and enemy.anim_player.current_animation == clip)
		enemy._physics_process(enemy.attack_left + 0.01)
		assert(not enemy.has_peril_armor())
		enemy.receive_attack({"hp": 1.0, "posture": 1.0}, "light", player)
		assert(enemy.reaction_left > 0) # Ordinary vulnerability returns after recovery.
		# Posture breaks and lost hearts retain their normal outcomes.
		enemy.reset_for_practice()
		enemy.start_attack(kind)
		enemy.posture = enemy.max_posture - 1
		enemy.receive_attack({"hp": 1.0, "posture": 2.0}, "light", player)
		scene.update_peril_warning(0)
		assert(enemy.stagger_left == 0 and enemy.attack_left > 0 and scene.peril_indicator.visible)
		enemy._physics_process(enemy.attack_left + .01)
		assert(enemy.stagger_left == 0 and enemy.attack_left == 0 and enemy.posture == 0 and not enemy.posture_reset_pending)
		enemy.reset_for_practice()
		enemy.hearts = 2
		enemy.hp = 1
		enemy.start_attack(kind)
		enemy.receive_attack({"hp": 2.0, "posture": 1.0}, "light", player)
		assert(enemy.hearts == 1 and enemy.attack_left == 0 and enemy.peril_windup_left == 0)
	# Quick player attacks and ordinary enemy attacks retain their original timing.
	player.reset_for_practice()
	player.start_attack("thrust")
	assert(is_equal_approx(player.attack_impact_left, 0.32) and player.peril_windup_left == 0)
	enemy.reset_for_practice()
	enemy.start_attack("heavy")
	assert(is_equal_approx(enemy.attack_impact_left, CombatRules.attack_profile("heavy").startup))
	enemy.receive_attack({"hp": 1.0, "posture": 1.0}, "light", player)
	assert(enemy.attack_left == 0 and enemy.reaction_left > 0)
	print("PASS: kanji attacks use 0.3s setup / 0.4s for sweeps, held pose and committed direction; repeated hits cannot cancel setup/strike/recovery; damage, posture reset after protected recovery, heart loss and ordinary hit-stun preserved")
	scene.queue_free()
	await process_frame
	quit()
