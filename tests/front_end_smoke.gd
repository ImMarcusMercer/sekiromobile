extends SceneTree

func _initialize() -> void:
	create_timer(60).timeout.connect(func(): quit(1))
	call_deferred("check")

func settle() -> void:
	await process_frame
	await process_frame

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await create_timer(0.20, true).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/sekiro-front-end-" + label + ".png")

func check() -> void:
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	var prefs := GamePreferences.current()
	var old_path := prefs.save_path
	var old_preferences := prefs.data.duplicate(true)
	prefs.save_path = "user://front_end_%d.cfg" % OS.get_process_id()
	prefs.data = prefs.defaults()
	prefs.data.pause_unfocused = false
	prefs.data.controls_tutorial_dismissed = true
	var progress := PlayerProgress.current()
	var old_profile := progress.data.duplicate(true)
	progress.data = progress.defaults()
	progress.data.xp = 175
	progress.data.credits = 230
	progress.data.skill_points = 3
	progress.data.cleared_stages = range(1, 13)
	assert(change_scene_to_file(GameSession.MENU_SCENE) == OK)
	await settle()
	var menu = current_scene
	assert(menu.hero.is_player and menu.hero.rotation_degrees.y < 90)
	assert(menu.profile_status.visible)
	await capture("main")
	assert(menu.hero.base_character.pose_driver.portrait_raised_elbow)
	assert(menu.hero.base_character.pose_driver.portrait_head_pitch < 0)
	var hilt: Vector2 = menu.camera.unproject_position(menu.hero.katana_model.to_global(Vector3(-0.18,0.025,0)))
	var tip: Vector2 = menu.camera.unproject_position(menu.hero.katana_model.to_global(Vector3(0.49,0.025,0)))
	assert(tip.x<hilt.x-140 and tip.y>hilt.y+40,"Showcase blade must cross the shoulder down-left")
	menu.show_options()
	assert(not menu.profile_status.visible)
	assert(menu.settings_panel.section.is_empty())
	menu.settings_panel.open_section("controls")
	assert(menu.settings_panel.find_children("*", "HSlider", true, false).is_empty())
	await capture("controls")
	menu.settings_panel.open_section("camera")
	assert(menu.settings_panel.find_children("*", "HSlider", true, false).size() == 2)
	await capture("camera")
	menu.show_campaign()
	assert(menu.profile_status.visible)
	menu.preview_stage(6)
	assert(current_scene == menu and menu.showcase_enemy and not menu.hero.is_player)
	assert(menu.hero.ai_style == "warden" and menu.stage_confirmation.visible)
	await capture("stage-confirm")
	menu.stage_confirmation.canceled.emit()
	menu.stage_confirmation.hide()
	menu.confirm_stage_start()
	assert(current_scene == menu)
	menu.show_campaign()
	assert(menu.hero.is_player and not menu.showcase_enemy)
	menu.preview_stage(7)
	assert(menu.hero.visual.get_node("Creature").visible)
	menu.stage_confirmation.hide()
	await capture("creature-preview")
	menu.preview_stage(1)
	menu.stage_confirmation.confirmed.emit()
	await settle()
	var arena = current_scene
	assert(arena.name == "Main" and GameSession.current().stage_id == 1)
	arena.set_process(false)
	arena.player.set_physics_process(false)
	arena.enemy.set_physics_process(false)
	arena.encounter_mechanics.set_process(false)
	assert(not arena.control_guide.visible)
	prefs.data.controls_tutorial_dismissed = false
	GameSession.current().controls_tutorial_shown = false
	if DisplayServer.get_name() == "headless": arena.pause_layer.show_intro()
	else: arena.maybe_show_controls_tutorial()
	assert(paused and arena.pause_layer.page == "intro")
	await capture("tutorial")
	arena.pause_layer.tutorial_checkbox.button_pressed = true
	assert(not paused and prefs.data.controls_tutorial_dismissed)
	prefs.load_settings()
	assert(prefs.data.controls_tutorial_dismissed)
	GameSession.current().controls_tutorial_shown = false
	arena.maybe_show_controls_tutorial()
	assert(not paused)
	arena.pause_layer.set_paused(true)
	await capture("pause")
	arena.pause_layer.show_settings()
	arena.pause_layer.settings.open_section("camera")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	Input.flush_buffered_events()
	assert(paused and arena.pause_layer.settings.section.is_empty())
	var bar_position: Vector2 = arena.combat_panels[0].health.global_position
	var attack_position: Vector2 = arena.light_button.position
	var editor := ButtonMappingEditor.new()
	root.add_child(editor)
	await settle()
	var handle: LayoutDragHandle = editor.handles.attack
	var touch := InputEventScreenTouch.new()
	touch.index = 7
	touch.position = handle.global_position + handle.size * 0.5
	touch.pressed = true
	Input.parse_input_event(touch)
	var drag := InputEventScreenDrag.new()
	drag.index = 7
	drag.position = Vector2(700, 420)
	drag.relative = drag.position - touch.position
	Input.parse_input_event(drag)
	Input.flush_buffered_events()
	assert(handle.position.distance_to(attack_position) > 100)
	touch = touch.duplicate()
	touch.pressed = false
	Input.parse_input_event(touch)
	await capture("button-mapping")
	var saved := handle.position / Vector2(1280, 720)
	editor.save_layout()
	await settle()
	assert(prefs.data.button_layout.attack.is_equal_approx(saved))
	assert(arena.light_button.position.is_equal_approx(saved * Vector2(1280, 720)))
	assert(arena.combat_panels[0].health.global_position == bar_position)
	prefs.load_settings()
	assert(prefs.data.button_layout.attack.is_equal_approx(saved))
	var before_cancel: Dictionary = prefs.data.button_layout.duplicate(true)
	editor = ButtonMappingEditor.new()
	root.add_child(editor)
	editor.handles.attack.position = Vector2(100, 200)
	editor.queue_free()
	await settle()
	assert(prefs.data.button_layout == before_cancel)
	arena.pause_layer.set_paused(false)
	progress.data = old_profile
	prefs.data = old_preferences
	prefs.save_path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://front_end_%d.cfg" % OS.get_process_id()))
	print("PASS: reference showcase, top-right circular profile, categorized settings, enemy/creature stage previews and confirmation, dismissible saved tutorial, pause navigation and real touch layout dragging/save/reload/cancel with fixed status bars")
	quit()

