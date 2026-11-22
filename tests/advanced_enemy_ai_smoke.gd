extends SceneTree

var defenses: Array[String] = []

func _initialize() -> void:
	create_timer(100).timeout.connect(func(): quit(1))
	call_deferred("check")

func arrange(scene: Node) -> void:
	scene.enemy.reset_for_practice()
	scene.player.reset_for_practice()
	scene.enemy.position = Vector3(0,.1,0)
	scene.player.position = Vector3(0,.1,-2)
	scene.enemy.visual.rotation = Vector3.ZERO
	scene.player.visual.rotation = Vector3(0,PI,0)
	scene.enemy.velocity = Vector3.ZERO
	scene.player.velocity = Vector3.ZERO
	scene.enemy.move_axis = Vector2.ZERO
	scene.player.move_axis = Vector2.ZERO
	scene.enemy.ai_style = "sentinel"
	scene.enemy.rng.seed = 81

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("advanced_ai")
	root.get_node("CombatSound").effects_enabled = false
	GamePreferences.current().data.advanced_enemy_ai = true
	assert(change_scene_to_file("res://scenes/Main.tscn") == OK)
	await process_frame
	await process_frame
	var scene = current_scene
	scene.set_process(false)
	scene.encounter_mechanics.set_process(false)
	scene.player.set_physics_process(false)
	scene.enemy.set_physics_process(false)
	await physics_frame
	arrange(scene)
	scene.player.begin_guard()
	for i in range(900):
		scene.enemy.simulate_step(1.0/60)
		if i % 60 == 0: await physics_frame
	assert(scene.enemy.attack_serial > 1,"AI must initiate attacks against a held guard")
	assert(scene.enemy.enemy_ai.offensive_decisions > 0)
	arrange(scene)
	scene.enemy.think(0.01)
	scene.player.healing_left = 2.0
	scene.enemy.enemy_ai.perception = CombatPerception.new()
	scene.enemy.think(0.01)
	assert(scene.enemy.enemy_ai.observed.is_empty())
	for i in range(45): scene.enemy.simulate_step(1.0/60)
	assert(scene.enemy.enemy_ai.opening.reason == "healing")
	assert(scene.enemy.enemy_ai.opening.severity == 2)
	scene.enemy.start_attack("heavy")
	var serial: int = scene.enemy.attack_serial
	for i in range(10): scene.enemy.think(.01)
	assert(scene.enemy.attack_serial == serial)
	scene.enemy.begin_stagger()
	scene.enemy.simulate_step(.1)
	assert(scene.enemy.enemy_ai.state == EnemyAIController.State.POSTURE_BROKEN)
	assert(scene.enemy.attack_left == 0)
	arrange(scene)
	scene.player.struck.connect(func(_victim,result): defenses.append(result))
	for attempt in range(24):
		scene.player.reset_for_practice()
		scene.enemy.clear_actions()
		scene.enemy.reaction_left = 0
		scene.enemy.stagger_left = 0
		scene.enemy.posture = 0
		scene.enemy.hp = scene.enemy.health_cap()
		scene.enemy.position = Vector3(0,.1,0)
		scene.player.position = Vector3(0,.1,-2)
		scene.enemy.visual.rotation = Vector3.ZERO
		scene.player.visual.rotation = Vector3(0,PI,0)
		scene.enemy.enemy_ai = null
		scene.enemy.think(.001)
		scene.enemy.enemy_ai.next_pressure = scene.enemy.journal.elapsed + 100
		scene.player.start_attack("heavy")
		for i in range(58):
			scene.player.simulate_step(1.0/60)
			scene.enemy.simulate_step(1.0/60)
		await physics_frame
	assert(defenses.has("DEFLECT"),"AI must sometimes time a real deflection")
	assert(defenses.has("BLOCK"),"AI must sometimes normally block")
	assert(scene.enemy.enemy_ai.perception.samples.size() <= 16)
	assert(scene.enemy.enemy_ai.perception.attack_history.size() <= 8)
	for style in EnemyBrain.BOSSES:
		assert(ResourceLoader.exists("res://assets/ai/profiles/%s.tres" % style))
	var cadence_counts := []
	for rate in [30,60,120]:
		arrange(scene)
		var before: int = scene.enemy.attack_serial
		for i in range(8*rate):
			scene.player.begin_guard()
			scene.player.simulate_step(1.0/rate)
			scene.enemy.simulate_step(1.0/rate)
			if i % rate == 0: await physics_frame
		var attacks: int = scene.enemy.attack_serial-before
		assert(attacks > 0)
		cadence_counts.append(attacks)
	assert(cadence_counts.max()-cadence_counts.min() <= 3,"Large frame-rate-dependent AI cadence drift")
	arrange(scene)
	scene.player.position.z = -30
	var out_of_range_serial: int = scene.enemy.attack_serial
	for i in range(120):
		scene.enemy.position = Vector3(0,.1,0)
		scene.enemy.simulate_step(1.0/60)
	assert(scene.enemy.attack_serial == out_of_range_serial,"Do not start melee outside valid range")
	print("AI cadence 30/60/120Hz attacks in 8s: ",cadence_counts)
	print("PASS: proactive guard pressure, delayed healing detection, recovery/stagger locks, actual guard + deflect contacts, bounded memory and independent boss profiles; defenses=",defenses)
	scene.queue_free()
	await process_frame
	await process_frame
	quit()
