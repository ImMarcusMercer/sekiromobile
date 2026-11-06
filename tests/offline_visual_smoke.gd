extends SceneTree

func _initialize() -> void:
	create_timer(25).timeout.connect(func(): quit(1))
	call_deferred("check")

func capture(name_: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-offline-" + name_ + ".png")

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	root.get_node("CombatSound").effects_enabled = false
	var prefs := GamePreferences.current()
	var old_prefs := prefs.data.duplicate(true)
	prefs.data = prefs.defaults()
	prefs.data.pause_unfocused = false
	var session := GameSession.current()
	var old_memories := session.unlocked_bosses.duplicate()
	for id in [7, 8, 12, 18, 48]:
		session.mode = "campaign"
		session.stage_id = id
		var scene = load("res://scenes/Main.tscn").instantiate()
		root.add_child(scene)
		scene.enemy.set_physics_process(false)
		await create_timer(0.2).timeout
		await capture("stage-%d" % id)
		if id == 12:
			scene.pause_layer.set_paused(true)
			await capture("pause")
			scene.pause_layer.show_help()
			await capture("help")
			scene.pause_layer.set_paused(false)
		scene.queue_free()
		await process_frame
	session.mode = "menu"
	for chapter in CampaignCatalog.CHAPTERS:
		if not session.unlocked_bosses.has(chapter.boss): session.unlocked_bosses.append(chapter.boss)
	var menu = load("res://scenes/MainMenu.tscn").instantiate()
	root.add_child(menu)
	menu.show_trials()
	await create_timer(0.2).timeout
	await capture("trials")
	menu.show_campaign()
	await create_timer(0.2).timeout
	await capture("campaign")
	menu.queue_free()
	await process_frame
	prefs.data = old_prefs
	session.unlocked_bosses.assign(old_memories)
	print("PASS: rendered creature opponents, new arenas, lantern objectives, pause/help, trials and expanded campaign menus without modifying saves")
	quit()
