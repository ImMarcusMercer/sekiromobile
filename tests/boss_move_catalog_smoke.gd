extends SceneTree

func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("catalog")
	GameSession.current().mode = "test"
	root.get_node("CombatSound").effects_enabled = false
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.encounter_mechanics.set_process(false)
	var actor: Fighter = scene.enemy
	var target: Fighter = scene.player
	actor.set_physics_process(false)
	target.set_physics_process(false)
	await physics_frame
	for id in BossMoveCatalog.MOVES:
		var move: Dictionary = BossMoveCatalog.MOVES[id]
		assert(BossMoveCatalog.valid(id), id)
		actor.reset_for_practice()
		target.reset_for_practice()
		actor.ai_style = move.style
		actor.set_meta("named_move_style", move.style)
		actor.set_meta("beast_wave", move.get("wave", 0))
		actor.hearts = 1 if move.phase == 2 else 3
		actor.hp = actor.max_hp * 0.3
		actor.set_meta("last_deflected_at", actor.journal.elapsed)
		actor.set_meta("last_successful_deflect_at", actor.journal.elapsed)
		target.healing_left = 1
		target.max_hp = 100000
		target.hp = target.max_hp
		target.max_posture = 100000
		actor.position = Vector3(0,0.1,0)
		target.position = Vector3(0,0.1,-2)
		actor.visual.rotation.y = 0
		target.visual.rotation.y = PI
		actor.ai_attack_step += 1
		actor.move_sequence.special_ticket = actor.ai_attack_step
		assert(actor.move_sequence.begin(id), id + " starts")
		var elapsed := 0.0
		while actor.move_sequence.active_id != "" and elapsed < 30:
			# Advance the authoritative timers without allowing an unrelated AI choice.
			actor.attack_left = maxf(0, actor.attack_left - 1.0/60)
			actor.attack_impact_left -= 1.0/60
			if not actor.attack_done and actor.attack_impact_left <= 0:
				actor.attack_done = true
				actor.resolve_attack()
			if is_instance_valid(actor.move_sequence.effects):
				actor.move_sequence.effects.set_physics_process(false)
				actor.move_sequence.effects._physics_process(1.0/60)
			actor.move_sequence.step(1.0/60)
			elapsed += 1.0/60
		assert(actor.move_sequence.active_id == "", id + " has bounded duration")
		actor.clear_actions()
		if is_instance_valid(actor.move_sequence.effects):
			assert(actor.move_sequence.effects.entries.is_empty())
			assert(actor.move_sequence.effects.ghosts.is_empty())
		await physics_frame
	for style in EnemyBrain.BOSSES + ["hound"]:
		actor.reset_for_practice()
		actor.ai_style = style
		actor.set_meta("named_move_style", "twins" if style == "hound" else style)
		actor.set_meta("beast_wave", 1)
		actor.hearts = 1
		var warned := 0
		var last_warning := -10
		for choice in range(100):
			var base := EnemyBrain.choose_attack(actor)
			var id := BossMoveCatalog.choose(actor,base)
			var perilous := not CombatRules.warning_type(base).is_empty()
			if id != "": assert((BossMoveCatalog.MOVES[id].category == "special") == perilous)
			if perilous:
				warned += 1
				assert(choice-last_warning >= 4, "Special branches preserve spacing")
				last_warning = choice
		assert(warned <= 20, "Named branches preserve the 20 percent budget")
	actor.reset_for_practice()
	actor.ai_style = "warden"
	actor.set_meta("named_move_style", "warden")
	actor.ai_attack_step = 5
	actor.move_sequence.special_ticket = 5
	assert(actor.move_sequence.begin("warden_gate_line_charge"))
	actor.clear_actions()
	actor.move_sequence.cooldowns.clear()
	assert(not actor.move_sequence.begin("warden_gate_line_charge"), "A special reservation cannot be replayed")
	print("PASS catalog lifecycle: ", BossMoveCatalog.MOVES.size(), " moves, valid definitions, bounded execution and cleanup")
	scene.queue_free()
	await process_frame
	quit()
