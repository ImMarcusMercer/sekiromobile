extends SceneTree

func _initialize() -> void:
	create_timer(30).timeout.connect(func(): quit(1))
	check.call_deferred()

func check() -> void:
	var before := JSON.stringify(PlayerProgress.current().data)
	var world := Node3D.new()
	root.add_child(world)
	var authority := CombatAuthority.new()
	world.add_child(authority)
	authority.set_physics_process(false)
	authority.configure("execution-test", "room")
	var actors: Array[Fighter] = []
	for index in range(2):
		var actor := Fighter.new()
		actor.is_player = true
		actor.combatant_state = CombatantState.private_practice("execution-test", index, ["", "", ""], ["vitality_flask", "steadfast_charm"])
		world.add_child(actor)
		authority.register_fighter(index + 1, actor)
		actors.append(actor)
	var attacker := actors[0]
	var victim := actors[1]
	victim.position.z = -2
	assert(not authority.try_execution(attacker))
	victim.begin_stagger()
	assert(victim.stagger_left == 3.0)
	victim.stagger_left = 0
	assert(not authority.try_execution(attacker), "Expired window rejects activation")
	victim.begin_stagger()
	victim.position.z = -5
	assert(not authority.try_execution(attacker))
	victim.position.z = -2
	assert(authority.try_execution(attacker))
	assert(not authority.try_execution(attacker))
	assert(victim.hp == 1000 and victim.hearts == 3)
	authority.advance_execution(0.89)
	assert(victim.hp == 1000)
	authority.advance_execution(0.02)
	assert(victim.hp == 650 and victim.hearts == 3)
	authority.advance_execution(0.1)
	assert(victim.hp == 650, "Impact must apply once")
	authority.advance_execution(1.5)
	assert(authority.execution.is_empty() and not victim.combat_locked and victim.posture == 0)
	assert(victim.hp == 650 and victim.hearts == 3)
	for final_heart in [false, true]:
		attacker.position = Vector3.ZERO
		victim.position = Vector3(0, 0, -2)
		victim.hp = 100
		victim.hearts = 1 if final_heart else 3
		victim.begin_stagger()
		assert(authority.try_execution(attacker))
		authority.advance_execution(1.0)
		assert(victim.hp == 0 and victim.hearts == (0 if final_heart else 2))
		authority.advance_execution(1.5)
		assert(victim.combat_locked == final_heart)
		assert(victim.hp == (0 if final_heart else 1000))
	victim.combat_locked = false
	victim.hearts = 3
	victim.hp = 1000
	victim.posture = victim.max_posture
	victim.stagger_left = 0.01
	victim.simulate_step(0.02)
	assert(victim.stagger_left == 0 and victim.posture == victim.max_posture * 0.75)
	assert(JSON.stringify(PlayerProgress.current().data) == before)
	authority.stop()
	world.queue_free()
	CombatAudio.stop_effects()
	await process_frame
	await create_timer(0.15).timeout
	print("PASS network deathblow: range/window, paired locks, timed single damage, heart/reset/final elimination, no rewards")
	quit()
