extends SceneTree

func _initialize() -> void:
	create_timer(65).timeout.connect(func(): quit(1))
	check.call_deferred()

func idle(session: OnlineSessionController) -> void:
	while session.busy or session.closing: await process_frame
	await process_frame

func capture(name_: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	var directory := OS.get_environment("MB_TEST_SCREENSHOTS")
	DirAccess.make_dir_recursive_absolute(directory)
	root.get_texture().get_image().save_png(directory+"/"+name_+".png")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("online_ui_live_"+str(OS.get_process_id()))
	root.size = Vector2i(1280,720)
	root.content_scale_size = root.size
	var before := JSON.stringify(PlayerProgress.current().data)
	var session := OnlineSessionController.current()
	session.config_path = "user://online_ui_live_"+str(OS.get_process_id())+".cfg"
	session.backend.clear_session()
	session.backend.endpoint = ""
	var menu = load(GameSession.MENU_SCENE).instantiate()
	root.add_child(menu)
	current_scene = menu
	menu.show_multiplayer()
	for button in menu.menu_column.find_children("*","Button",true,false):
		if str(button.get_meta("nav_key",button.text)) == "Private Online": button.pressed.emit(); break
	var lobby := menu.find_child("OnlineRoom",true,false) as OnlineLobby
	lobby.endpoint.text = OS.get_environment("MB_BACKEND_URL")
	lobby.client_key.text = "mortal-blade-dev-client"
	lobby.region.text = "local"
	lobby.local_test.button_pressed = true
	lobby.save_connection.pressed.emit()
	assert(not lobby.login_button.disabled)
	lobby.register_mode.button_pressed = true
	lobby.email.text = OS.get_environment("MB_TEST_EMAIL")
	lobby.password.text = OS.get_environment("MB_TEST_PASSWORD")
	lobby.confirmation.text = lobby.password.text
	lobby.username.text = OS.get_environment("MB_TEST_USERNAME")
	lobby.login_button.pressed.emit()
	assert(lobby.password.text.is_empty() and lobby.confirmation.text.is_empty())
	await idle(session)
	assert(not session.account.is_empty(),session.notice)
	var owner := OS.get_environment("MB_TEST_OWNER") == "1"
	if owner:
		# Test fixture credits only. Purchase through the actual Store, then return
		# to the signed-in online menu without changing account or gameplay state.
		var funded := PlayerProgress.current().data.duplicate(true)
		funded.credits = StoreCatalog.CHARACTERS.samurai.price
		assert(PlayerProgress.current().commit(funded) == OK)
		menu.show_store("characters")
		for button in menu.find_children("*","Button",true,false):
			if button.get_meta("store_id","") == "samurai": button.pressed.emit(); break
		for button in menu.find_children("*","Button",true,false):
			if button.text == "Purchase Character": button.pressed.emit(); break
		menu.character_purchase.confirmed.emit()
		menu.character_purchase.hide()
		assert(PlayerProgress.current().selected_character() == "samurai")
		menu.show_multiplayer()
		menu.show_private_online()
		lobby = menu.find_child("OnlineRoom",true,false)
		# Cosmetic fixture purchase is the only intended profile change here.
		before = JSON.stringify(PlayerProgress.current().data)
	var exchange := OS.get_environment("MB_TEST_ROOM_EXCHANGE")
	if owner:
		lobby.create_button.pressed.emit()
		await idle(session)
		assert(not session.room.is_empty(),session.notice)
		var file := FileAccess.open(exchange,FileAccess.WRITE)
		file.store_string(session.room.code)
		file.close()
		await capture("online-room-owner")
	else:
		while not FileAccess.file_exists(exchange): await process_frame
		lobby.join_code.text = FileAccess.get_file_as_string(exchange).to_upper()
		lobby.join_button.pressed.emit()
		await idle(session)
		assert(session.room.get("users",[]).size() == 2,session.notice)
	var selected := false
	var validated := false
	var screenshot := false
	var checked_focus_release := false
	var network := NetworkManager.current()
	while true:
		await physics_frame
		if owner and not session.busy and not session.closing and session.room.get("users",[]).size() == 2 and session.room.get("status","") == "waiting":
			assert(not lobby.start_button.disabled)
			lobby.start_button.pressed.emit()
		if session.linked and network.state == "lobby":
			if not selected:
				var picker := lobby.loadout_controls[0]
				for index in range(picker.item_count):
					if picker.get_item_metadata(index) == "piercing_gale": picker.select(index); break
				picker.item_selected.emit(picker.selected)
				selected = true
			var own: Dictionary = network.members.get(network.multiplayer.get_unique_id(),{})
			if own.get("arts",[]).size() == 3 and own.arts[0] == "piercing_gale" and not own.get("ready",false) and not lobby.ready_button.disabled:
				lobby.ready_button.pressed.emit()
		if network.state == "running":
			var world := network.practice_world
			assert(network.transport_protected)
			for id in world.fighters:
				var expected := "samurai" if network.members[id].slot == 0 else "original"
				assert(world.fighters[id].base_character_model == expected,"Each peer must render the advertised appearance, independent of its local profile")
			var view: NetworkPracticeView = world.get_node("PracticeView")
			assert(not menu.visible and menu.process_mode == Node.PROCESS_MODE_DISABLED)
			if not checked_focus_release:
				var guard_button := view.hud.get_node("DEFLECT") as CombatButton
				guard_button.set_held(true)
				view._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				assert(not guard_button.held and guard_button.pointer == -1 and view.held_sources.guard.is_empty())
				checked_focus_release = true
			view._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			view.joystick.value = Vector2(.5,0)
			(view.hud.get_node("DEFLECT") as CombatButton).set_held(true)
			var own := network.multiplayer.get_unique_id()
			assert(world.fighters[own].combatant_state.art_slots[0] == "piercing_gale")
			if world.last_tick >= 65 and world.fighters[own].guarding and world.event_acknowledgments.get(own,0) > 0:
				validated = true
				var proof := FileAccess.open(OS.get_environment("MB_TEST_ROOM_EXCHANGE")+(".owner-controls" if owner else ".guest-controls"),FileAccess.WRITE)
				proof.store_string("verified")
				proof.close()
				if not screenshot:
					screenshot = true
					await capture("online-combat-"+("owner" if owner else "guest"))
			if owner and validated and world.last_tick >= 100 and FileAccess.file_exists(OS.get_environment("MB_TEST_ROOM_EXCHANGE")+".guest-controls"):
				view.toggle_menu()
				for button in view.practice_menu.find_children("*","Button",true,false):
					if button.text == "Leave practice": button.pressed.emit(); break
		if validated and network.state == "idle" and not session.closing and session.room.is_empty(): break
	await idle(session)
	await process_frame
	assert(menu.visible and menu.process_mode != Node.PROCESS_MODE_DISABLED)
	assert(menu.page == "online_private" and lobby.room_form.visible and not session.account.is_empty())
	assert(network.peer == null and network.practice_world == null)
	await capture("online-return-"+("owner" if owner else "guest"))
	lobby.logout_button.pressed.emit()
	await idle(session)
	assert(session.account.is_empty() and session.backend.token.is_empty())
	var saved := FileAccess.get_file_as_string(session.config_path)
	assert(not saved.contains(OS.get_environment("MB_TEST_PASSWORD")) and not saved.contains(OS.get_environment("MB_TEST_EMAIL")))
	assert(before == JSON.stringify(PlayerProgress.current().data))
	menu.navigate_back()
	assert(menu.page == "multiplayer")
	menu.queue_free()
	await process_frame
	await process_frame
	print("PASS ONLINE MENU: actual sign-up/configuration/room widgets, owner invitation and guest join, polling/allocation/ticket connection, loadout/Ready, live controls, menu restore, leave/logout, public-only settings and unchanged offline save")
	quit()
