extends SceneTree

func _initialize() -> void:
	create_timer(120).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("advanced_pilots")
	var prefs := GamePreferences.current()
	prefs.data.advanced_enemy_ai = true
	prefs.data.expanded_boss_weapons = true
	prefs.data.downloaded_boss_models = true
	root.get_node("CombatSound").effects_enabled = false
	var results := []
	for entry in [["marsh_colossus",3,1000],["storm_heir",3,1000],["bridge_guardian",3,1000],["last_oath",3,1000],["last_oath",1,800],["last_oath",1,200]]:
		var session := GameSession.current()
		session.mode = "reflection"
		session.boss_id = entry[0]
		session.dev_boss_test = true
		var scene = load("res://scenes/Main.tscn").instantiate()
		root.add_child(scene)
		scene.set_process(false)
		scene.encounter_mechanics.set_process(false)
		scene.enemy.set_physics_process(false)
		scene.player.set_physics_process(false)
		scene.enemy.hearts = entry[1]
		scene.enemy.hp = entry[2]
		scene.enemy.rng.seed = 57
		scene.enemy.position = Vector3(0,.1,-1.5)
		scene.player.position = Vector3(0,.1,1.5)
		if entry[0] == "storm_heir": scene.player.position.z = 5
		scene.player.begin_guard()
		await physics_frame
		var attacks := 0
		var weapons := 0
		scene.enemy.attack_started.connect(func(_actor,_kind): pass)
		for i in range(720):
			scene.player.simulate_step(1.0/60)
			scene.enemy.simulate_step(1.0/60)
			assert(scene.enemy.global_transform.is_finite())
			if i % 60 == 0: await physics_frame
		for event in scene.enemy.journal.events:
			if event.action == "attack": attacks += 1
			if event.action == "weapon_attack": weapons += 1
		assert(attacks > 0,"No passive boss pilot: "+str(entry))
		if entry[0] != "last_oath": assert(weapons > 0,"No weapon attacks in pilot: "+str(entry))
		else:
			assert(scene.enemy.weapon_controller == null,"Last Oath must retain its own weapon/timeline controller")
			assert(scene.enemy.move_sequence.used.size() > 0)
		results.append({"boss":entry[0],"hearts":entry[1],"hp_start":entry[2],"attacks":attacks,"weapon_attacks":weapons})
		scene.queue_free()
		await process_frame
	print("PASS: native imported boss pilots and all Last Oath tiers run advanced AI through real simulation: ",results)
	quit()
