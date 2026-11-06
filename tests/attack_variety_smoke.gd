extends SceneTree

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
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
	var attacker: Fighter = scene.player
	var victim: Fighter = scene.enemy
	attacker.set_physics_process(false)
	victim.set_physics_process(false)
	await physics_frame
	for style in EnemyBrain.BOSSES + ["novice", "scout", "sentinel", "hunter", "elite", "shinobi"]:
		victim.ai_style = style
		victim.ai_attack_step = 0
		var special_count := 0
		var ordinary := {}
		var since_special := 100
		for index in range(100):
			var kind := EnemyBrain.choose_attack(victim)
			assert(victim.anim_player.has_animation(kind))
			if not CombatRules.warning_type(kind).is_empty():
				assert(since_special >= 3, "Specials need ordinary attacks between them: " + style)
				special_count += 1
				since_special = 0
			else:
				ordinary[kind] = true
				since_special += 1
		assert(special_count <= 20 and ordinary.size() >= 5, "Variety/special mix failed: " + style)
	var hits: Array[String] = []
	attacker.struck.connect(func(_victim, result): hits.append(result))
	for kind in ["cross_cut", "rising_cut", "overhead_cut", "double_cut"]:
		attacker.reset_for_practice()
		victim.reset_for_practice()
		attacker.position = Vector3(0, 0.1, 0)
		victim.position = Vector3(0, 0.1, -2)
		attacker.visual.rotation.y = 0
		victim.visual.rotation.y = PI
		victim.ai_style = "training"
		hits.clear()
		assert(CombatRules.warning_type(kind).is_empty())
		attacker.start_attack(kind)
		for frame in range(100): attacker._physics_process(1.0 / 120)
		assert(hits.size() == (2 if kind == "double_cut" else 1), "Wrong number of connected cuts: " + kind)
		assert(victim.hp < victim.health_cap())
	# Interrupting the first cut must cancel the pending second cut.
	attacker.reset_for_practice()
	victim.reset_for_practice()
	hits.clear()
	attacker.start_attack("double_cut")
	for frame in range(27): attacker._physics_process(1.0 / 120)
	assert(hits.size() == 1)
	attacker.receive_attack({"hp": 1.0, "posture": 1.0}, "light", victim)
	for frame in range(70): attacker._physics_process(1.0 / 120)
	assert(hits.size() == 1)
	scene.queue_free()
	await process_frame
	print("PASS: 15 humanoid styles use 5+ ordinary variations, specials capped at 20% and spaced apart, four new ordinary cuts connect and double-cut interruption cancels follow-up")
	quit()
