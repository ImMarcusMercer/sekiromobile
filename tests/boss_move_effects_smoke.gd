extends SceneTree

func _initialize() -> void:
	create_timer(45).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("effects")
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
	actor.position = Vector3(0,0.1,0)
	target.position = Vector3(0,0.1,-2.5)
	target.max_posture = 100000
	var effects := BossMoveEffects.new()
	effects.actor = actor
	actor.add_child(effects)
	effects.set_physics_process(false)
	await physics_frame
	effects.begin({"effect":"patches", "tell":1.0})
	assert(effects.entries.size() == 1)
	var hp := target.hp
	effects._physics_process(0.99)
	assert(target.hp == hp, "No damage before visible tell completes")
	effects._physics_process(0.02)
	assert(target.hp < hp, "Marked patch resolves through fighter damage")
	hp = target.hp
	effects._physics_process(1.0)
	assert(target.hp == hp, "Each patch hits only once")
	for point in [Vector3(0,0.1,0.5), Vector3(5,0.1,0), Vector3(2.6,0.1,0)]:
		target.reset_for_practice()
		target.position = point
		effects.begin({"effect":"ring", "tell":1.4, "warning":"spin", "gaps":true})
		hp = target.hp
		effects._physics_process(1.41)
		assert(target.hp == hp, "Ring center, outer space and escape gap must be safe")
	target.reset_for_practice()
	target.position = Vector3(0,0.1,-2.6)
	effects.begin({"effect":"ring", "tell":1.4, "warning":"spin", "gaps":true})
	hp = target.hp
	effects._physics_process(1.41)
	assert(target.hp < hp, "Ring active arc must resolve damage")
	target.reset_for_practice()
	target.position = Vector3(0,0.1,-2.5)
	target.guarding = true
	target.deflect_left = 1
	effects.begin({"effect":"projectiles", "tell":0.8})
	hp = target.hp
	for i in range(100): effects._physics_process(1.0/60)
	assert(target.hp == hp and target.focus > 0, "Projectile can be deflected")
	effects.begin({"effect":"lanes", "tell":1.1, "count":2, "warning":"lightning"})
	actor.combat_locked = true
	effects._physics_process(2)
	assert(effects.entries.is_empty(), "Deathblow lock removes live hazards")
	actor.combat_locked = false
	effects.begin({"effect":"patches", "tell":1.0})
	effects.set_physics_process(true)
	paused = true
	var before: float = effects.entries[0].time
	await create_timer(0.05, true).timeout
	assert(effects.entries[0].time == before)
	paused = false
	effects.clear()
	scene.encounter["boss"] = "warden"
	actor.hearts = 1
	scene.encounter_mechanics._process(0)
	assert(actor.phase_transition_left > 0 and not actor.journal.can_act(actor))
	hp = actor.hp
	actor.receive_attack({"hp":100.0,"posture":100.0},"light",target)
	assert(actor.hp == hp, "Transition is non-combat")
	actor._physics_process(2)
	assert(actor.phase_transition_left == 0 and actor.journal.can_act(actor))
	print("PASS boss effects: tells, single hits, ring escape gaps, projectile deflect, execution cleanup and pause")
	await check_oath_effects(actor,target,effects)
	scene.queue_free()
	await process_frame
	quit()

func check_oath_effects(actor: Fighter, target: Fighter, effects: BossMoveEffects) -> void:
	actor.clear_actions()
	actor.phase_transition_left = 0
	actor.ai_style = "oath"
	actor.position = Vector3(0,.1,0)
	target.reset_for_practice()
	target.position = Vector3(0,.1,-4)
	target.max_hp = 100000
	target.hp = target.max_hp
	target.max_posture = 100000
	target.guarding = true
	target.deflect_left = 10
	for dt in [1.0/30,1.0/60]:
		actor.journal.events.clear()
		var volley: Dictionary = BossMoveCatalog.MOVES.oath_fivefold_gale.steps[0]
		effects.begin(volley)
		var hp := target.hp
		for frame in range(ceili(3.0/dt)): effects._physics_process(dt)
		var shots := actor.journal.events.filter(func(e):return e.action=="projectile_spawn")
		assert(shots.size()==5,"Fivefold Gale has exactly five independent projectile spawns")
		var seen := {}
		for event in shots:
			assert(not seen.has(event.data.shot))
			seen[event.data.shot] = true
			assert(absf(event.data.at-(.82+int(event.data.shot)*.17)) < dt*1.1)
		assert(target.hp==hp,"Each individually timed pellet supports the existing deflect")
		assert(effects.entries.is_empty())
	target.guarding = false
	target.deflect_left = 0
	for impact in [1.80,1.85]:
		target.position = Vector3(0,.1,-4)
		effects.begin({"at":0.0,"effect":"lanes","tell":impact,"warning":"lightning"})
		var hp := target.hp
		effects._physics_process(impact-.01)
		assert(target.hp==hp,"Lane never damages during its visible anticipation")
		effects._physics_process(.02)
		assert(target.hp<hp)
		hp = target.hp
		effects._physics_process(1)
		assert(target.hp==hp,"Exactly one lightning-lane contact")
		effects.begin({"at":0.0,"effect":"lanes","tell":impact,"warning":"lightning"})
		target.position.x = 3
		hp = target.hp
		effects._physics_process(impact+.01)
		assert(target.hp==hp,"Leaving the marked lane avoids lightning")
	effects.begin({"at":0.0,"effect":"lanes","tell":1.8,"warning":"lightning"})
	actor.phase_transition_left = 1.75
	effects._physics_process(2)
	assert(effects.entries.is_empty(),"Outgoing damage cannot cross an active phase transition")
	actor.phase_transition_left = 0
	print("PASS oath effects: five staggered unique shots at 30/60 Hz, projectile deflection, 1.8/1.85s lane tells, single hits, lane escape and transition cleanup")
