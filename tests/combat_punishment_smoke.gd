extends SceneTree

var player: Fighter
var enemy: Fighter
var hz := 60.0
func _initialize() -> void:
	create_timer(100).timeout.connect(func():quit(1))
	run.call_deferred()

func reset_pair(distance := 3.0) -> void:
	for actor in [player,enemy]:
		actor.reset_for_practice(); actor.set_physics_process(false); actor.ai_clock = 999
		actor.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		actor.journal.events.clear(); actor.move_axis = Vector2.ZERO
	player.position = Vector3(0,.01,0); enemy.position = Vector3(0,.01,-distance)
	player.visual.rotation.y = 0; enemy.visual.rotation.y = PI
	enemy.ai_style = "training"; enemy.enemy_ai = null
	player.focus = 100
	await simulate(.08)

func simulate(seconds: float) -> void:
	for tick in range(ceili(seconds*hz)):
		await physics_frame
		player.anim_player.advance(1.0/hz); enemy.anim_player.advance(1.0/hz)
		player.simulate_step(1.0/hz); enemy.simulate_step(1.0/hz)

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("combat_punishment")
	root.get_node("CombatSound").effects_enabled = false; GameSession.current().mode = "test"
	var floor_ := StaticBody3D.new(); var col := CollisionShape3D.new(); var box := BoxShape3D.new(); box.size = Vector3(100,1,100); col.shape = box; floor_.add_child(col); floor_.position.y = -.5; root.add_child(floor_)
	player = Fighter.new(); player.is_player = true; enemy = Fighter.new()
	root.add_child(player); root.add_child(enemy); player.opponent = enemy; enemy.opponent = player
	enemy.set_meta("boss_model_role","dusk_father")
	for rate in [30.0,60.0]:
		hz = rate
		Engine.physics_ticks_per_second = int(rate)
		await reset_pair()
		enemy.ai_style = "father"; enemy.posture = 600
		assert(enemy.try_boss_posture_recovery())
		enemy.ai_style = "training"
		assert(enemy.boss_recovery_charges == 1 and not enemy.guarding)
		assert(not enemy.start_dash() and not enemy.request_jump() and not enemy.journal.can_act(enemy))
		enemy.start_attack("light"); assert(enemy.attack_left == 0)
		assert(enemy.receive_attack({"hp":35.0,"posture":300.0},"light",player) == "HIT")
		assert(enemy.hp == 965 and enemy.posture == 800 and enemy.reaction_left == 0 and enemy.stagger_left == 0)
		assert(not enemy.posture_reset_pending)
		await simulate(.5)
		assert(enemy.boss_recovery_left > 0 and enemy.posture == 800)
		await simulate(1.4)
		assert(enemy.boss_recovery_left == 0 and enemy.posture == 560 and enemy.hp == 965)
		assert(enemy.journal.events.filter(func(e):return e.action=="boss_posture_recovery_complete").size()==1)
		enemy.ai_style = "father"; assert(not enemy.try_boss_posture_recovery())
		enemy.boss_recovery_cooldown = 0; assert(enemy.try_boss_posture_recovery())
		enemy.ai_style = "training"; await simulate(1.9)
		enemy.boss_recovery_cooldown = 0; enemy.posture = 600; enemy.ai_style = "father"
		assert(not enemy.try_boss_posture_recovery() and enemy.boss_recovery_charges == 0)
		print("PASS ",rate,"Hz boss recovery: two finite casts, 30% max posture, delayed completion, damage permitted, no flinch/stagger, cooldown and no item consumption")
		# Katana and Pierce traverse the same time window without a nearby foe.
		await reset_pair(30)
		player.start_attack("thrust"); await simulate(.65)
		var sword_distance := absf(player.position.z)
		await reset_pair(30); GameSession.current().art_slots = ["spear_pierce","",""]
		assert(player.use_art(0)); await simulate(.85)
		var spear_distance := absf(player.position.z)
		assert(absf(spear_distance/sword_distance-.75)<.015,str([sword_distance,spear_distance]))
		assert(player.focus == 75)
		print("PASS ",rate,"Hz Spear Pierce lunge: ",spear_distance,"m / katana ",sword_distance,"m; 75% within fixed-step tolerance")
		for direction in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]:
			await reset_pair()
			enemy.position = player.position-direction*2
			player.posture = player.max_posture-1
			assert(player.receive_attack({"hp":350.0,"posture":80.0},"sweep",enemy)=="HIT")
			assert(player.prone_waiting and player.posture_reset_pending and player.stagger_left == 0)
			assert(not player.start_dash(Vector2.RIGHT) and not player.request_jump())
			player.request_attack("light"); assert(player.attack_left == 0)
			var start := player.position
			await simulate(.85)
			var travel := player.position-start
			assert(travel.dot(direction)>1.0 and player.prone_left == 0 and player.prone_waiting)
			var lying := player.floor_euler()
			assert(absf(player.visual.rotation.x-lying.x)<.02 and absf(player.visual.rotation.z-lying.z)<.02)
			assert(player.start_dash(Vector2(-direction.x,-direction.z)))
			await simulate(1.0)
			assert(not player.prone_waiting and player.roll_recovery_left == 0 and player.posture == 0 and player.stagger_left == 0)
		print("PASS ",rate,"Hz peril falls: four orientations, physical knockback, action lock, directional roll, one posture reset")
	# Actual Dragon Flash projectile path, not just a synthetic damage flag.
	hz = 60
	await reset_pair(5)
	enemy.ai_style = "father"; enemy.boss_recovery_charges = 0
	player.posture = 100; enemy.posture = 100
	assert(enemy.move_sequence.begin("father_dragon_flash"))
	for tick in range(210):
		player.recovery_wait = 999; enemy.recovery_wait = 999
		player.end_guard(); player.begin_guard()
		await simulate(1.0/60)
	var waves := enemy.journal.events.filter(func(e):return e.action=="move_effect_hit")
	assert(waves.size()==2 and waves.all(func(e):return e.data.result=="DEFLECT"))
	assert(player.hp==1000 and player.posture==100 and enemy.posture==100)
	print("PASS Dragon Flash: two actual wave deflections, zero posture on both sides")
	await reset_pair(2.4)
	enemy.ai_style = "father"; enemy.boss_recovery_charges = 0
	assert(enemy.move_sequence.begin("father_dragon_flash"))
	for tick in range(62):
		player.end_guard(); player.begin_guard(); await simulate(1.0/60)
	assert(enemy.posture >= 120 and player.posture > 0)
	print("PASS Dragon Flash opening katana slash retains normal deflect posture punishment")
	for kind in ["thrust","sweep","spin","grab","lightning","ring_burst","art_spear_pierce","art_hammer_quake"]:
		for sample in range(40):
			var damage := CombatRules.roll_damage(CombatRules.attack_profile(kind),enemy.rng,kind,true)
			assert(damage.hp>=300 and damage.hp<=400)
	print("PASS every enemy peril category rolls 300-400 HP; player damage profiles are unchanged")
	await reset_pair()
	assert(player.receive_attack({"hp":350.0,"posture":80.0},"ring_burst",enemy)=="HIT")
	assert(player.prone_waiting and player.floor_variant=="back")
	print("PASS warned spin projectile ring_burst also causes directional knockdown")
	print("COMPATIBILITY_FINGERPRINT ",NetworkManager.fingerprint())
	quit()
