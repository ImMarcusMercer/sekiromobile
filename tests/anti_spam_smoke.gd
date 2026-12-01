extends SceneTree

var player: Fighter
var enemy: Fighter
func _initialize() -> void:
	create_timer(100).timeout.connect(func():quit(1))
	run.call_deferred()

func reset_pair() -> void:
	for actor in [player,enemy]: actor.reset_for_practice(); actor.set_physics_process(false)
	player.position = Vector3(0,.01,1); enemy.position = Vector3(0,.01,-1)
	player.visual.rotation = Vector3.ZERO; enemy.visual.rotation = Vector3(0,PI,0)
	enemy.ai_style = "father"; player.rng.seed = 21; enemy.rng.seed = 21

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("anti_spam")
	root.get_node("CombatSound").effects_enabled = false
	GameSession.current().mode = "test"; GamePreferences.current().data.advanced_enemy_ai = true
	var floor_ := StaticBody3D.new(); var collision := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(100,1,100); collision.shape = box; floor_.add_child(collision); floor_.position.y = -.5; root.add_child(floor_)
	player = Fighter.new(); player.is_player = true; enemy = Fighter.new()
	root.add_child(player); root.add_child(enemy); player.opponent = enemy; enemy.opponent = player
	await physics_frame
	for hz in [30,60,120]:
		Engine.physics_ticks_per_second = hz
		reset_pair()
		enemy.reaction_left = .20
		var before := enemy.hp
		assert(enemy.receive_attack({"hp":20.0,"posture":30.0},"light",player)=="HIT")
		assert(enemy.reaction_left==.20 and enemy.hp==before-20 and enemy.posture==30)
		# Heavy attacks are vulnerable during initial tell and during recovery.
		reset_pair(); enemy.start_attack("heavy")
		enemy.receive_attack({"hp":20.0,"posture":30.0},"light",player)
		assert(enemy.attack_left==0 and enemy.reaction_left>0)
		reset_pair(); enemy.start_attack("heavy"); enemy.attack_impact_left = .08
		var serial := enemy.attack_serial
		enemy.receive_attack({"hp":20.0,"posture":30.0},"light",player)
		assert(enemy.attack_serial==serial and enemy.attack_left>0 and enemy.reaction_left==0 and enemy.hp==980)
		enemy.attack_done = true
		enemy.receive_attack({"hp":20.0,"posture":30.0},"light",player)
		assert(enemy.attack_left==0 and enemy.reaction_left>0)
		reset_pair(); enemy.start_attack("heavy"); enemy.attack_impact_left = .08; enemy.posture = enemy.max_posture-1
		enemy.receive_attack({"hp":20.0,"posture":30.0},"light",player)
		assert(enemy.stagger_left>0 and enemy.attack_left==0)
		reset_pair(); enemy.begin_guard()
		assert(enemy.receive_attack({"hp":20.0,"posture":30.0},"light",player)=="DEFLECT")
		assert(enemy.initiative.counter_until>0 and not enemy.journal.can_act(enemy))
		enemy.ai_planned_attack = "light"; enemy.ai_planned_move = ""
		# Observe then retaliate at normal startup, never through the parry lock.
		for tick in range(hz):
			await physics_frame
			enemy.simulate_step(1.0/hz)
			if enemy.initiative.committed_serial>=0: break
		assert(enemy.initiative.committed_serial==enemy.attack_serial and enemy.attack_left>0)
		assert(enemy.attack_impact_left>0)
		var impact := enemy.attack_impact_left
		var hit_result := enemy.receive_attack({"hp":20.0,"posture":30.0},"light",player)
		assert(enemy.attack_left>0 and enemy.attack_impact_left==impact and enemy.reaction_left==0,str([hz,hit_result,enemy.guarding,enemy.attack_kind,enemy.attack_left,enemy.attack_done,enemy.initiative.committed_serial,enemy.attack_serial,enemy.reaction_left]))
		enemy.apply_strike_result({"hp":20.0,"posture":30.0},"DEFLECT")
		assert(enemy.initiative.committed_serial==-1 and enemy.initiative.yield_until>enemy.journal.elapsed)
		# Buffer is a single expiring slot and invalid-state inputs cannot fill it.
		reset_pair(); player.start_attack("light"); player.attack_left = .20
		player.request_attack("light"); player.queue_left = .15; player.request_attack("heavy")
		assert(player.queued_attack=="light" and player.queue_left==.15)
		player.clear_actions(); player.reaction_left = .2; player.request_attack("light")
		assert(player.queued_attack=="")
		print("PASS ",hz,"Hz nonrefreshing flinch, readable heavy commitment/recovery, posture break, earned retaliation, player-deflect yield and one-slot buffer")
	# Learned guard can whiff without another attack; no future input is read.
	reset_pair(); enemy.begin_guard(); enemy.deflect_left = 0; enemy.journal.elapsed = 1.4
	for i in range(3): enemy.initiative.attacks.append({"at":i*.4,"kind":"light","direction":Vector3.BACK})
	enemy.initiative.pressure = 1; enemy.initiative.seen_serial = 3
	enemy.journal.elapsed = 1.2+float(CombatRules.attack_profile("light").startup)-.05
	assert(enemy.initiative.anticipate(1.0))
	assert(player.attack_left==0 and enemy.deflect_left==CombatRules.DEFLECT_WINDOW)
	enemy.journal.elapsed = 5
	enemy.initiative.observe({},.1); assert(enemy.initiative.attacks.is_empty())
	print("PASS cadence-based anticipatory guard can whiff; bounded memory expires without new input")
	reset_pair(); enemy.ai_style = "oath"; enemy.begin_guard(); enemy.deflect_left = 0
	var times := [0.0,.34,.88,1.22,1.76]
	for i in range(times.size()): enemy.initiative.attacks.append({"at":times[i],"kind":"light" if i%2==0 else "advancing","direction":Vector3.BACK})
	enemy.initiative.pressure = 1; enemy.initiative.seen_serial = 5
	enemy.journal.elapsed = 1.76+.34+float(CombatRules.attack_profile("advancing").startup)-.05
	assert(enemy.initiative.anticipate(1.0) and player.attack_left==0)
	print("PASS Oath two-beat cadence anticipation can open without any future attack")
	reset_pair(); enemy.ai_style = "oath"
	enemy.start_attack("cross_cut")
	enemy.move_sequence.active_id = "oath_oathkeepers_exchange"; enemy.move_sequence.generation += 1
	enemy.initiative.commit(); enemy.attack_serial += 1
	assert(enemy.initiative.resists_basic("light"))
	enemy.attack_done = true; assert(not enemy.initiative.resists_basic("light"))
	enemy.attack_done = false; enemy.initiative.yielded()
	assert(not enemy.initiative.resists_basic("light"))
	reset_pair(); enemy.receive_attack({"hp":20.0,"posture":30.0},"light",player)
	assert(enemy.initiative.defensive_reset())
	enemy.journal.elapsed += 1; assert(not enemy.initiative.defensive_reset())
	enemy.initiative.observe({"visible":true,"serial":55,"attacking":true,"guard":false,"kind":"light","remaining":.2,"at":enemy.journal.elapsed},.016)
	assert(enemy.initiative.attacks.is_empty()) # Still flinching: legitimate punish.
	print("PASS Oath earned string windups retain commitment; recovery/deflect release it; defensive reset expires; flinch punish adds no adaptation")
	reset_pair(); enemy.ai_style = "hound"
	enemy.receive_attack({"hp":20.0,"posture":10.0},"light",player)
	enemy.receive_attack({"hp":20.0,"posture":10.0},"light",player)
	assert(enemy.initiative.hit_streak==2)
	for tick in range(120):
		await physics_frame; enemy.simulate_step(1.0/120)
		if enemy.dash_left>0: break
	assert(enemy.dash_left>0 and enemy.hp==960)
	assert(enemy.journal.events.any(func(event):return event.action=="creature_disengage"))
	print("PASS creature repeated-flinch response uses a real collision-aware directional dodge after reaction; no humanoid guard or added armor")
	reset_pair(); enemy.ai_style = "colossus"
	enemy.receive_attack({"hp":20.0,"posture":10.0},"light",player)
	enemy.receive_attack({"hp":20.0,"posture":10.0},"light",player)
	enemy.reaction_left = 0; enemy.start_attack("heavy")
	var braced_serial := enemy.attack_serial
	enemy.receive_attack({"hp":20.0,"posture":10.0},"light",player)
	assert(enemy.attack_serial==braced_serial and enemy.attack_left>0 and enemy.reaction_left==0 and enemy.hp==940)
	enemy.attack_done = true
	enemy.receive_attack({"hp":20.0,"posture":10.0},"light",player)
	assert(enemy.attack_left==0 and enemy.reaction_left>0)
	print("PASS hammer repeated-flinch brace keeps full damage and protects only the next heavy windup; recovery remains punishable")
	reset_pair(); enemy.initiative.reserved = true; enemy.initiative.counter_until = enemy.journal.elapsed+.1
	enemy.journal.elapsed += .2; enemy.initiative.observe({},.01)
	assert(not enemy.initiative.reserved and not enemy.initiative.ready())
	enemy.initiative.reserved = true; enemy.start_attack("light")
	assert(not enemy.initiative.reserved and enemy.initiative.committed_serial==-1)
	print("PASS deferred counter reservations expire; a late unrelated attack cannot inherit counter armor")
	var overlay := preload("res://scripts/screen_blood.gd").new(); root.add_child(overlay); overlay.bind(player); overlay.set_process(false)
	assert(overlay.mouse_filter==Control.MOUSE_FILTER_IGNORE and overlay.pulse==0 and overlay.density()==12)
	var hp_before := player.hp
	overlay.on_damage(50); assert(overlay.pulse>0 and player.hp==hp_before)
	player.hp = 200; overlay._process(.01); assert(overlay.density()==17)
	player.stagger_left = 1; overlay.pulse = 0; overlay._process(.01); assert(overlay.pulse>.5)
	player.stagger_left = 0; overlay._process(4); assert(overlay.pulse==0)
	print("PASS local screen blood: damage/stagger, modest low-health density, fade, click-through and no combat mutation")
	quit()
