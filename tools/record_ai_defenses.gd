extends SceneTree

var outcomes: Array[String] = []

func _initialize() -> void: call_deferred("record")

func record() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("ai_defense_video")
	var prefs := GamePreferences.current()
	prefs.data.advanced_enemy_ai = true
	prefs.data.ai_debug = true
	prefs.data.controls_tutorial_dismissed = true
	GameSession.current().base_character_choice = "samurai"
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.encounter_mechanics.set_process(false)
	scene.enemy.ai_style = "sentinel"
	scene.enemy.rng.seed = 81
	scene.player.struck.connect(func(_victim,result): outcomes.append(result))
	for trial in range(16):
		scene.enemy.reset_for_practice()
		scene.player.reset_for_practice()
		scene.player.position = Vector3(0,.1,1)
		scene.enemy.position = Vector3(0,.1,-1)
		scene.player.visual.rotation = Vector3.ZERO
		scene.enemy.visual.rotation = Vector3(0,PI,0)
		scene.enemy.think(.001)
		# Controlled defense drill: reset actors between attempts and defer the
		# pressure deadline, retaining imperfect utility decisions and normal damage.
		scene.enemy.enemy_ai.next_pressure = scene.enemy.journal.elapsed+100
		scene.objective_label.text = "DEFENSE TRIAL %d / HP reset between trials\nLast contact: %s" % [trial+1,outcomes.back() if not outcomes.is_empty() else "none"]
		scene.player.start_attack("heavy")
		for tick in range(84): await physics_frame
	var file := FileAccess.open("res://docs/ai_evidence/defense-trials.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"controlled_drill":true,"trials":16,"seconds":22.4,"outcomes":outcomes},"\t"))
	file.close()
	print("DEFENSE RECORDING OUTCOMES: ",outcomes)
	CombatAudio.stop_effects()
	scene.queue_free()
	await process_frame
	quit()
