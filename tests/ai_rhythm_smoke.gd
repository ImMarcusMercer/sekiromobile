extends SceneTree

func _initialize() -> void:
	create_timer(45).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	# This suite measures the legacy authored 55/10 rhythm. Do not inherit a
	# real user's advanced-AI preference or touch their save paths on test boot.
	preload("res://tests/oath_test_fixture.gd").isolate("legacy_rhythm")
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	GamePreferences.current().data.pause_unfocused = false
	GameSession.current().mode = "test"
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
	# Measure real phases over many cycles, excluding distance-closing time.
	enemy.ai_style = "novice"
	var defense := 0.0
	var offense := 0.0
	var opening := 0.0
	for frame in range(7200):
		player.position = Vector3(0, 0.1, 0)
		enemy.position = Vector3(0, 0.1, -2)
		player.stagger_left = 0
		if enemy.attack_left > 0: offense += 1
		elif enemy.ai_opening_left > 0: opening += 1
		elif enemy.guarding: defense += 1
		enemy._physics_process(1.0 / 120)
	var defense_share := defense / (defense + offense)
	var opening_share := opening / (defense + offense + opening)
	assert(absf(defense_share - 0.55) < 0.04, "Defense share: %f" % defense_share)
	assert(absf(opening_share - 0.10) < 0.025, "Opening share: %f" % opening_share)
	enemy.clear_actions()
	enemy.reaction_left = 0
	enemy.ai_defense_left = 1000
	enemy.ai_opening_left = 0
	enemy.ai_clock = 0
	var deflects := 0
	for serial in range(1, 21):
		player.attack_serial = serial
		player.attack_left = 0.3
		player.attack_impact_left = 0.1
		enemy.deflect_left = 0
		enemy.think(0)
		if enemy.deflect_left > 0: deflects += 1
		enemy.deflect_left = 0
		enemy.think(0)
		assert(enemy.deflect_left == 0, "A held attack must not reroll parries")
	assert(deflects == 11)
	player.clear_actions()
	# Ordinary enemies must also move laterally and change their orbit direction.
	for style in ["novice", "scout", "sentinel", "hunter", "elite", "shinobi"]:
		enemy.ai_style = style
		enemy.ai_defense_left = 1
		var left := false
		var right := false
		for second in range(24):
			enemy.journal.elapsed = float(second)
			var movement := EnemyBrain.footwork(enemy, Vector3(0, 0, 2.4), 2.4)
			assert(movement.length() > 0.1)
			left = left or movement.x < -0.1
			right = right or movement.x > 0.1
		assert(left and right, "Regular enemy must change circling direction: " + style)
	enemy.reset_for_practice()
	enemy.ai_style = "novice"
	enemy.position = Vector3(0, 0.1, -3)
	player.position = Vector3(0, 0.1, 0)
	var min_x := enemy.position.x
	var max_x := min_x
	for frame in range(600):
		enemy._physics_process(1.0 / 60)
		min_x = minf(min_x, enemy.position.x)
		max_x = maxf(max_x, enemy.position.x)
	assert(max_x - min_x > 0.8, "Enemy must visibly reposition around the player")
	# Old AI stopped at 1.9/2.1m, outside the 1.65m grab's reach.
	for style in ["elite", "colossus"]:
		enemy.reset_for_practice()
		enemy.ai_style = style
		enemy.ai_planned_attack = "grab"
		enemy.ai_defense_left = 0
		enemy.ai_clock = 0
		enemy.position = Vector3(0, 0.1, -2)
		enemy.visual.rotation.y = PI
		player.position = Vector3(0, 0.1, 0)
		var serial := enemy.attack_serial
		for frame in range(90):
			enemy._physics_process(1.0 / 60)
			if enemy.attack_serial > serial: break
		assert(enemy.attack_serial > serial and enemy.attack_kind == "grab", "Short-range attack stalled: " + style)
	# A real collision pillar must not trap a pursuing enemy.
	enemy.reset_for_practice()
	enemy.ai_style = "novice"
	enemy.ai_defense_left = 0
	enemy.ai_clock = 0
	enemy.position = Vector3(0, 0.1, -5)
	player.position = Vector3(0, 0.1, 1)
	var pillar: Node3D = scene.arena.block("TestBlockingPillar", Vector3(0, 1.5, -2), Vector3(1.2, 3, 1.2), "#444444", true)
	await physics_frame
	var serial := enemy.attack_serial
	for frame in range(900): enemy._physics_process(1.0 / 60)
	assert(enemy.attack_serial > serial, "Enemy could not route around a pillar")
	pillar.queue_free()
	scene.queue_free()
	await process_frame
	print("PASS: measured 55/45 active rhythm, 10% openings, 11/20 deflect reads without rerolls, regular-enemy circling/reversals/repositioning, short-range grab approach and actual pillar avoidance")
	quit()

