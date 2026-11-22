extends SceneTree

func _initialize() -> void:
	create_timer(40).timeout.connect(func(): quit(1))
	check.call_deferred()

func check() -> void:
	var profile_before := JSON.stringify(PlayerProgress.current().data)
	var attempt_before := GameSession.current().attempt_snapshot()
	var a := CombatantState.private_practice("match-a", 0, ["whirlwind", "", ""], ["vitality_flask", "crimson_sugar"])
	var b := CombatantState.private_practice("match-a", 1, ["ash_reversal", "", ""], ["vitality_flask", "steadfast_charm"])
	assert(a != null and b != null)
	assert(CombatantState.private_practice("bad", 0, ["unknown", "", ""], ["", ""]) == null)
	assert(a.confirm_item("vitality_flask", b.attempt_nonce, 1) == ERR_ALREADY_EXISTS)
	assert(a.confirm_item("vitality_flask", a.attempt_nonce, 1) == OK)
	assert(a.confirm_item("vitality_flask", a.attempt_nonce, 1) == ERR_ALREADY_EXISTS)
	assert(a.available_item("vitality_flask") == 1 and b.available_item("vitality_flask") == 2)
	assert(a.activate_item("steadfast_charm") == ERR_INVALID_PARAMETER)
	var world := Node3D.new()
	root.add_child(world)
	var fighters: Array[Fighter] = []
	for state in [a, b]:
		var fighter := Fighter.new()
		fighter.is_player = true
		fighter.combatant_state = state
		world.add_child(fighter)
		fighter.set_physics_process(false)
		fighters.append(fighter)
	var first := fighters[0]
	var second := fighters[1]
	first.opponent = second
	second.opponent = first
	second.position.z = -2
	first.hp = 500
	second.hp = 500
	assert(first.begin_use_item("vitality_flask"))
	first.clear_actions() # Interrupted casts must not consume.
	assert(a.available_item("vitality_flask") == 1)
	first.healing_left = 0
	assert(first.begin_use_item("vitality_flask"))
	first.finish_heal()
	assert(first.hp >= 680 and first.hp <= 720)
	assert(a.available_item("vitality_flask") == 0 and b.available_item("vitality_flask") == 2)
	assert(second.begin_use_item("vitality_flask"))
	second.finish_heal()
	assert(b.available_item("vitality_flask") == 1)
	first.healing_left = 0
	second.healing_left = 0
	first.focus = 100
	second.focus = 100
	assert(not first.activate_art("ash_reversal"))
	assert(first.use_art(0))
	assert(second.use_art(0))
	assert(first.art_cooldowns.has("whirlwind") and not second.art_cooldowns.has("whirlwind"))
	assert(second.art_cooldowns.has("ash_reversal"))
	assert(JSON.stringify(PlayerProgress.current().data) == profile_before)
	assert(GameSession.current().attempt_snapshot() == attempt_before)
	world.queue_free()
	await process_frame
	print("COMBATANT STATE PASS: isolated stock, receipts, casts, arts; offline state unchanged")
	quit()
