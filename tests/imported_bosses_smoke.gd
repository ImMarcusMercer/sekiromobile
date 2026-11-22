extends SceneTree

func _initialize() -> void:
	create_timer(180).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("all_downloaded_bosses")
	root.get_node("CombatSound").effects_enabled = false
	Engine.max_fps = 0
	var cases := [["gate_warden","warden_orc"],["gate_warden","warden_giant"],["storm_heir","storm"],["hall_of_echoes","illusion"],["marsh_colossus","colossus"],["mist_sentinel","mist"],["dusk_father","father"],["bridge_guardian","guardian"],["sky_dragon","dragon"],["veil_dancer","veil"],["twin_beasts","wolf_one"],["ash_demon","demon"]]
	var results := []
	for entry in cases:
		var prefs := GamePreferences.current()
		var session := GameSession.current()
		prefs.data.downloaded_boss_models = true
		prefs.data.warden_model = "giant" if entry[1] == "warden_giant" else "orc"
		session.mode = "reflection"
		session.dev_boss_test = true
		session.boss_id = entry[0]
		var scene = load("res://scenes/Main.tscn").instantiate()
		root.add_child(scene)
		scene.set_process(false)
		scene.encounter_mechanics.set_process(false)
		if entry[1] == "wolf_two": assert(scene.advance_wave())
		var actor: Fighter = scene.enemy
		var player: Fighter = scene.player
		actor.set_physics_process(false)
		player.set_physics_process(false)
		assert(actor.get_meta("imported_model_role","") == entry[1],entry[1])
		var adapter = actor.base_character.get_node("ImportedBossSkin")
		var rig: Skeleton3D = adapter.rig if entry[1] in ["dragon","wolf_one","wolf_two"] else adapter.target
		assert(rig.get_bone_count() > 15)
		var original_weapon := actor.katana_model.transform
		var samples := 0
		for clip in ["idle","walk","block","heavy","thrust","sweep","hit","stagger","stagger_recover","deathblow_victim"]:
			if not actor.anim_player.has_animation(clip): continue
			actor.anim_player.play(clip)
			for fraction in [0.0,.5,.99]:
				actor.anim_player.seek(actor.anim_player.get_animation(clip).length*fraction,true)
				if entry[1] in ["dragon","wolf_one","wolf_two"]: adapter._process(1.0/60)
				else: actor.base_character.pose_driver.apply_pose(); adapter.sync_pose()
				for bone in range(rig.get_bone_count()): assert(rig.get_bone_global_pose(bone).is_finite(),str(entry)+" "+clip)
				assert(actor.katana_model.transform.is_equal_approx(original_weapon))
				samples += 1
		actor.reset_for_practice()
		player.reset_for_practice()
		actor.seal_protected = false # Isolated melee test, not puzzle acceptance.
		actor.position = Vector3(0,.2,-1)
		player.position = Vector3(0,.2,1)
		actor.visual.rotation.y = PI
		player.visual.rotation.y = 0
		await physics_frame
		var hp := actor.hp
		player.start_attack("heavy")
		player.resolve_attack()
		assert(actor.hp < hp,entry[1]+" actual player hit")
		actor.reset_for_practice()
		actor.seal_protected = false
		var initial := actor.position
		var serial := actor.attack_serial
		player.clear_actions()
		for tick in range(600):
			actor.simulate_step(1.0/60)
			player.simulate_step(1.0/60)
			if tick % 60 == 0: await physics_frame
		assert(actor.attack_serial > serial,entry[1]+" normal AI attack")
		results.append({"boss":entry[0],"model":entry[1],"native_bones":rig.get_bone_count(),"finite_pose_samples":samples,"actual_player_melee":true,"normal_ai_attack":true,"normal_ai_distance":actor.position.distance_to(initial)})
		print("PASS imported ",entry[1]," bones=",rig.get_bone_count()," finite samples=",samples)
		if entry[0] == "twin_beasts":
			assert(scene.advance_wave())
			assert(scene.enemy.get_meta("imported_model_role","") == "wolf_one")
			assert(not scene.advance_wave())
		scene.queue_free()
		await process_frame
		await process_frame
	# Both known-blocked roles preserve their prior working implementation.
	for boss in ["last_oath","father_memory"]:
		GameSession.current().boss_id = boss
		var scene = load("res://scenes/Main.tscn").instantiate()
		root.add_child(scene)
		assert(not scene.enemy.has_meta("imported_model_role"))
		scene.queue_free()
		await process_frame
	DirAccess.make_dir_recursive_absolute("res://docs/boss_integration_runtime")
	var file := FileAccess.open("res://docs/boss_integration_runtime/checks.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"engine":Engine.get_version_info().string,"results":results,"android":"UNTESTED","scope":"Actual assigned encounter load, native skin finite poses and real player melee. Not visual-quality acceptance."},"\t"))
	file.close()
	quit()
