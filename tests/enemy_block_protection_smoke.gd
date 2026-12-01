extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	preload("res://tests/oath_test_fixture.gd").isolate("enemy_block_protection")
	root.get_node("CombatSound").effects_enabled = false
	var attacker := Fighter.new(); attacker.is_player = true
	var defender := Fighter.new()
	root.add_child(attacker); root.add_child(defender)
	attacker.opponent = defender; defender.opponent = attacker
	attacker.position = Vector3(0,0,-2)
	for rate in [30,60,120]:
		Engine.physics_ticks_per_second = rate
		for value in [1.0,100.0,650.0]:
			defender.reset_for_practice(); defender.is_player = false; defender.rng.seed = 7
			defender.begin_guard(); defender.deflect_left = 0
			assert(defender.receive_attack({"hp":value,"posture":100.0},"light",attacker)=="BLOCK")
			assert(is_equal_approx(defender.hp,1000-value*.02),str([rate,value,defender.hp]))
			assert(defender.posture>=31.5 and defender.posture<=38.5)
		defender.reset_for_practice(); defender.is_player = false; defender.begin_guard()
		assert(defender.receive_attack({"hp":100.0,"posture":100.0},"light",attacker)=="DEFLECT" and defender.hp==1000)
		defender.reset_for_practice(); defender.is_player = true; defender.begin_guard(); defender.deflect_left = 0
		assert(defender.receive_attack({"hp":100.0,"posture":100.0},"light",attacker)=="BLOCK" and defender.hp==1000)
		defender.reset_for_practice(); defender.is_player = false
		assert(defender.receive_attack({"hp":100.0,"posture":100.0},"light",attacker)=="HIT" and defender.hp==900)
		defender.reset_for_practice(); defender.hp = 1; defender.begin_guard(); defender.deflect_left = 0
		assert(defender.receive_attack({"hp":100.0,"posture":100.0},"light",attacker)=="BLOCK")
		assert(defender.hearts==2 and defender.hp==1000)
		print("PASS ",rate,"Hz exact 98% NPC block protection, unchanged posture/player guard/deflect/unblocked damage, single heart loss on lethal chip")
	attacker.opponent = null; defender.opponent = null; attacker.queue_free(); defender.queue_free()
	await process_frame; await process_frame
	quit()
