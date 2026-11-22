extends SceneTree

func _initialize() -> void:
	create_timer(35).timeout.connect(func(): quit(1))
	call_deferred("check")

func prepare(victim: Fighter, attacker: Fighter) -> void:
	victim.reset_for_practice()
	attacker.reset_for_practice()
	victim.position = Vector3(0,0.1,2)
	attacker.position = Vector3(0,0.1,0)
	victim.visual.rotation.y = 0
	victim.velocity = Vector3.ZERO
	attacker.velocity = Vector3.ZERO
	victim.ai_style = "training"
	attacker.ai_style = "training"
	victim.force_update_transform()
	attacker.force_update_transform()
	PhysicsServer3D.body_set_state(victim.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,victim.global_transform)
	PhysicsServer3D.body_set_state(attacker.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,attacker.global_transform)
	await process_frame
	await physics_frame

func check() -> void:
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	GamePreferences.current().data.pause_unfocused = false
	GameSession.current().mode = "test"
	var arena = load("res://scenes/Main.tscn").instantiate()
	root.add_child(arena)
	arena.set_process(false)
	arena.encounter_mechanics.set_process(false)
	var player: Fighter = arena.player
	var enemy: Fighter = arena.enemy
	player.set_physics_process(false)
	enemy.set_physics_process(false)
	for victim in [player,enemy]:
		var attacker: Fighter = enemy if victim==player else player
		for kind in ["thrust","charged","art_gale"]:
			await prepare(victim,attacker)
			var start: Vector3 = victim.position
			assert(victim.receive_attack({"hp":20.0,"posture":100.0},kind,attacker)=="HIT")
			assert(is_equal_approx(victim.posture,115.0))
			assert(victim.knockback_left>0 and victim.knockback_direction.z>0.99)
			victim.move_axis = Vector2(0,-1)
			for frame in range(12):
				victim._physics_process(1.0/60)
				await physics_frame
			assert(victim.position.z-start.z>0.9 and victim.position.z-start.z<1.35,"Stronger thrust must physically push away against movement input: %s %.3f" % [kind,victim.position.z-start.z])
			assert(victim.knockback_left<=0.00001)
		await prepare(victim,attacker)
		victim.begin_guard()
		victim.rng.seed = 315
		var expected := RandomNumberGenerator.new()
		expected.seed = 315
		var deflected_posture := 100.0*expected.randf_range(0.1,0.2)
		assert(victim.receive_attack({"hp":20.0,"posture":100.0},"thrust",attacker)=="DEFLECT")
		assert(victim.knockback_left==0 and is_equal_approx(victim.posture,deflected_posture))
		await prepare(victim,attacker)
		victim.mikiri_left = 0.2
		assert(victim.receive_attack({"hp":20.0,"posture":100.0},"art_gale",attacker)=="MIKIRI")
		assert(victim.knockback_left==0 and victim.posture==0)
		await prepare(victim,attacker)
		victim.dash_left = CombatRules.DASH_DURATION
		victim.directional_dash = true
		assert(victim.receive_attack({"hp":20.0,"posture":100.0},"thrust",attacker)=="DODGE")
		assert(victim.knockback_left==0 and victim.posture==0)
		await prepare(victim,attacker)
		assert(victim.receive_attack({"hp":20.0,"posture":100.0},"sweep",attacker)=="HIT")
		assert(is_equal_approx(victim.special_hit_left,0.2) and is_equal_approx(victim.reaction_left,0.2))
		assert(not victim.start_dash(Vector2.RIGHT) and not victim.request_jump())
		var attack_serial: int = victim.attack_serial
		victim.request_attack("light")
		assert(victim.attack_serial==attack_serial)
		victim._physics_process(0.19)
		assert(not victim.start_dash(Vector2.RIGHT))
		victim._physics_process(0.011)
		assert(victim.start_dash(Vector2.RIGHT),"Sweep impact lock must end after 0.2s")
		await prepare(victim,attacker)
		victim.dash_left = CombatRules.DASH_DURATION
		assert(victim.receive_attack({"hp":20.0,"posture":100.0},"sweep",attacker)=="DODGE")
		assert(victim.special_hit_left==0)
	# A wall must stop the impulse; no teleporting through arena collision.
	await prepare(player,enemy)
	var wall := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3,3,0.2)
	collider.shape = shape
	wall.add_child(collider)
	arena.add_child(wall)
	wall.position = Vector3(0,1.4,3)
	await physics_frame
	player.receive_attack({"hp":20.0,"posture":100.0},"thrust",enemy)
	for frame in range(12):
		player._physics_process(1.0/60)
		await physics_frame
	assert(player.position.z<2.65 and player.position.z>2.1)
	player.clear_actions()
	assert(player.knockback_left==0)
	await prepare(player,enemy)
	player.posture = player.max_posture-100
	var hearts := player.hearts
	player.receive_attack({"hp":20.0,"posture":100.0},"thrust",enemy)
	assert(player.stagger_left>0 and player.hearts==hearts)
	print("PASS: player/enemy thrust/charged/gale knockback and +15% landed posture, preserved deflect/Mikiri/dodge, exact 0.2s sweep lock, wall collision, cleanup and posture-only breaks")
	quit()
