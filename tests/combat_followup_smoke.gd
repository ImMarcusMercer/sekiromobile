extends SceneTree

var player: Fighter
var enemy: Fighter
var hz := 60.0

func _initialize() -> void:
	create_timer(75).timeout.connect(func(): quit(1))
	run.call_deferred()

func reset_pair(distance := 2.5) -> void:
	for actor in [player,enemy]:
		actor.reset_for_practice(); actor.set_physics_process(false); actor.ai_clock = 999
		actor.anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		actor.journal.events.clear()
	player.position = Vector3(0,.01,0); enemy.position = Vector3(0,.01,-distance)
	player.visual.rotation.y = 0; enemy.visual.rotation.y = PI
	enemy.ai_style = "training"
	player.move_axis = Vector2.ZERO; enemy.move_axis = Vector2.ZERO
	player.focus = 100
	await physics_frame

func simulate(seconds: float) -> void:
	for i in range(ceili(seconds*hz)):
		await physics_frame
		player.anim_player.advance(1.0/hz); enemy.anim_player.advance(1.0/hz)
		player.simulate_step(1.0/hz); enemy.simulate_step(1.0/hz)

func count(actor: Fighter, action: String) -> int:
	return actor.journal.events.filter(func(e): return e.action == action).size()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("combat_followup")
	root.get_node("CombatSound").effects_enabled = false
	var floor_ := StaticBody3D.new(); var col := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(60,1,60); col.shape = box; floor_.add_child(col); floor_.position.y = -.5; root.add_child(floor_)
	player = Fighter.new(); player.is_player = true; enemy = Fighter.new()
	root.add_child(player); root.add_child(enemy)
	player.opponent = enemy; enemy.opponent = player
	GameSession.current().mode = "test"; GameSession.current().art_slots = ["mortal_draw","",""]
	for rate in [30.0,60.0]:
		hz = rate
		await reset_pair(5.6)
		player.focus = 49; assert(not player.use_art(0))
		player.focus = 100; assert(player.use_art(0) and player.focus == 50)
		await simulate(1.5)
		assert(enemy.max_hp-enemy.hp >= 280 and enemy.max_hp-enemy.hp <= 360,"Projected Mortal Draw two contacts at 5.6m")
		await reset_pair(10)
		enemy.start_attack("sweep"); enemy.posture = enemy.max_posture-1
		enemy.receive_attack({"hp":1.0,"posture":10.0},"light",player)
		assert(enemy.posture_reset_pending and enemy.stagger_left == 0)
		await simulate(2.1)
		assert(enemy.posture == 0 and enemy.stagger_left == 0 and count(enemy,"posture_break") == 0)
		await reset_pair()
		player.posture = player.max_posture-1
		player.receive_attack({"hp":1.0,"posture":10.0},"sweep",enemy)
		assert(player.prone_waiting and player.stagger_left == 0 and player.posture_reset_pending)
		await simulate(.9)
		assert(player.start_dash(Vector2.RIGHT))
		await simulate(1.1)
		assert(player.posture == 0 and player.stagger_left == 0 and count(player,"posture_break") == 0)
		for direction in [Vector2.ZERO,Vector2.RIGHT,Vector2(-.6,-.8)]:
			await reset_pair(1)
			player.position = enemy.position+Vector3(.35,1.1,0)
			player.velocity = Vector3.ZERO; player.move_and_slide()
			enemy.start_attack("sweep")
			var sweep_serial := enemy.attack_serial
			assert(player.request_jump() and player.head_stomp_armed and enemy.posture == 0)
			assert(enemy.attack_left > 0 and enemy.reaction_left == 0 and enemy.attack_serial == sweep_serial)
			player.move_axis = direction
			assert(player.request_jump() and not player.head_stomp_armed)
			assert(enemy.posture == 90 and count(player,"head_stomp") == 1)
			assert(player.velocity.y > Fighter.JUMP_SPEED)
			if direction == Vector2.ZERO: assert(player.velocity.x == 0 and player.velocity.z == 0)
			else:
				assert(player.velocity.y > 0)
				assert(Vector2(player.velocity.x,player.velocity.z).normalized().dot(direction.normalized()) > .999)
			player.request_jump(); assert(enemy.posture == 90)
		print("PASS ",rate,"Hz Mortal Draw focus/range/damage, peril recovery and one-use directional/neutral head stomp")
	# A single grounded Jump press during a sweep buffers the initial counter.
	await reset_pair(1.6)
	await simulate(.1)
	enemy.start_attack("sweep")
	assert(player.request_jump())
	await simulate(.15)
	assert(player.head_stomp_armed and count(player,"jump_counter") == 1)
	for style in BossMovesets.PROFILES:
		enemy.ai_style = style; enemy.attack_kind = "sweep"
		var profile := enemy.active_attack_profile()
		assert(profile.radial and profile.reach >= 3.8 and profile.height == .18)
	enemy.ai_style = "training"
	player.position = enemy.position+Vector3(3.6,.01,0)
	assert(CombatGeometry.overlaps(enemy,player,enemy.active_attack_profile()))
	player.position.y += 1.0
	assert(not CombatGeometry.overlaps(enemy,player,enemy.active_attack_profile()))
	print("PASS grounded one-press buffered sweep counter; all boss profiles use the larger jumpable low circular sweep")
	await reset_pair(1)
	player.position = enemy.position+Vector3(.35,1.1,0)
	player.velocity = Vector3.ZERO; player.move_and_slide()
	enemy.start_attack("sweep"); assert(player.request_jump())
	enemy.posture = enemy.max_posture-50
	assert(player.request_jump() and enemy.posture_reset_pending and enemy.stagger_left > 0)
	await simulate(3.2)
	assert(enemy.posture == 0 and enemy.stagger_left == 0 and count(enemy,"posture_break") == 1)
	print("PASS counter-to-head-stomp posture break recovers once and clears full posture")
	await reset_pair(2.5)
	enemy.ai_style = "father"; enemy.enemy_ai = EnemyAIController.new(); enemy.enemy_ai.setup(enemy)
	enemy.enemy_ai.next_pressure = 10000
	player.posture = 790
	enemy.enemy_ai.read_counter.state = "armed"; enemy.mikiri_left = .65
	player.start_attack("thrust"); player.resolve_attack()
	assert(player.captured_by_father() and player.posture_reset_pending and player.stagger_left == 0)
	enemy.posture = enemy.max_posture
	await simulate(3.5)
	assert(player.prone_waiting and player.posture_reset_pending)
	await simulate(2)
	assert(player.start_dash(Vector2.RIGHT))
	await simulate(1.1)
	assert(player.posture == 0 and player.stagger_left == 0 and count(player,"posture_break") == 0)
	assert(enemy.posture == 0 and count(enemy,"posture_break") == 0)
	print("PASS full-posture Father Mikiri/vault/backstab/fall/roll recovery; both postures reset without a second stagger")
	await reset_pair(5)
	enemy.ai_style = "father"
	assert(enemy.move_sequence.begin("father_dragon_flash"))
	assert(enemy.attack_kind == "father_dragon_slash")
	await simulate(3.4)
	var steps := enemy.journal.events.filter(func(e):return e.action == "move_step")
	assert(steps.size() == 2 and steps[0].data.attack == "father_dragon_slash" and steps[1].data.attack == "projectiles")
	var slash := enemy.journal.events.filter(func(e):return e.action == "attack" and e.data.kind == "father_dragon_slash")
	assert(slash.size() == 1 and count(enemy,"projectile_spawn") == 2)
	assert(float(steps[1].time)-float(steps[0].time) >= 1.18)
	print("PASS Dragon Flash one diagonal slash before two authoritative shockwaves; no decorative damage source")
	print("COMPATIBILITY_FINGERPRINT ",NetworkManager.fingerprint())
	quit()
