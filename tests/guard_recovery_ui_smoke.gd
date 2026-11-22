extends SceneTree

func _initialize() -> void:
	create_timer(45).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("guard_ui")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	assert(change_scene_to_file("res://scenes/Main.tscn") == OK)
	await process_frame
	await physics_frame
	var scene = current_scene
	scene.set_process(false)
	scene.enemy.set_physics_process(false)
	scene.player.set_physics_process(false)
	var player: Fighter = scene.player
	player.opponent = null
	player.reset_for_practice()
	player.begin_guard()
	player.posture = 400
	player.recovery_wait = 0
	player.combat_quiet_time = 2.0
	player.simulate_step(0.01)
	var ordinary := 400.0 - player.posture
	player.posture = 400
	player.combat_quiet_time = 3.0
	player.simulate_step(0.01)
	assert(is_equal_approx(400.0 - player.posture, ordinary * 3.0))
	player.receive_attack({"hp": 0.0, "posture": 1.0})
	assert(player.combat_quiet_time == 0)
	player.reset_for_practice()
	player.combat_quiet_time = 10
	player.start_attack("light")
	assert(player.combat_quiet_time == 0)
	assert(change_scene_to_file(GameSession.MENU_SCENE) == OK)
	await process_frame
	await process_frame
	var menu = current_scene
	menu.show_options()
	menu.settings_panel.open_section("credits")
	await process_frame
	await process_frame
	var scroll := menu.settings_panel.get_child(0) as MenuScroll
	assert(scroll != null and scroll.get_v_scroll_bar().max_value > scroll.size.y)
	var point := scroll.global_position + Vector2(40, 90)
	var down := InputEventMouseButton.new()
	down.position = point
	down.button_index = MOUSE_BUTTON_WHEEL_DOWN
	down.pressed = true
	root.push_input(down)
	await process_frame
	assert(scroll.scroll_vertical > 0, "Wheel must scroll over menu content")
	scroll.scroll_vertical = 0
	var touch := InputEventScreenTouch.new()
	touch.position = point
	touch.index = 4
	touch.pressed = true
	root.push_input(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = point - Vector2(0, 70)
	drag.relative = Vector2(0, -70)
	root.push_input(drag)
	assert(scroll.scroll_vertical >= 60, "Swipe must scroll without mouse emulation")
	touch.pressed = false
	root.push_input(touch)
	var text := menu.settings_panel.list.get_child(0) as Label
	var base := text.get_theme_font_size("font_size")
	root.content_scale_size = Vector2i(1536, 864)
	await process_frame
	await process_frame
	root.get_node("ResponsiveUI").refresh()
	assert(text.get_theme_font_size("font_size") > base)
	print("PASS: guarded quiet recovery, incoming/attack resets, real wheel + touch menu scrolling, responsive menu typography")
	quit()
