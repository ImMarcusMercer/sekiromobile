extends SceneTree

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	check.call_deferred()

func settle() -> void:
	for frame in range(6): await process_frame

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("menu_readability")
	root.content_scale_size = Vector2i(1280,720)
	assert(change_scene_to_file(GameSession.MENU_SCENE) == OK)
	await settle()
	var menu = current_scene
	for dimensions in [Vector2i(960,540),Vector2i(1280,720),Vector2i(1920,864)]:
		root.size = dimensions
		await settle()
		menu.show_main()
		await settle()
		var available := root.get_visible_rect().size
		assert(is_equal_approx(menu.menu_scroll.size.x / available.x,.43))
		var last := menu.menu_column.get_child(menu.menu_column.get_child_count()-1) as Button
		last.grab_focus()
		await settle()
		if not menu.menu_scroll.get_global_rect().encloses(last.get_global_rect()):
			print("SCROLL DIAGNOSTIC focus=",last.has_focus()," column=",menu.menu_column.get_global_rect()," bar=",menu.menu_scroll.get_v_scroll_bar().value," max=",menu.menu_scroll.get_v_scroll_bar().max_value," page=",menu.menu_scroll.get_v_scroll_bar().page)
		assert(menu.menu_scroll.get_global_rect().encloses(last.get_global_rect()),"Last menu entry must remain reachable: viewport="+str(available)+" scroll="+str(menu.menu_scroll.get_global_rect())+" last="+str(last.get_global_rect()))
		assert(last.get_theme_font_size("font_size") >= 25)
		if DisplayServer.get_name() != "headless":
			await process_frame
			get_root().get_texture().get_image().save_png("res://builds/validation/menu-readable-%dx%d.png" % [dimensions.x,dimensions.y])
	menu.show_options()
	await settle()
	var nested := menu.settings_panel.get_child(0) as MenuScroll
	var point := nested.get_global_rect().position + Vector2(24,24)
	assert(menu.menu_scroll.nested_scroll_at(point))
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = point
	touch.pressed = true
	menu.menu_scroll._input(touch)
	nested._input(touch)
	assert(menu.menu_scroll.touch_index == -1 and nested.touch_index == 0,"Only the inner menu should capture a touch")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = point-Vector2(0,80)
	nested._input(drag)
	assert(nested.scroll_vertical > 0)
	touch.pressed = false
	nested._input(touch)
	assert(nested.touch_index == -1)
	print("PASS menu readability: 43% width at three window sizes, larger type, reachable final entry and isolated nested touch scrolling")
	quit()
