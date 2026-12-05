extends SceneTree

func _initialize() -> void:
	create_timer(45).timeout.connect(func(): print("FAIL startup timeout"); quit(1))
	check.call_deferred()

func check() -> void:
	var args := OS.get_cmdline_user_args()
	var host := args.has("--host-test")
	var dedicated := args.has("--dedicated-test")
	var stall := args.has("--stall")
	var world_test := args.has("--world-test")
	var controls_test := args.has("--controls-test")
	var results_test := args.has("--results-test")
	var deathblow_test := args.has("--deathblow-test")
	var paired_seen := false
	var marker_captured := false
	var menu_test := args.has("--menu-test")
	var auto_start_test := args.has("--auto-start-test")
	var menu: Node3D
	var lobby: LanLobby
	var loadout_requested := false
	var port := int(args[args.find("--test-port") + 1])
	var network := NetworkManager.current()
	var flow := network.match_flow
	flow.preparation_requested.connect(func(_config):
		if network.practice_world != null:
			var view := network.practice_world.get_node_or_null("PracticeView")
			if view != null: view.input_enabled = controls_test)
	var load_delay:=0
	if args.has("--load-delay-ms"):load_delay=int(args[args.find("--load-delay-ms")+1])
	var host_delay:=0
	if args.has("--host-load-delay-ms"):host_delay=int(args[args.find("--host-load-delay-ms")+1])
	var local_load_delay:=host_delay if host else load_delay
	if local_load_delay>0:
		flow.preparation_requested.disconnect(network.prepare_world)
		flow.preparation_requested.connect(func(value):
			print("SIMULATED_ANDROID_LOAD_BEGIN ",local_load_delay," host=",host)
			OS.delay_msec(local_load_delay)
			print("SIMULATED_ANDROID_LOAD_END")
			network.prepare_world(value)
			var view:=network.practice_world.get_node_or_null("PracticeView")
			if view!=null:view.input_enabled=controls_test)
	var before := JSON.stringify(PlayerProgress.current().data)
	var prepared := false
	var begun := false
	var saw_running := false
	var prepare_time := 0.0
	var match_id := ""
	if menu_test:
		menu = load(GameSession.MENU_SCENE).instantiate()
		root.add_child(menu)
		current_scene = menu
		menu.show_online_mode("practice")
		lobby = menu.menu_column.get_node("LanRoomScroll/LanRoom")
		lobby.port_input.value = port
	if host:
		if menu_test: lobby.host_button.pressed.emit()
		else: assert(network.host(port, dedicated, "127.0.0.1") == OK)
		assert(not flow.begin(), "Cannot start without two ready members")
		if auto_start_test: network.cli_server = true
		print("LISTENING")
	else:
		if menu_test:
			lobby.address.text = "127.0.0.1"
			lobby.join_button.pressed.emit()
		else: assert(network.join("127.0.0.1", port) == OK)
	while true:
		await process_frame
		if deathblow_test and saw_running and network.state == "running":
			var world := network.practice_world
			for actor in world.fighters.values():
				if actor.combat_locked: paired_seen = true
			var own := network.multiplayer.get_unique_id()
			var opportunity := false
			for id in world.fighters:
				if network.members[id].slot == 0 and world.fighters[id].stagger_left > 0: opportunity = true
			if opportunity and network.members.has(own) and network.members[own].slot == 1:
				if DisplayServer.get_name() != "headless" and not marker_captured:
					await physics_frame
					await RenderingServer.frame_post_draw
					var view: NetworkPracticeView = world.get_node("PracticeView")
					assert(view.deathblow_marker.visible and view.deathblow_marker.actionable)
					root.get_texture().get_image().save_png("user://network_marker_review.png")
					marker_captured = true
					view._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
					view.driver.sequence = 1 # Scripted movement already used sequence 1.
					touch_control(view.deathblow_marker, true)
					touch_control(view.deathblow_marker, false)
					await process_frame
					var execution_edges := view.driver.edges.filter(func(edge): return edge.name == "deathblow")
					assert(execution_edges.size() == 1, "Marker click must enqueue one deathblow, preserving pending releases")
					view.input_enabled = true
				if DisplayServer.get_name() != "headless": continue
				network.submit_match_input({"match": match_id, "epoch": network.epoch, "seq": 2,
					"move": Vector2.ZERO, "attack": false, "guard": false,
					"actions": [{"name": "deathblow", "value": null}]})
		if begun and not saw_running and (load_delay>0 or host_delay>0) and (network.state=="idle" or (network.state=="lobby" and flow.config.is_empty())):
			print("FAIL startup during slow model load: ",network.status)
			quit(1);return
		if network.state == "lobby" and not begun:
			if menu_test and network.members.has(network.multiplayer.get_unique_id()):
				if not loadout_requested:
					var equipment := ["flowing_edge", "ash_reversal", "piercing_gale", "crimson_sugar", "blood_oath_sugar"]
					for slot in range(5):
						var picker := lobby.loadout_controls[slot]
						for index in range(picker.item_count):
							if picker.get_item_metadata(index) == equipment[slot]: picker.select(index)
					lobby.loadout_controls[0].item_selected.emit(lobby.loadout_controls[0].selected)
					loadout_requested = true
				if network.members[network.multiplayer.get_unique_id()].arts[0] != "flowing_edge": continue
			network.set_ready(true)
			if host and network.all_ready() and not auto_start_test:
				if menu_test:
					assert(not lobby.start_button.disabled)
					lobby.start_button.pressed.emit()
					assert(network.state == "loading")
				else: assert(flow.begin(0, world_test))
				begun = true
		if network.state in ["loading", "countdown", "running"]:
			begun = true
			if not prepared:
				prepared = true
				prepare_time = network.now()
				match_id = flow.config.id
				var loaded_before := flow.loaded.duplicate()
				flow.scene_ready("stale-match")
				assert(flow.loaded == loaded_before)
				if dedicated: assert(not flow.config.participants.has(1))
				if host and stall: flow.deadline = network.now() + 0.8
			if not stall and not world_test and network.now() - prepare_time > (0.4 if host else 0.2):
				flow.scene_ready(match_id)
				flow.scene_ready(match_id) # Duplicate readiness is harmless.
		if network.state == "running" and not saw_running:
			if controls_test:
				await exercise_controls(network)
			elif world_test:
				var world := network.practice_world
				assert(world != null)
				if menu_test:
					for fighter in world.fighters.values():
						assert(fighter.combatant_state.art_slots == ["flowing_edge", "ash_reversal", "piercing_gale"])
						assert(fighter.combatant_state.item_slots == ["crimson_sugar", "blood_oath_sugar"])
				var own := network.multiplayer.get_unique_id()
				if network.members.has(own):
					network.submit_match_input({"match": match_id, "epoch": network.epoch,
						"seq": 1, "move": Vector2(1, 0), "attack": false, "guard": false, "actions": []})
				var current_tick: int = world.authority.tick if host else world.last_tick
				if current_tick < 24: continue
				var all_moved := true
				for actor in world.fighters.values():
					if actor.position.x <= 0.5: all_moved = false
				if not all_moved and current_tick < 180: continue
				for id in world.fighters:
					assert(world.fighters[id].position.x > 0.5, "Movement id=%s position=%s tick=%s ack=%s" % [id, world.fighters[id].position, current_tick, world.authority.participants[id].ack if host else world.acknowledgments.get(id)])
					if not host:
						assert(world.fighters[id].journal.tick == 0, "Replicas must not simulate")
						assert(world.acknowledgments[id] == 1)
						assert(world.presentation_roots.has(id))
						assert(world.authoritative_poses[id].position == world.fighters[id].position)
						assert(not world.motion_buffer.frames.is_empty())
						assert(world.displayed_position(id).is_finite())
			saw_running = true
			assert(not stall)
			assert(network.now() - prepare_time >= 1.0)
			print("STARTED ", match_id)
			if world_test and DisplayServer.get_name() != "headless" and not host:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://network_practice_review.png")
			if host:
				await create_timer(1.0 if controls_test else 0.4).timeout
				if results_test:
					for id in network.practice_world.fighters:
						var actor: Fighter = network.practice_world.fighters[id]
						if deathblow_test:
							actor.position = Vector3(0, 0.05, 0 if network.members[id].slot == 0 else 2)
							actor.move_axis = Vector2.ZERO
							if network.members[id].slot == 0:
								actor.hp = 100
								actor.hearts = 1
								actor.begin_stagger()
						elif network.members[id].slot == 0: actor.hearts = 0
				else: flow.abort("Test finished")
		if results_test and network.state == "finished":
			if deathblow_test: assert(paired_seen, "Paired execution locks must replicate before result")
			var world := network.practice_world
			assert(not world.result.is_empty())
			if DisplayServer.get_name() != "headless":
				var result_view = world.get_node_or_null("PracticeView")
				assert(result_view != null)
				if not result_view.battle_results.visible: result_view.show_battle_result()
				assert(result_view.battle_results.snapshot.title in ["VICTORY","DEFEATED","DRAW"])
				assert(result_view.battle_results.snapshot.stats.size() == 1)
				assert(result_view.battle_results.snapshot.get("rewards",[]).is_empty())
				assert(not result_view.input_enabled)
				if OS.has_environment("MB_TEST_SCREENSHOTS"):
					await create_timer(1.0).timeout
					await process_frame; await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(OS.get_environment("MB_TEST_SCREENSHOTS")+"/pvp-"+("defeat" if host else "victory")+".png")
			for presentation in world.presentation_roots.values():
				assert(presentation.position == Vector3.ZERO, "Final state clears interpolation offsets")
			assert(world.motion_buffer.frames.is_empty())
			if deathblow_test:
				assert(world.confirmed_impacts == 1)
				var victim_id := 0
				for id in world.fighters:
					if network.members[id].slot == 0: victim_id = int(id)
				world.apply_impact({"match": match_id, "epoch": network.epoch, "serial": world.last_impact_serial, "victim": victim_id, "point": Vector3.ZERO})
				assert(world.confirmed_impacts == 1, "Duplicate impact must not replay")
			assert(network.members[world.result.winner].slot == 1)
			for id in world.fighters:
				if network.members[id].slot == 0: assert(world.fighters[id].hearts == 0)
			var saved := world.result.duplicate()
			var duplicate := saved.duplicate()
			duplicate.winner = 0
			world.apply_result(duplicate)
			assert(world.result == saved, "Result is idempotent")
			assert(not network.submit_match_input({}), "Finished matches reject input")
			print("PASS result: authoritative winner/final state, idempotent result, input stopped")
			if host:
				var final_tick := world.authority.tick
				await create_timer(0.4).timeout
				assert(world.authority.tick == final_tick)
				flow.abort("Result checked")
			else:
				while network.state == "finished": await process_frame
		if begun and network.state == "lobby":
			assert(prepared and (saw_running or stall),"Returned to lobby before startup: "+network.status)
			assert(flow.config.is_empty() and not network.all_ready())
			if world_test: assert(network.practice_world == null)
			if menu_test:
				assert(menu.visible and menu.process_mode != Node.PROCESS_MODE_DISABLED)
				assert(lobby.is_visible_in_tree())
			assert(JSON.stringify(PlayerProgress.current().data) == before)
			# Give reliable cancellation time to reach both clients before host exit.
			if host: await create_timer(0.4).timeout
			network.leave()
			print("PASS startup: ", "timeout" if stall else "ready barrier/countdown/start/cancel")
			quit()
			return

func touch_control(control: Control, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 7
	event.position = control.get_global_rect().get_center()
	event.pressed = down
	Input.parse_input_event(event)

func wait_until(condition: Callable, description: String) -> void:
	var deadline := Time.get_ticks_msec() + 3000
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	assert(condition.call(), description)

func exercise_controls(network: NetworkManager) -> void:
	var world := network.practice_world
	if world.authority != null:
		for id in world.fighters:
			var fighter: Fighter = world.fighters[id]
			fighter.hp = 500
			fighter.focus = 100
			fighter.position = Vector3(0, 0.05, 4 if network.members[id].slot == 0 else -4)
	var view: NetworkPracticeView = world.get_node("PracticeView")
	# Multiple test windows cannot all own OS focus. Explicitly focus the input
	# adapter for injected events; no claim of physical multi-touch validation.
	view._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var actor: Fighter = world.fighters[network.multiplayer.get_unique_id()]
	var warnings_seen := {"thrust": false}
	view.peril_symbol.visibility_changed.connect(func():
		if view.peril_symbol.visible and view.peril_symbol.text == CombatRules.warning_glyph("THRUST"):
			warnings_seen.thrust = true)
	var buttons := view.find_children("*", "Control", true, false)
	var guard_button: Control = buttons.filter(func(n): return n is CombatButton and n.text == "DEFLECT")[0]
	var attack_button: Control = buttons.filter(func(n): return n is CombatButton and n.text == "ATTACK")[0]
	var jump_button: Control = buttons.filter(func(n): return n is CombatButton and n.text == "JUMP")[0]
	touch_control(guard_button, true)
	await wait_until(func(): return actor.guarding, "Touch guard must reach authority and replica")
	# Keyboard and touch holds combine; releasing one must not release the other.
	var guard_key := InputEventKey.new()
	guard_key.keycode = GamePreferences.current().key("guard")
	guard_key.pressed = true
	view._unhandled_input(guard_key)
	touch_control(guard_button, false)
	await create_timer(.15).timeout
	assert(actor.guarding)
	guard_key.pressed = false
	view._input(guard_key)
	await wait_until(func(): return not actor.guarding, "Touch release must clear authoritative guard")
	touch_control(guard_button, true)
	await wait_until(func(): return actor.guarding, "Guard must re-enter")
	view._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait_until(func(): return not actor.guarding, "Focus loss must clear server guard")
	touch_control(guard_button, false)
	view._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var serial := actor.attack_serial
	touch_control(attack_button, true)
	touch_control(attack_button, false)
	await wait_until(func(): return actor.attack_serial > serial, "Same-frame tap must execute server attack")
	await wait_until(func(): return actor.attack_left <= 0, "Attack must finish")
	touch_control(jump_button, true)
	touch_control(jump_button, false)
	await wait_until(func(): return actor.position.y > 0.2, "Jump button must move authoritative actor")
	await wait_until(func(): return actor.position.y < 0.1, "Jump must land")
	var old_heavy: int = GamePreferences.current().data.bindings.heavy
	GamePreferences.current().data.bindings.heavy = KEY_B
	var heavy_key := InputEventKey.new()
	heavy_key.keycode = KEY_B
	heavy_key.pressed = true
	var heavy_serial := actor.attack_serial
	view._unhandled_input(heavy_key)
	await wait_until(func(): return actor.attack_serial > heavy_serial and actor.attack_kind == "heavy", "Remapped heavy key must reach authority")
	await wait_until(func(): return actor.attack_left <= 0 and actor.reaction_left <= 0, "Remapped heavy must recover")
	GamePreferences.current().data.bindings.heavy = old_heavy
	var thrust_serial := actor.attack_serial
	touch_control(attack_button, true)
	await wait_until(func(): return actor.attack_serial > thrust_serial and actor.attack_kind == "thrust", "Held button must begin thrust")
	await wait_until(func(): return warnings_seen.thrust, "Opponent held thrust must show kanji")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://network_thrust_review.png")
	touch_control(attack_button, false)
	await wait_until(func(): return actor.attack_left <= 0 and actor.reaction_left <= 0 and actor.special_hit_left <= 0, "Thrust must recover")
	await create_timer(0.5).timeout
	# The other peer's lunging thrust may arrive after our own recovery. Item
	# inputs during that real hit lock are correctly rejected, not a transport bug.
	await wait_until(func(): return actor.journal.can_act(actor) and actor.opponent.attack_left <= 0 and not actor.opponent.light_held, "Both thrusts must recover before the item phase")
	touch_control(view.item_buttons[0], true)
	touch_control(view.item_buttons[0], false)
	await wait_until(func(): return actor.combatant_state.available_item("vitality_flask") == 1, "Touch item must consume one temporary allowance")
	await wait_until(func(): return actor.opponent.combatant_state.available_item("vitality_flask") == 1, "Both peers finish healing before testing interrupting combat arts")
	touch_control(view.art_buttons[0], true)
	touch_control(view.art_buttons[0], false)
	await wait_until(func(): return actor.art_cooldowns.get("whirlwind", 0) > 0, "Touch art must replicate cooldown")
	view.toggle_menu()
	assert(view.practice_menu.visible and not attack_button.visible)
	assert(not paused and network.state == "running", "Practice menu must not pause the duel")
	await wait_until(func(): return not actor.guarding and not actor.light_held, "Menu releases combat inputs")
	view.toggle_menu()
	assert(attack_button.visible)
	var expected := ControlLayout.position_for("attack", root.get_visible_rect().size, GamePreferences.current().data.button_layout, ControlLayout.safe_rect(root))
	assert(attack_button.position.is_equal_approx(expected), "Practice shares saved button mapping")
	if world.authority == null:
		assert(actor.network_replica and actor.replicated_grounded)
	if world.authority == null: assert(actor.journal.tick == 0)
	print("PASS controls: guard, tap, jump, enemy thrust kanji, temporary item and art cooldown through ENet")
