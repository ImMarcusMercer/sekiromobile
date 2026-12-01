extends SceneTree

func _initialize() -> void:
	var seconds := float(OS.get_environment("MB_TEST_TIMEOUT")) if OS.has_environment("MB_TEST_TIMEOUT") else 35.0
	create_timer(seconds).timeout.connect(func(): quit(1))
	check.call_deferred()

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("online_admission_" + str(OS.get_process_id()))
	root.get_node("CombatSound").effects_enabled = false
	var network := NetworkManager.current()
	network.changed.connect(func(): print("ONLINE_TEST_STATE ",network.state," ",network.status))
	if OS.get_cmdline_user_args().has("--server"):
		var saw_running := false
		var saw_controls := false
		var starts := {}
		while true:
			await physics_frame
			if network.state == "running":
				assert(network.transport_protected)
				saw_running = true
				assert(not network.online_match_id.is_empty() and network.practice_world.config.id == network.online_match_id)
				assert(network.members.size() == 2)
				var accounts := []
				var slots := []
				for id in network.members:
					accounts.append(network.members[id].account_id)
					slots.append(network.members[id].slot)
					var actor: Fighter = network.practice_world.fighters[id]
					if not starts.has(id): starts[id] = actor.position
				assert(accounts[0] != accounts[1] and slots[0] != slots[1])
				if network.practice_world.authority.tick >= 45:
					var both_controlled := true
					for id in network.members:
						var entry: Dictionary = network.practice_world.authority.participants[id]
						both_controlled = both_controlled and entry.stream and entry.event_ack >= 1 and network.practice_world.fighters[id].guarding and network.practice_world.fighters[id].position.distance_to(starts[id]) > .1
					saw_controls = saw_controls or both_controlled
			if saw_running and network.state == "lobby" and network.members.is_empty() and not network.online_service.recycling:
				assert(saw_controls)
				assert(await network.online_service.drain())
				print("PASS ONLINE SERVER: authenticated accounts/slots, allocated match ID, server-owned streamed guard/movement, disconnect cancellation and room recycling")
				quit()
				return
	var host_ip := OS.get_environment("MB_SERVER_PUBLIC_IPV4")
	var port := int(OS.get_environment("MB_TEST_GAME_PORT"))
	if OS.get_cmdline_user_args().has("--reject-no-ticket"):
		var protection := {"transport":OnlineTransport.VERSION,"tls_name":OS.get_environment("MB_DTLS_NAME"),
			"tls_certificate":FileAccess.get_file_as_string(OS.get_environment("MB_DTLS_CERT_PATH"))}
		assert(network.join(host_ip,port,protection) == OK)
		while network.state != "idle": await process_frame
		assert(network.status.contains("admission ticket"))
		print("PASS ONLINE UNAUTHORIZED: compatible direct-IP client rejected before fighter admission")
		quit()
		return
	var backend := OnlineBackendClient.new()
	root.add_child(backend)
	assert(backend.configure(OS.get_environment("MB_BACKEND_URL"),"mortal-blade-dev-client",true))
	assert((await backend.authenticate_email(OS.get_environment("MB_TEST_EMAIL"),OS.get_environment("MB_TEST_PASSWORD"))).ok)
	var account := await backend.get_account()
	assert(account.ok)
	var bundle := await backend.private_join_ticket(OS.get_environment("MB_TEST_ROOM_CODE"))
	assert(bundle.ok)
	var expected_match: String = bundle.data.match
	assert(network.join_authorized(bundle.data) == OK)
	assert(network.transport_protected)
	bundle.clear()
	var driver := NetworkInputStream.new()
	var sent_guard := false
	var validated := false
	while true:
		await physics_frame
		if network.state == "idle":
			assert(validated,"Online client disconnected before validation: "+network.status)
			print("PASS ONLINE CLIENT: admitted account/slot, allocated match, streamed guard/movement snapshots, no replica simulation and opponent-disconnect cleanup")
			backend.queue_free()
			await process_frame
			quit()
			return
		var own := network.multiplayer.get_unique_id()
		if network.state == "lobby" and network.members.size() == 2:
			assert(network.members[own].account_id == account.data.user.id)
			if not network.members[own].ready: network.set_ready(true)
		if network.state != "running": continue
		var world := network.practice_world
		assert(world.config.id == expected_match)
		if not sent_guard:
			driver.held("guard",true)
			sent_guard = true
		driver.movement = Vector2(.5,0)
		network.submit_match_input(driver.next_packet(world.config.id,world.config.epoch,int(world.event_acknowledgments.get(own,0))))
		if world.last_tick >= 65:
			assert(world.fighters[own].guarding and world.fighters[own].journal.tick == 0)
			assert(world.event_acknowledgments.get(own,0) >= 1)
			validated = true
		if validated and network.members[own].slot == 0 and world.last_tick >= 90:
			print("PASS ONLINE CLIENT: account RPC, ticket/challenge admission, owned slot, authoritative guard/movement snapshots, no replica simulation and deliberate disconnect")
			network.leave()
			backend.queue_free()
			await process_frame
			quit()
			return
