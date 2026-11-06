extends SceneTree

func _initialize() -> void:
	create_timer(25).timeout.connect(func(): quit(1))
	call_deferred("check")

func check() -> void:
	root.get_node("CombatSound").effects_enabled = false
	ThemeAudio.current().enabled = false
	ThemeAudio.current().apply_settings()
	GamePreferences.current().data.pause_unfocused = false
	GameSession.current().mode = "test"
	var scene = load("res://scenes/Main.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.encounter_mechanics.set_process(false)
	var player: Fighter = scene.player
	var enemy: Fighter = scene.enemy
	player.set_physics_process(false)
	enemy.set_physics_process(false)
	enemy.ai_style = "training"
	player.position = Vector3(0, 0.2, 0)
	enemy.position = Vector3(0, 0.1, -3.2)
	await physics_frame
	for frame in range(30): player._physics_process(1.0 / 60)
	assert(player.is_on_floor())
	enemy.start_attack("sweep")
	assert(is_equal_approx(enemy.peril_windup_left, 0.55))
	assert(is_equal_approx(enemy.attack_impact_left, 1.27))
	# Two quick presses can arrive before the first physics update launches jump.
	assert(player.request_jump())
	assert(player.request_jump())
	assert(player.jump_counter_buffer > 0)
	var serial := enemy.attack_serial
	for frame in range(16): player._physics_process(1.0 / 60)
	assert(player.jump_counter_serial == serial)
	assert(enemy.attack_left == 0 and enemy.reaction_left > 0)
	assert(enemy.posture == 160 and player.focus == 15)
	assert(player.hearts == 3 and player.hp == 1000)
	# The original sweep cannot strike after a successful jump counter.
	for frame in range(120):
		player._physics_process(1.0 / 60)
		enemy._physics_process(1.0 / 60)
	assert(player.hp == 1000 and player.hearts == 3)
	player.reset_for_practice()
	enemy.reset_for_practice()
	enemy.ai_style = "training"
	player.position = Vector3(0, 0.2, 0)
	enemy.position = Vector3(0, 0.1, -2.2)
	for frame in range(30): player._physics_process(1.0 / 60)
	enemy.start_attack("sweep")
	enemy.attack_impact_left = CombatRules.glint_lead("sweep")
	enemy.peril_windup_left = 0
	enemy.attack_left = 0.60
	assert(player.request_jump())
	for frame in range(30):
		player._physics_process(1.0 / 60)
		enemy._physics_process(1.0 / 60)
	assert(enemy.attack_done and player.hp == 1000, "Jump at the white cue should clear the low sweep")
	assert(player.jump_counter_serial == -1, "A single press must not become a jump counter")
	scene.queue_free()
	await process_frame
	print("PASS: 1.27s enemy sweep setup, early double-press buffering at 3.2m, successful counter cancels sweep, no later damage, single-jump evasion at weapon cue")
	quit()
