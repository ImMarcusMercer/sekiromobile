extends SceneTree

func _initialize() -> void:
	create_timer(45).timeout.connect(func(): quit(1))
	check.call_deferred()

func settle(session: OnlineSessionController) -> void:
	while session.busy or session.closing: await process_frame
	await process_frame

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("online_ui_cancel_"+str(OS.get_process_id()))
	var before := JSON.stringify(PlayerProgress.current().data)
	var session := OnlineSessionController.current()
	session.config_path = "user://online_ui_cancel_"+str(OS.get_process_id())+".cfg"
	var menu = load(GameSession.MENU_SCENE).instantiate()
	root.add_child(menu)
	current_scene = menu
	menu.show_multiplayer()
	menu.show_private_online()
	var lobby := menu.find_child("OnlineRoom",true,false) as OnlineLobby
	lobby.endpoint.text = OS.get_environment("MB_BACKEND_URL")
	lobby.client_key.text = "mortal-blade-dev-client"
	lobby.region.text = "local"
	lobby.local_test.button_pressed = true
	lobby.save_connection.pressed.emit()
	lobby.email.text = OS.get_environment("MB_TEST_EMAIL")
	lobby.password.text = OS.get_environment("MB_TEST_PASSWORD")
	lobby.login_button.pressed.emit()
	assert(session.busy)
	menu.navigate_back() # HTTP sign-in is in flight.
	await settle(session)
	assert(session.account.is_empty() and session.backend.token.is_empty())
	menu.show_multiplayer()
	menu.show_private_online()
	lobby = menu.find_child("OnlineRoom",true,false)
	lobby.email.text = OS.get_environment("MB_TEST_EMAIL")
	lobby.password.text = OS.get_environment("MB_TEST_PASSWORD")
	lobby.login_button.pressed.emit()
	await settle(session)
	assert(not session.account.is_empty(),session.notice)
	lobby.create_button.pressed.emit()
	assert(session.busy)
	menu.navigate_back() # Room may commit after its widgets leave the tree.
	await settle(session)
	assert(session.room.is_empty() and not session.account.is_empty())
	var probe := await session.backend.create_private_room()
	assert(probe.ok,"Cancelled create must release the backend account lock")
	assert((await session.backend.leave_private_room(probe.data.code)).ok)
	menu.show_multiplayer()
	menu.show_private_online()
	lobby = menu.find_child("OnlineRoom",true,false)
	lobby.join_code.text = OS.get_environment("MB_TEST_INVITE_CODE")
	lobby.join_button.pressed.emit()
	assert(session.busy)
	menu.navigate_back()
	await settle(session)
	assert(session.room.is_empty() and NetworkManager.current().peer == null)
	probe = await session.backend.create_private_room()
	assert(probe.ok,"Cancelled join must release the backend account lock")
	assert((await session.backend.leave_private_room(probe.data.code)).ok)
	# Simulate losing app memory while the backend still owns a waiting room.
	probe = await session.backend.create_private_room()
	assert(probe.ok)
	session.backend.clear_session()
	session.account.clear()
	menu.show_multiplayer()
	menu.show_private_online()
	lobby = menu.find_child("OnlineRoom",true,false)
	lobby.email.text = OS.get_environment("MB_TEST_EMAIL")
	lobby.password.text = OS.get_environment("MB_TEST_PASSWORD")
	lobby.login_button.pressed.emit()
	await settle(session)
	assert(session.room.get("code","") == probe.data.code and not session.previous_allocation)
	lobby.leave_button.pressed.emit()
	await settle(session)
	assert(session.room.is_empty() and (await session.backend.current_private_room()).data.room == null)
	# Parent reserves a real backend allocation while this client has no local
	# room. Restoring it must expose Leave without trying a transport reconnect.
	var exchange := OS.get_environment("MB_TEST_RESTORE_EXCHANGE")
	var file := FileAccess.open(exchange,FileAccess.WRITE)
	file.store_string("ready")
	file.close()
	var allocated := ""
	while allocated.length() != 12:
		await process_frame
		allocated = FileAccess.get_file_as_string(exchange)
	session.backend.clear_session()
	session.account.clear()
	menu.show_multiplayer()
	menu.show_private_online()
	lobby = menu.find_child("OnlineRoom",true,false)
	lobby.email.text = OS.get_environment("MB_TEST_EMAIL")
	lobby.password.text = OS.get_environment("MB_TEST_PASSWORD")
	lobby.login_button.pressed.emit()
	await settle(session)
	assert(session.room.get("code","") == allocated and session.previous_allocation)
	assert(NetworkManager.current().peer == null and lobby.start_button.disabled and lobby.leave_button.visible)
	lobby.leave_button.pressed.emit()
	await settle(session)
	assert(session.room.is_empty())
	lobby.logout_button.pressed.emit()
	await settle(session)
	assert(session.account.is_empty() and session.backend.token.is_empty())
	assert(before == JSON.stringify(PlayerProgress.current().data))
	menu.queue_free()
	await process_frame
	await process_frame
	print("PASS ONLINE CANCEL: Back during real login/create/join, late responses cannot resurrect login/room, backend account locks released, waiting-room restore, old allocation can be left without reconnect, callbacks safe after widget removal, logout and offline-save isolation")
	quit()
