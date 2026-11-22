extends SceneTree

func _initialize() -> void: call_deferred("record")

func record() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("all_model_video")
	GamePreferences.current().data.downloaded_boss_models = true
	root.get_node("CombatSound").effects_enabled = false
	Engine.max_fps = 0
	var cases := [["gate_warden","warden_orc"],["gate_warden","warden_giant"],["storm_heir","storm"],["hall_of_echoes","illusion"],["marsh_colossus","colossus"],["mist_sentinel","mist"],["dusk_father","father"],["bridge_guardian","guardian"],["sky_dragon","dragon"],["veil_dancer","veil"],["twin_beasts","wolf_one"],["ash_demon","demon"]]
	var reports := []
	for entry in cases:
		var session := GameSession.current()
		session.mode = "reflection"
		session.boss_id = entry[0]
		session.dev_boss_test = true
		session.base_character_choice = "samurai"
		GamePreferences.current().data.warden_model = "giant" if entry[1] == "warden_giant" else "orc"
		var scene = load("res://scenes/Main.tscn").instantiate()
		root.add_child(scene)
		if entry[1] == "wolf_two": scene.advance_wave()
		scene.player.position = Vector3(0,.1,1.15)
		scene.enemy.position = Vector3(0,.1,-1.15)
		scene.enemy.rng.seed = 712
		scene.objective_label.text += "\nPHONE TEST MODEL: "+entry[1]
		for tick in range(240):
			await physics_frame
			var incoming: bool = scene.enemy.attack_left>0 and scene.enemy.attack_impact_left>0 and scene.enemy.attack_impact_left<.13
			if incoming: scene.set_guard_source("capture",true)
			elif scene.enemy.attack_left<=0 or scene.enemy.attack_impact_left<-.08: scene.set_guard_source("capture",false)
			if tick in [90,160] and not incoming: scene.begin_player_light("capture")
			if tick in [93,163]: scene.release_player_light("capture")
		reports.append({"role":entry[1],"boss":entry[0],"seconds":4,"attack_serial":scene.enemy.attack_serial,"puzzle_locked":scene.enemy.seal_protected,"deflect":scene.player.has_meta("last_successful_deflect_at")})
		scene.queue_free()
		await process_frame
		await process_frame
		print("RECORDED ",entry[1])
	var file := FileAccess.open("res://docs/boss_integration_runtime/video.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"scope":"52s normal-speed snippets of actual assigned encounters, fixed 30 FPS offline MovieWriter; not real-time FPS. Hall puzzle remains locked; second wolf selected by wave-transition harness. Silent.","models":reports},"\t"))
	file.close()
	quit()
