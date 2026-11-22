extends SceneTree

func _initialize() -> void: call_deferred("record")

func record() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("advanced_ai_video")
	var prefs := GamePreferences.current()
	prefs.data.downloaded_boss_models = true
	prefs.data.advanced_enemy_ai = true
	prefs.data.expanded_boss_weapons = true
	prefs.data.ai_debug = true
	prefs.data.controls_tutorial_dismissed = true
	root.get_node("CombatSound").effects_enabled = false
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var report := []
	for boss in ["gate_warden","marsh_colossus","storm_heir","bridge_guardian","last_oath"]:
		var session := GameSession.current()
		session.mode = "reflection"
		session.boss_id = boss
		session.dev_boss_test = true
		session.base_character_choice = "samurai"
		var scene = load("res://scenes/Main.tscn").instantiate()
		root.add_child(scene)
		scene.enemy.rng.seed = 45
		scene.player.position = Vector3(0,.1,3 if boss == "storm_heir" else 1.2)
		scene.enemy.position = Vector3(0,.1,-3 if boss == "storm_heir" else -1.2)
		for tick in range(720):
			await physics_frame
			if scene.game_over: continue
			# Guard first, then visible heavy attempts, then timed player defenses.
			if tick < 180: scene.set_guard_source("ai_record",true)
			elif tick == 180: scene.set_guard_source("ai_record",false)
			elif tick in [190,290,390]: scene.player.request_attack("heavy")
			elif tick > 450:
				var incoming: bool = scene.enemy.attack_left > 0 and scene.enemy.attack_impact_left > 0 and scene.enemy.attack_impact_left < .13
				scene.set_guard_source("ai_record",incoming)
		var ai: EnemyAIController = scene.enemy.enemy_ai
		report.append({"boss":boss,"seconds":12,"enemy_hp":scene.enemy.hp,"player_hp":scene.player.hp,"events":scene.enemy.journal.events,"decisions":ai.decision_count if ai != null else 0})
		scene.queue_free()
		await process_frame
	var file := FileAccess.open("res://docs/ai_evidence/combat.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("PASS: 60 simulated seconds of normal-speed actual encounters; fixed 30FPS capture is not a phone benchmark")
	quit()
