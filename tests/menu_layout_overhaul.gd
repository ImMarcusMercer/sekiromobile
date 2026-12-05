extends SceneTree

func _initialize() -> void:
	create_timer(180).timeout.connect(func(): quit(1))
	run.call_deferred()

func settle() -> void:
	for frame in range(8): await process_frame

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("menu_layout_overhaul")
	root.get_node("CombatSound").effects_enabled = false
	root.content_scale_size = Vector2i(1280,720)
	var menu = load(GameSession.MENU_SCENE).instantiate(); root.add_child(menu); current_scene = menu
	var results := []
	var graphical := DisplayServer.get_name() != "headless"
	var folder := "res://docs/menu_ui_evidence/responsive"
	DirAccess.make_dir_recursive_absolute(folder)
	for dimensions in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(1600,900),Vector2i(1920,1200),Vector2i(2400,1080),Vector2i(2340,1080)]:
		root.size = dimensions; await settle()
		for page in ["main","campaign","store","equipment","options","multiplayer"]:
			menu.screens.open(page); await settle(); menu.screens.layout(); await settle()
			var bounds := root.get_visible_rect()
			var footer: Control = menu.screens.shell.get_node("Layout/Footer")
			assert(bounds.encloses(footer.get_global_rect()),str([dimensions,page,footer.get_global_rect(),bounds]))
			assert(not menu.screens.preview_visible() if page in ["campaign","equipment","options","multiplayer"] else true)
			if page == "equipment":
				var slots: Array[Node] = menu.find_children("*Slot*","Button",true,false)
				assert(slots.size() == 5)
				for slot in slots:
					assert(bounds.encloses(slot.get_global_rect()),str([dimensions,slot.name,slot.get_global_rect()]))
				assert(slots[4].get_global_rect().end.y < footer.global_position.y)
			if graphical:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(folder+"/%dx%d-%s.png" % [dimensions.x,dimensions.y,page])
			results.append({"resolution":str(dimensions),"screen":page,"footer_accessible":true,"memory_static_bytes":OS.get_static_memory_usage(),"objects":Performance.get_monitor(Performance.OBJECT_COUNT),"graphical_capture":graphical,"preview_pixels":str(menu.screens.viewport.size),"preview_visible":menu.screens.preview_visible(),"preview_update_mode":menu.screens.viewport.render_target_update_mode})
	var safe := ControlLayout.logical_safe_rect(Vector2(1600,720),Vector2(2400,1080),Rect2(96,0,2208,1032),12)
	assert(safe.position.x >= 64 and safe.end.x <= 1536 and safe.end.y < 720)
	var output := FileAccess.open("res://docs/menu_ui_evidence/layout-checks.json",FileAccess.WRITE)
	output.store_string(JSON.stringify({"checks":results,"simulated_notch_math":"PASS","actual_android_cutouts":"PENDING"},"\t")); output.close()
	print("PASS responsive menu: six requested resolutions × six major screens; all five equipment slots and fixed footer accessible; hidden previews disabled; simulated safe-area mapping")
	menu.queue_free(); await settle(); quit()
