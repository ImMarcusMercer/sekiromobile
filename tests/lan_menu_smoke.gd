extends SceneTree

func _initialize() -> void:
	create_timer(20).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("lan_menu")
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	GamePreferences.current().data.pause_unfocused = false
	var original := PlayerProgress.current().data.duplicate(true)
	var menu = load(GameSession.MENU_SCENE).instantiate()
	root.add_child(menu)
	await process_frame
	menu.show_multiplayer()
	menu.show_online_mode("practice")
	assert(menu.page == "lan")
	var lobby := menu.find_child("LanRoom",true,false) as LanLobby
	assert(is_instance_valid(lobby))
	lobby.port_input.value = 17781
	lobby.host_button.pressed.emit()
	assert(NetworkManager.current().state == "lobby")
	assert(lobby.host_button.disabled and not lobby.ready_button.disabled)
	if DisplayServer.get_name() != "headless":
		await create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://lan_lobby_review.png")
	menu.navigate_back()
	assert(menu.page == "multiplayer" and NetworkManager.current().state == "idle")
	assert(NetworkManager.current().peer == null)
	menu.show_online_mode("classic")
	assert(menu.page == "online_classic" and NetworkManager.current().state == "idle")
	menu.show_online_mode("practice")
	assert(NetworkManager.current().host(17781, false, "127.0.0.1") == OK)
	menu.queue_free()
	await process_frame
	await process_frame
	assert(NetworkManager.current().state == "idle")
	assert(PlayerProgress.current().data == original)
	print("PASS LAN menu: host/join controls, navigation, transport cleanup, Classic unavailable and profile unchanged")
	quit()
