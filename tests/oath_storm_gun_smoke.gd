extends SceneTree

var player: Fighter
var enemy: Fighter
var hz := 60
func _initialize() -> void:
	create_timer(120).timeout.connect(func():quit(1))
	run.call_deferred()

func reset_pair() -> void:
	for actor in [player,enemy]:
		actor.reset_for_practice(); actor.set_physics_process(false)
		actor.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.position = Vector3(0,.02,3); enemy.position = Vector3(0,.02,0)
	player.visual.rotation.y = 0; enemy.visual.rotation.y = PI
	enemy.ai_style = "oath"; enemy.ai_clock = 999; enemy.rng.seed = 73
	for tick in range(3):
		await physics_frame
		for actor in [player,enemy]: actor.velocity.y = -2; actor.move_and_slide()

func step_pair() -> void:
	var dt := 1.0/hz
	for actor in [player,enemy]:
		actor.anim_player.advance(dt); actor.base_character.pose_driver.apply_pose()
		actor.simulate_step(dt)
	if is_instance_valid(enemy.move_sequence.effects):
		enemy.move_sequence.effects.set_physics_process(false)
		enemy.move_sequence.effects._physics_process(dt)

func jump_and_catch() -> void:
	assert(player.request_jump())
	for tick in range(hz):
		await physics_frame; step_pair()
		if player.position.y>.3: break
	assert(not player.is_on_floor())
	assert(player.receive_attack({"hp":600.0,"posture":120.0},"lightning",enemy)=="LIGHTNING CAUGHT")
	assert(player.lightning.charged and player.hp==1000)

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("oath_storm_gun")
	root.get_node("CombatSound").effects_enabled = false
	DirAccess.make_dir_recursive_absolute("res://docs/oath_storm_gun_evidence")
	var floor_ := StaticBody3D.new(); var col := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(60,1,60); col.shape = box; floor_.add_child(col); floor_.position.y = -.5; root.add_child(floor_)
	player = Fighter.new(); player.is_player = true; enemy = Fighter.new(); enemy.ai_style = "oath"
	root.add_child(player); root.add_child(enemy); player.opponent = enemy; enemy.opponent = player
	EnemyAppearance.configure(enemy,"oath")
	var results := []
	for rate in [30,60,120]:
		hz = rate; Engine.physics_ticks_per_second = hz
		await reset_pair()
		player.begin_guard(); player.dash_left = .2
		assert(player.receive_attack({"hp":600.0,"posture":120.0},"lightning",enemy)=="HIT")
		assert(player.hp==400 and player.lightning.shock_left==3 and not player.guarding)
		player.begin_light_input(); assert(player.attack_left==0 and not player.light_pending)
		assert(not player.request_jump() and not player.start_dash())
		for tick in range(hz*3-1): player.lightning.step(1.0/hz)
		assert(player.lightning.shock_left>0)
		player.lightning.step(2.0/hz); assert(player.lightning.shock_left==0)
		await reset_pair(); player.begin_light_input(); await jump_and_catch()
		for tick in range(3): await physics_frame; step_pair()
		assert(player.lightning.charged and enemy.hp==1000,"An attack held before capture must not auto-return")
		var hp_before := enemy.hp
		player.begin_light_input()
		assert(not player.lightning.charged and player.hp==1000 and enemy.hp==hp_before-650 and enemy.lightning.shock_left==2)
		player.begin_light_input(); assert(enemy.hp==hp_before-650)
		await reset_pair(); await jump_and_catch(); player.posture = 750
		for tick in range(hz*2):
			await physics_frame; step_pair()
			if player.lightning.shock_left>0: break
		assert(player.is_on_floor() and not player.lightning.charged and player.hp==400 and player.lightning.shock_left>0)
		for tick in range(hz*3+1): player.lightning.step(1.0/hz)
		assert(player.posture==0 and player.stagger_left==0 and player.lightning.shock_left==0)
		await reset_pair(); await jump_and_catch(); player.hp = 0; player.lose_heart()
		assert(not player.lightning.charged and player.lightning.shock_left==0 and player.hp==1000)
		print("PASS ",hz,"Hz ground damage, guard/dash bypass, airborne capture, one attack return, exact shock lock, landing punishment, posture recovery and heart cleanup")
		await reset_pair(); enemy.hearts = 1; enemy.ai_attack_step = 5; enemy.move_sequence.special_ticket = 5
		assert(BossMoveCatalog.choose(enemy,"spin")=="oath_storm_spear_verdict")
		assert(enemy.move_sequence.begin("oath_storm_spear_verdict"))
		var early := -1.0; var late := -1.0; var peak := 0.0
		for tick in range(int(hz*3.2)):
			await physics_frame; step_pair(); peak = maxf(peak,enemy.position.y)
			if enemy.move_sequence.timeline!=null:
				var at: float = enemy.move_sequence.timeline.clock
				if early<0 and at>=.65: early = enemy.position.y
				if late<0 and at>=1.4: late = enemy.position.y
		assert(early>.5 and absf(early-late)<.04 and not enemy.oath_hovering,str([early,late,peak]))
		assert(enemy.move_sequence.active_id=="")
		await reset_pair(); enemy.hearts = 2
		var equipment = enemy.get_node("OathEquipment"); equipment.select_weapon("gun")
		assert(equipment.gun.visible and not equipment.polearm.visible and not equipment.stowed_gun.visible)
		assert(enemy.move_sequence.begin("oath_fivefold_gale"))
		var base_events := enemy.journal.sequence
		for tick in range(int(hz*3.1)):
			await physics_frame
			if tick%maxi(1,int(hz*.15))==0: player.end_guard(); player.begin_guard()
			step_pair()
		var shots := enemy.journal.events.filter(func(e):return e.seq>base_events and e.action=="projectile_spawn")
		assert(shots.size()==5,str(shots))
		assert(not enemy.journal.events.any(func(e):return e.seq>base_events and e.action=="oath_contact"))
		equipment.select_weapon("polearm"); assert(not equipment.gun.visible and equipment.stowed_gun.visible and equipment.polearm.visible)
		results.append({"hz":hz,"hover_early":early,"hover_late":late,"shots":shots.size(),"status":"PASS"})
		print("PASS ",hz,"Hz elevated channel/release/landing, lightning priority, sidearm visibility, five bullet contacts without melee emission")
	# Returning through a real wall discharges safely but cannot damage through it.
	hz = 60; Engine.physics_ticks_per_second = hz
	await reset_pair(); await jump_and_catch()
	var wall := StaticBody3D.new(); var wall_col := CollisionShape3D.new(); var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(5,5,.15); wall_col.shape = wall_box; wall.add_child(wall_col); wall.position = Vector3(0,2,1.5); root.add_child(wall)
	await physics_frame
	player.begin_light_input(); assert(not player.lightning.charged and enemy.hp==1000 and player.hp==1000)
	wall.queue_free(); await process_frame
	print("PASS lightning return line-of-sight: real wall prevents boss damage")
	await reset_pair(); enemy.hearts = 1; enemy.ai_clock = 0
	GamePreferences.current().data.advanced_enemy_ai = true
	player.max_hp = 100000; player.hp = player.max_hp; player.max_posture = 100000
	Engine.set_meta("combat_evaluation",true)
	var live_start := enemy.journal.elapsed
	var starts := []; var last_seq := enemy.journal.sequence
	for tick in range(3600):
		if tick%120==0: await physics_frame
		player.begin_guard()
		for actor in [player,enemy]: actor.anim_player.advance(1.0/60); actor.simulate_step(1.0/60)
		if is_instance_valid(enemy.move_sequence.effects):
			enemy.move_sequence.effects.set_physics_process(false); enemy.move_sequence.effects._physics_process(1.0/60)
		for event in enemy.journal.events:
			if event.seq>last_seq and event.action=="move_started": starts.append({"move":event.data.move,"time":event.time-live_start,"ticket":enemy.ai_attack_step})
		last_seq = enemy.journal.sequence
	var lightning_moves := starts.filter(func(e):return e.move=="oath_storm_spear_verdict")
	assert(lightning_moves.size()>=3,str(starts))
	for event in starts:
		if BossMoveCatalog.MOVES[event.move].category=="special": assert(int(event.ticket)%10 in [0,5])
	results.append({"live_ai_seconds":60,"lightning_casts":lightning_moves.size(),"starts":starts,"status":"PASS"})
	print("PASS live final-phase AI: ",lightning_moves.size()," lightning casts in 60 simulated seconds; original special-choice tickets retained")
	var output := FileAccess.open("res://docs/oath_storm_gun_evidence/checks.json",FileAccess.WRITE); output.store_string(JSON.stringify(results,"\t")); output.close()
	player.opponent = null; enemy.opponent = null; player.queue_free(); enemy.queue_free(); floor_.queue_free()
	await process_frame; await process_frame
	quit()
