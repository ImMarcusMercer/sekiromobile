extends SceneTree

var player: Fighter
var enemy: Fighter
func _initialize() -> void:
	create_timer(110).timeout.connect(func():quit(1))
	run.call_deferred()

func reset(style := "oath") -> void:
	for actor in [player,enemy]: actor.reset_for_practice(); actor.set_physics_process(false)
	player.position = Vector3(0,.01,-2.5); enemy.position = Vector3(0,.01,0)
	player.visual.rotation.y = PI; enemy.visual.rotation.y = 0
	enemy.ai_style = style; enemy.enemy_ai = EnemyAIController.new(); enemy.enemy_ai.setup(enemy)
	enemy.set_meta("named_move_style",style)
	enemy.ai_clock = 999
	enemy.rng.seed = 31; player.rng.seed = 32

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("boss_reference_pressure")
	root.get_node("CombatSound").effects_enabled = false
	var floor_ := StaticBody3D.new(); var collision := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(30,1,30); collision.shape = box; floor_.add_child(collision); floor_.position.y = -.5; root.add_child(floor_)
	player = Fighter.new(); player.is_player = true; enemy = Fighter.new()
	root.add_child(player); root.add_child(enemy); player.opponent = enemy; enemy.opponent = player
	await physics_frame
	# Scope, not a shared rule change for other bosses, players or normal enemies.
	for style in ["novice","warden","storm","illusion","colossus","mist","guardian","dragon","veil","memory","demon","hound","rooster"]:
		reset(style); assert(BossPressureDirector.recovery_multiplier(enemy)==1)
		for hearts in [3,2,1]:
			enemy.hearts = hearts; assert(BossMovesets.phase(enemy)==(2 if hearts==1 else 1))
	assert(BossPressureDirector.recovery_multiplier(player)==1)
	for style in ["father","oath"]:
		reset(style); enemy.hp = enemy.health_cap(); var healthy := BossPressureDirector.recovery_multiplier(enemy)
		enemy.hp = enemy.health_cap()*.25; var injured := BossPressureDirector.recovery_multiplier(enemy)
		assert(healthy>injured and healthy==2.2 and is_equal_approx(injured,.65))
	print("PASS targeted posture retention: healthy 2.2x, <=25% vitality .65x; all other actors unchanged")
	for hz in [30,60,120]:
		Engine.physics_ticks_per_second = hz
		reset(); var dt: float = 1.0/hz
		assert(BossMovesets.encounter_phase(enemy)==1 and BossMovesets.phase(enemy)==1)
		assert(not enemy.move_sequence.available("oath_standard_of_ruin"))
		enemy.hp = 0; enemy.lose_heart(); enemy.clear_actions() # Execution cleanup must not lose the queued transition.
		enemy.combat_locked = true; enemy.simulate_step(dt); assert(enemy.oath_phase_pending==2)
		enemy.combat_locked = false; enemy.simulate_step(dt)
		assert(BossMovesets.encounter_phase(enemy)==2 and enemy.phase_transition_left>0)
		assert(enemy.anim_player.current_animation=="oath/equip")
		assert(not enemy.move_sequence.available("oath_storm_spear_verdict"))
		for tick in range(hz*2): enemy.simulate_step(dt)
		assert(enemy.phase_transition_left==0 and enemy.get_node("OathEquipment").mode=="polearm")
		enemy.hp = 0; enemy.lose_heart(); enemy.clear_actions(); enemy.simulate_step(dt)
		assert(BossMovesets.encounter_phase(enemy)==3 and enemy.anim_player.current_animation=="oath/storm_awaken")
		for tick in range(hz*2): enemy.simulate_step(dt)
		player.position.z = -5
		assert(enemy.hp==enemy.health_cap() and enemy.move_sequence.available("oath_storm_spear_verdict"))
		enemy.ai_attack_step = 5; enemy.move_sequence.special_ticket = 5
		assert(enemy.move_sequence.begin("oath_storm_spear_verdict"))
		assert(enemy.move_sequence.timeline.steps[0].storm and enemy.hp==enemy.health_cap())
		enemy.clear_actions(); assert(enemy.move_sequence.active_id=="")
		print("PASS ",hz,"Hz life transitions survive execution locks/cleanup; spear on life two, full-health lightning on life three")
		reset("father"); enemy.set_meta("named_move_style","father")
		await physics_frame
		var director: BossPressureDirector = enemy.enemy_ai.pressure_director
		director.after_attack(); director.after_attack()
		assert(director.reposition({"attacking":false},player.position-enemy.position))
		assert(enemy.guarding and enemy.deflect_left==0)
		enemy.journal.elapsed += .6
		assert(not director.reposition({},player.position-enemy.position))
		assert(enemy.journal.events.any(func(e):return e.action=="boss_spacing_exit"))
		enemy.end_guard(); enemy.start_attack("overhead_cut")
		var impact := enemy.attack_impact_left; var total := enemy.attack_left; var serial := enemy.attack_serial
		var start := enemy.position
		for tick in range(hz): director.step_motion(dt)
		assert(enemy.position.distance_to(start)>.1 and enemy.position.distance_to(start)<.6,str([enemy.position,start,enemy.attack_left,enemy.attack_done,enemy.scripted_effect_active,enemy.reaction_left]))
		assert(enemy.attack_serial==serial and enemy.attack_impact_left==impact and enemy.attack_left==total)
		# No cliff exit: take away support ahead of the committed step.
		enemy.position = Vector3(0,.01,-14.9); enemy.visual.rotation.y = 0; player.position = Vector3(0,.01,-18)
		await physics_frame
		director.motion_serial = -1; var ledge := enemy.position
		for tick in range(hz): director.step_motion(dt)
		assert(enemy.position.z>=-15.01,str(enemy.position))
		print("PASS ",hz,"Hz bounded guarded exit and collision-owned committed step; unchanged contact clock and unsupported-ground rejection")
	# Generated controls are presentation only and contact is normalized to t=1.
	reset(); enemy.hearts = 2; player.position.z = -1.5
	var entry := BossPressureDirector.waiting_entry(enemy,player.position-enemy.position,true)
	assert(entry.y>0,"Back away into legal polearm-special measure at point blank")
	GamePreferences.current().data.advanced_enemy_ai = true
	enemy.ai_attack_step = 5; enemy.ai_planned_attack = "grab"; enemy.ai_defense_left = 0
	enemy.enemy_ai.next_pressure = 0
	for tick in range(300):
		await physics_frame
		enemy.simulate_step(1.0/60)
		if enemy.journal.events.any(func(e):return e.action=="move_started" and e.data.move=="oath_fivefold_gale_thrust"): break
	assert(enemy.journal.events.any(func(e):return e.action=="move_started" and e.data.move=="oath_fivefold_gale_thrust"))
	print("PASS point-blank second-life special repositions into legal range and launches without a new special-budget roll")
	GamePreferences.current().data.advanced_enemy_ai = false
	assert(CombatRules.DEFLECT_WINDOW==.180)
	var library := BossReferenceChoreography.LIBRARY
	assert(library.get_animation_list().size()==13)
	for name_: String in library.get_animation_list():
		var animation := library.get_animation(name_)
		for track in range(animation.get_track_count()):
			assert(animation.track_get_type(track)==Animation.TYPE_VALUE)
			for key in range(animation.track_get_key_count(track)):
				var value: Vector3 = animation.track_get_key_value(track,key); assert(value.is_finite())
	reset("father"); enemy.start_attack("overhead_cut"); enemy.anim_player.advance(0)
	assert(not BossReferenceChoreography.sample(enemy,enemy.anim_player.current_animation).is_empty())
	reset("warden"); enemy.start_attack("overhead_cut"); assert(BossReferenceChoreography.sample(enemy,enemy.anim_player.current_animation).is_empty())
	assert(BossReferenceChoreography.sample(player,"idle").is_empty())
	print("PASS 13 original presentation-only control actions; other actors retain existing choreography; 180ms deflect unchanged")
	player.opponent = null; enemy.opponent = null; player.queue_free(); enemy.queue_free(); floor_.queue_free()
	await process_frame; await process_frame
	quit()
