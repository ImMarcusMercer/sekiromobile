extends SceneTree

func _initialize() -> void:
	create_timer(100).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("boss_weapons")
	root.get_node("CombatSound").effects_enabled = false
	assert(change_scene_to_file("res://scenes/Main.tscn") == OK)
	await process_frame
	await process_frame
	var scene = current_scene
	scene.set_process(false)
	scene.encounter_mechanics.set_process(false)
	var actor: Fighter = scene.enemy
	var victim: Fighter = scene.player
	actor.set_physics_process(false)
	victim.set_physics_process(false)
	await physics_frame
	actor.ai_style = "training"
	actor.position = Vector3(0,.1,0)
	actor.visual.rotation = Vector3.ZERO
	actor.weapon_controller = BossWeaponController.new()
	actor.weapon_controller.setup(actor)
	var weapons := actor.weapon_controller
	var tested := []
	for id in BossWeaponDefinitions.ATTACKS:
		actor.reset_for_practice()
		victim.reset_for_practice()
		actor.position = Vector3(0,.1,0)
		actor.visual.rotation = Vector3.ZERO
		var definition: Dictionary = BossWeaponDefinitions.ATTACKS[id]
		weapons.select_weapon(definition.weapon)
		victim.position = Vector3(0,.1,-2.5)
		victim.visual.rotation = Vector3(0,PI,0)
		assert(weapons.begin(id))
		assert(is_equal_approx(actor.attack_impact_left,definition.startup))
		assert(is_equal_approx(actor.attack_left,definition.startup+definition.recovery))
		assert(actor.active_attack_profile().hp_min == CombatRules.attack_profile(definition.base).hp_min)
		if definition.weapon != "bow":
			var contact: Transform3D = actor.visual.global_transform * weapons.contact_poses[id]
			var point := contact * Vector3(1.45 if definition.weapon == "hammer" else 2.15,0,0)
			victim.position = Vector3(point.x,.1,point.z)
			assert(weapons.overlap(victim),"Visible contact must overlap target: "+id)
			victim.position.x += 8
			assert(not weapons.overlap(victim),"No invisible wide impact: "+id)
			victim.position.x -= 8
		for i in range(ceil((definition.startup+definition.recovery+.2)*60)):
			actor.simulate_step(1.0/60)
			actor.anim_player.advance(1.0/60)
			if i % 30 == 0: await physics_frame
		assert(victim.hp < victim.health_cap(),"Attack must resolve actual damage: "+id)
		tested.append(id)
	# A released arrow resolves once, including on a deflection.
	actor.reset_for_practice()
	victim.reset_for_practice()
	actor.position = Vector3(0,.1,0)
	actor.visual.rotation = Vector3.ZERO
	victim.position = Vector3(0,.1,-3)
	weapons.select_weapon("bow")
	assert(weapons.begin("bow_quick"))
	var serial := actor.attack_serial
	for i in range(35): actor.simulate_step(1.0/60)
	assert(weapons.arrows.size() == 1)
	victim.begin_guard()
	victim.deflect_left = CombatRules.DEFLECT_WINDOW
	for i in range(30): actor.simulate_step(1.0/60)
	var impacts := actor.journal.events.filter(func(entry): return entry.action == "arrow_impact" and entry.data.serial == serial)
	assert(impacts.size() == 1)
	assert(impacts[0].data.result == "DEFLECT")
	assert(victim.hp == victim.health_cap())
	actor.reset_for_practice()
	victim.reset_for_practice()
	weapons.select_weapon("spear")
	assert(weapons.begin("spear_straight"))
	var tip: Vector3 = (actor.visual.global_transform * weapons.contact_poses.spear_straight) * Vector3(2.15,0,0)
	victim.position = Vector3(tip.x,.1,tip.z)
	victim.begin_guard()
	victim.deflect_left = 0
	actor.resolve_attack()
	assert(victim.hp == victim.health_cap() and victim.posture > 0,"Standard spear thrust must be guardable")
	var blocked_posture := victim.posture
	actor.resolve_attack()
	assert(victim.posture == blocked_posture,"One spear contact may resolve only once")
	actor.reset_for_practice()
	victim.reset_for_practice()
	weapons.select_weapon("spear")
	assert(weapons.begin("spear_delayed"))
	tip = (actor.visual.global_transform * weapons.contact_poses.spear_delayed) * Vector3(2.15,0,0)
	victim.position = Vector3(tip.x,.1,tip.z)
	victim.visual.rotation.y = PI
	assert(victim.start_dash())
	var counter_posture := actor.posture
	actor.resolve_attack()
	assert(victim.hp == victim.health_cap() and actor.posture > counter_posture,"Eligible spear thrust must use existing Mikiri")
	# Switching/stagger clears pending contacts, followups and projectiles.
	actor.reset_for_practice()
	weapons.select_weapon("hammer")
	assert(weapons.begin("hammer_double"))
	actor.begin_stagger()
	actor.simulate_step(.01)
	assert(weapons.active_id.is_empty() and weapons.followups.is_empty() and weapons.arrows.is_empty())
	actor.reset_for_practice()
	weapons.select_weapon("bow")
	weapons.switch_to("sword")
	assert(weapons.busy())
	actor.simulate_step(.21)
	assert(weapons.mode == "sword" and not weapons.models.bow.visible)
	actor.simulate_step(.21)
	assert(not weapons.busy())
	print("PASS: ",tested.size()," weapon attacks; unchanged damage profiles; visible melee contacts/no distant hits; real swept arrows, once-only deflection; stagger cancellation and weapon transition locks")
	scene.queue_free()
	await process_frame
	await process_frame
	quit()
