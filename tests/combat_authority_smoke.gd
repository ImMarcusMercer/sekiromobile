extends SceneTree

func _initialize() -> void:
	create_timer(35).timeout.connect(func(): quit(1))
	check.call_deferred()

func frame(sequence: int, movement := Vector2.ZERO, attack := false, guard := false) -> Dictionary:
	return {"match": "test-match", "epoch": "test-room", "seq": sequence,
		"move": movement, "attack": attack, "guard": guard, "actions": []}

func check() -> void:
	var before := JSON.stringify(PlayerProgress.current().data)
	var session_before := GameSession.current().attempt_snapshot()
	var world := Node3D.new()
	root.add_child(world)
	var floor_body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40, 1, 40)
	collider.shape = box
	floor_body.add_child(collider)
	floor_body.position.y = -0.5
	world.add_child(floor_body)
	var authority := CombatAuthority.new()
	world.add_child(authority)
	authority.set_physics_process(false)
	assert(authority.configure("test-match", "test-room"))
	var fighters: Array[Fighter] = []
	for index in range(2):
		var fighter := Fighter.new()
		fighter.is_player = true
		fighter.combatant_state = CombatantState.private_practice("test-match", index,
			["whirlwind", "", ""], ["vitality_flask", "steadfast_charm"])
		world.add_child(fighter)
		fighter.position = Vector3(index * 8, 0.05, 0)
		assert(authority.register_fighter(11 + index, fighter))
		fighters.append(fighter)
	await physics_frame
	assert(fighters[0].journal.tick == 0, "Automatic fighter physics must not double-step")
	assert(not authority.accept_input(99, frame(1)))
	var invalid := frame(1)
	invalid.epoch = "old-room"
	assert(not authority.accept_input(11, invalid))
	invalid = frame(1, Vector2(NAN, 0))
	assert(not authority.accept_input(11, invalid))
	invalid = frame(1)
	invalid.actions = [{"name": "item", "value": "unowned"}]
	assert(not authority.accept_input(11, invalid))
	assert(not authority.accept_input(11, frame(99999)))
	var start := fighters[0].position
	assert(authority.accept_input(11, frame(1, Vector2(0, -1))))
	assert(authority.accept_input(12, frame(1, Vector2.ZERO, false, true)))
	assert(not authority.accept_input(11, frame(1)))
	for index in range(10):
		authority._physics_process(1.0 / 60.0)
		await physics_frame
	assert(authority.tick == 10 and fighters[0].journal.tick == 10 and fighters[1].journal.tick == 10)
	assert(fighters[0].position.distance_to(start) > 0.2)
	assert(fighters[1].guarding and not fighters[0].guarding)
	assert(fighters[1].ai_attack_step == 0)
	assert(authority.participants[11].ack == 1)
	for index in range(35):
		authority._physics_process(1.0 / 60.0)
		await physics_frame
	assert(fighters[0].move_axis == Vector2.ZERO and not fighters[1].guarding)
	var dash := frame(2)
	dash.actions = [{"name": "dash", "value": Vector2(1, 0)}]
	assert(authority.accept_input(11, dash))
	dash.actions.clear() # Accepted frames own their copy.
	authority._physics_process(1.0 / 60.0)
	assert(fighters[0].dash_left > 0 and fighters[1].dash_left == 0)
	var commands := fighters[0].command_sequence
	assert(not authority.accept_input(11, frame(2)))
	authority._physics_process(1.0 / 60.0)
	assert(fighters[0].command_sequence == commands)
	for sequence in range(3, 7): assert(authority.accept_input(11, frame(sequence)))
	assert(not authority.accept_input(11, frame(7)), "Bound pending input queue")
	authority.stop()
	assert(not authority.accept_input(11, frame(7)))
	assert(JSON.stringify(PlayerProgress.current().data) == before)
	assert(GameSession.current().attempt_snapshot() == session_before)
	world.queue_free()
	CombatAudio.stop_effects()
	await process_frame
	await create_timer(0.12).timeout
	print("COMBAT AUTHORITY PASS: ownership, bounded input, movement, timeout, single stepping, no save mutations")
	quit()
