extends SceneTree

func _initialize() -> void:
	create_timer(40).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("phone_feedback")
	root.get_node("CombatSound").effects_enabled = false
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.encounter_mechanics.set_process(false)
	var enemy: Fighter = scene.enemy
	var player: Fighter = scene.player
	enemy.set_physics_process(false)
	player.set_physics_process(false)
	await physics_frame
	for kind in ["thrust","sweep","grab","spin","lightning"]:
		enemy.reset_for_practice()
		enemy.ai_style = "training"
		enemy.start_attack("thrust" if kind == "lightning" else kind)
		if kind == "lightning": enemy.attack_kind = "lightning"
		var remaining := enemy.attack_left
		enemy.posture = enemy.max_posture-1
		enemy.receive_attack({"hp":1.0,"posture":2.0},"thrust",player)
		assert(enemy.attack_left == remaining and enemy.stagger_left == 0)
		assert(enemy.reaction_left == 0 and enemy.special_hit_left == 0 and enemy.knockback_left == 0)
		enemy.simulate_step(.01)
		assert(enemy.attack_left > 0 and enemy.stagger_left == 0)
		enemy.simulate_step(enemy.attack_left+.01)
		assert(enemy.stagger_left > 0,"Deferred break must apply before another attack")
	player.reset_for_practice()
	player.opponent = null
	player.begin_guard()
	player.posture = 400
	player.recovery_wait = 0
	player.combat_quiet_time = 2.8
	player.simulate_step(.01)
	var early := 400-player.posture
	player.posture = 400
	player.combat_quiet_time = 3
	player.simulate_step(.01)
	assert(is_equal_approx(400-player.posture,early*3))
	player.combat_quiet_time = 4
	player.dash_left = CombatRules.DASH_DURATION
	player.directional_dash = true
	assert(player.receive_attack({"hp":10.0,"posture":10.0},"light",enemy) == "DODGE")
	assert(player.combat_quiet_time == 4,"Dodging without damage must not reset recovery timer")
	player.dash_left = 0
	player.receive_attack({"hp":1.0,"posture":1.0},"light",enemy)
	assert(player.combat_quiet_time == 0)
	enemy.reset_for_practice()
	player.reset_for_practice()
	player.receive_attack({"hp":10.0,"posture":1.0},"light",enemy)
	assert(player.knockback_speed == CombatRules.HIT_KNOCKBACK_SPEED)
	assert(not scene.arena_label.visible and not scene.objective_label.visible)
	enemy.reset_for_practice()
	enemy.start_attack("thrust")
	scene.update_peril_warning(.01)
	assert(not scene.threat_label.visible)
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/boss_models/profiles.json"))
	assert(profiles.size() == 12 and not profiles.has("wolf_two"))
	print("PASS: five kanji attack categories resist flinch/lock/push/break; deferred posture breaks; 3s guarded boost, damage/dodge timers; normal hit knockback; minimal HUD; Black Wolf absent from registry")
	scene.queue_free()
	await process_frame
	quit()
