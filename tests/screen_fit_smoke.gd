extends SceneTree

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	call_deferred("check")

func capture(label_: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/sekiro-screen-fit-"+label_+".png")

func check() -> void:
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	GamePreferences.current().data.pause_unfocused = false
	assert(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand")
	assert(root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_EXPAND)
	root.content_scale_size = Vector2i(1280,720)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	GameSession.current().mode = "test"
	var arena = load("res://scenes/Main.tscn").instantiate()
	root.add_child(arena)
	arena.set_process(false)
	arena.encounter_mechanics.set_process(false)
	arena.player.set_physics_process(false)
	arena.enemy.set_physics_process(false)
	for dimensions in [Vector2i(1280,720),Vector2i(2340,1080),Vector2i(2400,1080),Vector2i(2560,1080),Vector2i(1600,1200)]:
		root.size = dimensions
		await process_frame
		await process_frame
		var available := root.get_visible_rect().size
		assert(absf(available.aspect()-Vector2(root.size).aspect())<0.002,"Viewport must fill the window without aspect-ratio bars")
		arena.apply_control_layout()
		for control in arena.find_children("*","Control",true,false):
			if not control.has_meta("layout_id"): continue
			var rect: Rect2 = control.get_global_rect()
			assert(rect.position.x>=0 and rect.position.y>=0)
			assert(rect.end.x<=available.x+1 and rect.end.y<=available.y+1,"Controls must remain onscreen")
		print("Screen fit: ",root.size," -> canvas ",available)
		if dimensions == Vector2i(2340,1080): await capture("arena-wide")
	arena.queue_free()
	await process_frame
	root.size = Vector2i(2340,1080)
	var menu = load("res://scenes/MainMenu.tscn").instantiate()
	root.add_child(menu)
	await create_timer(0.35).timeout
	await capture("menu-wide")
	print("PASS: full viewport coverage and onscreen controls at 16:9, wide-phone and tablet ratios")
	quit()
