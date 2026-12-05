extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("menu_overhaul_evidence")
	root.get_node("CombatSound").effects_enabled = false
	GamePreferences.current().data.downloaded_boss_models = true
	var progress := PlayerProgress.current()
	progress.data.credits = 257
	progress.data.xp = 525
	progress.data.cleared_stages = range(1,17)
	progress.data.owned_arts = SkillCatalog.ARTS.keys()
	progress.data.inventory.vitality_flask = 4
	GameSession.current().unlocked_bosses.assign(["gate_warden","storm_heir"])
	var args := OS.get_cmdline_user_args()
	var phase := "after" if args.has("--after") else "before"
	var folder := "res://docs/menu_ui_evidence/"+phase
	DirAccess.make_dir_recursive_absolute(folder)
	var source: String = "res://asset_staging/menu_ui_backup/MainMenu.tscn" if phase == "before" else GameSession.MENU_SCENE
	var menu = load(source).instantiate()
	root.add_child(menu)
	current_scene = menu
	if args.has("--baseline-stage"):
		menu.preview_stage(17)
		for frame in range(20): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder+"/stage_preview.png")
		menu.queue_free(); await process_frame; quit(); return
	if args.has("--portraits"):
		for id in ["original","samurai"]:
			menu.create_showcase({"character":id})
			for frame in range(3): await process_frame
			menu.showcase_camera_origin = Vector3(1.08,2.05,3.8)
			menu.showcase_focus = Vector3(1.08,1.85,0)
			for frame in range(20): await process_frame
			await RenderingServer.frame_post_draw
			var image: Image = menu.screens.viewport.get_texture().get_image()
			image.resize(512,roundi(image.get_height()*512.0/image.get_width()),Image.INTERPOLATE_LANCZOS)
			image.save_png("res://assets/ui/thumbnails/"+str(id)+".png")
		var manifests: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/thumbnails/sources.json"))
		for id in ["original","samurai"]:
			manifests.append({"thumbnail":str(id)+".png","source":"Actual Godot GL Compatibility menu SubViewport capture of the existing "+str(id)+" model","modification":"Resized to width 512; original render retained in menu evidence"})
		var file := FileAccess.open("res://assets/ui/thumbnails/sources.json",FileAccess.WRITE); file.store_string(JSON.stringify(manifests,"\t")); file.close()
		menu.queue_free(); await process_frame; quit(); return
	var screens := ["main","single_player","campaign","store_items","store_arts","store_characters","equipment","reflections","multiplayer","lan","online_private","options","dev_mode","optional","trials"]
	if phase == "after": screens.append_array(["chapter","stage_preview","training","progression","graphics","boss_preview"])
	for screen in screens:
		match screen:
			"store_items": menu.show_store("items")
			"store_arts": menu.show_store("arts")
			"store_characters": menu.show_store("characters")
			"lan": menu.show_online_mode("practice")
			"chapter": menu.screens.chapter = 2; menu.screens.open("chapter")
			"stage_preview": menu.preview_stage(17)
			"training", "progression": menu.screens.open(screen)
			"graphics": menu.show_options(); menu.settings_panel.open_section("graphics")
			"boss_preview": menu.screens.selected_boss = "gate_warden"; menu.screens.open("boss_preview")
			_: menu.call("show_"+("private_online" if screen=="online_private" else screen))
		for frame in range(15): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder+"/"+screen+".png")
		print("CAPTURE ",phase," ",screen)
	menu.queue_free()
	await process_frame
	quit()
