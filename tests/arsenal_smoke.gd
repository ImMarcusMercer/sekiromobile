extends SceneTree

var player: Fighter
var enemy: Fighter

func _initialize() -> void:
	create_timer(90).timeout.connect(func(): quit(1))
	check.call_deferred()

func simulate(seconds: float) -> void:
	for frame in range(ceili(seconds*60)):
		await physics_frame
		player.anim_player.advance(1.0/60)
		enemy.anim_player.advance(1.0/60)
		player.simulate_step(1.0/60)
		enemy.simulate_step(1.0/60)

func reset_pair(distance := 2.2) -> void:
	player.reset_for_practice()
	enemy.reset_for_practice()
	player.position = Vector3(0,.05,0)
	enemy.position = Vector3(0,.05,-distance)
	player.visual.rotation = Vector3.ZERO
	enemy.visual.rotation = Vector3(0,PI,0)
	player.move_axis = Vector2.ZERO
	enemy.move_axis = Vector2.ZERO
	player.focus = 100
	enemy.ai_style = "training"
	enemy.enemy_ai = null
	await physics_frame
	await physics_frame

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("arsenal")
	root.get_node("CombatSound").effects_enabled = false
	var world := Node3D.new()
	root.add_child(world)
	var floor_ := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(30,1,30)
	collider.shape = floor_shape
	floor_.position.y = -.5
	floor_.add_child(collider)
	world.add_child(floor_)
	player = Fighter.new(); player.is_player = true
	enemy = Fighter.new(); enemy.ai_style = "training"
	world.add_child(player); world.add_child(enemy)
	player.opponent = enemy; enemy.opponent = player
	player.set_physics_process(false); enemy.set_physics_process(false)
	assert(player.base_character.find_child("EmptyLeftHipSheath",true,false) != null)
	assert(player.base_character.find_child("StowedAshenOathBlade",true,false) != null)
	var progress := PlayerProgress.current()
	progress.data.credits = 5000
	for id in ["spear_pierce","spear_reaping","spear_drive","hammer_crash","hammer_wheel","hammer_quake","one_mind"]:
		assert(progress.purchase_art(id) == OK)
		var balance: int = progress.data.credits
		assert(progress.purchase_art(id) != OK and progress.data.credits == balance)
		assert(progress.data.owned_arts.has(id))
		assert(UIIcons.is_painted(UIIcons.get_icon(id)))
		await reset_pair(3.1 if id.begins_with("spear") else 2.2)
		GameSession.current().art_slots = [id,"",""]
		assert(player.use_art(0))
		assert(is_equal_approx(player.focus,100.0-float(SkillCatalog.ARTS[id].focus)))
		if id == "one_mind":
			assert(player.art_preparing and player.attack_left == 0)
			player.begin_guard(); player.begin_light_input()
			assert(not player.guarding and not player.light_pending and not player.request_jump(),"A prepared draw cannot simultaneously guard, charge a normal attack or jump")
			assert(not player.arsenal.release(1))
			await simulate(.8)
			assert(player.art_preparing and enemy.hp == enemy.max_hp)
			assert(player.command("art_release",{"slot":0}))
			assert(not player.art_preparing and player.attack_kind == "art_one_mind")
		else:
			assert(player.weapon_controller.mode == SkillCatalog.ARTS[id].weapon)
			var startup: float = CombatRules.attack_profile(SkillCatalog.ARTS[id].attack).startup
			player.anim_player.advance(.05)
			player.anim_player.seek(startup,true)
			var base: String = PlayerArsenal.WEAPON_MOVES[id]
			assert(player.weapon_controller.control.transform.is_equal_approx(player.weapon_controller.contact_poses[base]),"Contact pose must match the visible weapon: "+id)
			player.anim_player.seek(0,true)
		await simulate(2.7 if id == "one_mind" else 2.0)
		assert(enemy.hp < enemy.max_hp,"Art must hit an opponent in its visible contact range: "+id)
		assert(player.weapon_controller.mode == "sword" and not player.art_preparing)
		assert(not player.use_art(0),"Cooldown prevents immediate reuse")
		if id == "one_mind":
			var pulses := player.journal.events.filter(func(event): return event.action == "art_pulse")
			assert(pulses.size() == 6)
	# Damage/focus loss cancels a prepared Art; release never executes it later.
	await reset_pair()
	GameSession.current().art_slots = ["one_mind","",""]
	assert(player.use_art(0))
	player.receive_attack({"hp":10.0,"posture":1.0},"light",enemy)
	assert(not player.art_preparing and not player.command("art_release",{"slot":0}))
	# Real delayed perception sees the thrust preparation, then requires a real Mikiri.
	await reset_pair(2.5)
	enemy.ai_style = "father"
	enemy.enemy_ai = EnemyAIController.new()
	enemy.enemy_ai.setup(enemy)
	enemy.enemy_ai.next_pressure = 100
	GamePreferences.current().data.advanced_enemy_ai = true
	player.command("light_down")
	await simulate(3.1)
	assert(enemy.journal.events.any(func(event): return event.action == "father_thrust_read"))
	assert(enemy.journal.events.any(func(event): return event.action == "father_vault_begin"))
	print("FATHER EVENTS ",enemy.journal.events.filter(func(event): return event.action.begins_with("father_"))," positions ",player.position," / ",enemy.position)
	assert(enemy.journal.events.any(func(event): return event.action == "father_backstab_commit"))
	assert(player.hp < 750 and player.prone_left > 0)
	assert(player.posture > 500)
	var prone := player.anim_player.get_animation("arsenal/prone")
	player.anim_player.seek(1.3,true)
	assert(player.visual.rotation.x < -1.3)
	await simulate(3)
	assert(player.prone_left == 0 and player.prone_waiting and player.visual.rotation.x < -1.3)
	assert(player.start_dash(Vector2(1,0)))
	await simulate(1.1)
	assert(not player.prone_waiting and player.roll_recovery_left == 0 and absf(player.visual.rotation.x) < .01)
	# The final boss reacts to a released Art; holding alone does not reveal future input.
	await reset_pair(2.2)
	enemy.ai_style = "oath"
	enemy.enemy_ai = EnemyAIController.new(); enemy.enemy_ai.setup(enemy)
	enemy.enemy_ai.next_pressure = 100
	enemy.enemy_ai.sampled_phase = BossMovesets.phase(enemy)
	enemy.enemy_ai.profile.aggression = 0
	enemy.enemy_ai.profile.recognition = 0
	var defenses: Array[String] = []
	player.struck.connect(func(_victim, result): defenses.append(result))
	GameSession.current().art_slots = ["one_mind","",""]
	assert(player.use_art(0))
	await simulate(.35)
	assert(not enemy.journal.events.any(func(event): return event.action == "oath_storm_dodge"))
	assert(player.command("art_release",{"slot":0}))
	await simulate(2.6)
	assert(enemy.journal.events.any(func(event): return event.action == "oath_storm_dodge"))
	assert(enemy.guarding or enemy.reaction_left > 0)
	print("OATH defense contacts ",defenses)
	assert(defenses.has("DODGE") and (defenses.has("BLOCK") or defenses.has("DEFLECT")))
	assert(enemy.has_meta("last_successful_block_at") or enemy.has_meta("last_successful_deflect_at"),"Oath must actually defend the burst after sidestepping its draw")
	# A confirmed Mikiri captures the victim through the vault and backstab.
	await reset_pair(2.5)
	enemy.ai_style = "father"
	enemy.enemy_ai = EnemyAIController.new(); enemy.enemy_ai.setup(enemy)
	enemy.enemy_ai.next_pressure = 100
	enemy.enemy_ai.sampled_phase = BossMovesets.phase(enemy)
	enemy.enemy_ai.profile.aggression = 0; enemy.enemy_ai.profile.recognition = 0
	var counter := enemy.enemy_ai.read_counter
	counter.state = "armed"; counter.confirm_mikiri(player)
	await simulate(.4)
	assert(player.captured_by_father())
	assert(not player.start_dash(Vector2(1,0)))
	assert(not player.request_jump())
	assert(not player.command("heavy"))
	var pinned := player.position
	player.move_axis = Vector2(1,0)
	await simulate(.7)
	assert(player.position.distance_to(pinned) < .1)
	assert(player.captured_by_father())
	assert(not player.start_dash(Vector2(1,0)))
	await simulate(2.0)
	assert(player.hp < player.max_hp and player.prone_waiting)
	assert(not player.captured_by_father())
	await reset_pair(2.5)
	enemy.ai_style = "father"
	enemy.enemy_ai = EnemyAIController.new(); enemy.enemy_ai.setup(enemy)
	enemy.enemy_ai.next_pressure = 100
	var wall := StaticBody3D.new(); var wall_collider := CollisionShape3D.new(); var wall_shape := BoxShape3D.new()
	wall_shape.size = Vector3(10,6,.3); wall_collider.shape = wall_shape; wall.add_child(wall_collider)
	wall.position = Vector3(0,3,-1.1); world.add_child(wall)
	await physics_frame
	counter = enemy.enemy_ai.read_counter; counter.state = "armed"; counter.confirm_mikiri(player)
	await simulate(.8)
	assert(enemy.journal.events.any(func(event): return event.action == "father_vault_obstructed"))
	assert(enemy.position.z < -1.1 and player.hp == player.max_hp)
	print("PASS arsenal: seven purchased Arts/icons, original carry meshes, weapon contact retiming, One Mind hold/release/cancel and opening plus six rapid cuts, delayed Father Mikiri/vault/backstab/prone and Oath dodge/guard")
	quit()
