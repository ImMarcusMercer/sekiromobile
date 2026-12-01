extends SceneTree

var player: Fighter
var enemy: Fighter
var world: Node3D
var max_hand_error := 0.0

func _initialize() -> void:
	create_timer(150).timeout.connect(func(): quit(1))
	check.call_deferred()

func simulate(seconds: float) -> void:
	for tick in range(ceili(seconds*60)):
		await physics_frame
		for actor in [player,enemy]:
			if not actor.is_physics_processing():
				actor.anim_player.advance(1.0/60)
				actor.simulate_step(1.0/60)
			actor.base_character.pose_driver.apply_pose()
		var adapter = player.base_character.get_node_or_null("SamuraiSecondBase")
		if adapter != null:
			adapter.sync_pose()
			for error in adapter.hand_errors.values(): max_hand_error = maxf(max_hand_error,error)

func reset_pair(distance := 2.2) -> void:
	player.reset_for_practice(); enemy.reset_for_practice()
	player.position = Vector3(0,.2,0); enemy.position = Vector3(0,.2,-distance)
	player.visual.rotation = Vector3.ZERO; enemy.visual.rotation = Vector3(0,PI,0)
	player.move_axis = Vector2.ZERO; enemy.move_axis = Vector2.ZERO
	player.focus = 100; enemy.ai_style = "training"; enemy.enemy_ai = null
	player.journal.events.clear(); enemy.journal.events.clear()
	await simulate(.30)

func check() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("combat_revision")
	root.get_node("CombatSound").effects_enabled = false
	GameSession.current().mode = "test"; GameSession.current().art_slots = ["one_mind","",""]
	var saved_profile := JSON.stringify(PlayerProgress.current().data)
	world = Node3D.new(); root.add_child(world)
	var floor_ := StaticBody3D.new(); floor_.position.y = -.5
	var collider := CollisionShape3D.new(); var shape := BoxShape3D.new(); shape.size = Vector3(80,1,80); collider.shape = shape; floor_.add_child(collider); world.add_child(floor_)
	enemy = Fighter.new(); enemy.ai_style = "training"; world.add_child(enemy); enemy.set_physics_process(false)
	var reports := []
	var models := ["samurai"] if "--samurai-only" in OS.get_cmdline_user_args() else ["original","samurai"]
	var players := {}
	# Register both bodies before starting physics, as the real scene does.
	for model in models:
		var actor := Fighter.new(); actor.is_player = true; actor.use_profile_character = false; actor.base_character_model = model; world.add_child(actor); actor.set_physics_process(false); actor.position=Vector3(20,1,20); players[model]=actor
	for model in models:
		player = players[model]
		player.opponent = enemy; enemy.opponent = player
		await reset_pair(12)
		assert(player.use_art(0)); player.move_axis = Vector2(0,-1)
		var starting_tick := player.journal.tick
		player.set_physics_process(true)
		await simulate(1.0)
		player.set_physics_process(false)
		print("PREP WALK ",model," at=",player.position," preparing=",player.art_preparing," speed=",player.velocity)
		print("PHYSICS ticks=",player.journal.tick-starting_tick," actor_scale=",player.scale," real_velocity=",player.get_real_velocity()," external=",player.externally_simulated)
		assert(player.position.z < -.8 and player.position.z > -1.4,"Prepared Art must walk at 30% speed")
		assert(player.art_preparing and player.anim_player.current_animation == "arsenal/one_mind_hold")
		await reset_pair()
		assert(player.use_art(0) and player.arsenal.release(0))
		await simulate(1.50)
		assert(player.journal.events.filter(func(e): return e.action=="hit_attempt").size()==1,"Opening slash only; no contact during 1.3s pause")
		await simulate(1.10)
		var pulses := player.journal.events.filter(func(e): return e.action=="art_pulse")
		assert(pulses.size()==6 and not player.journal.events.any(func(e): return e.action=="one_mind_finish_begin"))
		var hits := player.journal.events.filter(func(e): return e.action=="hit_attempt")
		assert(hits.size()==7,"Opening slash plus exactly six rapid cuts")
		assert(absf(float(pulses[0].time)-float(hits[0].time)-1.30)<.035,"Pause measured contact-to-contact must be 1.3s")
		for late_delay in [.10,.80,1.45]:
			await reset_pair(6)
			assert(player.use_art(0) and player.arsenal.release(0))
			var opening_origin:=player.position
			await simulate(.25)
			assert(player.position.z<opening_origin.z-.75 and player.position.z>opening_origin.z-1.2,"Opening draw needs a short forward dash")
			await simulate(PlayerArsenal.ONE_MIND_BURST_END+late_delay-.25)
			player.command("light_down");player.command("light_up")
			await simulate(.9)
			assert(player.journal.events.filter(func(e):return e.action=="one_mind_finish_begin").size()==1,"Late follow-up must work at "+str(late_delay))
		await reset_pair(6)
		assert(player.use_art(0) and player.arsenal.release(0))
		await simulate(PlayerArsenal.ONE_MIND_FINISH_END+.05)
		player.command("light_down");player.command("light_up")
		await simulate(.3)
		assert(not player.journal.events.any(func(e):return e.action=="one_mind_finish_begin"),"Expired follow-up must not execute")
		await reset_pair(4)
		assert(player.use_art(0) and player.arsenal.release(0))
		await simulate(.40); player.command("light_down"); player.command("light_up")
		assert(not player.arsenal.finish_queued,"An early opening-slash tap must not queue a normal thrust/finisher")
		await simulate(1.40); player.command("light_down"); player.command("light_up")
		assert(player.arsenal.finish_queued)
		var origin := player.position
		await simulate(1.40)
		assert(player.journal.events.filter(func(e): return e.action=="one_mind_finish_begin").size()==1)
		assert(player.position.z < origin.z-.4 and player.position.z > origin.z-1.1,"Finisher has one short collision-aware forward dash")
		# An interruption discards the buffered finisher.
		await reset_pair()
		assert(player.use_art(0) and player.arsenal.release(0)); await simulate(1.8)
		player.command("light_down"); player.receive_attack({"hp":1.0,"posture":0.0},"light",enemy)
		await simulate(1)
		assert(not player.journal.events.any(func(e): return e.action=="one_mind_finish_begin"))
		await reset_pair(2.5)
		enemy.ai_style = "father"; enemy.enemy_ai = EnemyAIController.new(); enemy.enemy_ai.setup(enemy); enemy.enemy_ai.next_pressure = 100
		GamePreferences.current().data.advanced_enemy_ai = true
		player.command("light_down")
		await simulate(3.1)
		print("REFERENCE COUNTER ",model," ",enemy.journal.events.filter(func(e): return e.action.begins_with("father_")))
		assert(enemy.journal.events.any(func(e): return e.action=="father_vault_begin"))
		assert(enemy.journal.events.any(func(e): return e.action=="father_backstab_commit"))
		assert(player.prone_waiting and player.hp < 750,"Real Mikiri/vault/backstab must connect and put the player down")
		enemy.ai_style = "training"; enemy.enemy_ai = null
		await simulate(4)
		assert(player.prone_waiting and player.prone_left==0 and player.visual.rotation.x < -1.3,"No timed automatic stand-up")
		assert(not player.start_dash() and not player.request_jump())
		player.receive_attack({"hp":1.0,"posture":0.0},"light",enemy)
		assert(player.prone_waiting and player.visual.rotation.x < -1.3,"Another hit must not force the player upright")
		var down_position := player.position
		assert(player.command("dash",{"direction":Vector2(-1,0)}))
		player.set_physics_process(true)
		await simulate(.45)
		assert(player.roll_recovery_left > 0 and not player.journal.can_act(player))
		await simulate(.65)
		player.set_physics_process(false)
		assert(not player.prone_waiting and player.roll_recovery_left==0)
		assert(absf(player.visual.rotation.x)<.01 and absf(player.visual.rotation.z)<.01 and absf(player.visual.position.y)<.01)
		assert(player.position.x < down_position.x-1.0 and player.position.x > down_position.x-2.0)
		reports.append({"model":model,"prepare_walk_speed_multiplier":.30,"opening_to_burst_delay":1.30,"rapid_cuts":6,"optional_finisher":"PASS","interruption":"PASS","father_counter":"PASS","manual_roll_recovery":"PASS"})
		player.position = Vector3(20,1,20)
	assert(JSON.stringify(PlayerProgress.current().data)==saved_profile)
	assert(max_hand_error<.04,"Samurai hands must retain their grip through new poses")
	DirAccess.make_dir_recursive_absolute("res://docs/combat_revision_evidence")
	var file := FileAccess.open("res://docs/combat_revision_evidence/checks.json",FileAccess.WRITE);file.store_string(JSON.stringify({"models":reports,"max_native_hand_error_m":max_hand_error,"fingerprint":NetworkManager.fingerprint(),"profile_unchanged":true,"android":"UNTESTED"},"\t"));file.close()
	print("PASS revised One Mind / Father counter / manual recovery for both players; native grip error=",max_hand_error)
	quit()
