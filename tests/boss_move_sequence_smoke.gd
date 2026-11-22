extends SceneTree

func _initialize() -> void:
	create_timer(60).timeout.connect(func(): quit(1))
	call_deferred("check")

func prepare(actor: Fighter, target: Fighter, hearts: int) -> void:
	actor.reset_for_practice()
	target.reset_for_practice()
	actor.ai_style = "warden"
	actor.hearts = hearts
	actor.position = Vector3(0,0.1,0)
	target.position = Vector3(0,0.1,-2)
	actor.visual.rotation.y = 0
	target.visual.rotation.y = PI
	target.training_invulnerable = true
	target.max_posture = 10000
	target.posture = 0
	actor.move_axis = Vector2.ZERO
	actor.journal.events.clear()

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("sequence")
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
	for id in ["warden_gatebreaker", "warden_iron_circuit", "warden_last_gate_heavy"]:
		prepare(actor, target, int(BossMoveCatalog.MOVES[id].phase) + 1 if int(BossMoveCatalog.MOVES[id].phase) == 1 else 1)
		await physics_frame
		assert(BossMoveCatalog.valid(id))
		assert(actor.move_sequence.begin(id))
		var initial_hp := target.hp
		var steps: Array = BossMoveCatalog.MOVES[id].steps
		var elapsed := 0.0
		var serials := {}
		while actor.move_sequence.active_id != "" and elapsed < 12:
			actor._physics_process(1.0/60)
			elapsed += 1.0/60
			if actor.attack_done and actor.hit_serial == actor.attack_serial:
				var hp := target.hp
				actor.resolve_attack()
				assert(target.hp == hp, "Repeated impact must not apply damage twice")
				serials[actor.attack_serial] = true
			await physics_frame
		assert(actor.move_sequence.active_id == "", id)
		var launches := actor.journal.events.filter(func(event): return event.action == "move_step")
		assert(launches.size() == steps.size(), id + " must launch every strike")
		for index in range(steps.size()): assert(launches[index].data.attack == steps[index].attack)
		assert(target.hp < initial_hp, id + " must deal real authoritative damage")
		assert(serials.size() > 0)
		assert(elapsed >= BossMoveCatalog.duration(id) - 0.12, "Final recovery must be respected")
		assert(not actor.move_sequence.available(id), "Named pattern has a cooldown")
	prepare(actor,target,3)
	assert(not actor.move_sequence.begin("warden_last_gate_heavy"), "Final-heart move cannot run in phase one")
	assert(actor.move_sequence.begin("warden_gatebreaker"))
	actor.begin_stagger()
	assert(actor.move_sequence.active_id == "" and actor.attack_left == 0)
	prepare(actor,target,3)
	assert(actor.move_sequence.begin("warden_gatebreaker"))
	actor.hearts = 1
	actor.move_sequence.step(1.0/60)
	assert(actor.move_sequence.active_id == "" and actor.attack_left == 0, "Phase change cancels old sequence")
	prepare(actor,target,3)
	assert(actor.move_sequence.begin("warden_gatebreaker"))
	actor.lock_for_deathblow(true)
	assert(actor.move_sequence.active_id == "")
	prepare(actor,target,3)
	assert(actor.move_sequence.begin("warden_gatebreaker"))
	actor.attack_left = 0
	actor.attack_done = true
	target.position.z = -12
	actor.move_sequence.step(1.0/60)
	assert(actor.move_sequence.active_id == "", "Out-of-range follow-up must not chase with an immediate hit")
	prepare(actor,target,3)
	assert(actor.move_sequence.begin("warden_gatebreaker"))
	actor.set_physics_process(true)
	await physics_frame
	paused = true
	var remaining := actor.attack_left
	await create_timer(0.1, true).timeout
	assert(actor.attack_left == remaining, "Tree pause must freeze both strike and sequence")
	paused = false
	actor.set_physics_process(false)
	prepare(actor,target,3)
	assert(actor.move_sequence.available("warden_gatebreaker"), "Reset clears old cooldowns")
	actor.ai_attack_step = 0
	var specials := 0
	for i in range(100):
		var kind := EnemyBrain.choose_attack(actor)
		var named := BossMoveCatalog.choose(actor,kind)
		if not CombatRules.warning_type(kind).is_empty():
			specials += 1
			assert(named == "" or BossMoveCatalog.MOVES[named].category == "special")
		elif named != "": assert(BossMoveCatalog.valid(named))
	assert(specials == 20)
	await check_oath(scene, actor, target)
	scene.queue_free()
	await process_frame
	await process_frame
	print("PASS named boss moves: ordered strikes, actual damage/deduplication, recovery, cooldowns, phase gating, interruption/reset and 20% special selection budget")
	quit()

func oath_prepare(actor: Fighter, target: Fighter, hearts: int, distance := 2.5, hp_ratio := 1.0) -> void:
	prepare(actor,target,hearts)
	actor.ai_style = "oath"
	actor.set_meta("named_move_style","oath")
	actor.hp = actor.max_hp*hp_ratio
	actor.max_posture = 100000
	target.max_hp = 100000
	target.hp = target.max_hp
	target.position.z = -distance
	actor.ai_attack_step = 5
	actor.move_sequence.special_ticket = 5

func oath_run(actor: Fighter, target: Fighter, id: String, dt: float) -> Array:
	var start := actor.journal.elapsed
	assert(actor.move_sequence.begin(id), id)
	var elapsed := 0.0
	while actor.move_sequence.active_id != "" and elapsed < 8:
		actor._physics_process(dt)
		if is_instance_valid(actor.move_sequence.effects):
			actor.move_sequence.effects.set_physics_process(false)
			actor.move_sequence.effects._physics_process(dt)
		if actor.attack_done:
			var hp := target.hp
			actor.resolve_attack()
			assert(target.hp == hp,"Oath contact cannot replay after its active frame")
		elapsed += dt
	assert(actor.move_sequence.active_id == "",id+" finishes")
	var contacts := []
	for event in actor.journal.events:
		if event.action == "oath_contact": contacts.append(snappedf(event.time-start,.0001))
	return contacts

func check_oath(scene: Node, actor: Fighter, target: Fighter) -> void:
	var stage := CampaignCatalog.stage(54)
	assert(stage.boss=="last_oath" and stage.style=="oath" and stage.enemy=="The Last Oath")
	assert(CombatRules.MAX_HP==1000 and CombatRules.MAX_POSTURE==800 and CombatRules.STARTING_HEARTS==3)
	for dt in [1.0/30,1.0/60]:
		for recipe in [
			["oath_oathkeepers_exchange",3,1.0,[.54,.88,1.22,1.82]],
			["oath_silent_draw",3,1.0,[.82,1.16]],
			["oath_vow_piercer",3,1.0,[1.0]],
			["oath_standard_of_ruin",1,1.0,[.85,1.38,1.86]],
			["oath_mixed_standard",1,1.0,[.52,.86,1.47,1.99,2.65]],
			["oath_last_breath_reprise",1,.34,[.62,1.35,2.48]]]:
			oath_prepare(actor,target,recipe[1],2.5,recipe[2])
			var contacts := oath_run(actor,target,recipe[0],dt)
			assert(contacts.size() == recipe[3].size(),str(recipe)+" contact count: "+str(contacts))
			for i in range(contacts.size()):
				assert(absf(contacts[i]-recipe[3][i]) < dt*2.1,recipe[0]+" contact timing "+str(contacts))
		for distance in [1.3,3.0]:
			oath_prepare(actor,target,3,distance)
			var contacts := oath_run(actor,target,"oath_silent_draw_charged",dt)
			var branches := actor.journal.events.filter(func(e):return e.action=="oath_branch")
			assert(branches.size()==1 and branches[0].data.close == (distance<1.8))
			assert(contacts.size()==2,"Exactly one charged draw branch executes")
			assert(contacts[0]<2.0 if distance<1.8 else contacts[0]>=2.8-dt)
		for recipe in [["oath_oathkeepers_exchange",3,[.54,.88,1.22,1.82]], ["oath_silent_draw",3,[.82,1.16]], ["oath_silent_draw_charged",3,[2.8,3.14]], ["oath_mixed_standard",1,[.52,.86,1.47,1.99,2.65]]]:
			oath_prepare(actor,target,recipe[1],3.0 if recipe[0]=="oath_silent_draw_charged" else 2.3)
			var results := []
			var on_contact := func(_victim: Fighter,result: String): results.append(result)
			actor.struck.connect(on_contact)
			assert(actor.move_sequence.begin(recipe[0]))
			var requested := -1
			var elapsed := 0.0
			while actor.move_sequence.active_id!="" and elapsed<6:
				var upcoming := results.size()
				if upcoming < recipe[2].size() and elapsed >= float(recipe[2][upcoming])-.12:
					if requested != upcoming:
						target.end_guard()
						requested = upcoming
					# Same held-input retries as Main; obey real reaction locks.
					target.begin_guard()
				target._physics_process(dt)
				actor._physics_process(dt)
				elapsed += dt
			assert(results.size()==recipe[2].size(),"Every contact must reach the guarding target")
			assert(results.all(func(result):return result=="DEFLECT"),recipe[0]+" consecutive deflects at "+str(1.0/dt)+" Hz: "+str(results))
			actor.struck.disconnect(on_contact)
	# Reservations survive interruption and are specific to the final-heart lifetime.
	oath_prepare(actor,target,1,2.5,.35)
	assert(not actor.move_sequence.available("oath_last_breath_reprise"))
	actor.hp = actor.max_hp*.349
	assert(actor.move_sequence.begin("oath_last_breath_reprise"))
	actor.begin_stagger()
	actor.stagger_left = 0
	actor.move_sequence.cooldowns.clear()
	assert(not actor.move_sequence.available("oath_last_breath_reprise"),"Interrupted final signature cannot requeue")
	oath_prepare(actor,target,3)
	assert(not actor.move_sequence.available("oath_standard_of_ruin"))
	actor.move_sequence.special_ticket = -1
	assert(not actor.move_sequence.begin("oath_silent_draw_charged"),"A charged/cancel branch requires a special reservation")
	# Final-heart transition clears real outgoing hazards and equips before AI unlock.
	assert(actor.move_sequence.begin("oath_wind_cleaving_oath"))
	actor.hearts = 1
	scene.encounter["boss"] = "last_oath"
	scene.encounter_mechanics.second_phase = false
	scene.encounter_mechanics._process(0)
	assert(actor.phase_transition_left == 1.75 and actor.hearts == 1)
	assert(actor.move_sequence.active_id == "" and actor.move_sequence.effects.entries.is_empty())
	var hp := actor.hp
	actor.receive_attack({"hp":100,"posture":100},"light",target)
	assert(actor.hp==hp)
	var target_hp := target.hp
	actor.attack_serial += 1
	actor.hit_serial = -1
	actor.resolve_attack()
	assert(target.hp==target_hp,"Phase transition also blocks outgoing melee damage")
	actor._physics_process(.81)
	assert(actor.get_node("OathEquipment").mode == "polearm")
	actor._physics_process(1.0)
	assert(actor.phase_transition_left==0)
	assert(actor.get_node("OathEquipment").polearm.visible)
	# Real counter routing: no private copy of Mikiri/guard/jump rules.
	oath_prepare(actor,target,3)
	var outcomes := []
	var listener := func(_victim: Fighter,result: String): outcomes.append(result)
	actor.struck.connect(listener)
	assert(actor.move_sequence.begin("oath_vow_piercer"))
	for frame in range(100):
		if actor.attack_impact_left < .08: target.mikiri_left = CombatRules.MIKIRI_WINDOW
		actor._physics_process(1.0/60)
		if actor.move_sequence.active_id == "": break
	assert(outcomes.has("MIKIRI"),"The named thrust must route through existing Mikiri")
	actor.struck.disconnect(listener)
	oath_prepare(actor,target,3,1.3)
	assert(actor.move_sequence.begin("oath_silent_draw_charged"))
	for frame in range(132): actor._physics_process(1.0/60)
	target.position.y = 1.8
	hp = target.hp
	for frame in range(100):
		actor._physics_process(1.0/60)
		if actor.move_sequence.active_id == "": break
	assert(target.hp==hp,"Jump clears the actual low sweep volume")
	# Facing cannot chase a last-instant move behind the committed thrust.
	oath_prepare(actor,target,3)
	assert(actor.move_sequence.begin("oath_vow_piercer"))
	for frame in range(54): actor._physics_process(1.0/60)
	var facing := actor.visual.rotation.y
	target.position = Vector3(0,.1,3)
	actor._physics_process(1.0/60)
	assert(absf(wrapf(actor.visual.rotation.y-facing,-PI,PI))<.01)
	actor.clear_actions()
	# Collision-tested lunge must stop at arena props rather than teleport.
	oath_prepare(actor,target,3,3.0)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4,3,.2)
	collider.shape = shape
	wall.add_child(collider)
	wall.position = Vector3(0,1.5,-.8)
	scene.add_child(wall)
	await physics_frame
	oath_run(actor,target,"oath_vow_piercer",1.0/60)
	assert(actor.position.z > -.5,"Lunge must stop before the wall")
	wall.queue_free()
	await physics_frame
	# Practice economy remains rewardless and consumes only temporary items.
	var progress := PlayerProgress.current()
	progress.data.inventory.vitality_flask = 5
	var persistent := progress.data.duplicate(true)
	for mode in ["reflection","gauntlet"]:
		GameSession.current().mode = mode
		GameSession.current().trial_index = 0
		GameSession.current().prepare_attempt()
		assert(not GameSession.current().permits_rewards())
		assert(GameSession.current().activate_item("vitality_flask")==OK)
		assert(progress.data==persistent)
	GameSession.current().mode = "test"
	assert(CombatRules.DEFLECT_WINDOW==.180 and CombatRules.MIKIRI_WINDOW==.32)
	assert(CombatRules.SWEEP_HIT_LOCK==.20 and CombatRules.DEATHBLOW_WINDOW==3.0)
	print("PASS oath: 30/60 Hz contact clocks, exclusive charged branches, final-heart gates, once reservation, safe 1.75s visible polearm transition")
	print("PASS oath counterplay: Mikiri, jump sweep avoidance, committed facing, wall-safe lunge and rewardless inventory-isolated practice")
	print("PASS oath parry rhythm: four multi-contact sword/mixed patterns fully deflectable using real guard/reaction commands at 30/60 Hz")
