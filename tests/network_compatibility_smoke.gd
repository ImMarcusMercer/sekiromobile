extends SceneTree

var sequence := 0

func _initialize() -> void:
	create_timer(40).timeout.connect(func(): quit(1))
	call_deferred("check")

func held_guard(authority: CombatAuthority, actions: Array = []) -> void:
	sequence += 1
	assert(authority.accept_input(11,{"match":"compat","epoch":"room","seq":sequence,"move":Vector2.ZERO,"attack":false,"guard":true,"actions":actions}))

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("net_compatibility")
	root.get_node("CombatSound").effects_enabled = false
	var rules := NetworkManager.compatibility_rules()
	var fingerprint := NetworkManager.fingerprint()
	print("COMPATIBILITY_FINGERPRINT ",fingerprint)
	assert(rules.shared_combat.guard_delay == 3 and rules.shared_combat.hit_push == 4.5 and rules.shared_combat.thrust_push == 11.25)
	assert(JSON.stringify(rules).sha256_text() == fingerprint)
	var older := rules.duplicate(true)
	older.shared_combat.guard_delay = 2.3
	assert(JSON.stringify(older).sha256_text() != fingerprint)
	older = rules.duplicate(true)
	older.shared_combat.attacks.heavy.startup += .1
	assert(JSON.stringify(older).sha256_text() != fingerprint)
	GamePreferences.current().data.warden_model = "giant"
	GamePreferences.current().data.graphics_preset = "low"
	GamePreferences.current().data.button_scales = {"attack":1.5}
	assert(NetworkManager.fingerprint() == fingerprint,"Local graphics/appearance/control settings must not split compatible peers")
	var floor_ := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40,1,40)
	collider.shape = box
	floor_.position.y = -.5
	floor_.add_child(collider)
	root.add_child(floor_)
	var authority := CombatAuthority.new()
	root.add_child(authority)
	authority.set_physics_process(false)
	assert(authority.configure("compat","room"))
	var actors: Array[Fighter] = []
	for i in range(2):
		var actor := Fighter.new()
		actor.is_player = true
		actor.combatant_state = CombatantState.private_practice("compat",i,["","",""],["vitality_flask",""])
		root.add_child(actor)
		actor.position = Vector3(i*10,.1,0)
		assert(authority.register_fighter(11+i,actor))
		actors.append(actor)
	await physics_frame
	held_guard(authority,[{"name":"heavy","value":null}])
	authority._physics_process(.001)
	assert(actors[0].attack_left > 0 and not actors[0].guarding)
	for tick in range(60):
		if tick % 10 == 0: held_guard(authority)
		authority._physics_process(1.0/60)
	assert(actors[0].guarding,"A held guard must resume after the attack recovers without a new press edge")
	actors[0].end_guard()
	actors[0].receive_attack({"hp":1.0,"posture":1.0},"light",actors[1])
	assert(not actors[0].guarding and actors[0].reaction_left > 0)
	for tick in range(25):
		if tick % 10 == 0: held_guard(authority)
		authority._physics_process(1.0/60)
	assert(actors[0].guarding,"A held guard must resume after hit recovery")
	actors[0].hp = actors[0].health_cap()
	actors[0].posture = 400
	actors[0].recovery_wait = 0
	actors[0].combat_quiet_time = 2.8
	authority._physics_process(.01)
	var early := 400-actors[0].posture
	actors[0].posture = 400
	actors[0].combat_quiet_time = 3
	authority._physics_process(.01)
	assert(is_equal_approx(400-actors[0].posture,early*3),"Authority must enforce the same guarded recovery delay")
	assert(actors[0].enemy_ai == null and actors[1].enemy_ai == null)
	authority.stop()
	for actor in actors: actor.queue_free()
	authority.queue_free()
	floor_.queue_free()
	await process_frame
	# Replica/host visual teardown must disconnect skin callbacks while preserving
	# the local original model files. This previously emitted get_global_transform errors.
	GameSession.current().base_character_choice = "samurai"
	var samurai := Fighter.new()
	samurai.is_player = true
	root.add_child(samurai)
	samurai.set_physics_process(false)
	var adapter = samurai.base_character.get_node("SamuraiBase") if samurai.base_character.has_node("SamuraiBase") else null
	if adapter == null:
		for child in samurai.base_character.get_children():
			if child.has_method("pose_ready"): adapter = child
	assert(adapter != null and adapter.pose_ready())
	root.remove_child(samurai)
	assert(not adapter.pose_ready())
	adapter.sync_pose()
	assert(not adapter.source.skeleton_updated.is_connected(adapter.sync_pose))
	samurai.free()
	print("PASS: rules fingerprint rejects changed recovery/knockback/attack values; cosmetic settings compatible; authority-held guard resumes; 3s recovery shared; no NPC AI; Samurai teardown safe")
	quit()
