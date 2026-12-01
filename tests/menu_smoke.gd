# Run: godot --headless --path . --script res://tests/menu_smoke.gd
extends SceneTree

func _initialize() -> void:
	create_timer(15).timeout.connect(func(): quit(1))
	call_deferred("check")

func buttons(menu: Node) -> Array[String]:
	var labels: Array[String] = []
	for child in menu.menu_column.get_children():
		if child is Button: labels.append(child.text)
	return labels

func settle() -> void:
	await process_frame
	await process_frame

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("menu")
	root.size = Vector2i(1280, 720)
	root.content_scale_size = root.size
	assert(ProjectSettings.get_setting("application/run/main_scene") == GameSession.MENU_SCENE)
	assert(change_scene_to_file(GameSession.MENU_SCENE) == OK)
	await settle()
	var menu = current_scene
	assert(menu.page == "main")
	var expected: Array[String] = ["Single Player", "Multiplayer", "Store", "Reflection Of Strength", "Options"]
	if GameSession.dev_mode_available(): expected.append("Dev Mode")
	expected.append("Quit")
	assert(buttons(menu) == expected)
	for child in menu.menu_column.get_children():
		if child is Button: assert(child.icon != null)
	menu.show_campaign()
	assert(menu.breadcrumb.text.contains("CAMPAIGN"))
	menu.navigate_back()
	assert(menu.page == "single_player")
	menu.show_equipment()
	for select in menu.find_children("*", "OptionButton", true, false):
		for item in range(select.item_count): assert(select.get_item_icon(item) != null)
	menu.navigate_back()
	assert(menu.page == "supplies")
	menu.navigate_back()
	assert(menu.page == "campaign")
	menu.show_main()
	assert(menu.hero.is_player and menu.hero.combat_locked)
	assert(not menu.hero.is_physics_processing())
	menu.show_multiplayer()
	assert(buttons(menu) == ["Practice PvP", "Private Online", "Classic", "Ranked", "Back"])
	for mode in ["practice", "classic", "ranked"]:
		menu.show_online_mode(mode)
		assert(menu.page == ("lan" if mode == "practice" else "online_" + mode))
	menu.show_options()
	assert(menu.page == "options")
	assert(menu.find_children("*", "HSlider", true, false).is_empty())
	menu.settings_panel.open_section("camera")
	assert(menu.find_children("*", "HSlider", true, false).size() == 2)
	menu.settings_panel.open_section("sound")
	assert(menu.find_children("*", "HSlider", true, false).size() == 2) # Music and SFX volume.
	menu.show_reflections()
	var reflection_buttons = menu.menu_column.find_children("*", "Button", true, false).filter(func(control): return not control is OptionButton)
	assert(reflection_buttons.size() == GameSession.BOSSES.size() + 2)
	# Entries require both a saved unlock and actual encounter content.
	for button in reflection_buttons:
		if button.text == "Back": continue
		for boss in GameSession.BOSSES:
			if button.text.begins_with(boss.name):
				assert(button.disabled == not GameSession.current().reflection_available(boss.id))
	menu.show_main()
	if GameSession.dev_mode_available():
		menu.show_dev_mode()
		assert(menu.page == "dev_mode")
		var boss_buttons: Array[Node] = menu.menu_column.find_children("*", "Button", true, false)
		for boss in GameSession.BOSSES:
			assert(boss_buttons.any(func(button): return button.text == boss.name and not button.disabled))
		var session := GameSession.current()
		var memories := session.unlocked_bosses.duplicate()
		session.unlocked_bosses.clear()
		assert(session.open_dev_boss("invalid_boss") == ERR_UNAVAILABLE)
		assert(session.open_dev_boss("last_oath") == OK)
		await settle()
		assert(session.dev_boss_test and session.mode == "reflection")
		assert(current_scene.enemy.ai_style == "oath" and current_scene.enemy.hearts == 3)
		assert(not session.permits_rewards() and not session.uses_persistent_inventory())
		assert(session.unlocked_bosses.is_empty())
		session.unlocked_bosses.assign(memories)
		assert(session.open_menu() == OK)
		await settle()
		assert(not session.dev_boss_test)
		session.dev_art_candidates = true
		assert(session.open_dev_boss("last_oath") == OK)
		await settle()
		assert(current_scene.dev_art_review_enabled())
		assert(current_scene.player.base_character.find_child("IronReedTravelCoat", true, false) != null)
		assert(current_scene.enemy.base_character.find_child("OathRegaliaCandidate", true, false) != null)
		assert(current_scene.enemy.hearts == 3 and current_scene.enemy.max_hp == 1000.0)
		assert(session.open_menu() == OK)
		await settle()
		session.dev_art_candidates = false
	# Development arena remains accessible to test tools.
	assert(GameSession.current().start_duel(0, true) == OK)
	await settle()
	assert(current_scene.name == "Main")
	assert(GameSession.current().mode == "test")
	assert(current_scene.enemy != null and not current_scene.enemy.is_player)
	assert(current_scene.arena_index == 0)
	assert(GameSession.current().open_menu() == OK)
	await settle()
	menu = current_scene
	menu.show_single_player()
	var single_player: Array[String] = ["Campaign", "Guided Training"]
	if GameSession.dev_mode_available(): single_player.append("Training / Free Mode")
	single_player.append_array(["Optional Challenges", "Focused Practice", "Offline Duels", "Back"])
	assert(buttons(menu).filter(func(title): return title != "Resume saved run") == single_player)
	menu.show_offline_duels()
	assert(buttons(menu) == ["Ember Rooftop", "Windswept Reed Field", "Celestial Court", "Ravine Bridge", "Echo Monastery", "Back"])
	assert(GameSession.current().start_duel(1) == OK)
	await settle()
	assert(current_scene.arena_index == 1 and current_scene.arena.style == 1)
	assert(GameSession.current().mode == "single_player")
	var return_button := current_scene.find_child("ReturnToMenu", true, false) as Button
	return_button.pressed.emit()
	await settle()
	assert(current_scene.name == "MainMenu")
	# Exercise persistence using an isolated save; never modify the player's save.
	var session := GameSession.new()
	session.save_path = "user://menu_smoke_%d.cfg" % OS.get_process_id()
	root.add_child(session)
	assert(session.unlocked_bosses.is_empty())
	assert(session.record_boss_defeat("gate_warden", "test") == ERR_INVALID_PARAMETER)
	assert(session.record_boss_defeat("gate_warden", "reflection") == ERR_INVALID_PARAMETER)
	assert(session.record_boss_defeat("gate_warden", "campaign") == OK)
	assert(session.record_boss_defeat("veil_dancer", "seasonal") == OK)
	session.load_memories()
	assert(session.unlocked_bosses == ["gate_warden", "veil_dancer"])
	assert(session.record_boss_defeat("gate_warden", "campaign") == OK)
	assert(session.unlocked_bosses.size() == 2)
	session.mode = "reflection"
	assert(not session.permits_rewards() and not session.uses_persistent_inventory())
	assert(session.reflection_available("gate_warden"))
	assert(session.open_reflection("storm_heir") == ERR_UNAVAILABLE)
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(session.save_path)) == OK)
	session.queue_free()
	GameSession.current().arena_index = 0
	CombatAudio.stop_effects()
	print("PASS: menu startup/choices, character pose, submenus, internal practice setup, offline arena selection, return navigation, persistent rewardless reflection unlock rules")
	current_scene.queue_free()
	await process_frame
	await create_timer(0.12).timeout
	quit()
