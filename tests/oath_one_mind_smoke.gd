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
	# The final boss reacts to a released Art; holding alone does not reveal future input.
	await reset_pair(2.2)
	enemy.ai_style = "oath"
	GamePreferences.current().data.advanced_enemy_ai = true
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
	await simulate(1.3)
	assert(enemy.journal.events.any(func(event): return event.action == "oath_storm_dodge"))
	assert(enemy.guarding or enemy.reaction_left > 0)
	# The owner's revised draw + 1.3s pause puts the burst after this point.
	# Observe real burst contacts instead of ending before they can exist.
	await simulate(maxf(0,PlayerArsenal.ONE_MIND_BURST_END-1.3)+.10)
	print("OATH defense contacts ",defenses)
	assert(defenses.has("DODGE") and (defenses.has("BLOCK") or defenses.has("DEFLECT")))
	assert(enemy.has_meta("last_successful_block_at") or enemy.has_meta("last_successful_deflect_at"),"Oath must actually defend the burst after sidestepping its draw")
	print("PASS focused Oath defense")
	quit()
