extends SceneTree

func _initialize() -> void:
	create_timer(25).timeout.connect(func(): quit(1))
	check.call_deferred()

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("online_menu_"+str(OS.get_process_id()))
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var before := JSON.stringify(PlayerProgress.current().data)
	var session := OnlineSessionController.current()
	session.config_path = "user://online_menu_test_"+str(OS.get_process_id())+".cfg"
	session.backend.clear_session()
	session.backend.endpoint = ""
	var menu = load(GameSession.MENU_SCENE).instantiate()
	root.add_child(menu)
	current_scene = menu
	menu.show_multiplayer()
	var entry: Button
	for button in menu.menu_column.find_children("*","Button",true,false):
		if str(button.get_meta("nav_key",button.text)) == "Private Online": entry = button
	assert(entry != null)
	entry.pressed.emit()
	assert(menu.page == "online_private")
	var lobby := menu.find_child("OnlineRoom",true,false) as OnlineLobby
	assert(lobby.login_button.disabled and lobby.connection_form.visible)
	lobby.endpoint.text = "http://example.com"
	lobby.save_connection.pressed.emit()
	assert(session.backend.endpoint.is_empty())
	lobby.endpoint.text = "https://example.invalid"
	lobby.client_key.text = "public-test-key"
	lobby.save_connection.pressed.emit()
	assert(not lobby.connection_form.visible and not lobby.login_button.disabled)
	assert(FileAccess.get_file_as_string(session.config_path).contains("https://example.invalid"))
	lobby.register_mode.button_pressed = true
	assert(lobby.confirmation.visible and lobby.username.visible)
	lobby.email.text = "example@example.invalid"
	lobby.password.text = "never-persist-this-password"
	lobby.confirmation.text = "mismatch"
	lobby.login_button.pressed.emit()
	assert(not session.busy and session.notice == "Passwords do not match.")
	assert(not FileAccess.get_file_as_string(session.config_path).contains("never-persist"))
	lobby.register_mode.button_pressed = false
	assert(not lobby.confirmation.visible and not lobby.username.visible)
	var index := lobby.login_button.get_index()
	for step in range(5): lobby.refresh()
	assert(lobby.login_button.get_index() == index,"Polling must not reorder focused form controls")
	if DisplayServer.get_name() != "headless":
		lobby.password.text = ""
		lobby.confirmation.text = ""
		await create_timer(.3).timeout
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute("res://builds/validation/online-batch3")
		root.get_texture().get_image().save_png("res://builds/validation/online-batch3/sign-in.png")
	menu.navigate_back()
	while session.closing: await process_frame
	assert(menu.page == "multiplayer" and NetworkManager.current().peer == null)
	assert(lobby.password.text.is_empty() and lobby.confirmation.text.is_empty())
	menu.show_online_mode("classic")
	assert(menu.page == "online_classic")
	assert(before == JSON.stringify(PlayerProgress.current().data))
	menu.queue_free()
	await process_frame
	await process_frame
	print("PASS online menu: Private Online route, HTTPS configuration, public-only saved settings, registration/mismatch validation, password cleanup, Back and unchanged campaign/Classic gating")
	quit()
