extends SceneTree

func _initialize() -> void: call_deferred("capture")

func capture() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("phone_hud")
	root.get_node("CombatSound").effects_enabled = false
	var prefs := GamePreferences.current()
	prefs.data.downloaded_boss_models = true
	prefs.data.controls_tutorial_dismissed = true
	prefs.data.show_hints = false
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	GameSession.current().base_character_choice = "samurai"
	for boss in ["twin_beasts","last_oath"]:
		GameSession.current().mode = "reflection"
		GameSession.current().boss_id = boss
		var scene = load("res://scenes/Main.tscn").instantiate()
		root.add_child(scene)
		if boss == "twin_beasts":
			assert(scene.advance_wave())
			assert(scene.enemy.get_meta("imported_model_role","") == "wolf_one")
		scene.enemy.set_physics_process(false)
		scene.player.position = Vector3(0,.1,1.5)
		scene.enemy.position = Vector3(0,.1,-1.5)
		for i in range(12): await process_frame
		scene.enemy.start_attack("grab" if boss == "twin_beasts" else "thrust")
		for i in range(12): await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://docs/ai_evidence/phone-hud-"+boss+".png") == OK)
		scene.queue_free()
		await process_frame
	print("PASS: actual minimal HUD/kanji captures and first wolf reused in second wave")
	quit()
